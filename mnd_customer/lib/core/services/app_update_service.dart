import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:mnd_delivery_app/app/router/app_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/firebase_collections.dart';
import 'package:mnd_delivery_app/core/widgets/app_update_dialog.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Doc id for this app inside the shared `app_config` collection —
/// mnd_rider and mnd_shop each own their own doc id in the same collection.
const String _kAppConfigDocId = 'customer';
const String _kUpdateDismissedVersionKey = 'app_update_dismissed_version';

StreamSubscription<InstallStatus>? _installSubscription;

/// Compares dotted version strings (`1.2.10` vs `1.3.0`), ignoring any
/// build metadata after `+` or `-`. Returns <0, 0, >0 like [Comparable].
@visibleForTesting
int compareAppVersions(String a, String b) {
  List<int> parse(String v) => v
      .split('+')
      .first
      .split('-')
      .first
      .split('.')
      .map((String s) => int.tryParse(s.trim()) ?? 0)
      .toList();

  final List<int> pa = parse(a);
  final List<int> pb = parse(b);
  final int len = pa.length > pb.length ? pa.length : pb.length;
  for (int i = 0; i < len; i++) {
    final int x = i < pa.length ? pa[i] : 0;
    final int y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// Checks for updates.
///
/// On Android, queries the Google Play Store via the Play Core in-app update API.
/// If an update is detected, prompts the user via [AppUpdateDialog] with an option
/// to download directly in-app (flexible/immediate) or open Google Play.
///
/// If Play Store check is unavailable (e.g. debug/sideloaded builds or iOS),
/// falls back seamlessly to the Firestore `app_config/customer` configuration.
Future<void> checkForAppUpdate() async {
  if (kIsWeb) return;

  try {
    // 1. On Android, attempt official Google Play In-App Update check first.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final bool handledByPlayStore = await _checkGooglePlayInAppUpdate();
      if (handledByPlayStore) return;
    }

    // 2. Fallback to Firestore remote config check.
    await _checkFirestoreAppUpdate();
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('checkForAppUpdate: skipped → $e\n$st');
    }
  }
}

/// Queries Google Play Core on Android. Returns true if an update flow was handled.
Future<bool> _checkGooglePlayInAppUpdate() async {
  try {
    final AppUpdateInfo info = await InAppUpdate.checkForUpdate();
    if (kDebugMode) {
      debugPrint(
        'Google Play update check: availability=${info.updateAvailability}, '
        'versionCode=${info.availableVersionCode}, '
        'flexible=${info.flexibleUpdateAllowed}, '
        'immediate=${info.immediateUpdateAllowed}, '
        'status=${info.installStatus}',
      );
    }

    // A previously started flexible update is already downloaded and ready to install.
    if (info.installStatus == InstallStatus.downloaded) {
      _showRestartSnackBar();
      return true;
    }

    // An immediate update was in progress.
    if (info.updateAvailability ==
            UpdateAvailability.developerTriggeredUpdateInProgress &&
        info.immediateUpdateAllowed) {
      await InAppUpdate.performImmediateUpdate();
      return true;
    }

    // A newer version is available in the Google Play Store.
    if (info.updateAvailability == UpdateAvailability.updateAvailable) {
      final PackageInfo pkgInfo = await PackageInfo.fromPlatform();
      final String versionIdentifier =
          info.availableVersionCode?.toString() ?? 'play_store_update';

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final bool isDismissed =
          prefs.getString(_kUpdateDismissedVersionKey) == versionIdentifier;

      // Consider update forced if immediate update is required and flexible is disallowed,
      // or if Play Store release priority is set to high (>= 4).
      final bool isForced = (info.updatePriority >= 4) ||
          (info.immediateUpdateAllowed && !info.flexibleUpdateAllowed);

      if (!isForced && isDismissed) {
        return true;
      }

      final BuildContext? context = rootNavigatorKey.currentContext;
      if (context == null || !context.mounted) return false;

      await AppUpdateDialog.show(
        context,
        forced: isForced,
        message: 'A new version of BRUM Delivery is available on the Google Play Store.',
        onUpdate: () async {
          if (info.immediateUpdateAllowed && isForced) {
            final AppUpdateResult result =
                await InAppUpdate.performImmediateUpdate();
            if (result == AppUpdateResult.inAppUpdateFailed) {
              await _openStore(packageName: pkgInfo.packageName);
            }
          } else if (info.flexibleUpdateAllowed) {
            _listenForFlexibleUpdate();
            final AppUpdateResult result =
                await InAppUpdate.startFlexibleUpdate();
            if (result == AppUpdateResult.inAppUpdateFailed) {
              await _openStore(packageName: pkgInfo.packageName);
            }
          } else {
            await _openStore(packageName: pkgInfo.packageName);
          }
        },
        onLater: isForced
            ? null
            : () async {
                final SharedPreferences prefs =
                    await SharedPreferences.getInstance();
                await prefs.setString(
                  _kUpdateDismissedVersionKey,
                  versionIdentifier,
                );
              },
      );
      return true;
    }
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('Google Play In-App Update check skipped/fallback: $e\n$st');
    }
  }
  return false;
}

