import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/constants/firebase_collections.dart';
import 'package:mnd_rider/core/utils/rider_delivery_eta.dart';
import 'package:mnd_rider/features/auth/domain/rider_vehicle_type.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_approval_provider.dart';
import 'package:mnd_rider/features/delivery_requests/data/rider_delivery_requests_repository.dart';
import 'package:mnd_rider/features/delivery_requests/presentation/providers/order_request_session_provider.dart';
import 'package:mnd_rider/features/delivery_requests/presentation/providers/rider_delivery_requests_provider.dart';
import 'package:mnd_rider/features/earnings/domain/rider_cash_hold_message.dart';
import 'package:mnd_rider/features/earnings/domain/rider_unpaid_ride.dart';
import 'package:mnd_rider/features/earnings/presentation/providers/rider_cash_hold_provider.dart';
import 'package:mnd_rider/features/profile/data/rider_profile_repository.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile.dart';
import 'package:mnd_rider/features/subscription/domain/rider_fee.dart';

final Provider<RiderTripsRepository> riderTripsRepositoryProvider =
    Provider<RiderTripsRepository>((Ref ref) {
  return RiderTripsRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
    functions: ref.watch(firebaseFunctionsProvider),
  );
});

/// Result of attempting to complete a passenger trip.
class RideCompletionOutcome {
  const RideCompletionOutcome({this.error, this.requiresCode = false});

  const RideCompletionOutcome.success()
      : error = null,
        requiresCode = false;

  final String? error;
  bool get isSuccess => error == null;

  /// True when the rider is more than 100m from the drop-off and either
  /// hasn't entered a PIN yet, or entered the wrong one — [error] carries
  /// the message to show while prompting for it.
  final bool requiresCode;
}

/// Result of attempting to start a passenger trip.
class RideStartOutcome {
  const RideStartOutcome({
    this.error,
    this.requiresPin = false,
    this.isLocked = false,
  });

  final String? error;

  /// Too many wrong PINs; the server locks entry for a short while.
  final bool isLocked;
  bool get isSuccess => error == null;

  /// The customer's Start PIN is missing, wrong or locked for a moment —
  /// [error] carries the message to show while asking for it.
  final bool requiresPin;
}

class RiderTripStop {
  const RiderTripStop({
    required this.lat,
    required this.lng,
    required this.label,
  });

  final double lat;
  final double lng;
  final String label;

  factory RiderTripStop.fromMap(Map<String, dynamic> m) {
    return RiderTripStop(
      lat: (m['lat'] as num?)?.toDouble() ?? 0,
      lng: (m['lng'] as num?)?.toDouble() ?? 0,
      label: (m['label'] as String?)?.trim() ?? '',
    );
  }
}

/// Outer ring of tiered dispatch (server: functions/src/dispatchTiers.ts).
const double kMaxDispatchRadiusKm = 10.0;

class RiderPassengerTrip {
  const RiderPassengerTrip({
    required this.id,
    required this.status,
    required this.vehicleType,
    required this.estimatedFareLkr,
    required this.distanceKm,
    required this.pickupLabel,
    required this.dropoffLabel,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropoffLat,
    required this.dropoffLng,
    required this.contactPhone,
    this.customerId,
    this.stops = const <RiderTripStop>[],
    this.currentStopIndex = 0,
    this.driverNote,
    this.createdAt,
    this.paymentMethod = '',
    this.paymentStatus = '',
    this.paymentChoice = '',
    this.qrStatus = '',
    this.qrRejectReason = '',
    this.extraFareLkr = 0,
    this.waitingStartedAt,
    this.waitingReason,
    this.midRideWaitingSec = 0,
    this.waitingMins = 0,
    this.midRideWaitingMins = 0,
    this.waitingFareLkr = 0,
    this.midRideWaitingFareLkr = 0,
    this.dispatchRadiusKm,
    this.riderFee,
    this.startPinRequired = false,
    this.customerName = '',
    this.unpaidReported = false,
  });

  /// The ride starts only with the 4-digit PIN in the customer's app.
  final bool startPinRequired;

  /// `customerSnapshot.name`; empty on trips that predate it.
  final String customerName;

  /// The rider told BRUM that the customer did not pay.
  final bool unpaidReported;

  /// BRUM fee the server locked when this ride was accepted; null while open.
  final RiderFee? riderFee;

