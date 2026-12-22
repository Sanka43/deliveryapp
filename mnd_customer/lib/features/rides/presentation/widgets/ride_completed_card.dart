import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_delivery_app/core/utils/money_format.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/features/rides/data/rides_repository.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_trip.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';

/// End-of-ride summary shown over the map once a trip is `completed`.
///
/// The live-tracking sheet used to keep showing its in-progress layout after
/// the ride ended — a stale ETA, one cramped "Bike · LKR 403 · 4.2 km" line
/// and only the *current leg* address, so the customer never saw where the
/// ride actually started and finished. This lays the trip out as a receipt
/// instead: full route, distance, vehicle and fare each with their own label.
class RideCompletedCard extends StatelessWidget {
  const RideCompletedCard({
    super.key,
    required this.trip,
    required this.payingOnline,
    required this.onPayOnline,
    required this.onPayByQr,
    required this.onDone,
  });

  final RideTrip trip;

  /// True while a PayHere checkout is being created — swaps the pay button
  /// for a spinner and blocks a second tap.
  final bool payingOnline;

  /// Null while PayHere is switched off for rides.
  final VoidCallback? onPayOnline;

  /// Shows BRUM's QR.
  final VoidCallback onPayByQr;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool offerOnlinePay = trip.needsOnlinePayment && onPayOnline != null;
    final bool offerQr = trip.paymentStatus != 'paid' &&
        trip.paymentStatus != 'refunded' &&
        !trip.isQrBeingChecked;

