/// Finished rides the rider still has to confirm the payment for. While any
/// exist, `riderHasUnpaidRide()` in firestore.rules rejects every new claim.
List<String> unpaidTripIdsOf(Map<String, dynamic>? riderData) {
  final Object? raw = riderData?['unpaidTripIds'];
  return raw is List
      ? raw.whereType<String>().toList(growable: false)
      : const <String>[];
}

bool hasUnpaidRide(Map<String, dynamic>? riderData) =>
    unpaidTripIdsOf(riderData).isNotEmpty;

const String unpaidRideClaimMessage =
    'Confirm the payment of your last ride to take new jobs.';
