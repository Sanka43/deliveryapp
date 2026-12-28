import 'package:mnd_rider/l10n/l10n.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/services/maps/rider_maps_helper.dart';
import 'package:mnd_rider/core/services/rider_location_service.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/utils/rider_delivery_eta.dart';
import 'package:mnd_rider/core/widgets/rider_branded_dialog.dart';
import 'package:mnd_rider/core/widgets/rider_drive_sheet.dart';
import 'package:mnd_rider/core/widgets/rider_map_chrome.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/core/widgets/rider_status_pill.dart';
import 'package:mnd_rider/features/auth/domain/rider_vehicle_type.dart';
import 'package:mnd_rider/features/profile/data/rider_profile_repository.dart';
import 'package:mnd_rider/features/trip/domain/rider_trip_phase.dart';
import 'package:mnd_rider/features/trip/presentation/providers/rider_trip_tracking_provider.dart';
import 'package:mnd_rider/features/trip/presentation/widgets/rider_live_trip_map.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_fee_line.dart';
import 'package:mnd_rider/features/payments/presentation/pages/rider_ride_qr_page.dart';
import 'package:mnd_rider/features/trips/data/rider_trips_repository.dart';
import 'package:mnd_rider/features/trips/presentation/widgets/ride_start_pin_field.dart';
import 'package:mnd_rider/features/trips/presentation/widgets/rider_customer_card.dart';
import 'package:mnd_rider/features/trips/presentation/widgets/rider_ride_summary_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

/// Live passenger-ride navigation: pickup → dropoff with status CTAs.
class RiderRideNavigationPage extends ConsumerStatefulWidget {
  const RiderRideNavigationPage({super.key, required this.trip});

  final RiderPassengerTrip trip;

  @override
  ConsumerState<RiderRideNavigationPage> createState() =>
      _RiderRideNavigationPageState();
}

