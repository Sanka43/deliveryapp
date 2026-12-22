import 'package:flutter/widgets.dart' show Offset;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/nearby_rider_pin.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_map_markers.dart';

/// Vehicle-icon markers for online riders near the pickup. Positions are
/// already fuzzed server-side; markers are not tappable and carry no info.
Set<Marker> nearbyRiderMarkers(List<NearbyRiderPin> pins) {
  final Set<Marker> out = <Marker>{};
  for (int i = 0; i < pins.length; i++) {
    final NearbyRiderPin pin = pins[i];
    final RideVehicleType? type = RideVehicleType.fromFirestore(
      pin.vehicleType,
    );
    if (type == null) {
      continue;
    }
    out.add(
      Marker(
        markerId: MarkerId('nearby_$i'),
        position: LatLng(pin.lat, pin.lng),
        icon: RidesMapMarkers.vehicle(type),
        anchor: const Offset(0.5, 0.5),
        consumeTapEvents: true,
        zIndexInt: 0,
      ),
    );
  }
  return out;
}
