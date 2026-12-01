import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
