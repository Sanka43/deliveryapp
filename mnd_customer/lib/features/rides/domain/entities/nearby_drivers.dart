import 'package:mnd_delivery_app/features/rides/domain/entities/nearby_rider_pin.dart';

/// Result of the `nearbyDrivers` callable for one vehicle category.
class NearbyDrivers {
  const NearbyDrivers({required this.count, required this.drivers});

  static const NearbyDrivers empty =
      NearbyDrivers(count: 0, drivers: <NearbyRiderPin>[]);

  final int count;
  final List<NearbyRiderPin> drivers;

  /// Parses `{count, drivers:[{lat,lng}]}`; bad entries are skipped.
  static NearbyDrivers fromMap(Map<String, dynamic> m, String vehicleType) {
    final List<NearbyRiderPin> pins = <NearbyRiderPin>[];
    for (final dynamic e in (m['drivers'] as List? ?? <dynamic>[])) {
      if (e is! Map) {
        continue;
      }
      final double? lat = (e['lat'] as num?)?.toDouble();
      final double? lng = (e['lng'] as num?)?.toDouble();
      if (lat != null && lng != null) {
        pins.add(NearbyRiderPin(vehicleType: vehicleType, lat: lat, lng: lng));
      }
    }
    final int count = (m['count'] as num?)?.toInt() ?? pins.length;
    return NearbyDrivers(count: count < 0 ? 0 : count, drivers: pins);
  }
}
