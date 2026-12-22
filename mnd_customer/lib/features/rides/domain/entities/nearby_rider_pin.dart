/// A nearby online rider for the booking map, from `getNearbyRiders`.
/// Position is fuzzed 100–200 m server-side; no rider id or name.
class NearbyRiderPin {
  const NearbyRiderPin({
    required this.vehicleType,
    required this.lat,
    required this.lng,
  });

  final String vehicleType;
  final double lat;
  final double lng;

  static NearbyRiderPin? fromMap(Map<String, dynamic> m) {
    final String type = (m['vehicleType'] as String?)?.trim() ?? '';
    final double? lat = (m['lat'] as num?)?.toDouble();
    final double? lng = (m['lng'] as num?)?.toDouble();
    if (type.isEmpty || lat == null || lng == null) {
      return null;
    }
    return NearbyRiderPin(vehicleType: type, lat: lat, lng: lng);
  }
}