    return Padding(
      padding: const EdgeInsets.all(RidesSheet.outerMargin),
      // A ride with two stops on small phones would otherwise push the
      // buttons off-screen. Only the route list scrolls; fare, payment
      // state and the actions stay pinned below it, so the numbers the
      // customer actually came for are never the part that scrolls away.
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: RidesCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _header(textTheme),
                      const SizedBox(height: 14),
                      RidesTile(
                        padding: const EdgeInsets.all(14),
                        child: RidesRouteTimeline(
                          pickup: trip.pickup.label,
                          dropoff: trip.dropoff.label,
                          stops: <String>[
                            for (final stop in trip.stops) stop.label,
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      _metrics(textTheme),
                      if (trip.effectiveRiderId != null) ...<Widget>[
                        const SizedBox(height: 10),
                        _RiderRatingSection(trip: trip),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _fareRow(textTheme),
              const SizedBox(height: 10),
              _PaymentStatusChip(trip: trip, payHereOn: onPayOnline != null),
              const SizedBox(height: 12),
              if (offerOnlinePay) ...<Widget>[
                RidesPrimaryButton(
                  label:
                      'Pay ${MoneyFormat.lkr(trip.estimatedFareLkr, showDecimals: false)} now',
                  loading: payingOnline,
                  onPressed: onPayOnline,
                ),
                const SizedBox(height: 8),
              ],
              if (offerQr) ...<Widget>[
                offerOnlinePay
                    ? RidesSecondaryButton(
                        label: 'Pay by BRUM QR',
                        onPressed: onPayByQr,
                      )
                    : RidesPrimaryButton(
                        label: 'Pay by BRUM QR',
                        onPressed: onPayByQr,
                      ),
                const SizedBox(height: 8),
              ],
              offerQr
                  ? RidesSecondaryButton(label: 'Done', onPressed: onDone)
                  : RidesPrimaryButton(label: 'Done', onPressed: onDone),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(TextTheme textTheme) {
    return Row(
      children: <Widget>[
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(RidesColors.pickupGreen).withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            color: Color(RidesColors.pickupGreen),
            size: 28,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Ride completed',
                style: textTheme.titleMedium?.copyWith(
                  color: RidesColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Here is your trip summary',
                style: textTheme.bodySmall?.copyWith(
                  color: RidesColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metrics(TextTheme textTheme) {
    return Row(
      children: <Widget>[
        Expanded(
          child: RidesStat(
            icon: Icons.route_rounded,
            label: 'Distance',
            value: '${trip.distanceKm.toStringAsFixed(1)} km',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: RidesStat(
            icon: Icons.local_taxi_rounded,
            label: 'Vehicle',
            value: trip.vehicle?.label ?? trip.vehicleType,
          ),
        ),
        if (trip.stops.isNotEmpty) ...<Widget>[
          const SizedBox(width: 8),
          Expanded(
            child: RidesStat(
              icon: Icons.flag_rounded,
              label: 'Stops',
              value: '${trip.stops.length}',
            ),
          ),
        ],
      ],
    );
  }

  Widget _fareRow(TextTheme textTheme) {
    return RidesTile(
      color: RidesColors.accentSoft,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Total fare',
                  style: textTheme.labelSmall?.copyWith(
                    color: RidesColors.muted,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                Text(
                  // The method only — whether it actually settled is the
                  // status chip's job, so an unpaid PayHere ride can't read
                  // "Paid online" right above an amber "Payment pending".
                  trip.paymentMethod == RideConstants.paymentBankQr ||
                          trip.isQrBeingChecked ||
                          trip.choseQr && trip.paymentStatus != 'paid'
                      ? 'BRUM QR'
                      : trip.paymentMethod == RideConstants.paymentPayHere
                          ? 'Online payment'
                          : 'Cash to the driver',
                  style: textTheme.bodySmall?.copyWith(
                    color: RidesColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (trip.extraFareLkr > 0) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    'Includes ${MoneyFormat.lkr(trip.extraFareLkr, showDecimals: false)} '
                    'for a drop-off farther than planned',
                    style: textTheme.labelSmall?.copyWith(
                      color: RidesColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (trip.waitingFareLkr > 0) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    'Includes ${MoneyFormat.lkr(trip.waitingFareLkr, showDecimals: false)} '
                    'for ${trip.waitingMins} min${trip.waitingMins == 1 ? '' : 's'} waiting',
                    style: textTheme.labelSmall?.copyWith(
                      color: RidesColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            MoneyFormat.lkr(trip.estimatedFareLkr, showDecimals: false),
            style: textTheme.headlineSmall?.copyWith(
              color: RidesColors.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the money stands: settled (green), or still owed / unconfirmed (amber).
class _PaymentStatusChip extends StatelessWidget {
  const _PaymentStatusChip({required this.trip, required this.payHereOn});

  final RideTrip trip;
  final bool payHereOn;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isPayHere = trip.paymentMethod == RideConstants.paymentPayHere;
    final bool settled = trip.paymentStatus == 'paid';

    final String text;
    if (trip.paymentMethod == RideConstants.paymentBankQr && settled) {
      text = 'Paid by QR';
    } else if (trip.isQrBeingChecked) {
      text = 'QR payment sent — BRUM is checking it';
    } else if (trip.isQrRejected) {
      text = trip.qrRejectReason.isEmpty
          ? 'QR payment was not accepted'
          : 'QR payment was not accepted: ${trip.qrRejectReason}';
    } else if (isPayHere) {
      text = settled
          ? 'Paid online via PayHere'
          : payHereOn
              ? 'Payment pending — pay online to settle this ride'
              : 'Payment pending — pay by QR to settle this ride';
    } else {
      text = settled
          ? 'Paid in cash to the driver'
          : trip.choseQr
              ? 'Payment pending — pay by QR to settle this ride'
              : 'Waiting for the driver to confirm your payment';
    }
    final Color tone = settled ? RidesColors.success : RidesColors.warning;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          settled ? Icons.verified_rounded : Icons.schedule_rounded,
          size: 18,
          color: tone,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: textTheme.bodyMedium?.copyWith(
              color: tone,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Lets the customer rate the rider once the ride is completed — submits or
/// shows a read-only "thanks" state once already rated.
class _RiderRatingSection extends ConsumerStatefulWidget {
  const _RiderRatingSection({required this.trip});

  final RideTrip trip;

  @override
  ConsumerState<_RiderRatingSection> createState() =>
      _RiderRatingSectionState();
}

class _RiderRatingSectionState extends ConsumerState<_RiderRatingSection> {
  int _stars = 0;
  final TextEditingController _commentController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_stars < 1 || _submitting) {
      return;
    }
    setState(() => _submitting = true);
    final RideRatingResult result =
        await ref.read(ridesRepositoryProvider).submitRiderRatingForTrip(
              tripId: widget.trip.id,
              stars: _stars,
              comment: _commentController.text,
            );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    if (result.ok) {
      showMndSnackBar(
        context,
        'Thanks for rating your rider!',
        variant: MndSnackBarVariant.success,
      );
    } else {
      showMndSnackBar(
        context,
        result.message ?? 'Could not submit rating.',
        variant: MndSnackBarVariant.error,
      );
    }
  }

  BoxDecoration get _boxDecoration => BoxDecoration(
        color: RidesColors.tile,
        borderRadius: BorderRadius.circular(RidesSheet.buttonRadius),
      );

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final RideTrip trip = widget.trip;

    if (trip.riderRated) {
      final int stars = trip.riderRatingStars ?? 0;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: _boxDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Your rider rating',
              style: textTheme.labelSmall?.copyWith(
                color: RidesColors.muted,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.15,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                for (int i = 1; i <= 5; i++)
                  Icon(
                    i <= stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: const Color(0xFFF59E0B),
                    size: 22,
                  ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: _boxDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Rate your rider',
            style: textTheme.labelSmall?.copyWith(
              color: RidesColors.muted,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.15,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              for (int i = 1; i <= 5; i++)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 34, minHeight: 34),
                  onPressed:
                      _submitting ? null : () => setState(() => _stars = i),
                  icon: Icon(
                    i <= _stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: const Color(0xFFF59E0B),
                    size: 30,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _commentController,
            enabled: !_submitting,
            maxLength: 500,
            maxLines: 2,
            style: const TextStyle(color: RidesColors.ink),
            decoration: InputDecoration(
              hintText: 'Optional comment',
              hintStyle: const TextStyle(color: RidesColors.muted),
              counterStyle: const TextStyle(color: RidesColors.muted),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: RidesColors.hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide:
                    const BorderSide(color: RidesColors.accent, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: (_stars < 1 || _submitting) ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: RidesColors.accentBlue,
                foregroundColor: RidesColors.onAccent,
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: RidesColors.onAccent,
                      ),
                    )
                  : const Text('Submit rating'),
            ),
          ),
        ],
      ),
    );
  }
}
