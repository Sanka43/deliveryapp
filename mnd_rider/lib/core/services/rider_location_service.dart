import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/constants/firebase_collections.dart';
import 'package:mnd_rider/core/notifications/rider_push_l10n.dart';
import 'package:mnd_rider/core/utils/geohash.dart';
import 'package:mnd_rider/core/utils/report_error.dart';
import 'package:mnd_rider/features/auth/domain/rider_vehicle_type.dart';
import 'package:mnd_rider/l10n/l10n.dart';

final Provider<RiderLocationService> riderLocationServiceProvider =
    Provider<RiderLocationService>((Ref ref) {
      final RiderLocationService service = RiderLocationService(
        firestore: ref.watch(firestoreProvider),
        auth: ref.watch(firebaseAuthProvider),
      );
      ref.onDispose(service.dispose);
      return service;
    });

/// Publishes GPS to `riders/{uid}` and `rider_locations/{uid}` (map tracking;
/// `geohash` lives only on `rider_locations` for the `nearbyDrivers` query).
///
/// Both modes run a position stream backed by an Android foreground service so
/// updates keep flowing when the app is backgrounded:
/// - Online (idle): medium accuracy, 25 m distance filter.
/// - Active trip: high accuracy, 12 m distance filter, wake lock.
class RiderLocationService {
  RiderLocationService({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  }) : _firestore = firestore,
       _auth = auth;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  StreamSubscription<Position>? _positionSub;
  Timer? _retryTimer;
  bool _running = false;
  bool _tripMode = false;
  double? _lastPublishLat;
  double? _lastPublishLng;

  /// Whether `rider_locations/{uid}` already exists, so a publish never has to
  /// assert `online` on an existing doc (presence owns that flag).
  bool? _locationDocExists;
  Future<void>? _inFlightPublish;
  int _consecutivePublishFailures = 0;

  /// Cached passenger-trip vehicle type (`bike` / `wheel` / `car`).
  String? _cachedRideVehicleType;

  static const double _minPublishDistanceMeters = 20;

  /// Returns whether tracking ended up in the requested state. Callers that
  /// gate a Firestore presence write on this (e.g. going online) must check
  /// the result — a rider must never be marked online while GPS publishing
  /// silently failed to start.
  Future<bool> setTrackingEnabled(bool enabled) async {
    if (enabled) {
      return _start();
    }
    await _stop();
    return true;
  }

