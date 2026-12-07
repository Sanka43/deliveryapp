import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_map_location_provider.dart';

/// One busy (peak) ~2 km cell near the rider, from `getNearbyPeakZones`.
class RiderPeakZone {
  const RiderPeakZone({
    required this.cellId,
    required this.lat,
    required this.lng,
    required this.label,
    required this.distanceKm,
    required this.demand,
  });

  factory RiderPeakZone.fromMap(Map<Object?, Object?> m) => RiderPeakZone(
    cellId: '${m['cellId'] ?? ''}',
    lat: (m['lat'] as num?)?.toDouble() ?? 0,
    lng: (m['lng'] as num?)?.toDouble() ?? 0,
    label: m['label'] is String ? m['label'] as String : null,
    distanceKm: (m['distanceKm'] as num?)?.toDouble() ?? 0,
    demand: (m['demand'] as num?)?.toInt() ?? 0,
  );

  final String cellId;
  final double lat;
  final double lng;
  final String? label;
  final double distanceKm;
  final int demand;
}

const Duration _refreshEvery = Duration(minutes: 5);

/// Nearby peak zones, refreshed every 5 min (matches the server job).
/// Errors resolve to an empty list — the banner is a hint, never a blocker.
final AutoDisposeStreamProvider<List<RiderPeakZone>> riderPeakZonesProvider =
    StreamProvider.autoDispose<List<RiderPeakZone>>((Ref ref) async* {
      final FirebaseFunctions functions = ref.watch(firebaseFunctionsProvider);
      Future<List<RiderPeakZone>> fetch() async {
        final RiderMapPosition? pos = ref
            .read(riderMapLocationProvider)
            .valueOrNull;
        try {
          final HttpsCallableResult<dynamic> res = await functions
              .httpsCallable('getNearbyPeakZones')
              .call(<String, dynamic>{
                if (pos != null) 'lat': pos.latLng.latitude,
                if (pos != null) 'lng': pos.latLng.longitude,
              });
          final Object? zones = (res.data as Map<Object?, Object?>?)?['zones'];
          if (zones is! List) return const <RiderPeakZone>[];
          return zones
              .whereType<Map<Object?, Object?>>()
              .map(RiderPeakZone.fromMap)
              .toList(growable: false);
        } catch (_) {
          return const <RiderPeakZone>[];
        }
      }

      yield await fetch();
      final StreamController<List<RiderPeakZone>> ctrl =
          StreamController<List<RiderPeakZone>>();
      final Timer timer = Timer.periodic(_refreshEvery, (_) async {
        if (!ctrl.isClosed) ctrl.add(await fetch());
      });
      ref.onDispose(() {
        timer.cancel();
        ctrl.close();
      });
      yield* ctrl.stream;
    });
