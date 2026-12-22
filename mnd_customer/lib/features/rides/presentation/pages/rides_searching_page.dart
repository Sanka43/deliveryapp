import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/features/rides/data/ride_directions_service.dart';
import 'package:mnd_delivery_app/features/rides/data/rides_repository.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/online_ride_rider.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_place.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_trip.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/ride_quotes_provider.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/ride_route_provider.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/rides_providers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_map_markers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_map_support.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/rides_vehicle_icon.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';

/// Waiting for driver match — map of selected-vehicle online riders.
class RidesSearchingPage extends ConsumerStatefulWidget {
  const RidesSearchingPage({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<RidesSearchingPage> createState() => _RidesSearchingPageState();
}

class _RidesSearchingPageState extends ConsumerState<RidesSearchingPage> {
  bool _cancelling = false;
  bool _refinding = false;
  bool _changingVehicle = false;
  bool _markersReady = false;
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    if (isRidesMapSupported()) {
      RidesMapMarkers.ensureLoaded().then((_) {
        if (mounted) {
          setState(() => _markersReady = true);
        }
      });
    } else {
      _markersReady = true;
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  void _onClose() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.customerRides);
    }
  }

  bool get _busy => _cancelling || _refinding || _changingVehicle;

  /// Stops stale state from a cancelled trip leaking into the next booking:
  /// the booking page must not reopen it, and its fare quote is used up.
  void _forgetCancelledTrip(String tripId) {
    ref
        .read(cancelledRideTripIdsProvider.notifier)
        .update((Set<String> ids) => <String>{...ids, tripId});
    ref.invalidate(rideFareQuotesProvider);
  }

  /// Cancel this search and reopen vehicle selection with the same route.
  Future<void> _changeVehicle(RideTrip trip) async {
    if (_busy) {
      return;
    }
    setState(() => _changingVehicle = true);
    // Never cancels a ride a driver has already accepted.
    final String? err =
        await ref.read(ridesRepositoryProvider).cancelSearchingTrip(
              trip.id,
              reason: 'customer_refind',
              onlyIfSearching: true,
            );
    if (!mounted) {
      return;
    }
    setState(() => _changingVehicle = false);
    if (err != null) {
      showMndSnackBar(context, err, variant: MndSnackBarVariant.error);
      return;
    }
    _forgetCancelledTrip(trip.id);
    ref.read(rideBookingDraftProvider.notifier).loadFromTrip(trip);
    context.go(AppRoutes.customerRidesVehicle);
  }

  Future<void> _cancel(String tripId) async {
    if (_busy) {
      return;
    }
    setState(() => _cancelling = true);
    final String? err =
        await ref.read(ridesRepositoryProvider).cancelSearchingTrip(tripId);
    if (!mounted) {
      return;
    }
    setState(() => _cancelling = false);
    if (err != null) {
      showMndSnackBar(context, err);
      return;
    }
    _forgetCancelledTrip(tripId);
    context.go(AppRoutes.customerRides);
  }

