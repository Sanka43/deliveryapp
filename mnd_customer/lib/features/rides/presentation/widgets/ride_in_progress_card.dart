import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_delivery_app/core/utils/money_format.dart';
import 'package:mnd_delivery_app/core/utils/phone_call_launcher.dart';
import 'package:mnd_delivery_app/features/rides/data/customer_trip_rider_contact_repository.dart';
import 'package:mnd_delivery_app/features/rides/data/trip_contacts_repository.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_rider_snapshot.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_trip.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/ride_status_style.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';

/// Floating status card shown over the map while a ride is being searched,
/// matched, or driven — everything before `completed`. Replaces a flat stack
/// of plain-white text with the same "receipt" look [RideCompletedCard]
/// already uses on this same page: an icon badge, a metrics row of
/// translucent tiles, and a current-destination row, so the two states read
/// as one consistent design instead of the earlier one looking unfinished
/// next to the other.
class RideInProgressCard extends ConsumerWidget {
  const RideInProgressCard({
    super.key,
    required this.trip,
    required this.etaText,
    this.dropoffPin,
    this.startPin,
    this.onRetryStartPin,
  });

  final RideTrip trip;
  final String? etaText;

  /// Shown so the passenger can read it out to the rider if the ride ends
  /// away from the pinned drop-off — null while it's still loading, or for
  /// trips that predate this feature.
  final String? dropoffPin;

  /// Shown large once the rider has arrived. Null while it is still loading.
  final String? startPin;

  /// Set when the Start PIN could not be loaded.
  final VoidCallback? onRetryStartPin;

