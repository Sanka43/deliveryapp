import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mnd_rider/core/services/maps/rider_maps_helper.dart';

void main() {
  group('RiderMapsHelper.buildGoogleMapsNavigationUri', () {
    test('routes bike with two-wheeler mode and avoid=highways,tolls using coordinates', () {
      final Uri uri = RiderMapsHelper.buildGoogleMapsNavigationUri(
        target: const LatLng(6.9271, 79.8612),
        address: 'Colombo Fort',
        avoidHighways: true,
        isTwoWheeler: true,
      );

      final String query = uri.toString();
      expect(query, contains('destination=6.9271%2C79.8612'));
      expect(query, contains('travelmode=two-wheeler'));
      expect(query, contains('avoid=highways,tolls'));
    });

    test('routes three-wheeler with driving mode and avoid=highways,tolls using coordinates', () {
      final Uri uri = RiderMapsHelper.buildGoogleMapsNavigationUri(
        target: const LatLng(6.8485, 79.9267),
        address: 'Maharagama',
        avoidHighways: true,
        isTwoWheeler: false,
      );

      final String query = uri.toString();
      expect(query, contains('destination=6.8485%2C79.9267'));
      expect(query, contains('travelmode=driving'));
      expect(query, contains('avoid=highways,tolls'));
    });

    test('routes car with driving mode without highway avoid', () {
      final Uri uri = RiderMapsHelper.buildGoogleMapsNavigationUri(
        target: const LatLng(6.0535, 80.221),
        address: 'Galle Fort',
        avoidHighways: false,
        isTwoWheeler: false,
      );

      final String query = uri.toString();
      expect(query, contains('destination=6.0535%2C80.221'));
      expect(query, contains('travelmode=driving'));
      expect(query, isNot(contains('avoid=')));
    });

    test('falls back to address when target coordinate is null', () {
      final Uri uri = RiderMapsHelper.buildGoogleMapsNavigationUri(
        target: null,
        address: 'Kandy City Centre',
        avoidHighways: true,
        isTwoWheeler: true,
      );

      final String query = uri.toString();
      expect(query, contains('destination=Kandy+City+Centre'));
      expect(query, contains('travelmode=two-wheeler'));
      expect(query, contains('avoid=highways,tolls'));
    });
  });
}
