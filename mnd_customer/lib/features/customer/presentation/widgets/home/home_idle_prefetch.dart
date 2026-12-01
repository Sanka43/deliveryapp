import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/rides_providers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_map_markers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_map_support.dart';

/// Warms Jobs + Rides data shortly after Home has painted, so tapping those
/// tiles opens against already-loaded data / ride map pins instead of
/// starting every query and bitmap build at tap time (when they would also
/// compete with the page transition and map creation).
class HomeIdlePrefetch extends ConsumerStatefulWidget {
  const HomeIdlePrefetch({super.key});

  @override
  ConsumerState<HomeIdlePrefetch> createState() => _HomeIdlePrefetchState();
}

class _HomeIdlePrefetchState extends ConsumerState<HomeIdlePrefetch> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 900), _warm);
  }

  void _warm() {
    if (!mounted) {
      return;
    }
    ref.read(activeRideTripProvider);
    ref.read(activeJobsStreamProvider);
    ref.read(savedJobIdsProvider);
    ref.read(myJobApplicationsStreamProvider);
    if (isRidesMapSupported()) {
      unawaited(RidesMapMarkers.ensureLoaded());
      _warmMapsSdk();
    }
  }

  /// First GoogleMap in a process pays a one-time, thread-blocking Maps SDK
  /// init (~1-2s on low-end phones). Do it now, while Home is idle, instead of
  /// during the Rides page transition.
  void _warmMapsSdk() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    final GoogleMapsFlutterPlatform platform = GoogleMapsFlutterPlatform.instance;
    if (platform is GoogleMapsFlutterAndroid) {
      unawaited(
        platform.warmup().catchError((Object e) {
          debugPrint('Maps SDK warmup failed: $e');
        }),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