/// Fallback check against Firestore `app_config/customer` document.
Future<void> _checkFirestoreAppUpdate() async {
  final DocumentSnapshot<Map<String, dynamic>> doc = await FirebaseFirestore
      .instance
      .collection(FirebaseCollections.appConfig)
      .doc(_kAppConfigDocId)
      .get();
  final Map<String, dynamic>? data = doc.data();
  if (data == null) return;

  final String latest = (data['latestVersion'] as String? ?? '').trim();
  if (latest.isEmpty) return;

  final String minSupported =
      (data['minSupportedVersion'] as String? ?? '').trim();
  final String? message = (data['updateMessage'] as String?)?.trim();
  final String? androidUrl = (data['androidUrl'] as String?)?.trim();
  final String? iosUrl = (data['iosUrl'] as String?)?.trim();

  final PackageInfo info = await PackageInfo.fromPlatform();
  final String current = info.version;

  final bool isForced =
      minSupported.isNotEmpty && compareAppVersions(current, minSupported) < 0;
  final bool hasUpdate = compareAppVersions(current, latest) < 0;
  if (!isForced && !hasUpdate) return;

  if (!isForced) {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_kUpdateDismissedVersionKey) == latest) return;
  }

  final BuildContext? context = rootNavigatorKey.currentContext;
  if (context == null || !context.mounted) return;

  await AppUpdateDialog.show(
    context,
    forced: isForced,
    message: message,
    onUpdate: () => _openStore(
      androidUrl: androidUrl,
      iosUrl: iosUrl,
      packageName: info.packageName,
    ),
    onLater: isForced
        ? null
        : () async {
            final SharedPreferences prefs =
                await SharedPreferences.getInstance();
            await prefs.setString(_kUpdateDismissedVersionKey, latest);
          },
  );
}

void _listenForFlexibleUpdate() {
  _installSubscription?.cancel();
  _installSubscription = InAppUpdate.installUpdateListener.listen(
    (InstallStatus status) {
      if (status == InstallStatus.downloaded) {
        _showRestartSnackBar();
      }
    },
    onError: (Object e) {
      if (kDebugMode) {
        debugPrint('installUpdateListener error: $e');
      }
    },
  );
}

void _showRestartSnackBar() {
  final BuildContext? context = rootNavigatorKey.currentContext;
  if (context == null || !context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      duration: const Duration(days: 1),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surfaceElevated,
      content: const Text(
        'Update downloaded! Restart to apply changes.',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      action: SnackBarAction(
        label: 'Restart',
        textColor: AppColors.brandPrimary,
        onPressed: () async {
          try {
            await InAppUpdate.completeFlexibleUpdate();
          } catch (e) {
            if (kDebugMode) {
              debugPrint('completeFlexibleUpdate error: $e');
            }
          }
        },
      ),
    ),
  );
}

Future<void> _openStore({
  String? androidUrl,
  String? iosUrl,
  required String packageName,
}) async {
  String? url;
  if (defaultTargetPlatform == TargetPlatform.android) {
    // Try opening via market:// intent first, which directly launches the Play Store app.
    final Uri marketUri = Uri.parse('market://details?id=$packageName');
    if (await canLaunchUrl(marketUri)) {
      await launchUrl(marketUri, mode: LaunchMode.externalApplication);
      return;
    }
    url = (androidUrl != null && androidUrl.isNotEmpty)
        ? androidUrl
        : 'https://play.google.com/store/apps/details?id=$packageName';
  } else if (defaultTargetPlatform == TargetPlatform.iOS) {
    url = iosUrl;
  }
  if (url == null || url.isEmpty) return;

  final Uri uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
