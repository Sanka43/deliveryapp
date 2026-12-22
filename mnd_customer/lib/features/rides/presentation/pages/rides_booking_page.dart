import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mnd_delivery_app/app/providers/firebase_providers.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/widgets/map_unavailable_banner.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/core/widgets/sign_in_required_prompt.dart';
import 'package:mnd_delivery_app/features/auth/presentation/providers/guest_browsing_provider.dart';
import 'package:mnd_delivery_app/features/rides/data/ride_directions_service.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/nearby_rider_pin.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_place.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_trip.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/pages/rides_place_picker_page.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/ride_quotes_provider.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/ride_route_provider.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/rides_providers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/nearby_rider_markers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_map_markers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_map_support.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/rides_map_controls.dart';

/// Screen 1 — pickup / drop-off overview map.
class RidesBookingPage extends ConsumerStatefulWidget {
  const RidesBookingPage({super.key});

  @override
  ConsumerState<RidesBookingPage> createState() => _RidesBookingPageState();
}

class _RidesBookingPageState extends ConsumerState<RidesBookingPage> {
  GoogleMapController? _mapController;
  bool _bootstrapped = false;
  String? _redirectedTripId;
  bool _locating = false;
  bool _markersReady = false;
  bool _userManuallyChangedPickup = false;
  double _zoom = 14;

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
    // A route carried over from a cancelled ride keeps its own pickup.
    _userManuallyChangedPickup = ref.read(rideBookingDraftProvider).keepPickup;
    // Eagerly grab user's live position as the pick-up location when opened from home
    _resolveLivePickup();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _resolveLivePickup() async {
    if (_userManuallyChangedPickup) {
      return;
    }

    // Step 1: Fast path - last-known GPS location (instant pin & camera move)
    final Position? fastPos =
        await resolveCurrentPosition(allowLastKnown: true);
    if (mounted && fastPos != null && !_userManuallyChangedPickup) {
      final RidePlace provisional = ridePlaceFromPosition(
        fastPos,
        label: 'Current location',
      );
      ref.read(rideBookingDraftProvider.notifier).setPickup(provisional);
      if (_mapController != null) {
        await _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(provisional.lat, provisional.lng),
            16,
          ),
        );
      }
      if (mounted) {
        setState(() => _zoom = 16);
      }
    }

    // Step 2: Precise live location + reverse-geocoding into clean address
    final PlaceResolveResult result =
        await resolveCurrentPlaceResult(allowLastKnown: false);
    final RidePlace? livePlace = result.place ??
        (fastPos != null
            ? await reverseGeocodeRidePlace(
                LatLng(fastPos.latitude, fastPos.longitude),
              )
            : null);

    if (!mounted || _userManuallyChangedPickup || livePlace == null) {
      return;
    }

    ref.read(rideBookingDraftProvider.notifier).setPickup(livePlace);
    if (_mapController != null) {
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(livePlace.lat, livePlace.lng), 16),
      );
    }
    if (mounted) {
      setState(() => _zoom = 16);
    }
  }

  Future<void> _bootstrapPickup() async {
    if (_bootstrapped) {
      return;
    }
    _bootstrapped = true;
    final RideBookingDraft draft = ref.read(rideBookingDraftProvider);
    if (draft.pickup != null) {
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(draft.pickup!.lat, draft.pickup!.lng),
          16,
        ),
      );
      return;
    }
    await _resolveLivePickup();
  }

  Future<void> _goToLiveLocation() async {
    setState(() => _locating = true);
    try {
      final PlaceResolveResult result = await resolveCurrentPlaceResult();
      final RidePlace? place = result.place;
      if (!mounted) {
        return;
      }
      if (place == null) {
        showMndSnackBar(
          context,
          locationUnavailableMessage(
            permissionDenied: result.permissionDenied,
          ),
          variant: MndSnackBarVariant.warning,
          duration: const Duration(seconds: 6),
        );
        return;
      }
      _userManuallyChangedPickup = false;
      ref.read(rideBookingDraftProvider.notifier).setPickup(place);
      setState(() => _zoom = 16);
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(place.lat, place.lng), 16),
      );
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _zoomBy(double delta) async {
    final double next = (_zoom + delta).clamp(3.0, 20.0);
    setState(() => _zoom = next);
    await _mapController?.animateCamera(CameraUpdate.zoomTo(next));
  }

  Future<void> _openPickupPicker() async {
    final RideBookingDraft draft = ref.read(rideBookingDraftProvider);
    final RidePlace? place = await RidesPlacePickerPage.open(
      context,
      mode: RidesPlacePickerMode.pickup,
      initial: draft.pickup,
    );
    if (place == null || !mounted) {
      return;
    }
    _userManuallyChangedPickup = true;
    ref.read(rideBookingDraftProvider.notifier).setPickup(place);
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(place.lat, place.lng), 16),
    );
  }

  Future<void> _openDropoffPicker() async {
    final RideBookingDraft draft = ref.read(rideBookingDraftProvider);
    final RidePlace? place = await RidesPlacePickerPage.open(
      context,
      mode: RidesPlacePickerMode.dropoff,
      initial: draft.dropoff ?? draft.pickup,
    );
    if (place == null || !mounted) {
      return;
    }
    ref.read(rideBookingDraftProvider.notifier).setDropoff(place);
    await _settleThenFitRoute();
  }

  Future<void> _openStopPicker({int? index}) async {
    final RideBookingDraft draft = ref.read(rideBookingDraftProvider);
    final RidePlace? existing =
        index != null && index < draft.stops.length ? draft.stops[index] : null;
    final RidePlace? place = await RidesPlacePickerPage.open(
      context,
      mode: RidesPlacePickerMode.stop,
      initial: existing ?? draft.dropoff ?? draft.pickup,
    );
    if (place == null || !mounted) {
      return;
    }
    final RideBookingDraftNotifier notifier =
        ref.read(rideBookingDraftProvider.notifier);
    final String? error = index != null
        ? notifier.updateStopAt(index, place)
        : notifier.addStop(place);
    if (error != null) {
      if (mounted) {
        showMndSnackBar(context, error, variant: MndSnackBarVariant.warning);
      }
      return;
    }
    await _settleThenFitRoute();
  }

  void _removeStop(int index) {
    ref.read(rideBookingDraftProvider.notifier).removeStopAt(index);
    _settleThenFitRoute();
  }

  /// The picker is a full-screen route pushed on top of this page; popping
  /// it starts a slide-transition that keeps resizing this page's GoogleMap
  /// element for a couple hundred ms. `newLatLngBounds` fits a pixel padding
  /// against the map's *current* viewport size, so calling it immediately —
  /// while the element is still mid-transition and reporting a transitional
  /// size — can hand Google Maps a distorted fit and leave the camera
  /// zoomed out to fit a bogus box instead of the actual pickup/drop-off
  /// pins. A plain zoom-to-point (see `_openPickupPicker`) isn't
  /// viewport-size sensitive so it doesn't hit this; bounds-fitting does.
  /// Waiting for the pop transition to finish avoids it.
  Future<void> _settleThenFitRoute() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) {
      return;
    }
    await _fitRouteIfPossible();
  }

  Future<void> _fitRouteIfPossible() async {
    final RideBookingDraft draft = ref.read(rideBookingDraftProvider);
    if (draft.pickup == null ||
        draft.dropoff == null ||
        _mapController == null) {
      return;
    }
    final List<LatLng> points = <LatLng>[
      LatLng(draft.pickup!.lat, draft.pickup!.lng),
      for (final RidePlace stop in draft.stops) LatLng(stop.lat, stop.lng),
      LatLng(draft.dropoff!.lat, draft.dropoff!.lng),
    ];
    double south = points.first.latitude;
    double north = points.first.latitude;
    double west = points.first.longitude;
    double east = points.first.longitude;
    for (final LatLng p in points) {
      south = south < p.latitude ? south : p.latitude;
      north = north > p.latitude ? north : p.latitude;
      west = west < p.longitude ? west : p.longitude;
      east = east > p.longitude ? east : p.longitude;
    }
    final LatLngBounds bounds = LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );
    try {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 72),
      );
    } catch (_) {
      // Bounds-fit failed/misbehaved (e.g. a transitional viewport size on
      // web) — fall back to a plain centered zoom so the camera never gets
      // stuck showing a huge bogus area instead of the actual pins.
      final LatLng mid = LatLng((south + north) / 2, (west + east) / 2);
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(mid, 12),
      );
    }
  }

  void _onViewVehicle() {
    final RideBookingDraft draft = ref.read(rideBookingDraftProvider);
    if (!draft.canViewVehicles) {
      showMndSnackBar(context, 'Choose pickup and drop-off first.',
          variant: MndSnackBarVariant.warning);
      return;
    }
    // Ensure fare prefetch is running before confirm opens — only once
    // signed in. `quoteRideFares` requires auth and throws unauthenticated
    // otherwise; the confirm page's own fare-quote fetch already shows a
    // "Sign in to get a fare quote" prompt for guests.
    final bool signedIn = !ref.read(guestBrowsingProvider) &&
        ref.read(firebaseAuthProvider).currentUser != null;
    final RideFareQuotesKey? key = draftFareQuotesKey(draft);
    if (signedIn && key != null) {
      ref.read(rideFareQuotesProvider(key));
    }
    context.push(AppRoutes.customerRidesVehicle);
  }

  void _maybeRedirectActive(RideTrip? trip) {
    if (trip == null || !mounted || _redirectedTripId == trip.id) {
      return;
    }
    if (ref.read(cancelledRideTripIdsProvider).contains(trip.id)) {
      return;
    }
    _redirectedTripId = trip.id;
    if (trip.status == RideConstants.statusSearching ||
        trip.status == RideConstants.statusDraftPayment) {
      context.go(AppRoutes.customerRideTrip(trip.id));
    } else if (trip.isTrackable || trip.needsOnlinePayment) {
      context.go(AppRoutes.customerRideTracking(trip.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final RideBookingDraft draft = ref.watch(rideBookingDraftProvider);
    final AsyncValue<RideTrip?> active = ref.watch(activeRideTripProvider);
    final AsyncValue<RideTrip?> unpaidCompleted =
        ref.watch(unpaidCompletedRideTripProvider);
    final bool guest = ref.watch(guestBrowsingProvider);
    final bool signedOut = ref.watch(firebaseAuthProvider).currentUser == null;
    final bool showSignInBanner = guest || signedOut;
    // Prefetch server fares as soon as both pins exist (before confirm) —
    // only once signed in. `quoteRideFares` requires auth and throws
    // unauthenticated otherwise, which the map's error handling doesn't
    // recover from cleanly (route preview gets stuck). The route preview
    // itself (draftRideRouteProvider, below) doesn't need auth and still
    // shows for guests.
    if (!showSignInBanner) {
      ref.watch(draftRideFareQuotesProvider);
    }
    final double bottomSafe = MediaQuery.paddingOf(context).bottom;
    // The sheet takes at most 40% of the screen so the map stays large;
    // extra stops scroll inside it.
    final double sheetMax = MediaQuery.sizeOf(context).height * 0.4;
    final double sheetBlock = sheetMax.clamp(0, 330).toDouble();
    final double controlsBottom = sheetBlock + bottomSafe + 12;
    final List<NearbyRiderPin> nearby = draft.pickup == null || showSignInBanner
        ? const <NearbyRiderPin>[]
        : ref
                .watch(
                  nearbyRiderPinsProvider(
                    onlineRidersQueryKey(
                      vehicleType: '',
                      lat: draft.pickup!.lat,
                      lng: draft.pickup!.lng,
                    ),
                  ),
                )
                .asData
                ?.value ??
            const <NearbyRiderPin>[];

    ref.listen<AsyncValue<RideTrip?>>(activeRideTripProvider, (
      AsyncValue<RideTrip?>? prev,
      AsyncValue<RideTrip?> next,
    ) {
      _maybeRedirectActive(next.asData?.value);
    });
    ref.listen<AsyncValue<RideTrip?>>(unpaidCompletedRideTripProvider, (
      AsyncValue<RideTrip?>? prev,
      AsyncValue<RideTrip?> next,
    ) {
      _maybeRedirectActive(next.asData?.value);
    });
    if (active.hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _maybeRedirectActive(active.asData?.value);
      });
    }
    if (unpaidCompleted.hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _maybeRedirectActive(unpaidCompleted.asData?.value);
      });
    }

    final LatLng initial = draft.pickup != null
        ? LatLng(draft.pickup!.lat, draft.pickup!.lng)
        : kRidesDefaultCenter;

    final Set<Marker> markers = <Marker>{
      if (_markersReady) ...nearbyRiderMarkers(nearby),
      if (draft.pickup != null)
        Marker(
          markerId: const MarkerId('pickup'),
          position: LatLng(draft.pickup!.lat, draft.pickup!.lng),
          infoWindow: const InfoWindow(title: 'Pick up'),
          icon: _markersReady
              ? RidesMapMarkers.pickup
              : BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen,
                ),
          anchor: const Offset(0.5, 1.0),
        ),
      if (draft.dropoff != null)
        Marker(
          markerId: const MarkerId('dropoff'),
          position: LatLng(draft.dropoff!.lat, draft.dropoff!.lng),
          infoWindow: const InfoWindow(title: 'Drop'),
          icon: _markersReady
              ? RidesMapMarkers.dropoff
              : BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueRed,
                ),
          anchor: const Offset(0.5, 1.0),
        ),
      for (int i = 0; i < draft.stops.length; i++)
        Marker(
          markerId: MarkerId('stop_$i'),
          position: LatLng(draft.stops[i].lat, draft.stops[i].lng),
          infoWindow: InfoWindow(title: 'Stop ${i + 1}'),
          icon: _markersReady
              ? RidesMapMarkers.stopAt(i)
              : BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueOrange,
                ),
          anchor: const Offset(0.5, 1.0),
        ),
    };

    final RideDrivingRoute? previewRoute =
        ref.watch(draftRideRouteProvider).asData?.value;
    final List<LatLng> previewPoints = roadRoutePoints(previewRoute);
    final Set<Polyline> polylines = <Polyline>{
      if (previewPoints.length >= 2)
        Polyline(
          polylineId: const PolylineId('preview'),
          color: RidesColors.route,
          width: 5,
          points: previewPoints,
        ),
    };

    final bool activeError = active.hasError;

    return Scaffold(
      body: Stack(
        children: <Widget>[
          if (isRidesMapSupported())
            GoogleMap(
              initialCameraPosition: CameraPosition(target: initial, zoom: 14),
              onMapCreated: (GoogleMapController c) {
                _mapController = c;
                _bootstrapPickup();
              },
              onCameraMove: (CameraPosition position) {
                _zoom = position.zoom;
              },
              markers: markers,
              polylines: polylines,
              padding: EdgeInsets.only(bottom: sheetBlock + bottomSafe),
              // Google's own blue-dot layer is redundant here — this screen
              // already has its own locate-me button (`_goToLiveLocation`,
              // via `RidesMapControls`) that resolves and centers on GPS
              // itself. On some mobile browsers a bad/huge `coords.accuracy`
              // reading makes Google's built-in accuracy circle render as a
              // giant overlay that, cropped to the viewport, shows as a
              // solid bar across the map — disabling the redundant layer
              // avoids that risk entirely instead of chasing the exact
              // trigger.
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: false,
              mapToolbarEnabled: false,
            )
          else
            Container(
              color: AppColors.homeMutedFill,
              alignment: Alignment.center,
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Map preview is available on Android and iOS. Tap Pick-up / Drop-off to choose a place.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      RidesRoundButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.customer);
                          }
                        },
                      ),
                      const Spacer(),
                      RidesRoundButton(
                        icon: Icons.history_rounded,
                        tooltip: 'Ride history',
                        onTap: () =>
                            context.push(AppRoutes.customerRidesHistory),
                      ),
                    ],
                  ),
                  if (showSignInBanner) ...<Widget>[
                    const SizedBox(height: 8),
                    SignInRequiredBanner(
                      message: 'Sign in to book rides and track your trips.',
                      redirectTo: AppRoutes.customerRides,
                    ),
                  ],
                  if (MapUnavailableBanner.shouldShow) ...<Widget>[
                    const SizedBox(height: 8),
                    const MapUnavailableBanner(),
                  ],
                ],
              ),
            ),
          ),
          if (isRidesMapSupported())
            RidesMapControls(
              bottomInset: controlsBottom,
              locating: _locating,
              onZoomIn: () => _zoomBy(1),
              onZoomOut: () => _zoomBy(-1),
              onMyLocation: _goToLiveLocation,
            ),
          if (activeError)
            Positioned(
              left: 16,
              right: 72,
              bottom: controlsBottom + 8,
              child: Material(
                color: Colors.white.withValues(alpha: 0.92),
                elevation: 2,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => ref.invalidate(activeRideTripProvider),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            "Couldn't load your active ride. Tap to retry.",
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.refresh_rounded,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  RidesSheet.outerMargin,
                  0,
                  RidesSheet.outerMargin,
                  RidesSheet.outerMargin,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: sheetMax),
                  child: RidesCard(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            'Where are you going?',
                            style: textTheme.titleMedium?.copyWith(
                              color: RidesColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _LocationRow(
                            pill: 'Pick-up',
                            pillColor: const Color(RidesColors.pickupGreen),
                            title: draft.pickup?.label ?? 'Set pickup',
                            hint: 'Tap to choose on map',
                            onTap: _openPickupPicker,
                          ),
                          for (int i = 0;
                              i < draft.stops.length;
                              i++) ...<Widget>[
                            const SizedBox(height: 8),
                            _LocationRow(
                              pill: 'Stop ${i + 1}',
                              pillColor: const Color(RidesColors.stopAmber),
                              title: draft.stops[i].label,
                              hint: 'Tap to change or remove',
                              onTap: () => _openStopPicker(index: i),
                              onRemove: () => _removeStop(i),
                            ),
                          ],
                          const SizedBox(height: 8),
                          _LocationRow(
                            pill: 'Drop-off',
                            pillColor: const Color(RidesColors.dropoffRed),
                            title: draft.dropoff?.label ?? 'Where to?',
                            hint: 'Tap to choose on map',
                            onTap: _openDropoffPicker,
                          ),
                          if (draft.stops.length < kMaxRideStops)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => _openStopPicker(),
                                icon: const Icon(
                                  Icons.add_circle_rounded,
                                  size: 18,
                                  color: RidesColors.accentDark,
                                ),
                                label: Text(
                                  draft.stops.isEmpty
                                      ? 'Add a stop'
                                      : 'Add another stop',
                                  style: const TextStyle(
                                    color: RidesColors.accentDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 2,
                                  ),
                                  minimumSize: const Size(0, 36),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ),
                          const SizedBox(height: 10),
                          RidesPrimaryButton(
                            label: 'View vehicles',
                            icon: Icons.arrow_forward_rounded,
                            iconAtEnd: true,
                            onPressed:
                                draft.canViewVehicles ? _onViewVehicle : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow({
    required this.pill,
    required this.pillColor,
    required this.title,
    required this.hint,
    required this.onTap,
    this.onRemove,
  });

  final String pill;
  final Color pillColor;
  final String title;
  final String hint;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Material(
      color: RidesColors.tile,
      borderRadius: BorderRadius.circular(RidesSheet.buttonRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RidesSheet.buttonRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: pillColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: pillColor.withValues(alpha: 0.35),
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      pill,
                      style: textTheme.labelSmall?.copyWith(
                        color: pillColor,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: RidesColors.ink,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      hint,
                      style: textTheme.labelSmall?.copyWith(
                        color: RidesColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: RidesColors.muted,
                  ),
                  tooltip: 'Remove stop',
                )
              else
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: RidesColors.muted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