  /// Current tiered-dispatch ring (2 → 5 → 10 km) set by the server.
  /// Null on older jobs; the list then uses the outer 10 km ring.
  final double? dispatchRadiusKm;

  final String id;
  final String status;
  final String vehicleType;
  final int estimatedFareLkr;
  final double distanceKm;
  final String pickupLabel;
  final String dropoffLabel;
  final double pickupLat;
  final double pickupLng;
  final double dropoffLat;
  final double dropoffLng;
  final String contactPhone;
  final String? customerId;

  /// Intermediate stops between pickup and drop-off (0-2), in visit order.
  final List<RiderTripStop> stops;

  /// How many stops have been visited so far (advances only while
  /// `status == 'in_progress'`, via [RiderTripsRepository.advanceStop]).
  final int currentStopIndex;
  final String? driverNote;
  final DateTime? createdAt;

  /// `cash`, `payhere`, or `bank_qr` once the admin approves a QR payment.
  final String paymentMethod;

  /// What the customer picked at booking: `cash`, `qr` or `payhere`.
  final String paymentChoice;

  /// `pending` | `paid` | `failed` | `refunded`.
  final String paymentStatus;

  /// `submitted` | `approved` | `rejected`, or empty when no QR payment was
  /// sent for this ride.
  final String qrStatus;
  final String qrRejectReason;

  /// Extra fare already folded into [estimatedFareLkr] for a drop-off
  /// completed farther than quoted from the pinned location.
  final int extraFareLkr;

  /// Server timestamp when the active mid-ride/stop waiting timer started.
  final DateTime? waitingStartedAt;
  final String? waitingReason;
  final int midRideWaitingSec;
  final int waitingMins;
  final int midRideWaitingMins;
  final int waitingFareLkr;
  final int midRideWaitingFareLkr;

  bool get isWaiting => waitingStartedAt != null;

  int liveMidRideWaitingSeconds(DateTime now) {
    final DateTime? started = waitingStartedAt;
    if (started == null) {
      return midRideWaitingSec;
    }
    final int delta = now.difference(started).inSeconds;
    return midRideWaitingSec + (delta > 0 ? delta : 0);
  }

  bool get isBankQr => paymentMethod.toLowerCase().trim() == 'bank_qr';

  /// The customer plans to pay by BRUM QR. They may still hand over cash.
  bool get choseQr =>
      !isOnlinePayment && (paymentChoice == 'qr' || paymentChoice == 'bank');

  /// The customer paid by QR and the admin has not checked the bank yet.
  bool get isQrBeingChecked => !isPaid && qrStatus == 'submitted';

  bool get isQrRejected => !isPaid && qrStatus == 'rejected';

  /// PayHere rides are paid *after* the ride ends, not before — so a rider
  /// should never expect to collect cash for one of these regardless of
  /// whether `paymentStatus` has flipped to `paid` yet.
  /// An approved QR payment counts too: BRUM holds that money, not the rider.
  bool get isOnlinePayment =>
      isBankQr || paymentMethod.toLowerCase().trim() == 'payhere';

  bool get isPaid => paymentStatus.toLowerCase().trim() == 'paid';

  bool get isRefunded => paymentStatus.toLowerCase().trim() == 'refunded';

  /// Finished, but nobody has confirmed the money or reported it missing.
  bool get isWaitingForPayment =>
      status.toLowerCase().trim() == 'completed' &&
      !isPaid &&
      !isRefunded &&
      !unpaidReported;