  ({IconData icon, Color color}) get _statusVisual => switch (trip.status) {
        RideConstants.statusArrived => (
            icon: Icons.pin_drop_rounded,
            color: const Color(RidesColors.pickupGreen),
          ),
        RideConstants.statusInProgress => (
            icon: Icons.navigation_rounded,
            color: RidesColors.accentDark,
          ),
        RideConstants.statusAccepted => (
            icon: Icons.directions_car_filled_rounded,
            color: RidesColors.accentDark,
          ),
        _ => (
            icon: Icons.search_rounded,
            color: const Color(RidesColors.stopAmber),
          ),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ({IconData icon, Color color}) visual = _statusVisual;
    final String? riderId = trip.effectiveRiderId;

    return Padding(
      padding: const EdgeInsets.all(RidesSheet.outerMargin),
      child: RidesCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: visual.color.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(visual.icon, color: visual.color, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        RideStatusStyle.labelFor(trip.status),
                        style: textTheme.titleMedium?.copyWith(
                          color: RidesColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        etaText != null
                            ? 'ETA $etaText'
                            : 'Getting the latest update…',
                        style: textTheme.bodySmall?.copyWith(
                          color: RidesColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (riderId != null && trip.riderSnapshot == null)
                  _CallRiderButton(tripId: trip.id),
              ],
            ),
            if (riderId != null && trip.riderSnapshot != null) ...<Widget>[
              const SizedBox(height: 12),
              RideDriverCard(tripId: trip.id, snapshot: trip.riderSnapshot!),
            ],
            if (trip.status == RideConstants.statusInProgress &&
                (trip.isWaiting || trip.midRideWaitingSec > 0)) ...<Widget>[
              const SizedBox(height: 12),
              _LiveWaitingBanner(trip: trip),
            ],
            if (trip.isStartPinNeeded) ...<Widget>[
              const SizedBox(height: 12),
              _StartPinCard(pin: startPin, onRetry: onRetryStartPin),
            ],
            // One PIN at a time: the drop-off PIN only matters once the ride
            // has started.
            if (dropoffPin != null &&
                (!trip.startPinRequired ||
                    trip.status == RideConstants.statusInProgress)) ...<Widget>[
              const SizedBox(height: 12),
              _DropoffPinChip(pin: dropoffPin!),
            ],
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: RidesStat(
                    icon: Icons.local_taxi_rounded,
                    label: 'Vehicle',
                    value: trip.vehicle?.label ?? trip.vehicleType,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RidesStat(
                    icon: Icons.payments_rounded,
                    label: 'Fare',
                    value: MoneyFormat.lkr(
                      trip.estimatedFareLkr,
                      showDecimals: false,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RidesStat(
                    icon: Icons.route_rounded,
                    label: 'Distance',
                    value: '${trip.distanceKm.toStringAsFixed(1)} km',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            RidesTile(
              color: RidesColors.accentSoft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.place_rounded, size: 18, color: visual.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      trip.currentLegLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: RidesColors.ink,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The accepted driver: photo, name, phone, plate, vehicle and rating, with
/// a Call button that opens the phone dialer.
class RideDriverCard extends ConsumerWidget {
  const RideDriverCard({
    super.key,
    required this.tripId,
    required this.snapshot,
  });

  final String tripId;
  final RideRiderSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String phone =
        ref.watch(tripContactsProvider(tripId)).valueOrNull?.riderPhone ?? '';
    final String? photo = snapshot.photoUrl;
    final double? rating = snapshot.rating;
    final String vehicleLabel =
        RideVehicleType.fromFirestore(snapshot.vehicleType)?.label ??
            snapshot.vehicleType;

    return RidesTile(
      color: RidesColors.accentSoft,
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 26,
            backgroundColor: RidesColors.accent,
            foregroundImage: photo != null ? NetworkImage(photo) : null,
            onForegroundImageError: photo != null ? (_, __) {} : null,
            child: Text(
              snapshot.initials,
              style: textTheme.titleMedium?.copyWith(
                color: RidesColors.onAccent,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        snapshot.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          color: RidesColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (rating != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        '⭐ ${rating.toStringAsFixed(1)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: RidesColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: textTheme.bodySmall?.copyWith(
                      color: RidesColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (snapshot.vehicleNumber.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD84D),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: RidesColors.ink, width: 1.5),
                        ),
                        child: Text(
                          snapshot.vehicleNumber.toUpperCase(),
                          style: textTheme.labelLarge?.copyWith(
                            color: RidesColors.ink,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    if (vehicleLabel.isNotEmpty)
                      Text(
                        vehicleLabel,
                        style: textTheme.bodySmall?.copyWith(
                          color: RidesColors.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          phone.isNotEmpty
              ? _DialButton(onTap: () => launchPhoneCall(context, phone))
              : _CallRiderButton(tripId: tripId),
        ],
      ),
    );
  }
}

class _DialButton extends StatelessWidget {
  const _DialButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Call driver',
      child: Material(
        color: RidesColors.accent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              Icons.phone_rounded,
              size: 20,
              color: RidesColors.onAccent,
            ),
          ),
        ),
      ),
    );
  }
}

/// Fetches the assigned rider's phone on tap and opens the dialer — the
/// rider's contact stays hidden until the passenger actually asks for it.
class _CallRiderButton extends ConsumerStatefulWidget {
  const _CallRiderButton({required this.tripId});

  final String tripId;

  @override
  ConsumerState<_CallRiderButton> createState() => _CallRiderButtonState();
}

class _CallRiderButtonState extends ConsumerState<_CallRiderButton> {
  bool _loading = false;

  Future<void> _call() async {
    if (_loading) {
      return;
    }
    setState(() => _loading = true);
    try {
      final CustomerTripRiderContact contact = await ref.read(
        customerTripRiderContactProvider(widget.tripId).future,
      );
      if (mounted) {
        await launchPhoneCall(context, contact.phone);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: RidesColors.accent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: _loading ? null : _call,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: RidesColors.onAccent,
                    ),
                  )
                : const Icon(
                    Icons.phone_rounded,
                    size: 20,
                    color: RidesColors.onAccent,
                  ),
          ),
        ),
      ),
    );
  }
}

/// The Start PIN, big enough for the customer to read out at the roadside.
class _StartPinCard extends StatelessWidget {
  const _StartPinCard({required this.pin, required this.onRetry});

  final String? pin;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? code = pin;
    return RidesTile(
      color: RidesColors.accentSoft,
      child: Column(
        children: <Widget>[
          Text(
            'START PIN',
            style: textTheme.labelMedium?.copyWith(
              color: RidesColors.muted,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          if (code != null && code.isNotEmpty)
            Semantics(
              label: 'Start PIN ${code.split('').join(' ')}',
              excludeSemantics: true,
              child: FittedBox(
                child: Text(
                  code,
                  style: textTheme.displayMedium?.copyWith(
                    color: RidesColors.ink,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 12,
                  ),
                ),
              ),
            )
          else if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text('Could not load the PIN. Try again'),
            )
          else
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          Text(
            'Tell this PIN to your rider when you get in. '
            'The ride starts after they enter it.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: RidesColors.ink,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// The passenger's drop-off verification PIN — read it out to the rider if
/// they complete the ride away from the pinned drop-off.
class _DropoffPinChip extends StatelessWidget {
  const _DropoffPinChip({required this.pin});

  final String pin;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return RidesTile(
      color: RidesColors.accentSoft,
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: RidesColors.accentDark,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'DROP-OFF PIN',
              style: textTheme.labelSmall?.copyWith(
                color: RidesColors.muted,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Text(
            pin,
            style: textTheme.titleLarge?.copyWith(
              color: RidesColors.ink,
              fontWeight: FontWeight.w900,
              letterSpacing: 4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Live mid-ride waiting banner shown on the customer's tracking sheet when the
/// driver pauses or waits at an intermediate stop.
class _LiveWaitingBanner extends StatefulWidget {
  const _LiveWaitingBanner({required this.trip});

  final RideTrip trip;

  @override
  State<_LiveWaitingBanner> createState() => _LiveWaitingBannerState();
}

class _LiveWaitingBannerState extends State<_LiveWaitingBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant _LiveWaitingBanner oldWidget) {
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
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool active = widget.trip.isWaiting;
    final int totalSec = widget.trip.liveMidRideWaitingSeconds(DateTime.now());
    final String label = active
        ? (widget.trip.waitingReason == 'stop'
            ? 'Waiting at stop'
            : 'Driver waiting')
        : 'Mid-ride waiting recorded';
    final Color tone =
        active ? const Color(RidesColors.stopAmber) : RidesColors.muted;

    return RidesTile(
      color: active
          ? const Color(RidesColors.stopAmber).withValues(alpha: 0.14)
          : RidesColors.accentSoft,
      child: Row(
        children: <Widget>[
          Icon(
            active ? Icons.pause_circle_filled_rounded : Icons.schedule_rounded,
            size: 18,
            color: tone,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: RidesColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            _formatMmSs(totalSec),
            style: textTheme.titleSmall?.copyWith(
              color: active ? tone : RidesColors.ink,
              fontWeight: FontWeight.w800,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
