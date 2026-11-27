import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_place.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/ride_route_provider.dart';

void main() {
  group('RideRouteKey', () {
    const pickup = RidePlace(lat: 6.9271, lng: 79.8612, label: 'Colombo');
    const dropoff = RidePlace(lat: 6.0535, lng: 80.2210, label: 'Galle');

    test('separates routes by avoidHighways flag', () {
      const carKey = RideRouteKey(pickup, dropoff, <RidePlace>[], false);
      const bikeKey = RideRouteKey(pickup, dropoff, <RidePlace>[], true);

      expect(carKey == bikeKey, isFalse);
      expect(carKey.hashCode == bikeKey.hashCode, isFalse);
    });

    test('keys with identical parameters are equal and share hashCode', () {
      const bikeKey1 = RideRouteKey(pickup, dropoff, <RidePlace>[], true);
      const bikeKey2 = RideRouteKey(pickup, dropoff, <RidePlace>[], true);

      expect(bikeKey1, equals(bikeKey2));
      expect(bikeKey1.hashCode, equals(bikeKey2.hashCode));
    });
  });

  group('LiveRouteKey', () {
    final origin = const LatLng(6.9271, 79.8612);
    final destination = const LatLng(6.0535, 80.2210);

    test('separates live routes by avoidHighways flag', () {
      final carLiveKey = LiveRouteKey(
        origin: origin,
        destination: destination,
        avoidHighways: false,
      );
      final bikeLiveKey = LiveRouteKey(
        origin: origin,
        destination: destination,
        avoidHighways: true,
      );

      expect(carLiveKey == bikeLiveKey, isFalse);
      expect(carLiveKey.hashCode == bikeLiveKey.hashCode, isFalse);
    });

    test('keys with same rounded coords and avoidHighways are equal', () {
      final key1 = LiveRouteKey(
        origin: origin,
        destination: destination,
        avoidHighways: true,
      );
      final key2 = LiveRouteKey(
        origin: origin,
        destination: destination,
        avoidHighways: true,
      );

      expect(key1, equals(key2));
      expect(key1.hashCode, equals(key2.hashCode));
    });
  });
}