  factory RiderPassengerTrip.fromDoc(String id, Map<String, dynamic> data) {
    Map<String, dynamic> place(String key) {
      final dynamic raw = data[key];
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
      return <String, dynamic>{};
    }

    final Map<String, dynamic> pickup = place('pickup');
    final Map<String, dynamic> dropoff = place('dropoff');
    final Map<String, dynamic> qrPayment = place('qrPayment');
    DateTime? created;
    final dynamic ts = data['createdAt'];
    if (ts is Timestamp) {
      created = ts.toDate();
    }
    DateTime? waitingStarted;
    final dynamic waitTs = data['waitingStartedAt'];
    if (waitTs is Timestamp) {
      waitingStarted = waitTs.toDate();
    }
    final dynamic rawStops = data['stops'];
    final List<RiderTripStop> stops = rawStops is List
        ? rawStops
            .whereType<Map>()
            .map((Map e) => RiderTripStop.fromMap(Map<String, dynamic>.from(e)))
            .toList(growable: false)
        : const <RiderTripStop>[];

    return RiderPassengerTrip(
      id: id,
      status: (data['status'] as String?)?.trim() ?? '',
      vehicleType: (data['vehicleType'] as String?)?.trim() ?? '',
      estimatedFareLkr: (data['estimatedFareLkr'] as num?)?.toInt() ?? 0,
      distanceKm: (data['distanceKm'] as num?)?.toDouble() ?? 0,
      pickupLabel: (pickup['label'] as String?)?.trim() ?? '',
      dropoffLabel: (dropoff['label'] as String?)?.trim() ?? '',
      pickupLat: (pickup['lat'] as num?)?.toDouble() ?? 0,
      pickupLng: (pickup['lng'] as num?)?.toDouble() ?? 0,
      dropoffLat: (dropoff['lat'] as num?)?.toDouble() ?? 0,
      dropoffLng: (dropoff['lng'] as num?)?.toDouble() ?? 0,
      contactPhone: (data['contactPhone'] as String?)?.trim() ?? '',
      customerId: (data['customerId'] as String?)?.trim(),
      stops: stops,
      currentStopIndex: (data['currentStopIndex'] as num?)?.toInt() ?? 0,
      driverNote: (data['driverNote'] as String?)?.trim(),
      createdAt: created,
      paymentMethod: (data['paymentMethod'] as String?)?.trim() ?? '',
      paymentStatus: (data['paymentStatus'] as String?)?.trim() ?? '',
      paymentChoice: (data['paymentChoice'] as String?)?.trim() ?? '',
      qrStatus: (qrPayment['status'] as String?)?.trim() ?? '',
      qrRejectReason: (qrPayment['rejectReason'] as String?)?.trim() ?? '',
      extraFareLkr: (data['extraFareLkr'] as num?)?.toInt() ?? 0,
      waitingStartedAt: waitingStarted,
      waitingReason: (data['waitingReason'] as String?)?.trim(),
      midRideWaitingSec: (data['midRideWaitingSec'] as num?)?.toInt() ?? 0,
      waitingMins: (data['waitingMins'] as num?)?.toInt() ?? 0,
      midRideWaitingMins: (data['midRideWaitingMins'] as num?)?.toInt() ?? 0,
      waitingFareLkr: (data['waitingFareLkr'] as num?)?.toInt() ?? 0,
      midRideWaitingFareLkr:
          (data['midRideWaitingFareLkr'] as num?)?.toInt() ?? 0,
      dispatchRadiusKm: (data['dispatchRadiusKm'] as num?)?.toDouble(),
      riderFee: RiderFee.fromLocked(
        data['riderFee'],
        riderId: ((data['riderId'] ?? data['assignedRiderId']) as String?)
            ?.trim(),
      ),
      startPinRequired: data['startPinRequired'] == true,
      customerName: data['customerSnapshot'] is Map
          ? ((data['customerSnapshot'] as Map)['name'] as String?)?.trim() ?? ''
          : '',
      unpaidReported: data['unpaidReport'] != null,
    );
  }
}

