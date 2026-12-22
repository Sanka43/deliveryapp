import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/constants/firebase_collections.dart';
import 'package:mnd_rider/core/utils/geohash.dart';
import 'package:mnd_rider/core/utils/report_error.dart';
import 'package:mnd_rider/features/auth/domain/rider_vehicle_type.dart';

final Provider<RiderPresenceRepository> riderPresenceRepositoryProvider =
    Provider<RiderPresenceRepository>((Ref ref) {
  final RiderPresenceRepository repo = RiderPresenceRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
  );
  ref.onDispose(repo.stopHeartbeat);
  return repo;
});

class RiderPresenceRepository {
  RiderPresenceRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  })  : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// Server sweep flips `online: false` after ~3 min without a beat, so this
  /// allows a couple of missed beats before a rider is considered gone.
  static const Duration heartbeatInterval = Duration(seconds: 30);

  Timer? _heartbeat;

  /// Latest intent from [setOnline]; a heartbeat must never contradict it.
  bool _wantOnline = false;

  /// Presence writes run strictly one after another, so an in-flight
  /// heartbeat can't land after (and undo) a later `online: false`.
  Future<void> _writes = Future<void>.value();

  Future<T> _enqueue<T>(Future<T> Function() op) {
    final Future<T> result = _writes.then((_) => op());
    _writes = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  String? _cachedRideVehicleType;

  Future<String?> _resolveRideVehicleType(String uid) async {
    if (_cachedRideVehicleType != null) {
      return _cachedRideVehicleType;
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await _firestore.collection(FirebaseCollections.riders).doc(uid).get();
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

  Future<void> setOnline(bool online) {
    _wantOnline = online;
    return _enqueue(() => _setOnline(online));
  }

  Future<void> _setOnline(bool online) async {
    if (online) {
      startHeartbeat();
    } else {
      stopHeartbeat();
      _cachedRideVehicleType = null;
    }
    final User? u = _auth.currentUser;
    if (u == null) {
      return;
    }
    await _firestore.collection(FirebaseCollections.riders).doc(u.uid).set(
      <String, dynamic>{
        'online': online,
        'locationUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    // Keep public tracking doc in sync for customer maps (no-op if missing).
    try {
      // locationUpdatedAt is only stamped with a real, fresh GPS fix.
      final Map<String, dynamic> locationPatch = <String, dynamic>{
        'online': online,
        FirebaseCollections.riderLocationHeartbeatAt:
            FieldValue.serverTimestamp(),
      };
      if (online) {
        final Position? last = await _lastKnownPositionIfPermitted();
        if (last != null) {
          locationPatch[FirebaseCollections.riderLocationUpdatedAt] =
              FieldValue.serverTimestamp();
          locationPatch[FirebaseCollections.riderLocationGeohash] =
              encodeGeohash(last.latitude, last.longitude);
          locationPatch['latitude'] = last.latitude;
          locationPatch['longitude'] = last.longitude;
          locationPatch['location'] = GeoPoint(last.latitude, last.longitude);
        }
        final String? rideVehicleType = await _resolveRideVehicleType(u.uid);
        if (rideVehicleType != null) {
          locationPatch['vehicleType'] = rideVehicleType;
        }
      }
      await _firestore
          .collection(FirebaseCollections.riderLocations)
          .doc(u.uid)
          .set(
            locationPatch,
            SetOptions(merge: true),
          );
    } catch (e, st) {
      reportHandledError(e, st, context: 'rider_locations presence sync failed');
    }
    if (!online) {
      await _saveLastKnownLocationIfMissing(u.uid);
    }
  }

  /// Peak-hour alerts (functions/src/peakAlerts.ts) target offline riders by
  /// their last known location on `riders/{uid}`. Tracking normally keeps it
  /// fresh; this only fills it in when it was never stored. Uses the OS
  /// cached fix — no GPS warm-up, no permission prompt.
  Future<void> _saveLastKnownLocationIfMissing(String uid) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          _firestore.collection(FirebaseCollections.riders).doc(uid);
      final Map<String, dynamic>? data = (await ref.get()).data();
      if (data?['latitude'] is num && data?['longitude'] is num) {
        return;
      }
      final LocationPermission perm = await Geolocator.checkPermission();
      if (perm != LocationPermission.always &&
          perm != LocationPermission.whileInUse) {
        return;
      }
      final Position? pos = await Geolocator.getLastKnownPosition();
      if (pos == null) {
        return;
      }
      await ref.set(
        <String, dynamic>{
          'currentLocation': GeoPoint(pos.latitude, pos.longitude),
          'latitude': pos.latitude,
          'longitude': pos.longitude,
          'locationUpdatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('RiderPresence: last-location save failed: $e');
    }
  }

  /// Keeps `locationUpdatedAt` fresh while online so the server-side
  /// stale-presence sweep knows the app is still alive (dead-man switch).
  void startHeartbeat() {
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(heartbeatInterval, (_) => _beat());
  }

  void stopHeartbeat() {
    _heartbeat?.cancel();
    _heartbeat = null;
  }

  Future<void> _beat() => _enqueue(_beatNow);

  Future<void> _beatNow() async {
    if (!_wantOnline) {
      return;
    }
    final User? u = _auth.currentUser;
    if (u == null) {
      stopHeartbeat();
      return;
    }
    try {
      await _firestore.collection(FirebaseCollections.riders).doc(u.uid).set(
        <String, dynamic>{
          'online': true,
          'locationUpdatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      // Transient write failures are fine; the next beat retries.
      debugPrint('RiderPresence: heartbeat failed: $e');
    }
    // App-alive signal for a rider who is online but not moving. Never
    // touches locationUpdatedAt (that means a real GPS fix). update()
    // (not set) so a missing doc is never half-created.
    try {
      await _firestore
          .collection(FirebaseCollections.riderLocations)
          .doc(u.uid)
          .update(<String, dynamic>{
        FirebaseCollections.riderLocationHeartbeatAt:
            FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('RiderPresence: rider_locations heartbeat failed: $e');
    }
  }

  Future<Position?> _lastKnownPositionIfPermitted() async {
    try {
      final LocationPermission perm = await Geolocator.checkPermission();
      if (perm != LocationPermission.always &&
          perm != LocationPermission.whileInUse) {
        return null;
      }
      final Position? pos = await Geolocator.getLastKnownPosition();
      if (pos == null || !isFreshFix(pos.timestamp, DateTime.now())) {
        return null;
      }
      return pos;
    } catch (_) {
      return null;
    }
  }
}

/// Max age of a cached position we will publish on going online.
const Duration maxLastKnownFixAge = Duration(minutes: 2);

/// True when a cached fix taken at [fixTime] is recent enough to publish.
@visibleForTesting
bool isFreshFix(DateTime fixTime, DateTime now) =>
    now.difference(fixTime) <= maxLastKnownFixAge;
