import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/widgets/rider_drive_sheet.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/features/delivery_requests/domain/rider_delivery_request.dart';
import 'package:mnd_rider/features/orders/presentation/widgets/rider_order_type_badges.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_fee_line.dart';

/// Offer sheet — fare hero, countdown bar, connected pickup→dropoff route,
/// and thumb-zone Reject/Accept actions.
class RiderOrderRequestCard extends StatelessWidget {
  const RiderOrderRequestCard({
    super.key,
    required this.request,
    required this.secondsRemaining,
    required this.totalSeconds,
    required this.onAccept,
    required this.onReject,
    this.accepting = false,
  });

  final RiderDeliveryRequest request;
  final int secondsRemaining;
  final int totalSeconds;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final bool accepting;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    final double progress = totalSeconds <= 0
        ? 0
        : (secondsRemaining / totalSeconds).clamp(0.0, 1.0);
    final bool urgent = secondsRemaining <= 10;
    final Color timerColor = urgent ? AppColors.errorRed : cs.primary;

    return RiderDriveSheet(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: dark
                      ? cs.primary.withValues(alpha: 0.16)
                      : cs.primaryContainer,
                  borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.local_shipping_rounded,
                      size: 14,
                      color: dark ? cs.primary : cs.onPrimaryContainer,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      context.l10n.offerNewDelivery,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: dark ? cs.primary : cs.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: timerColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                  border: Border.all(color: timerColor.withValues(alpha: 0.35)),
                ),
                child: Text(
                  '${secondsRemaining}s',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: timerColor,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: cs.surfaceContainerLow,
              color: timerColor,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              children: <Widget>[
                Text(
                  request.feeAfterTrip
                      ? context.l10n.offerFeeAfterTrip
                      : LkrFormat.money(request.estimatedEarningsLkr),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                    letterSpacing: -0.5,
                    height: 1.05,
                    fontSize: request.feeAfterTrip ? 26 : null,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  request.feeAfterTrip
                      ? (request.productsPaid
                            ? context.l10n.offerCollectDeliveryOnly
                            : context.l10n.offerCollectProductsAndDelivery)
                      : context.l10n.deliveryFee,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                RiderFeeLine.delivery(
                  feeLkr: request.feeAfterTrip
                      ? 0
                      : request.estimatedEarningsLkr,
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: <Widget>[
                    _InfoChip(
                      icon: Icons.near_me_rounded,
                      label: request.distanceToPickupLabel,
                    ),
                    _InfoChip(
                      icon: Icons.route_rounded,
                      label: request.routeKmLabel,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (request.isEmergency || request.scheduledFor != null) ...<Widget>[
            const SizedBox(height: 10),
            Center(
              child: RiderOrderTypeBadges(
                isEmergency: request.isEmergency,
                scheduledFor: request.scheduledFor,
              ),
            ),
          ],
          const SizedBox(height: 16),
          _DeliveryRouteTimeline(
            pickup: request.vendorName.isNotEmpty
                ? '${request.vendorName} · ${request.pickupAddress}'
                : request.pickupAddress,
            dropoff: request.customerAddress,
          ),
          ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                request.itemCount > 0
                    ? context.l10n.orderItemsSummary(request.itemCount)
                    : context.l10n.orderItemsFallback,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: RiderDangerCta(
                  label: context.l10n.rejectButton,
                  height: AppSpacing.ctaHeight,
                  onPressed: accepting ? null : onReject,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: RiderPrimaryCta(
                  label: context.l10n.acceptButton,
                  icon: Icons.check_rounded,
                  busy: accepting,
                  height: AppSpacing.ctaHeightLg,
                  onPressed: accepting ? null : onAccept,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: cs.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w700,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryRouteTimeline extends StatelessWidget {
  const _DeliveryRouteTimeline({required this.pickup, required this.dropoff});

  final String pickup;
  final String dropoff;

  static const double _dotSlotWidth = 20;
  static const double _dotSize = 10;
  static const double _lineWidth = 1.5;
  static const double _lineLeft = (_dotSlotWidth - _lineWidth) / 2;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Stack(
      children: <Widget>[
        Positioned(
          left: _lineLeft,
          top: 5 + _dotSize + 4,
          bottom: 5 + _dotSize + 4,
          child: Container(width: _lineWidth, color: cs.outlineVariant),
        ),
        Positioned(
          left: (_dotSlotWidth - _dotSize) / 2,
          bottom: 5,
          child: Container(
            width: _dotSize,
            height: _dotSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2.5),
              color: AppColors.dropoffRed,
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: _dotSlotWidth,
              child: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Container(
                  width: _dotSize,
                  height: _dotSize,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.pickupGreen,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _LegText(
                    color: AppColors.pickupGreen,
                    label: context.l10n.pickupLabel,
                    address: pickup,
                  ),
                  const SizedBox(height: 14),
                  _LegText(
                    color: AppColors.dropoffRed,
                    label: context.l10n.dropoffLabel,
                    address: dropoff,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LegText extends StatelessWidget {
  const _LegText({
    required this.color,
    required this.label,
    required this.address,
  });

  final Color color;
  final String label;
  final String address;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          address,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.onSurface,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}