class RiderTripsRepository {
  RiderTripsRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
    required FirebaseFunctions functions,
  })  : _firestore = firestore,
        _auth = auth,
        _functions = functions;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _trips =>
      _firestore.collection(FirebaseCollections.trips);

  Stream<List<RiderPassengerTrip>> watchOpenTrips() {
    if (_auth.currentUser == null) {
      return Stream<List<RiderPassengerTrip>>.value(
        const <RiderPassengerTrip>[],
      );
    }
    final String currentUid = _auth.currentUser?.uid ?? '';
    return _trips
        .where('openForRiders', isEqualTo: true)
        .where('status', isEqualTo: 'searching')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                    RiderPassengerTrip.fromDoc(d.id, d.data()),
              )
              .where((RiderPassengerTrip trip) {
                if (currentUid.isNotEmpty && trip.customerId == currentUid) {
                  return false;
                }
                return true;
              })
              .toList(growable: false),
        );
  }

  Stream<List<RiderPassengerTrip>> watchMyActiveTrips() {
    final User? u = _auth.currentUser;
    if (u == null) {
      return Stream<List<RiderPassengerTrip>>.value(
        const <RiderPassengerTrip>[],
      );
    }
    return _trips
        .where('assignedRiderId', isEqualTo: u.uid)
        .orderBy('createdAt', descending: true)
        .limit(15)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                    RiderPassengerTrip.fromDoc(d.id, d.data()),
              )
              .where(
                (RiderPassengerTrip t) =>
                    t.status == 'accepted' ||
                    t.status == 'arrived' ||
                    t.status == 'in_progress',
              )
              .toList(growable: false),
        );
  }

  Stream<RiderPassengerTrip?> watchTrip(String tripId) {
    final String id = tripId.trim();
    if (id.isEmpty || _auth.currentUser == null) {
      return Stream<RiderPassengerTrip?>.value(null);
    }
    return _trips.doc(id).snapshots().map((DocumentSnapshot<Map<String, dynamic>> snap) {
      if (!snap.exists || snap.data() == null) {
        return null;
      }
      return RiderPassengerTrip.fromDoc(snap.id, snap.data()!);
    });
  }

  Future<RiderPassengerTrip?> getTrip(String tripId) async {
    final String id = tripId.trim();
    if (id.isEmpty) {
      return null;
    }
    final DocumentSnapshot<Map<String, dynamic>> snap = await _trips.doc(id).get();
    if (!snap.exists || snap.data() == null) {
      return null;
    }
    return RiderPassengerTrip.fromDoc(snap.id, snap.data()!);
  }

  Stream<List<RiderPassengerTrip>> watchMyCompletedTrips({int limit = 40}) {
    final User? u = _auth.currentUser;
    if (u == null) {
      return Stream<List<RiderPassengerTrip>>.value(
        const <RiderPassengerTrip>[],
      );
    }
    return _trips
        .where('assignedRiderId', isEqualTo: u.uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                    RiderPassengerTrip.fromDoc(d.id, d.data()),
              )
              .where(
                (RiderPassengerTrip t) {
                  final String s = t.status.toLowerCase();
                  return s == 'completed' || s == 'cancelled';
                },
              )
              .toList(growable: false),
        );
  }

  Future<String?> claimTrip(String tripId) async {
    final User? u = _auth.currentUser;
    if (u == null) {
      return 'Not signed in.';
    }
    final String id = tripId.trim();
    if (id.isEmpty) {
      return 'Invalid trip.';
    }
    try {
      await _firestore.runTransaction((Transaction tx) async {
        final DocumentReference<Map<String, dynamic>> ref = _trips.doc(id);
        final DocumentSnapshot<Map<String, dynamic>> snap = await tx.get(ref);
        if (!snap.exists || snap.data() == null) {
          throw StateError('Trip not found.');
        }
        final Map<String, dynamic> data = snap.data()!;
        final String status =
            (data['status'] as String?)?.trim().toLowerCase() ?? '';
        final bool open = data['openForRiders'] == true;
        final String? assigned = (data['assignedRiderId'] as String?)?.trim();
        if (status != 'searching' || !open) {
          throw StateError('This ride is no longer available.');
        }
        if (assigned != null && assigned.isNotEmpty) {
          throw StateError('Another rider already claimed this ride.');
        }

        final String? customerId = (data['customerId'] as String?)?.trim();
        if (customerId != null && customerId == u.uid) {
          throw StateError('You cannot accept your own ride request.');
        }

        final DocumentSnapshot<Map<String, dynamic>> riderSnap = await tx.get(
          _firestore.collection(FirebaseCollections.riders).doc(u.uid),
        );
        // Firestore rules reject this write anyway (riderCashHoldActive), but
        // that surfaces as a bare permission error — say what's wrong instead.
        if (riderSnap.data()?['cashHoldActive'] == true) {
          throw StateError(cashHoldClaimMessage(riderSnap.data()));
        }
        if (hasUnpaidRide(riderSnap.data())) {
          throw StateError(unpaidRideClaimMessage);
        }
        final RiderVehicleType? riderVehicle = RiderVehicleType.fromFirestore(
          riderSnap.data()?['vehicleType'] as String?,
        );
        final String tripVehicle =
            (data['vehicleType'] as String?)?.trim().toLowerCase() ?? '';
        final List<String> allowed =
            riderVehicle?.passengerTripVehicleTypes ?? const <String>[];
        if (tripVehicle.isEmpty || !allowed.contains(tripVehicle)) {
          throw StateError('This ride does not match your vehicle type.');
        }

        tx.update(ref, <String, dynamic>{
          'assignedRiderId': u.uid,
          'riderId': u.uid,
          'openForRiders': false,
          'status': 'accepted',
          'riderAcceptedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
      return null;
    } on StateError catch (e) {
      return e.message;
    } on FirebaseException catch (e) {
      return e.message ?? 'Could not claim ride.';
    } catch (e) {
      return userFacingError(e, fallback: 'Could not claim ride.');
    }
  }

  /// Advances past the current intermediate stop via the server-authoritative
  /// `advanceRideStop` callable, atomically closing any active stop wait and
  /// incrementing `currentStopIndex` without changing trip `status`.
  Future<String?> advanceStop(String tripId) async {
    if (_auth.currentUser == null) {
      return 'Not signed in.';
    }
    try {
      await _functions
          .httpsCallable('advanceRideStop')
          .call(<String, dynamic>{'tripId': tripId.trim()});
      return null;
    } on FirebaseFunctionsException catch (e) {
      return e.message ?? 'Could not advance stop.';
    } catch (e) {
      return userFacingError(e, fallback: 'Could not advance stop.');
    }
  }

  /// Starts or stops mid-ride / stop waiting via `setRideWaitingState`.
  Future<String?> setWaitingState({
    required String tripId,
    required bool waiting,
    String reason = 'mid_ride',
  }) async {
    if (_auth.currentUser == null) {
      return 'Not signed in.';
    }
    try {
      await _functions
          .httpsCallable('setRideWaitingState')
          .call(<String, dynamic>{
            'tripId': tripId.trim(),
            'waiting': waiting,
            'reason': reason,
          });
      return null;
    } on FirebaseFunctionsException catch (e) {
      return e.message ?? 'Could not update waiting state.';
    } catch (e) {
      return userFacingError(e, fallback: 'Could not update waiting state.');
    }
  }

  /// A rules-rejected write (e.g. `permission-denied`) doesn't say why —
  /// re-reading the trip's current state gives a specific, useful message
  /// (e.g. "already cancelled") instead of a raw Firestore error string.
  Future<String> _friendlyTripUpdateError(
    String tripId,
    String fallback,
  ) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await _trips.doc(tripId).get();
      if (!snap.exists) {
        return 'This ride no longer exists.';
      }
      final String status =
          (snap.data()?['status'] as String?)?.trim().toLowerCase() ?? '';
      if (status == 'cancelled') {
        return 'This ride was already cancelled.';
      }
      if (status == 'completed') {
        return 'This ride was already completed.';
      }
    } catch (_) {
      // Best-effort re-check only — fall through to the original error.
    }
    return fallback;
  }

  Future<String?> updateTripStatus(String tripId, String nextStatus) async {
    final User? u = _auth.currentUser;
    if (u == null) {
      return 'Not signed in.';
    }
    final String normalized = nextStatus.trim().toLowerCase();
    const Map<String, Set<String>> allowed = <String, Set<String>>{
      'accepted': <String>{'arrived', 'cancelled'},
      'arrived': <String>{'cancelled'},
      'in_progress': <String>{'cancelled'},
    };
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await _trips.doc(tripId).get();
      if (!snap.exists || snap.data() == null) {
        return 'Trip not found.';
      }
      final String from =
          (snap.data()!['status'] as String?)?.trim().toLowerCase() ?? '';
      final Set<String>? nextAllowed = allowed[from];
      if (nextAllowed == null || !nextAllowed.contains(normalized)) {
        return 'Invalid trip status transition.';
      }
      final String? assigned =
          (snap.data()!['assignedRiderId'] as String?)?.trim() ??
          (snap.data()!['riderId'] as String?)?.trim();
      if (assigned != u.uid) {
        return 'This trip is not assigned to you.';
      }

      final Map<String, dynamic> patch = <String, dynamic>{
        'status': normalized,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (normalized == 'arrived') {
        patch['arrivedAt'] = FieldValue.serverTimestamp();
      } else if (normalized == 'cancelled') {
        patch['cancelledAt'] = FieldValue.serverTimestamp();
        patch['cancelReason'] = 'rider_cancelled';
      }
      await _trips.doc(tripId).update(patch);
      return null;
    } on FirebaseException catch (e) {
      return _friendlyTripUpdateError(tripId, e.message ?? 'Could not update trip.');
    }
  }

  /// Starts the ride on the server, which checks the customer's Start PIN.
  /// This app never reads the PIN itself.
  Future<RideStartOutcome> startTrip(String tripId, {String? pin}) async {
    try {
      await _functions.httpsCallable('startRideTrip').call(<String, dynamic>{
        'tripId': tripId.trim(),
        if (pin != null && pin.isNotEmpty) 'pin': pin,
      });
      return const RideStartOutcome();
    } on FirebaseFunctionsException catch (e) {
      final Object? details = e.details;
      return RideStartOutcome(
        error: e.message ?? 'Could not start the ride.',
        requiresPin: details is Map && details['requiresPin'] == true,
        isLocked: e.code == 'resource-exhausted',
      );
    } catch (e) {
      return RideStartOutcome(
        error: userFacingError(e, fallback: 'Could not start the ride.'),
      );
    }
  }

  /// Tells BRUM the customer did not pay, which frees the rider for new jobs.
  /// The ride stays unpaid.
  Future<String?> reportUnpaid(String tripId) async {
    try {
      await _functions
          .httpsCallable('reportRideUnpaid')
          .call(<String, dynamic>{'tripId': tripId.trim()});
      return null;
    } on FirebaseFunctionsException catch (e) {
      return e.message ?? 'Could not send the report.';
    } catch (e) {
      return userFacingError(e, fallback: 'Could not send the report.');
    }
  }

  /// Server-authoritative trip completion. Only flips `status` to
  /// `completed` — payment is confirmed separately (see
  /// [confirmCashPayment] for cash trips; PayHere is paid online after the
  /// ride via a separate checkout flow).
  ///
  /// [riderLat]/[riderLng] are always required — within 100m of the pinned
  /// drop-off that's all the backend needs, but farther than that it also
  /// requires [dropoffCode] (the passenger's in-app PIN) before it will
  /// complete the trip, and tops up the fare for any real extra distance.
  /// See [RideCompletionOutcome.requiresCode].
  Future<RideCompletionOutcome> completeTrip({
    required String tripId,
    required double riderLat,
    required double riderLng,
    String? dropoffCode,
  }) async {
    try {
      await _functions.httpsCallable('completeCashOrRideTrip').call(
        <String, dynamic>{
          'tripId': tripId.trim(),
          'riderLat': riderLat,
          'riderLng': riderLng,
          if (dropoffCode != null && dropoffCode.isNotEmpty)
            'dropoffCode': dropoffCode,
        },
      );
      return const RideCompletionOutcome.success();
    } on FirebaseFunctionsException catch (e) {
      final Object? details = e.details;
      final bool requiresCode =
          details is Map && details['requiresCode'] == true;
      return RideCompletionOutcome(
        error: e.message ?? 'Could not complete trip.',
        requiresCode: requiresCode,
      );
    } catch (e) {
      return RideCompletionOutcome(
        error: userFacingError(e, fallback: 'Could not complete trip.'),
      );
    }
  }

  /// Rider confirms they collected cash for an already-completed trip —
  /// the only place `paymentStatus` flips to "paid" for cash trips.
  ///
  /// [replaceQr] cancels a QR payment that BRUM is still checking.
  Future<String?> confirmCashPayment(
    String tripId, {
    bool replaceQr = false,
  }) async {
    try {
      await _functions
          .httpsCallable('confirmCashRidePayment')
          .call(<String, dynamic>{
            'tripId': tripId.trim(),
            if (replaceQr) 'replaceQr': true,
          });
      return null;
    } on FirebaseFunctionsException catch (e) {
      return e.message ?? 'Could not confirm payment.';
    } catch (e) {
      return userFacingError(e, fallback: 'Could not confirm payment.');
    }
  }
}

final StreamProvider<List<RiderPassengerTrip>> openPassengerTripsProvider =
    StreamProvider<List<RiderPassengerTrip>>((Ref ref) {
  if (!ref.watch(riderIsApprovedToDriveProvider)) {
    return Stream<List<RiderPassengerTrip>>.value(const <RiderPassengerTrip>[]);
  }
  // Over the cash-in-hand limit, or the last ride is not paid yet: rules would reject the claim anyway, so don't
  // dangle rides the rider can't take. The blocking banner explains why.
  if (ref.watch(riderJobsPausedProvider)) {
    return Stream<List<RiderPassengerTrip>>.value(const <RiderPassengerTrip>[]);
  }
  return ref.watch(riderTripsRepositoryProvider).watchOpenTrips();
});

final Provider<AsyncValue<List<RiderPassengerTrip>>>
    matchedOpenPassengerTripsProvider =
    Provider<AsyncValue<List<RiderPassengerTrip>>>((Ref ref) {
  final AsyncValue<List<RiderPassengerTrip>> raw =
      ref.watch(openPassengerTripsProvider);
  final RiderProfile? profile =
      ref.watch(riderProfileStreamProvider).asData?.value;
  if (profile != null && !profile.acceptsPassengerRides) {
    return const AsyncValue<List<RiderPassengerTrip>>.data(
      <RiderPassengerTrip>[],
    );
  }
  final List<String> allowed =
      profile?.vehicleType.passengerTripVehicleTypes ?? const <String>[];
  // Once a rider rejects/lets a ride offer time out this session, don't
  // keep surfacing it here either — matches how a rejected delivery job
  // also disappears from its own open-jobs list, not just the offer popup.
  final Set<String> dismissed =
      ref.watch(orderRequestSessionProvider).dismissedOrderIds;
  final RiderPosition? pos =
      ref.watch(riderPositionStreamProvider).valueOrNull;

  return raw.whenData((List<RiderPassengerTrip> list) {
    return list.where((RiderPassengerTrip t) {
      if (allowed.isNotEmpty && !allowed.contains(t.vehicleType)) {
        return false;
      }
      if (dismissed.contains(t.id)) {
        return false;
      }
      if (pos != null && t.pickupLat != 0 && t.pickupLng != 0) {
        final double distKm = RiderDeliveryEta.haversineKm(
          pos.latitude,
          pos.longitude,
          t.pickupLat,
          t.pickupLng,
        );
        if (distKm > (t.dispatchRadiusKm ?? kMaxDispatchRadiusKm)) {
          return false;
        }
      }
      return true;
    }).toList(growable: false);
  });
});

final StreamProvider<List<RiderPassengerTrip>> myActivePassengerTripsProvider =
    StreamProvider<List<RiderPassengerTrip>>((Ref ref) {
  return ref.watch(riderTripsRepositoryProvider).watchMyActiveTrips();
});

/// A ride the rider just finished (or that got cancelled), kept visible on
/// the Jobs tab for a short while instead of vanishing the instant it leaves
/// `myActivePassengerTripsProvider`. Deliberately a separate stream: that
/// provider also feeds `riderIsBusyProvider`, so widening it to include
/// completed trips would wrongly keep a rider marked "busy" — and blocked
/// from new offers — right after they finish a ride.
final StreamProvider<List<RiderPassengerTrip>>
    myRecentlyCompletedPassengerTripsProvider =
    StreamProvider<List<RiderPassengerTrip>>((Ref ref) {
  return ref
      .watch(riderTripsRepositoryProvider)
      .watchMyCompletedTrips(limit: 3);
});

final AutoDisposeStreamProviderFamily<RiderPassengerTrip?, String>
    riderPassengerTripProvider =
    StreamProvider.autoDispose.family<RiderPassengerTrip?, String>((Ref ref, String tripId) {
  return ref.watch(riderTripsRepositoryProvider).watchTrip(tripId);
});

/// Customer phone from `trips/{id}/contacts/current`. Emits null when the doc
/// is missing or the read is denied; callers fall back to `contactPhone`.
final AutoDisposeStreamProviderFamily<String?, String>
    riderTripCustomerPhoneProvider =
    StreamProvider.autoDispose.family<String?, String>(
  (Ref ref, String tripId) {
    return ref
        .watch(firestoreProvider)
        .collection(FirebaseCollections.trips)
        .doc(tripId)
        .collection('contacts')
        .doc('current')
        .snapshots()
        .map<String?>((DocumentSnapshot<Map<String, dynamic>> s) {
      final String p = (s.data()?['customerPhone'] as String?)?.trim() ?? '';
      return p.isEmpty ? null : p;
    }).handleError((Object _) {});
  },
);