  /// Ensures location services + permission before going online.
  /// Returns a user-visible error message, or null when ready.
  Future<String?> ensureLocationReady() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'Turn on location services to go online.';
    }
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied) {
      return 'Location permission is required to go online.';
    }
    if (perm == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
      return 'Location permission is blocked. Enable it in system settings.';
    }
    return null;
  }

  /// High-frequency updates while on the live trip screen.
  Future<void> setTripMode(bool enabled) async {
    _tripMode = enabled;
    if (enabled && !_running) {
      await setTrackingEnabled(true);
      return;
    }
    if (!_running) {
      return;
    }
    await _restartTransport();
  }

  Future<bool> _start() async {
    if (_running) {
      return true;
    }
    final User? u = _auth.currentUser;
    if (u == null) {
      return false;
    }
    final LocationPermission perm = await _ensurePermission();
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return false;
    }
    _running = true;
    await _restartTransport();
    return true;
  }

  /// Foreground-service text; refreshed from the saved app language.
  AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

  Future<void> _restartTransport() async {
    _retryTimer?.cancel();
    _retryTimer = null;
    await _positionSub?.cancel();
    _positionSub = null;

    final User? u = _auth.currentUser;
    if (u == null || !_running) {
      return;
    }

    await _publishPosition(u.uid, await _readPosition());
    _l10n = await riderPushL10n();

    _positionSub =
        Geolocator.getPositionStream(
          locationSettings: _tripMode ? _tripSettings : _idleSettings,
        ).listen(
          (Position pos) async {
            final User? user = _auth.currentUser;
            if (user == null || !_running) {
              return;
            }
            await _publishPosition(user.uid, pos);
          },
          // A dead stream (provider hiccup, transient GPS/emulator error) must
          // not silently stop publishing forever — restart it. Without this a
          // rider can show "online" with a live-tracking stream that quietly
          // died minutes ago.
          onError: (Object error) {
            debugPrint(
              'RiderLocationService: position stream error, retrying: $error',
            );
            _scheduleRetry();
          },
          onDone: () {
            if (_running) {
              debugPrint(
                'RiderLocationService: position stream closed unexpectedly, retrying',
              );
              _scheduleRetry();
            }
          },
        );
  }

  void _scheduleRetry() {
    if (!_running || _retryTimer != null) {
      return;
    }
    _retryTimer = Timer(const Duration(seconds: 5), () {
      _retryTimer = null;
      if (_running) {
        _restartTransport();
      }
    });
  }

  LocationSettings get _tripSettings {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 12,
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: _l10n.fgsTripTitle,
          notificationText: _l10n.fgsTripText,
          enableWakeLock: true,
        ),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: 12,
        showBackgroundLocationIndicator: true,
        pauseLocationUpdatesAutomatically: true,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 12,
    );
  }

  /// Online but not on an active trip. Foreground service keeps offers and
  /// nearby matching working when the app leaves the foreground.
  LocationSettings get _idleSettings {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 25,
        intervalDuration: const Duration(seconds: 15),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: _l10n.fgsIdleTitle,
          notificationText: _l10n.fgsIdleText,
        ),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.medium,
        activityType: ActivityType.otherNavigation,
        distanceFilter: 25,
        showBackgroundLocationIndicator: true,
        pauseLocationUpdatesAutomatically: true,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.medium,
      distanceFilter: 25,
    );
  }

  Future<Position?> _readPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: _tripMode ? LocationAccuracy.high : LocationAccuracy.medium,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _stop() async {
    _running = false;
    // Let an in-flight publish finish so it can't land after the caller's
    // follow-up presence write (offline) and undo it.
    try {
      await _inFlightPublish;
    } catch (_) {}
    _tripMode = false;
    _retryTimer?.cancel();
    _retryTimer = null;
    await _positionSub?.cancel();
    _positionSub = null;
    _lastPublishLat = null;
    _lastPublishLng = null;
    _cachedRideVehicleType = null;
    _locationDocExists = null;
  }

  Future<LocationPermission> _ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationPermission.denied;
    }
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (_tripMode && perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    return perm;
  }

  Future<String?> _resolveRideVehicleType(String uid) async {
    if (_cachedRideVehicleType != null) {
      return _cachedRideVehicleType;
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap = await _firestore
          .collection(FirebaseCollections.riders)
          .doc(uid)
          .get();
      final RiderVehicleType? type = RiderVehicleType.fromFirestore(
        snap.data()?['vehicleType'] as String?,
      );
      if (type == null) {
        return null;
      }
      _cachedRideVehicleType = type.passengerTripVehicleTypes.first;
      return _cachedRideVehicleType;
    } catch (_) {
      return null;
    }
  }

  Future<void> _publishPosition(String uid, Position? pos) {
    final Future<void> run = _publishPositionImpl(uid, pos);
    _inFlightPublish = run;
    return run;
  }

  Future<void> _publishPositionImpl(String uid, Position? pos) async {
    if (pos == null || !_running) {
      return;
    }
    if (_lastPublishLat != null && _lastPublishLng != null) {
      final double moved = Geolocator.distanceBetween(
        _lastPublishLat!,
        _lastPublishLng!,
        pos.latitude,
        pos.longitude,
      );
      if (moved < _minPublishDistanceMeters) {
        return;
      }
    }
    _lastPublishLat = pos.latitude;
    _lastPublishLng = pos.longitude;

    try {
      // Deliberately does NOT touch `online` on the profile doc: a late in-flight
      // publish must never flip a rider back online after they toggled off.
      // Presence is owned by RiderPresenceRepository (toggle + heartbeat).
      final GeoPoint point = GeoPoint(pos.latitude, pos.longitude);
      final String? rideVehicleType = await _resolveRideVehicleType(uid);
      final DocumentReference<Map<String, dynamic>> locRef = _firestore
          .collection(FirebaseCollections.riderLocations)
          .doc(uid);
      _locationDocExists ??= (await locRef.get()).exists;
      if (!_running) {
        return;
      }
      final WriteBatch batch = _firestore.batch();
      batch.set(
        _firestore.collection(FirebaseCollections.riders).doc(uid),
        <String, dynamic>{
          'currentLocation': point,
          'latitude': pos.latitude,
          'longitude': pos.longitude,
          'heading': pos.heading,
          'speed': pos.speed,
          'locationUpdatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      // Public-safe tracking doc (no NIC/phone). `online` is NOT asserted
      // here: tracking also runs during an active trip for a rider who went
      // offline, and a late publish must never flip them back online. The doc
      // is only created with `online: false` (rules require the field);
      // RiderPresenceRepository flips it.
      final Map<String, dynamic> locationPayload = <String, dynamic>{
        'riderId': uid,
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        'location': point,
        FirebaseCollections.riderLocationGeohash: encodeGeohash(
          pos.latitude,
          pos.longitude,
        ),
        'heading': pos.heading,
        if (_locationDocExists != true) 'online': false,
        'locationUpdatedAt': FieldValue.serverTimestamp(),
      };
      if (rideVehicleType != null) {
        locationPayload['vehicleType'] = rideVehicleType;
      }
      batch.set(locRef, locationPayload, SetOptions(merge: true));
      await batch.commit();
      _locationDocExists = true;
      _consecutivePublishFailures = 0;
    } catch (e, st) {
      // Don't let a rider sit "online" with a silently dead publisher: log
      // it, and report to Crashlytics once per run of failures.
      _consecutivePublishFailures++;
      // Allow the next fix to retry even if the rider hasn't moved 20 m.
      _lastPublishLat = null;
      _lastPublishLng = null;
      debugPrint('RiderLocationService: publish failed: $e');
      if (_consecutivePublishFailures == 3) {
        reportHandledError(e, st, context: 'rider location publish failing');
      }
    }
  }

  void dispose() {
    unawaited(_stop());
  }
}
