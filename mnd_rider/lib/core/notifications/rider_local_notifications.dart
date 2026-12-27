import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mnd_rider/core/notifications/ride_alert_sound.dart';
import 'package:mnd_rider/core/notifications/rider_push_channels.dart';
import 'package:mnd_rider/core/notifications/rider_push_l10n.dart';
import 'package:mnd_rider/core/notifications/rider_push_message.dart';

/// Foreground / background display via [flutter_local_notifications].
class RiderLocalNotifications {
  RiderLocalNotifications._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static bool _launchPayloadConsumed = false;

  /// Payload of the local notification that launched the app from terminated
  /// state, if any. Taps in that state never reach
  /// `onDidReceiveNotificationResponse`, so callers must check this once after
  /// initialization and navigate accordingly.
  static Future<String?> takeLaunchPayload() async {
    if (_launchPayloadConsumed) {
      return null;
    }
    _launchPayloadConsumed = true;
    final NotificationAppLaunchDetails? details =
        await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) {
      return null;
    }
    return details.notificationResponse?.payload;
  }

  static Future<void> ensureInitialized({
    void Function(String? payload)? onTap,
  }) async {
    if (_initialized) {
      return;
    }

    const AndroidInitializationSettings android =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        onTap?.call(response.payload);
      },
    );

    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        RiderPushChannels.defaultChannelId,
        RiderPushChannels.defaultChannelName,
        description: RiderPushChannels.defaultChannelDescription,
        importance: Importance.high,
      ),
    );
    // One channel per alert sound: a channel's sound is fixed once created.
    for (final RideAlertSound sound in RideAlertSound.values) {
      await androidPlugin?.createNotificationChannel(
        AndroidNotificationChannel(
          sound.channelId,
          sound.channelName,
          description: RiderPushChannels.offersChannelDescription,
          importance: Importance.max,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(sound.rawResource),
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
    }
    // Replaced by the per-sound channels above; removing it stops drivers
    // seeing a duplicate "Delivery offers" entry in system settings.
    await androidPlugin?.deleteNotificationChannel(
      RiderPushChannels.legacyOffersChannelId,
    );
    await androidPlugin?.requestNotificationsPermission();
    // Display name follows the app language; the id stays fixed so existing
    // installs keep their channel settings. Re-creating updates the name.
    final String earningsName = (await riderPushL10n()).earningsTitle;
    await androidPlugin?.createNotificationChannel(
      AndroidNotificationChannel(
        RiderPushChannels.earningsChannelId,
        earningsName,
        description: RiderPushChannels.earningsChannelDescription,
        importance: Importance.defaultImportance,
      ),
    );

    _initialized = true;
  }

  static Future<void> show(RiderPushMessage message) async {
    if (!_initialized) {
      debugPrint('RiderLocalNotifications: not initialized');
      return;
    }

    final RideAlertSound? sound =
        message.isOffer ? await RideAlertSoundStore.read() : null;
    final String channelId = switch (message.type) {
      _ when sound != null => sound.channelId,
      RiderPushType.earnings ||
      RiderPushType.walletUpdate =>
        RiderPushChannels.earningsChannelId,
      _ => RiderPushChannels.defaultChannelId,
    };

    final int id = _notificationId(message);

    final AndroidNotificationDetails android = AndroidNotificationDetails(
      channelId,
      sound != null
          ? sound.channelName
          : channelId == RiderPushChannels.earningsChannelId
              ? (await riderPushL10n()).earningsTitle
              : RiderPushChannels.defaultChannelName,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      sound: sound == null
          ? null
          : RawResourceAndroidNotificationSound(sound.rawResource),
      category:
          sound == null ? null : AndroidNotificationCategory.call,
      // Ring until the driver acts on it; the offer itself times out.
      additionalFlags: sound == null ? null : Int32List.fromList(<int>[4]),
      timeoutAfter: sound == null ? null : 30000,
    );

    const DarwinNotificationDetails ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _plugin.show(
      id,
      message.title,
      message.body,
      NotificationDetails(android: android, iOS: ios),
      payload: message.payloadForTap,
    );
  }

  static int _notificationId(RiderPushMessage message) =>
      _idFor(message.type, message.orderId ?? message.tripId ?? '');

  static int _idFor(RiderPushType type, String jobId) =>
      '${type.name}_$jobId'.hashCode & 0x7fffffff;

  /// Clears the ringing offer notification for [jobId] (an order or trip id).
  /// Offer notifications are insistent and repeat their sound until removed,
  /// so this must run whenever the offer is accepted, declined, expires or
  /// is taken by someone else.
  static Future<void> cancelOffer(String jobId) async {
    if (!_initialized || jobId.isEmpty) {
      return;
    }
    for (final RiderPushType type in const <RiderPushType>[
      RiderPushType.newDeliveryRequest,
      RiderPushType.newRideRequest,
      RiderPushType.peakAlert,
    ]) {
      try {
        await _plugin.cancel(_idFor(type, jobId));
      } catch (e) {
        debugPrint('RiderLocalNotifications.cancelOffer: $e');
      }
    }
  }

  static RiderPushMessage? parsePayload(String? payload) =>
      payload == null ? null : RiderPushMessage.fromTapPayload(payload);
}