class _RiderRideNavigationPageState
    extends ConsumerState<RiderRideNavigationPage> {
  bool _busy = false;
  bool _showSummary = false;
  late final RiderLocationService _locationService;
  final GlobalKey _sheetKey = GlobalKey();
  double _sheetHeight = 260;

  /// True when this page was opened directly on a ride that had already
  /// finished (tapped from "Passenger rides" / trip history) rather than
  /// one completing live during this session — no GPS tracking needed then.
  late final bool _openedAlreadyCompleted =
      widget.trip.status.trim().toLowerCase() == 'completed';

  void _measureSheetAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final double? h = _sheetKey.currentContext?.size?.height;
      if (h != null && mounted && (h - _sheetHeight).abs() > 1) {
        setState(() => _sheetHeight = h);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _locationService = ref.read(riderLocationServiceProvider);
    if (!_openedAlreadyCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_locationService.setTrackingEnabled(true));
        unawaited(_locationService.setTripMode(true));
      });
    }
  }

  @override
  void dispose() {
    unawaited(_locationService.setTripMode(false));
    super.dispose();
  }

  RiderPassengerTrip get _trip =>
      ref.watch(riderPassengerTripProvider(widget.trip.id)).valueOrNull ??
      widget.trip;

  /// When `in_progress`, the active leg is driven by [RiderPassengerTrip
  /// .currentStopIndex] — heading to the next un-visited stop, or straight
  /// to drop-off once all stops are done.
  RiderTripPhase get _basePhase {
    switch (_trip.status.trim().toLowerCase()) {
      case 'arrived':
        return RiderTripPhase.atVendor;
      case 'in_progress':
        if (_trip.currentStopIndex == 0 && _trip.stops.isNotEmpty) {
          return RiderTripPhase.navigateToStop1;
        }
        if (_trip.currentStopIndex == 1 && _trip.stops.length > 1) {
          return RiderTripPhase.navigateToStop2;
        }
        return RiderTripPhase.navigateToCustomer;
      case 'completed':
        return RiderTripPhase.atCustomer;
      case 'accepted':
      default:
        return RiderTripPhase.navigateToVendor;
    }
  }

  /// When en route and within ~35 m of the current leg's target, show the
  /// "arrived" chrome for that leg (stop or final drop-off).
  RiderTripPhase _phaseFor(LatLng? rider) {
    final RiderTripPhase base = _basePhase;
    final bool isNavigating =
        base == RiderTripPhase.navigateToCustomer ||
        base == RiderTripPhase.navigateToStop1 ||
        base == RiderTripPhase.navigateToStop2;
    if (!isNavigating || rider == null) {
      return base;
    }
    final LatLng? target = _legTarget(base);
    if (target == null) {
      return base;
    }
    final double km = RiderDeliveryEta.haversineKm(
      rider.latitude,
      rider.longitude,
      target.latitude,
      target.longitude,
    );
    if (km > RiderDeliveryEta.arrivedThresholdKm) {
      return base;
    }
    return switch (base) {
      RiderTripPhase.navigateToStop1 => RiderTripPhase.atStop1,
      RiderTripPhase.navigateToStop2 => RiderTripPhase.atStop2,
      _ => RiderTripPhase.atCustomer,
    };
  }

  LatLng? get _pickup => RiderMapsHelper.latLngFromOrder(
    lat: _trip.pickupLat,
    lng: _trip.pickupLng,
  );

  LatLng? get _dropoff => RiderMapsHelper.latLngFromOrder(
    lat: _trip.dropoffLat,
    lng: _trip.dropoffLng,
  );

  LatLng? _stopTarget(int index) {
    if (index < 0 || index >= _trip.stops.length) {
      return null;
    }
    return RiderMapsHelper.latLngFromOrder(
      lat: _trip.stops[index].lat,
      lng: _trip.stops[index].lng,
    );
  }

  String _stopLabel(int index) {
    if (index < 0 || index >= _trip.stops.length) {
      return context.l10n.stopGeneric;
    }
    return _trip.stops[index].label;
  }

  /// Map/nav target for any leg (pickup, a stop, or drop-off).
  LatLng? _legTarget(RiderTripPhase phase) {
    final int? stopIndex = phase.stopIndex;
    if (stopIndex != null) {
      return _stopTarget(stopIndex);
    }
    return phase.isVendorLeg ? _pickup : _dropoff;
  }

  String _legAddress(RiderTripPhase phase) {
    final int? stopIndex = phase.stopIndex;
    if (stopIndex != null) {
      return _stopLabel(stopIndex);
    }
    return phase.isVendorLeg ? _trip.pickupLabel : _trip.dropoffLabel;
  }

  (String, RiderStatusPillTone) _phaseChrome(RiderTripPhase phase) {
    switch (phase) {
      case RiderTripPhase.navigateToVendor:
        return (context.l10n.phaseToPickup, RiderStatusPillTone.arriving);
      case RiderTripPhase.atVendor:
        return (context.l10n.phaseAtPickup, RiderStatusPillTone.warning);
      case RiderTripPhase.navigateToStop1:
        return (context.l10n.phaseToStop1, RiderStatusPillTone.arriving);
      case RiderTripPhase.atStop1:
        return (context.l10n.phaseAtStop1, RiderStatusPillTone.warning);
      case RiderTripPhase.navigateToStop2:
        return (context.l10n.phaseToStop2, RiderStatusPillTone.arriving);
      case RiderTripPhase.atStop2:
        return (context.l10n.phaseAtStop2, RiderStatusPillTone.warning);
      case RiderTripPhase.navigateToCustomer:
        return (context.l10n.phaseOnTrip, RiderStatusPillTone.delivering);
      case RiderTripPhase.atCustomer:
        return (context.l10n.phaseAtDropoff, RiderStatusPillTone.delivering);
    }
  }

  Future<void> _openMaps({LatLng? target, required String address}) async {
    final String tripVehicle = _trip.vehicleType.trim().toLowerCase();
    final RiderVehicleType? profileVehicle = ref
        .read(riderProfileStreamProvider)
        .valueOrNull
        ?.vehicleType;
    final bool isBike =
        tripVehicle == 'bike' || profileVehicle == RiderVehicleType.bike;
    final bool isWheel =
        tripVehicle == 'wheel' ||
        profileVehicle == RiderVehicleType.threeWheeler;
    final bool avoidHighways = isBike || isWheel;

    final Uri uri = RiderMapsHelper.buildGoogleMapsNavigationUri(
      target: target,
      address: address,
      avoidHighways: avoidHighways,
      isTwoWheeler: isBike,
    );
    final bool ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted || ok) {
      return;
    }
    showRiderSnackBar(context, context.l10n.couldNotOpenMaps);
  }

  /// Contacts doc phone first, then the trip's own `contactPhone`.
  String get _passengerPhone {
    final String? live =
        ref.watch(riderTripCustomerPhoneProvider(_trip.id)).valueOrNull;
    return (live != null && live.isNotEmpty) ? live : _trip.contactPhone;
  }

  Future<void> _callPassenger() async {
    final String digits = _passengerPhone.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) {
      return;
    }
    final Uri uri = Uri(scheme: 'tel', path: digits);
    if (!await launchUrl(uri) && mounted) {
      showRiderSnackBar(context, context.l10n.couldNotOpenDialer);
    }
  }

  Future<void> _advance(String next) async {
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    final String? err = await ref
        .read(riderTripsRepositoryProvider)
        .updateTripStatus(_trip.id, next);
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    if (err != null) {
      showRiderSnackBar(context, err);
      return;
    }
    if (next == 'cancelled') {
      context.pop(true);
    }
  }

  /// Starts the ride. When the customer's app shows a Start PIN, this keeps
  /// asking for it until the server accepts it or the rider cancels.
  Future<void> _startRide() async {
    String? pin;
    String? error;
    bool needsPin = _trip.startPinRequired;
    while (mounted) {
      if (needsPin) {
        pin = await showDialog<String>(
          context: context,
          builder: (BuildContext ctx) => _RidePinDialog(
            title: context.l10n.enterStartPinTitle,
            message: context.l10n.enterStartPinMessage,
            confirmLabel: context.l10n.startTripButton,
            errorText: error,
          ),
        );
        if (pin == null || !mounted) {
          return;
        }
      }
      HapticFeedback.mediumImpact();
      setState(() => _busy = true);
      final RideStartOutcome outcome = await ref
          .read(riderTripsRepositoryProvider)
          .startTrip(_trip.id, pin: pin);
      if (!mounted) {
        return;
      }
      setState(() => _busy = false);
      if (outcome.isSuccess) {
        return;
      }
      if (!outcome.requiresPin) {
        showRiderSnackBar(context, outcome.error!);
        return;
      }
      needsPin = true;
      error = outcome.error;
    }
  }

  /// Completing a ride needs the rider's current position — within 100m of
  /// the pinned drop-off that's all the backend requires; farther than that
  /// it also needs the passenger's PIN, so this loops: try, and if the
  /// backend says a PIN is needed (missing or wrong), prompt for one and
  /// retry with it.
  Future<void> _completeRide({String? dropoffCode}) async {
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    final LatLng? pos = ref.read(riderTripMapPositionProvider);
    if (pos == null) {
      setState(() => _busy = false);
      showRiderSnackBar(context, context.l10n.locationUnavailableRetry);
      return;
    }
    final RideCompletionOutcome outcome = await ref
        .read(riderTripsRepositoryProvider)
        .completeTrip(
          tripId: _trip.id,
          riderLat: pos.latitude,
          riderLng: pos.longitude,
          dropoffCode: dropoffCode,
        );
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    if (outcome.isSuccess) {
      // Show the cost recap + payment-confirmation sheet instead of
      // popping immediately — see RiderRideSummarySheet.
      setState(() => _showSummary = true);
      return;
    }
    if (outcome.requiresCode) {
      final String? code = await _promptDropoffCode(errorText: outcome.error);
      if (code != null && code.isNotEmpty && mounted) {
        await _completeRide(dropoffCode: code);
      }
      return;
    }
    showRiderSnackBar(
      context,
      outcome.error ?? context.l10n.couldNotCompleteTrip,
    );
  }

  /// Asks the rider for the passenger's drop-off PIN — shown once they're
  /// too far from the pinned drop-off to complete without it.
  Future<String?> _promptDropoffCode({String? errorText}) {
    return showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => _RidePinDialog(
        title: context.l10n.enterDropoffPinTitle,
        message: context.l10n.enterDropoffPinMessage,
        confirmLabel: context.l10n.completeRideButton,
        errorText: errorText,
      ),
    );
  }

  Future<String?> _confirmCashPayment() {
    // The sheet has already warned the rider when a QR payment is being checked.
    return ref
        .read(riderTripsRepositoryProvider)
        .confirmCashPayment(_trip.id, replaceQr: _trip.isQrBeingChecked);
  }

  Future<void> _openQrPayment() async {
    final bool? sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext ctx) => RiderRideQrPage(
          tripId: _trip.id,
          amountLkr: _trip.estimatedFareLkr,
        ),
      ),
    );
    if (sent == true && mounted) {
      showRiderSnackBar(context, context.l10n.qrSentChecking);
    }
  }

  Future<String?> _reportUnpaid() {
    return ref.read(riderTripsRepositoryProvider).reportUnpaid(_trip.id);
  }

  /// Starts or pauses mid-ride / stop waiting via Cloud Function.
  Future<void> _setWaiting(bool waiting, {String reason = 'mid_ride'}) async {
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    final String? err = await ref
        .read(riderTripsRepositoryProvider)
        .setWaitingState(tripId: _trip.id, waiting: waiting, reason: reason);
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    if (err != null) {
      showRiderSnackBar(context, err);
    }
  }

  /// Arrived at an intermediate stop — advances the leg without touching
  /// trip `status` (only the final leg completes the trip).
  Future<void> _advanceStop() async {
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    final String? err = await ref
        .read(riderTripsRepositoryProvider)
        .advanceStop(_trip.id);
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    if (err != null) {
      showRiderSnackBar(context, err);
    }
  }

  Future<void> _cancel() async {
    final bool ok = await showRiderConfirmDialog(
      context,
      title: context.l10n.cancelRideTitle,
      message: context.l10n.cancelRideMessage,
      confirmLabel: context.l10n.cancelRideButton,
      cancelLabel: context.l10n.keepButton,
      isDestructive: true,
    );
    if (ok) {
      await _advance('cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;

    // The passenger can cancel while accepted/arrived/in_progress — without
    // this, the screen kept rendering pickup/trip CTAs as if nothing
    // happened, and the rider only found out by tapping a button and
    // hitting a raw rules rejection.
    if (_trip.status.trim().toLowerCase() == 'cancelled') {
      return Scaffold(
        backgroundColor: cs.surfaceContainerLowest,
        body: SafeArea(
          child: Stack(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(Icons.cancel_rounded, color: cs.error, size: 56),
                      const SizedBox(height: 16),
                      Text(
                        context.l10n.rideWasCancelled,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.passengerCancelledRide,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 28),
                      RiderPrimaryCta(
                        label: context.l10n.backToRides,
                        expanded: false,
                        color: cs.primary,
                        onPressed: () => context.pop(),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Semantics(
                  button: true,
                  label: context.l10n.backButton,
                  child: RiderMapChrome(
                    padding: EdgeInsets.zero,
                    borderRadius: 99,
                    onTap: () => context.pop(),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: cs.onSurface,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // The ride is over: the recap and payment screen, with no map or driving
    // controls. "Done" shows up only once the payment is confirmed or
    // reported, which the live trip stream updates on its own.
    if (_showSummary || _trip.status.trim().toLowerCase() == 'completed') {
      return Scaffold(
        backgroundColor: cs.surfaceContainerLowest,
        appBar: AppBar(title: Text(context.l10n.rideDetailsTitle)),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: RiderRideSummarySheet(
              trip: _trip,
              onConfirmCashPayment: _confirmCashPayment,
              onQrPayment: _openQrPayment,
              onReportUnpaid: _reportUnpaid,
              onDone: () => context.pop(true),
            ),
          ),
        ),
      );
    }

    final LatLng? riderPos = ref.watch(riderTripMapPositionProvider);
    final RiderTripPhase phase = _phaseFor(riderPos);
    final bool pickupLeg = phase.isVendorLeg;
    // CTAs follow Firestore status/stop progress, not proximity chrome.
    final RiderTripPhase ctaPhase = _basePhase;
    final String mapsAddress = _legAddress(phase);
    final (String rawPhaseLabel, RiderStatusPillTone rawPhaseTone) =
        _phaseChrome(phase);
    final bool isInProgress =
        _trip.status.trim().toLowerCase() == 'in_progress';
    final bool isWaiting = isInProgress && _trip.isWaiting;
    final bool isStopWaiting =
        isWaiting &&
        _trip.waitingReason == 'stop' &&
        _trip.currentStopIndex < _trip.stops.length;
    final String phaseLabel = isWaiting
        ? (isStopWaiting
              ? context.l10n.waitingAtStopN('${_trip.currentStopIndex + 1}')
              : context.l10n.midRideWait)
        : rawPhaseLabel;
    final RiderStatusPillTone phaseTone = isWaiting
        ? RiderStatusPillTone.warning
        : rawPhaseTone;
    final LatLng? target = _legTarget(phase);
    final RiderTripEtaSnapshot eta = ref.watch(
      riderTripEtaProvider(
        RiderTripEtaInput(
          target: target,
          label: pickupLeg
              ? context.l10n.phaseToPickup
              : context.l10n.phaseToDropoff,
        ),
      ),
    );

    late final String ctaLabel;
    late final Color ctaColor;
    late final IconData ctaIcon;
    late final Future<void> Function() ctaAction;
    if (isStopWaiting) {
      ctaLabel = context.l10n.continueFromStopN(
        '${_trip.currentStopIndex + 1}',
      );
      ctaColor = AppColors.brandPrimary;
      ctaIcon = Icons.play_arrow_rounded;
      ctaAction = _advanceStop;
    } else if (isWaiting) {
      ctaLabel = context.l10n.resumeTrip;
      ctaColor = AppColors.brandPrimary;
      ctaIcon = Icons.play_arrow_rounded;
      ctaAction = () => _setWaiting(false);
    } else {
      switch (ctaPhase) {
        case RiderTripPhase.navigateToVendor:
          ctaLabel = context.l10n.arrivedButton;
          ctaColor = AppColors.pickupGreen;
          ctaIcon = Icons.place_rounded;
          ctaAction = () => _advance('arrived');
        case RiderTripPhase.atVendor:
          ctaLabel = context.l10n.startTripButton;
          ctaColor = AppColors.brandPrimary;
          ctaIcon = Icons.play_arrow_rounded;
          ctaAction = () => _startRide();
        case RiderTripPhase.navigateToStop1:
        case RiderTripPhase.atStop1:
          ctaLabel = context.l10n.arrivedAtStop1;
          ctaColor = AppColors.pickupGreen;
          ctaIcon = Icons.flag_rounded;
          ctaAction = () => _setWaiting(true, reason: 'stop');
        case RiderTripPhase.navigateToStop2:
        case RiderTripPhase.atStop2:
          ctaLabel = context.l10n.arrivedAtStop2;
          ctaColor = AppColors.pickupGreen;
          ctaIcon = Icons.flag_rounded;
          ctaAction = () => _setWaiting(true, reason: 'stop');
        case RiderTripPhase.navigateToCustomer:
        case RiderTripPhase.atCustomer:
          ctaLabel = context.l10n.completeButton;
          ctaColor = AppColors.onlineGreen;
          ctaIcon = Icons.check_circle_rounded;
          ctaAction = () => _completeRide();
      }
    }

    final bool showStartPin =
        !isStopWaiting &&
        !isWaiting &&
        ctaPhase == RiderTripPhase.atVendor &&
        _trip.startPinRequired;

    _measureSheetAfterFrame();
    final double topChromePadding = MediaQuery.paddingOf(context).top + 68;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          RiderLiveTripMap(
            phase: phase,
            vendorPosition: _pickup,
            customerPosition: _dropoff,
            vendorTitle: context.l10n.pickupTitle,
            customerTitle: context.l10n.dropoffTitle,
            isRide: true,
            stopPositions: <LatLng>[
              for (int i = 0; i < _trip.stops.length; i++)
                if (_stopTarget(i) != null) _stopTarget(i)!,
            ],
            stopTitles: <String>[
              for (int i = 0; i < _trip.stops.length; i++)
                if (_stopTarget(i) != null) context.l10n.stopNumber('${i + 1}'),
            ],
            topPadding: topChromePadding,
            bottomPadding: _sheetHeight + 16,
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: <Widget>[
                  Semantics(
                    button: true,
                    label: context.l10n.backButton,
                    child: RiderMapChrome(
                      padding: EdgeInsets.zero,
                      borderRadius: 99,
                      onTap: () => context.pop(),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: cs.onSurface,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  RiderStatusPill(
                    label: phaseLabel,
                    tone: phaseTone,
                    compact: true,
                  ),
                  const Spacer(),
                  if (_passengerPhone.isNotEmpty)
                    Semantics(
                      button: true,
                      label: context.l10n.callPassenger,
                      child: RiderMapChrome(
                        padding: EdgeInsets.zero,
                        borderRadius: 99,
                        onTap: _busy ? null : _callPassenger,
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.phone_rounded,
                            color: cs.onSurface,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: KeyedSubtree(
              key: _sheetKey,
              child: RiderDriveSheet(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                eta.durationText,
                                style: Theme.of(context).textTheme.displaySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: cs.onSurface,
                                      letterSpacing: -0.5,
                                      height: 1,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${eta.label} · ${eta.distanceText}',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: cs.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Material(
                          color: cs.primaryContainer,
                          shape: CircleBorder(
                            side: BorderSide(
                              color: cs.primary.withValues(alpha: 0.4),
                            ),
                          ),
                          child: SizedBox(
                            width: AppSpacing.touchMin,
                            height: AppSpacing.touchMin,
                            child: IconButton(
                              tooltip: context.l10n.openMapsTooltip,
                              onPressed: _busy
                                  ? null
                                  : () => _openMaps(
                                      target: target,
                                      address: mapsAddress,
                                    ),
                              icon: Icon(
                                Icons.navigation_rounded,
                                color: cs.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    RiderCustomerCard(
                      name: _trip.customerName,
                      phone: _passengerPhone,
                      pickup: _trip.pickupLabel,
                      drop: _trip.dropoffLabel,
                      onCall: _passengerPhone.isEmpty || _busy
                          ? null
                          : _callPassenger,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      mapsAddress,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_trip.vehicleType.toUpperCase()} · '
                      '${LkrFormat.money(_trip.estimatedFareLkr)}'
                      '${(_trip.driverNote ?? '').isNotEmpty ? ' · ${_trip.driverNote}' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _trip.isOnlinePayment
                          ? (_trip.isPaid
                                ? context.l10n.paidOnlineNoCash
                                : context.l10n.onlinePaymentAfterRide)
                          : _trip.choseQr
                          ? context.l10n.passengerPaysQrAtEnd(
                              LkrFormat.money(_trip.estimatedFareLkr),
                            )
                          : context.l10n.collectCashFromPassenger(
                              LkrFormat.money(_trip.estimatedFareLkr),
                            ),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: _trip.isOnlinePayment
                            ? AppColors.onlineGreen
                            : cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    RiderFeeLine.ride(
                      fareLkr: _trip.estimatedFareLkr,
                      isCash: !_trip.isOnlinePayment,
                      locked: _trip.riderFee,
                      textAlign: TextAlign.start,
                    ),
                    if (isInProgress &&
                        (isWaiting || _trip.midRideWaitingSec > 0)) ...<Widget>[
                      const SizedBox(height: 12),
                      _MidRideWaitingStrip(trip: _trip),
                    ],
                    const SizedBox(height: 18),
                    if (showStartPin)
                      RideStartPinField(
                        onSubmit: (String pin) => ref
                            .read(riderTripsRepositoryProvider)
                            .startTrip(_trip.id, pin: pin),
                      )
                    else
                      RiderPrimaryCta(
                        label: ctaLabel,
                        icon: ctaIcon,
                        color: ctaColor,
                        busy: _busy,
                        height: AppSpacing.ctaHeightLg,
                        onPressed: _busy ? null : ctaAction,
                      ),
                    if (isInProgress && !isWaiting) ...<Widget>[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _setWaiting(true, reason: 'mid_ride'),
                        icon: const Icon(Icons.pause_circle_outline_rounded),
                        label: Text(context.l10n.waitPauseTrip),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppSpacing.buttonRadius,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy ? null : _cancel,
                      child: Text(
                        context.l10n.cancelRideButton,
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Live mid-ride waiting timer strip shown on the driver's bottom sheet while
/// a pause/stop wait is active or accumulated seconds exist on the trip.
class _MidRideWaitingStrip extends StatefulWidget {
  const _MidRideWaitingStrip({required this.trip});

  final RiderPassengerTrip trip;

  @override
  State<_MidRideWaitingStrip> createState() => _MidRideWaitingStripState();
}

class _MidRideWaitingStripState extends State<_MidRideWaitingStrip> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant _MidRideWaitingStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trip.waitingStartedAt != widget.trip.waitingStartedAt) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;
    if (widget.trip.isWaiting) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatMmSs(int totalSec) {
    final int mins = totalSec ~/ 60;
    final int secs = totalSec % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool active = widget.trip.isWaiting;
    final int totalSec = widget.trip.liveMidRideWaitingSeconds(DateTime.now());
    final String title = active
        ? (widget.trip.waitingReason == 'stop'
              ? context.l10n.waitingAtStop
              : context.l10n.waitingTimerActive)
        : context.l10n.midRideWaitingRecorded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: active
            ? AppColors.warningAmber.withValues(alpha: 0.14)
            : cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active
              ? AppColors.warningAmber.withValues(alpha: 0.45)
              : cs.outlineVariant,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            active ? Icons.pause_circle_filled_rounded : Icons.schedule_rounded,
            size: 20,
            color: active ? AppColors.warningAmber : cs.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
          ),
          Text(
            _formatMmSs(totalSec),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: active ? AppColors.warningAmber : cs.onSurface,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for a 4-digit PIN the customer reads out: the Start PIN at pickup, or
/// the drop-off PIN when finishing more than 100m from the pinned drop-off.
/// [errorText], when set, means this is a retry after a wrong PIN.
class _RidePinDialog extends StatefulWidget {
  const _RidePinDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.errorText,
  });

  final String title;
  final String message;
  final String confirmLabel;

  final String? errorText;

  @override
  State<_RidePinDialog> createState() => _RidePinDialogState();
}

class _RidePinDialogState extends State<_RidePinDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final String code = _controller.text.trim();
    if (code.length == 4) {
      Navigator.pop(context, code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return Dialog(
      backgroundColor: cs.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.sheetRadius),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              widget.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 8,
              ),
              decoration: InputDecoration(
                counterText: '',
                hintText: '••••',
                errorText: widget.errorText,
                errorMaxLines: 3,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.l10n.cancelButton),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (BuildContext context, TextEditingValue value, _) {
                      return FilledButton(
                        onPressed: value.text.trim().length == 4
                            ? _submit
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: cs.primary,
                          foregroundColor: cs.onPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppSpacing.buttonRadius,
                            ),
                          ),
                        ),
                        child: Text(widget.confirmLabel),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
