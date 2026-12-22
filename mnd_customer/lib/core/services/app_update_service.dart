import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:mnd_delivery_app/core/constants/firebase_collections.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Doc id for this app inside the shared `app_config` collection —
/// mnd_rider and mnd_shop each own their own doc id in the same collection.
const String _kAppConfigDocId = 'customer';

/// A newer version the user must install before using the app.
class RequiredAppUpdate {
  const RequiredAppUpdate({required this.start, this.message});

  /// Custom text from `app_config`, if the admin set one.
  final String? message;

  /// Opens the Google Play update screen, or the store page if that fails.
  final Future<void> Function() start;
}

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

/// Whether `app_config` requires an update from [current].
///
/// [storeHasNoUpdate] is true when Google Play itself says there is nothing
/// newer. `latestVersion` is then ignored, so setting it before a rollout
/// reaches this phone cannot lock the user out.
@visibleForTesting
bool isConfigUpdateRequired({
  required String current,
  required String latest,
  required String minSupported,
  required bool storeHasNoUpdate,
}) {
  if (minSupported.isNotEmpty &&
      compareAppVersions(current, minSupported) < 0) {
    return true;
  }
  return !storeHasNoUpdate &&
      latest.isNotEmpty &&
      compareAppVersions(current, latest) < 0;
}

/// Returns the update this install needs, or null when it is up to date.
///
/// Android asks Google Play first. Play only answers for installs that came
/// from Play, so other builds rely on the `app_config/customer` doc. Throws when
/// neither could be checked (for example, offline).
Future<RequiredAppUpdate?> checkForAppUpdate() async {
  if (kIsWeb) return null;

  bool storeHasNoUpdate = false;
  if (defaultTargetPlatform == TargetPlatform.android) {
    try {
      final AppUpdateInfo info = await InAppUpdate.checkForUpdate();
      if (_hasPlayUpdate(info)) {
        return const RequiredAppUpdate(start: _startPlayUpdate);
      }
      storeHasNoUpdate =
          info.updateAvailability == UpdateAvailability.updateNotAvailable;
    } catch (e) {
      if (kDebugMode) debugPrint('Play update check skipped: $e');
    }
  }

  return _checkConfig(storeHasNoUpdate: storeHasNoUpdate);
}

bool _hasPlayUpdate(AppUpdateInfo info) =>
    info.updateAvailability == UpdateAvailability.updateAvailable ||
    info.updateAvailability ==
        UpdateAvailability.developerTriggeredUpdateInProgress;

Future<void> _startPlayUpdate() async {
  try {
    // Play allows one attempt per check, so ask again on every tap.
    final AppUpdateInfo info = await InAppUpdate.checkForUpdate();
    if (_hasPlayUpdate(info) && info.immediateUpdateAllowed) {
      final AppUpdateResult result = await InAppUpdate.performImmediateUpdate();
      if (result != AppUpdateResult.inAppUpdateFailed) return;
    }
  } catch (e) {
    if (kDebugMode) debugPrint('Play update failed, opening store: $e');
  }
  await _openStore();
}

Future<RequiredAppUpdate?> _checkConfig({
  required bool storeHasNoUpdate,
}) async {
  final DocumentSnapshot<Map<String, dynamic>> doc = await FirebaseFirestore
      .instance
      .collection(FirebaseCollections.appConfig)
      .doc(_kAppConfigDocId)
      .get();
  final Map<String, dynamic>? data = doc.data();
  if (data == null) return null;

  String read(String key) => (data[key] as String? ?? '').trim();

  final PackageInfo info = await PackageInfo.fromPlatform();
  if (!isConfigUpdateRequired(
    current: info.version,
    latest: read('latestVersion'),
    minSupported: read('minSupportedVersion'),
    storeHasNoUpdate: storeHasNoUpdate,
  )) {
    return null;
  }

  return RequiredAppUpdate(
    message: read('updateMessage'),
    start: () => _openStore(
      androidUrl: read('androidUrl'),
      iosUrl: read('iosUrl'),
    ),
  );
}

Future<void> _openStore({String androidUrl = '', String iosUrl = ''}) async {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    if (iosUrl.isNotEmpty) await _launch(iosUrl);
    return;
  }
  final String id = (await PackageInfo.fromPlatform()).packageName;
  if (await _launch('market://details?id=$id')) return;
  await _launch(
    androidUrl.isNotEmpty
        ? androidUrl
        : 'https://play.google.com/store/apps/details?id=$id',
  );
}

Future<bool> _launch(String url) async {
  try {
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}
