import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mnd_rider/core/config/rider_env_config.dart';

/// Driving route between two points (Google Directions API).
class RiderDrivingRoute {
  const RiderDrivingRoute({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
  });

  final List<LatLng> points;
  final double distanceKm;
  final int durationMinutes;
}

final Provider<RiderDirectionsService> riderDirectionsServiceProvider =
    Provider<RiderDirectionsService>((Ref ref) {
  return RiderDirectionsService(dio: Dio());
});

class RiderDirectionsService {
  RiderDirectionsService({required Dio dio}) : _dio = dio;

  final Dio _dio;

  static const String _baseUrl =
      'https://maps.googleapis.com/maps/api/directions/json';

  static const String _getDrivingRouteUrl =
      'https://asia-south1-mnd-masterndelivery.cloudfunctions.net/getDrivingRoute';

  Future<RiderDrivingRoute?> fetchDrivingRoute({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    bool avoidHighways = false,
    bool avoidTolls = false,
  }) async {
    final List<String> avoids = <String>[
      if (avoidHighways) 'highways',
      if (avoidTolls) 'tolls',
    ];
    final String? avoidParam = avoids.isNotEmpty ? avoids.join('|') : null;

    final String key = RiderEnvConfig.googleMapsApiKey.trim();
    if (key.isNotEmpty) {
      try {
        final Response<dynamic> response = await _dio.get<dynamic>(
          _baseUrl,
          queryParameters: <String, dynamic>{
            'origin': '$originLat,$originLng',
            'destination': '$destLat,$destLng',
            'mode': 'driving',
            'alternatives': 'false',
            'units': 'metric',
            'region': 'lk',
            'key': key,
            if (avoidParam case final String avoid) 'avoid': avoid,
          },
        );

        final Map<String, dynamic> data =
            Map<String, dynamic>.from(response.data as Map);
        final String status = (data['status'] as String?) ?? '';
        if (status == 'OK') {
          final List<dynamic> routes =
              data['routes'] as List<dynamic>? ?? <dynamic>[];
          if (routes.isNotEmpty) {
            final Map<String, dynamic> route =
                Map<String, dynamic>.from(routes.first as Map);
            final Map<String, dynamic> overview = Map<String, dynamic>.from(
              route['overview_polyline'] as Map? ?? <String, dynamic>{},
            );
            final String encoded = (overview['points'] as String?) ?? '';
            if (encoded.isNotEmpty) {
              final List<LatLng> points = decodeRiderPolyline(encoded);
              if (points.length >= 2) {
                double meters = 0;
                int seconds = 0;
                final List<dynamic> legs =
                    route['legs'] as List<dynamic>? ?? <dynamic>[];
                for (final dynamic legRaw in legs) {
                  final Map<String, dynamic> leg =
                      Map<String, dynamic>.from(legRaw as Map);
                  meters +=
                      ((leg['distance'] as Map?)?['value'] as num?)?.toDouble() ??
                          0;
                  seconds +=
                      ((leg['duration'] as Map?)?['value'] as num?)?.toInt() ?? 0;
                }

                return RiderDrivingRoute(
                  points: points,
                  distanceKm: meters / 1000.0,
                  durationMinutes: (seconds / 60).round().clamp(1, 9999),
                );
              }
            }
          }
        }
      } catch (_) {
        // Fall back to Cloud Function proxy below
      }
    }

    // Fall back to backend Cloud Function
    return _fetchViaCloudFunction(
      originLat: originLat,
      originLng: originLng,
      destLat: destLat,
      destLng: destLng,
      avoid: avoidParam,
    );
  }

  Future<RiderDrivingRoute?> _fetchViaCloudFunction({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
    String? avoid,
  }) async {
    try {
      final Response<dynamic> response = await _dio.post<dynamic>(
        _getDrivingRouteUrl,
        data: <String, dynamic>{
          'origin': '$originLat,$originLng',
          'destination': '$destLat,$destLng',
          if (avoid != null && avoid.isNotEmpty) 'avoid': avoid,
        },
        options: Options(contentType: 'application/json'),
      );
      final Map<String, dynamic> data =
          Map<String, dynamic>.from(response.data as Map);
      final String status = (data['status'] as String?) ?? '';
      if (status != 'OK') {
        return null;
      }
      final String encoded = (data['points'] as String?) ?? '';
      if (encoded.isEmpty) {
        return null;
      }
      final List<LatLng> points = decodeRiderPolyline(encoded);
      if (points.length < 2) {
        return null;
      }
      final double meters = (data['distanceMeters'] as num?)?.toDouble() ?? 0;
      final int seconds = (data['durationSeconds'] as num?)?.toInt() ?? 0;
      return RiderDrivingRoute(
        points: points,
        distanceKm: meters / 1000.0,
        durationMinutes: (seconds / 60).round().clamp(1, 9999),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Google encoded polyline algorithm → [LatLng] list.
List<LatLng> decodeRiderPolyline(String encoded) {
  final List<LatLng> coordinates = <LatLng>[];
  int index = 0;
  final int len = encoded.length;
  int lat = 0;
  int lng = 0;

  while (index < len) {
    int shift = 0;
    int result = 0;
    int b;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    final int dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    lat += dlat;

    shift = 0;
    result = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    final int dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    lng += dlng;

    coordinates.add(LatLng(lat / 1e5, lng / 1e5));
  }
  return coordinates;
}
