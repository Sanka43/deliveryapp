import 'package:mnd_rider/core/notifications/rider_push_l10n.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:mnd_rider/core/utils/report_error.dart';
import 'package:mnd_rider/core/constants/firebase_collections.dart';
import 'package:mnd_rider/core/notifications/rider_local_notifications.dart';
import 'package:mnd_rider/core/notifications/rider_push_message.dart';
import 'package:mnd_rider/core/notifications/rider_push_preferences.dart';

typedef RiderPushTapCallback = void Function(RiderPushMessage message);

/// FCM: permissions, topics, token sync, foreground/background/opened handlers.
///
/// Expected `data` payload from Cloud Functions / Admin SDK:
/// - `type`: `new_delivery_request` | `order_cancelled` | `delivery_completed` | `earnings`
/// - `orderId` (optional)
/// - `amountLkr` (optional, earnings)
/// - `title`, `body` (optional overrides)
class FirebaseMessagingService {
  FirebaseMessagingService({
    required FirebaseMessaging messaging,
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  }) : _messaging = messaging,
       _firestore = firestore,
       _auth = auth;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const String riderJobsTopic = 'mnd_rider_jobs';
  static const String riderEarningsTopic = 'mnd_rider_earnings';

  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];

  RiderPushTapCallback? _onNotificationTap;

  Future<void> initialize({RiderPushTapCallback? onNotificationTap}) async {
    _onNotificationTap = onNotificationTap;

    // Note: FirebaseMessaging.onBackgroundMessage is registered in
    // bootstrapRiderApp() before runApp, so terminated-state pushes are
    // handled even before this service initializes.

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    await RiderLocalNotifications.ensureInitialized(
      onTap: _handleLocalNotificationTap,
    );

    await _messaging.subscribeToTopic(riderJobsTopic);
    await _messaging.subscribeToTopic(riderEarningsTopic);
    await syncDeviceToken();

    _subscriptions
      ..add(_messaging.onTokenRefresh.listen((_) => syncDeviceToken()))
      ..add(FirebaseMessaging.onMessage.listen(_onForegroundMessage))
      ..add(FirebaseMessaging.onMessageOpenedApp.listen(_onOpenedApp));

    final RemoteMessage? initial = await _messaging.getInitialMessage();
    if (initial != null) {
      _onOpenedApp(initial);
    }

    // Locally-shown notifications (data-only pushes displayed by the
    // background handler) tapped from terminated state launch the app without
    // firing onDidReceiveNotificationResponse — recover the payload here.
    final String? launchPayload =
        await RiderLocalNotifications.takeLaunchPayload();
    if (launchPayload != null) {
      _handleLocalNotificationTap(launchPayload);
    }
  }

  void dispose() {
    for (final StreamSubscription<dynamic> s in _subscriptions) {
      s.cancel();
    }
    _subscriptions.clear();
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    final RiderPushMessage parsed = RiderPushMessage.fromRemoteMessage(
      message,
      l10n: await riderPushL10n(),
    );
    // With the app open, the offer overlay already shows the job and loops
    // the alert sound; a system notification on top would ring twice.
    if (parsed.type == RiderPushType.newDeliveryRequest ||
        parsed.type == RiderPushType.newRideRequest) {
      return;
    }
    if (!await RiderPushPreferences.isEnabledFor(parsed.type)) {
      return;
    }
    await RiderLocalNotifications.show(parsed);
  }

  void _onOpenedApp(RemoteMessage message) {
    // Tap only routes by type and ids; the text is not shown.
    final RiderPushMessage parsed = RiderPushMessage.fromRemoteMessage(message);
    _onNotificationTap?.call(parsed);
  }

  void _handleLocalNotificationTap(String? payload) {
    final RiderPushMessage? parsed = RiderLocalNotifications.parsePayload(
      payload,
    );
    if (parsed != null) {
      _onNotificationTap?.call(parsed);
    }
  }

  /// Persists FCM token to `device_tokens` and `riders/{uid}`.
  ///
  /// A failure here is silent to the rider (no snackbar host is guaranteed
  /// to exist at startup), so a single delayed retry covers the common case
  /// of a transient network blip during app launch — a token that never
  /// syncs means the rider stops receiving job pushes with no visible sign
  /// why.
  Future<void> syncDeviceToken({bool isRetry = false}) async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return;
    }
    if (!isRetry) {
      unawaited(syncAppInfo());
    }
    try {
      final String? token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        return;
      }
      final String docId = token.replaceAll('/', '_');
      final Timestamp now = Timestamp.now();

      await _firestore
          .collection(FirebaseCollections.deviceTokens)
          .doc(docId)
          .set(<String, dynamic>{
            'userId': user.uid,
            'token': token,
            'platform': defaultTargetPlatform.name,
            'app': 'mnd_rider',
            'role': 'rider',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      await _firestore
          .collection(FirebaseCollections.riders)
          .doc(user.uid)
          .set(<String, dynamic>{
            'fcmToken': token,
            'fcmTokenUpdatedAt': now,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e, st) {
      debugPrint('FCM token sync failed: $e\n$st');
      if (!isRetry) {
        Future<void>.delayed(const Duration(seconds: 15), () {
          unawaited(syncDeviceToken(isRetry: true));
        });
      }
    }
  }

  /// Push payload version this build understands. The backend sends
  /// data-only offers (driver's chosen sound) only when this is >= 2.
  static const int pushSchemaVersion = 2;

  /// Writes `{appVersion, pushSchema}` to `riders/{uid}` in its own update,
  /// as the rules only allow these fields (plus `updatedAt`) together.
  /// Never throws: a failure must not stop the rider going online.
  Future<void> syncAppInfo() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return;
    }
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      await _firestore
          .collection(FirebaseCollections.riders)
          .doc(user.uid)
          .update(riderAppInfoFields(info.version));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('BrumRider: app info write failed: $e');
      }
    }
  }

  Future<void> clearDeviceToken() async {
    try {
      final String? token = await _messaging.getToken();
      final User? user = _auth.currentUser;

      if (token != null && token.isNotEmpty) {
        final String docId = token.replaceAll('/', '_');
        await _firestore
            .collection(FirebaseCollections.deviceTokens)
            .doc(docId)
            .delete();
      }

      if (user != null) {
        await _firestore
            .collection(FirebaseCollections.riders)
            .doc(user.uid)
            .set(<String, dynamic>{
              'fcmToken': FieldValue.delete(),
              'fcmTokenUpdatedAt': FieldValue.delete(),
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      }

      await _messaging.deleteToken();
    } catch (e, st) {
      debugPrint('FCM clear token failed: $e\n$st');
    }
  }

  Future<void> unsubscribeOnSignOut() async {
    try {
      await _messaging.unsubscribeFromTopic(riderJobsTopic);
      await _messaging.unsubscribeFromTopic(riderEarningsTopic);
      await clearDeviceToken();
    } catch (e, st) {
      reportHandledError(e, st, context: 'FCM unsubscribe on sign-out failed');
    }
  }
}

/// Fields for the app-info write; `pushSchema` must stay an int.
Map<String, dynamic> riderAppInfoFields(String version) {
  final String v = version.trim();
  return <String, dynamic>{
    'appVersion': v.length > 32 ? v.substring(0, 32) : v,
    'pushSchema': FirebaseMessagingService.pushSchemaVersion,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}