  /// Cancel current search and start a new one with the same vehicle.
  Future<void> _refind(RideTrip trip) async {
    if (_busy) {
      return;
    }
    setState(() => _refinding = true);
    final RidesRepository repo = ref.read(ridesRepositoryProvider);
    try {
      // Get the new fare first, so a quote failure can't leave the customer
      // with a cancelled ride and nothing replacing it.
      final List<RideFareQuote> quotes = await repo.quoteAllFares(
        pickup: trip.pickup,
        dropoff: trip.dropoff,
        stops: trip.stops,
      );
      final String vehicle = trip.vehicleType.trim().toLowerCase();
      RideFareQuote? quote;
      for (final RideFareQuote q in quotes) {
        if (q.vehicleType.trim().toLowerCase() == vehicle &&
            q.quoteId.isNotEmpty) {
          quote = q;
          break;
        }
      }
      if (quote == null) {
        if (mounted) {
          showMndSnackBar(context,
              'Could not refresh fare. Your current search is still running.',
              variant: MndSnackBarVariant.error);
        }
        return;
      }

      // Never cancels a ride a driver has already accepted.
      final String? cancelErr = await repo.cancelSearchingTrip(
        trip.id,
        reason: 'customer_refind',
        onlyIfSearching: true,
      );
      if (cancelErr != null) {
        if (mounted) {
          showMndSnackBar(context, cancelErr,
              variant: MndSnackBarVariant.error);
        }
        return;
      }

      if (mounted) {
        _forgetCancelledTrip(trip.id);
      }

      // The old search is already cancelled, so retry once on a transient
      // failure before giving up.
      Future<String> rebook() => repo.confirmCashRide(
            quoteId: quote!.quoteId,
            contactPhone: trip.contactPhone,
            driverNote: trip.driverNote ?? '',
            paymentMethod: trip.bookingPaymentMethod,
          );
      String newTripId;
      try {
        newTripId = await rebook();
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 1));
        newTripId = await rebook();
      }
      if (!mounted) {
        return;
      }
      if (newTripId.isEmpty) {
        showMndSnackBar(context, 'Could not start a new search.',
            variant: MndSnackBarVariant.error);
        return;
      }
      context.go(AppRoutes.customerRideTrip(newTripId));
    } catch (e) {
      if (mounted) {
        showMndSnackBar(
          context,
          userFacingError(e, fallback: 'Could not start a new search.'),
          variant: MndSnackBarVariant.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _refinding = false);
      }
    }
  }

  Set<Marker> _buildMarkers({
    required RideTrip trip,
    required List<OnlineRideRider> riders,
    required RideVehicleType vehicle,
  }) {
    final Set<Marker> markers = <Marker>{
      Marker(
        markerId: const MarkerId('pickup'),
        position: LatLng(trip.pickup.lat, trip.pickup.lng),
        icon: RidesMapMarkers.pickup,
        zIndexInt: 2,
      ),
      Marker(
        markerId: const MarkerId('drop'),
        position: LatLng(trip.dropoff.lat, trip.dropoff.lng),
        icon: RidesMapMarkers.dropoff,
        zIndexInt: 2,
      ),
    };
    if (!_markersReady) {
      return markers;
    }
    final BitmapDescriptor icon = RidesMapMarkers.vehicle(vehicle);
    for (final OnlineRideRider r in riders) {
      markers.add(
        Marker(
          markerId: MarkerId('rider_${r.riderId}'),
          position: LatLng(r.latitude, r.longitude),
          icon: icon,
          rotation: r.heading ?? 0,
          flat: r.heading != null,
          anchor: const Offset(0.5, 0.5),
          zIndexInt: 1,
        ),
      );
    }
    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<RideTrip?> tripAsync =
        ref.watch(rideTripProvider(widget.tripId));

    ref.listen<AsyncValue<RideTrip?>>(rideTripProvider(widget.tripId), (
      AsyncValue<RideTrip?>? prev,
      AsyncValue<RideTrip?> next,
    ) {
      final RideTrip? trip = next.asData?.value;
      if (trip == null) {
        return;
      }
      if (trip.isTrackable || trip.needsOnlinePayment) {
        context.go(AppRoutes.customerRideTracking(trip.id));
      }
    });

    return Scaffold(
      backgroundColor: RidesColors.canvas,
      body: tripAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: RidesColors.accent),
        ),
        error: (Object e, StackTrace _) => _ErrorBody(
          message: userFacingError(
            e,
            fallback: 'Could not load this trip. Please try again.',
          ),
        ),
        data: (RideTrip? trip) {
          if (trip == null) {
            return const _ErrorBody(message: 'Trip not found');
          }
          final bool waitingPay =
              trip.status == RideConstants.statusDraftPayment;
          final bool searching = trip.status == RideConstants.statusSearching;
          final RideVehicleType vehicle =
              RideVehicleType.fromFirestore(trip.vehicleType) ??
                  RideVehicleType.bike;

          final String fleetKey = searching
              ? onlineRidersQueryKey(
                  vehicleType: trip.vehicleType,
                  lat: trip.pickup.lat,
                  lng: trip.pickup.lng,
                )
              : '';
          final List<OnlineRideRider> riders = searching
              ? (ref
                      .watch(onlineRidersNearPickupProvider(fleetKey))
                      .asData
                      ?.value ??
                  const <OnlineRideRider>[])
              : const <OnlineRideRider>[];

          final bool avoidHighways =
              trip.vehicleType == RideConstants.vehicleBike ||
                  trip.vehicleType == RideConstants.vehicleWheel;
          final RideDrivingRoute? road = ref
              .watch(
                rideDrivingRouteProvider(
                  RideRouteKey(
                    trip.pickup,
                    trip.dropoff,
                    trip.stops,
                    avoidHighways,
                  ),
                ),
              )
              .asData
              ?.value;
          final List<LatLng> routePoints = roadRoutePoints(road);
          final Set<Polyline> polylines = <Polyline>{
            if (routePoints.length >= 2)
              Polyline(
                polylineId: const PolylineId('route'),
                color: RidesColors.route,
                width: 5,
                points: routePoints,
              ),
          };

          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: _SearchingMap(
                  trip: trip,
                  markers: _buildMarkers(
                    trip: trip,
                    riders: riders,
                    vehicle: vehicle,
                  ),
                  polylines: polylines,
                  onMapCreated: (GoogleMapController c) {
                    _mapController = c;
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: RidesRoundButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onTap: _onClose,
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: RideSearchingSheet(
                  trip: trip,
                  waitingPay: waitingPay,
                  searching: searching,
                  vehicle: vehicle,
                  cancelling: _cancelling,
                  refinding: _refinding,
                  changingVehicle: _changingVehicle,
                  onCancel: () => _cancel(trip.id),
                  onRefind: () => _refind(trip),
                  onChangeVehicle: () => _changeVehicle(trip),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchingMap extends StatelessWidget {
  const _SearchingMap({
    required this.trip,
    required this.markers,
    required this.polylines,
    required this.onMapCreated,
  });

  final RideTrip trip;
  final Set<Marker> markers;
  final Set<Polyline> polylines;
  final void Function(GoogleMapController) onMapCreated;

  @override
  Widget build(BuildContext context) {
    if (!isRidesMapSupported()) {
      return Container(
        color: RidesColors.mapFallback,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: const Text(
          'Map preview is available on Android and iOS.',
          textAlign: TextAlign.center,
        ),
      );
    }
    final LatLng center = LatLng(
      (trip.pickup.lat + trip.dropoff.lat) / 2,
      (trip.pickup.lng + trip.dropoff.lng) / 2,
    );
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: center, zoom: 12.5),
      markers: markers,
      polylines: polylines,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      compassEnabled: false,
      mapToolbarEnabled: false,
      onMapCreated: onMapCreated,
    );
  }
}

/// Search progress and the actions for a ride no driver has accepted yet.
class RideSearchingSheet extends StatefulWidget {
  const RideSearchingSheet({
    super.key,
    required this.trip,
    required this.waitingPay,
    required this.searching,
    required this.vehicle,
    required this.cancelling,
    required this.refinding,
    required this.changingVehicle,
    required this.onCancel,
    required this.onRefind,
    required this.onChangeVehicle,
  });

  final RideTrip trip;
  final bool waitingPay;
  final bool searching;
  final RideVehicleType vehicle;
  final bool cancelling;
  final bool refinding;
  final bool changingVehicle;
  final VoidCallback onCancel;
  final VoidCallback onRefind;
  final VoidCallback onChangeVehicle;

  @override
  State<RideSearchingSheet> createState() => _RideSearchingSheetState();
}

class _RideSearchingSheetState extends State<RideSearchingSheet> {
  Timer? _ticker;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant RideSearchingSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trip.id != widget.trip.id ||
        oldWidget.searching != widget.searching) {
      _syncTicker();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _syncTicker() {
    _ticker?.cancel();
    _ticker = null;
    if (!widget.searching) {
      _elapsedSeconds = 0;
      return;
    }
    final DateTime anchor = widget.trip.createdAt ?? DateTime.now();
    _elapsedSeconds = _elapsedFrom(anchor);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      setState(() => _elapsedSeconds = _elapsedFrom(anchor));
    });
  }

  int _elapsedFrom(DateTime anchor) {
    final int seconds = DateTime.now().difference(anchor).inSeconds;
    return seconds < 0 ? 0 : seconds;
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final _SearchPhase phase = _SearchPhase.fromElapsed(
      widget.searching ? _elapsedSeconds : 0,
    );
    // Cancelled by the customer, or by the server when nobody accepted it.
    final bool cancelled = widget.trip.status == RideConstants.statusCancelled;
    final bool exhausted =
        cancelled || (widget.searching && phase == _SearchPhase.exhausted);
    final bool busy =
        widget.cancelling || widget.refinding || widget.changingVehicle;
    final String vehicleLabel = widget.vehicle.label;
    final bool waitingPay = widget.waitingPay;
    final bool searching = widget.searching;
    final RideTrip trip = widget.trip;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          RidesSheet.outerMargin,
          0,
          RidesSheet.outerMargin,
          RidesSheet.outerMargin,
        ),
        child: RidesCard(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: RidesColors.accentSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: exhausted
                            ? const Icon(
                                Icons.search_off_rounded,
                                color: RidesColors.accentDark,
                                size: 26,
                              )
                            : const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: RidesColors.accent,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            cancelled
                                ? 'Ride cancelled'
                                : phase.title(waitingPay: waitingPay),
                            style: textTheme.titleMedium?.copyWith(
                              color: RidesColors.ink,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            cancelled
                                ? 'No driver took this ride. Book it again or choose another vehicle.'
                                : phase.subtitle(waitingPay: waitingPay),
                            style: textTheme.bodySmall?.copyWith(
                              color: RidesColors.muted,
                              height: 1.25,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (searching) ...<Widget>[
                  const SizedBox(height: 14),
                  _SearchStepProgress(
                    activeIndex: phase.progressIndex,
                    exhausted: exhausted,
                  ),
                ],
                const SizedBox(height: 14),
                RidesTile(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: RidesVehicleIcon(
                          type: widget.vehicle,
                          size: RidesSheet.actionIconSize,
                          color: RidesColors.accentDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          vehicleLabel,
                          style: textTheme.bodyMedium?.copyWith(
                            color: RidesColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        'LKR ${trip.estimatedFareLkr}',
                        style: textTheme.titleSmall?.copyWith(
                          color: RidesColors.ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                RidesRouteTimeline(
                  pickup: trip.pickup.label,
                  dropoff: trip.dropoff.label,
                  stops: <String>[
                    for (final RidePlace s in trip.stops) s.label,
                  ],
                ),
                if (searching || waitingPay || cancelled) ...<Widget>[
                  const SizedBox(height: 16),
                  if (exhausted) ...<Widget>[
                    RidesPrimaryButton(
                      label: 'Choose another vehicle',
                      icon: Icons.swap_horiz_rounded,
                      loading: widget.changingVehicle,
                      onPressed: busy ? null : widget.onChangeVehicle,
                    ),
                    const SizedBox(height: RidesSheet.cardGap),
                    RidesSecondaryButton(
                      label: 'Search again with $vehicleLabel',
                      loading: widget.refinding,
                      onPressed: busy ? null : widget.onRefind,
                    ),
                    if (!cancelled) const SizedBox(height: RidesSheet.cardGap),
                  ] else if (searching) ...<Widget>[
                    RidesSecondaryButton(
                      label: 'Choose another vehicle',
                      loading: widget.changingVehicle,
                      onPressed: busy ? null : widget.onChangeVehicle,
                    ),
                    const SizedBox(height: RidesSheet.cardGap),
                  ],
                  if (!cancelled)
                    RidesSecondaryButton(
                      label: 'Cancel ride',
                      destructive: true,
                      loading: widget.cancelling,
                      onPressed: busy ? null : widget.onCancel,
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _SearchPhase {
  step1,
  step2,
  step3,
  exhausted;

  static _SearchPhase fromElapsed(int elapsedSeconds) {
    final int step = elapsedSeconds ~/ RideConstants.searchStepSeconds;
    if (step <= 0) {
      return _SearchPhase.step1;
    }
    if (step == 1) {
      return _SearchPhase.step2;
    }
    if (step == 2) {
      return _SearchPhase.step3;
    }
    return _SearchPhase.exhausted;
  }

  int get progressIndex => switch (this) {
        _SearchPhase.step1 => 0,
        _SearchPhase.step2 => 1,
        _SearchPhase.step3 => 2,
        _SearchPhase.exhausted => RideConstants.searchStepCount,
      };

  String title({required bool waitingPay}) {
    if (waitingPay) {
      return 'Confirming your ride…';
    }
    return switch (this) {
      _SearchPhase.step1 => 'Finding a nearby driver',
      _SearchPhase.step2 => 'Expanding your search',
      _SearchPhase.step3 => 'Still looking for a driver',
      _SearchPhase.exhausted => 'No drivers nearby',
    };
  }

  String subtitle({required bool waitingPay}) {
    if (waitingPay) {
      return 'Setting up your booking — this usually takes a moment.';
    }
    return switch (this) {
      _SearchPhase.step1 => 'Hang tight — matching the best driver for you.',
      _SearchPhase.step2 => 'Looking a bit farther for available drivers.',
      _SearchPhase.step3 => 'Almost there — checking more nearby riders.',
      _SearchPhase.exhausted =>
        'No driver has taken this ride yet. Try another vehicle or search again.',
    };
  }
}

class _SearchStepProgress extends StatefulWidget {
  const _SearchStepProgress({
    required this.activeIndex,
    required this.exhausted,
  });

  final int activeIndex;
  final bool exhausted;

  @override
  State<_SearchStepProgress> createState() => _SearchStepProgressState();
}

class _SearchStepProgressState extends State<_SearchStepProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fill;

  @override
  void initState() {
    super.initState();
    _fill = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _syncFill();
  }

  @override
  void didUpdateWidget(covariant _SearchStepProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exhausted != widget.exhausted ||
        oldWidget.activeIndex != widget.activeIndex) {
      _syncFill(restart: oldWidget.activeIndex != widget.activeIndex);
    }
  }

  void _syncFill({bool restart = false}) {
    if (widget.exhausted) {
      _fill.stop();
      _fill.value = 1;
      return;
    }
    if (restart || !_fill.isAnimating) {
      _fill
        ..reset()
        ..repeat();
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color fillColor =
        widget.exhausted ? RidesColors.muted : RidesColors.accent;

    return AnimatedBuilder(
      animation: _fill,
      builder: (BuildContext context, Widget? child) {
        final double t = Curves.easeInOut.transform(_fill.value);
        return Row(
          children: List<Widget>.generate(RideConstants.searchStepCount, (
            int i,
          ) {
            final bool completed = widget.exhausted || i < widget.activeIndex;
            final bool isActive = !widget.exhausted && i == widget.activeIndex;
            final double fillAmount = completed ? 1.0 : (isActive ? t : 0.0);

            return Expanded(
              child: Container(
                height: 5,
                margin: EdgeInsets.only(
                  right: i < RideConstants.searchStepCount - 1 ? 6 : 0,
                ),
                decoration: BoxDecoration(
                  color: RidesColors.hairline,
                  borderRadius: BorderRadius.circular(5),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: fillAmount.clamp(0.0, 1.0),
                  heightFactor: 1,
                  alignment: Alignment.centerLeft,
                  child: ColoredBox(color: fillColor),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: RidesColors.muted,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}
