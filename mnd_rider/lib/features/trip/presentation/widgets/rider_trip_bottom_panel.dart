import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/widgets/rider_drive_sheet.dart';
import 'package:mnd_rider/core/widgets/rider_slide_to_confirm.dart';
import 'package:mnd_rider/features/orders/domain/rider_order_detail.dart';
import 'package:mnd_rider/features/trip/domain/rider_trip_phase.dart';
import 'package:mnd_rider/features/trip/presentation/providers/rider_trip_tracking_provider.dart';

/// Compact driving panel: leg stepper, giant ETA, destination card, COD/prepaid
/// badge, and slide-to-confirm CTA.
class RiderTripBottomPanel extends ConsumerWidget {
  const RiderTripBottomPanel({
    super.key,
    required this.order,
    required this.phase,
    required this.vendorPosition,
    required this.customerPosition,
    required this.pickupAddress,
    required this.busy,
    required this.onOrderPickedUp,
    required this.onDelivered,
    required this.onOpenMaps,
    this.onCallShop,
    this.liveTraveledKm,
    this.liveDeliveryFeeLkr,
    this.liveCollectLkr,
    this.showPrepaidNote = false,
  });

  final RiderOrderDetail order;
  final RiderTripPhase phase;
  final LatLng? vendorPosition;
  final LatLng? customerPosition;
  final String pickupAddress;
  final bool busy;

  /// Single vendor-leg action: records pickup and heads to the customer.
  final VoidCallback onOrderPickedUp;
  final VoidCallback onDelivered;
  final VoidCallback onOpenMaps;
  final VoidCallback? onCallShop;
  final double? liveTraveledKm;
  final int? liveDeliveryFeeLkr;
  final int? liveCollectLkr;

  /// True when the order was already paid online — nothing to collect.
  final bool showPrepaidNote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool vendorLeg = phase.isVendorLeg;
    final LatLng? target = vendorLeg ? vendorPosition : customerPosition;
    final RiderTripEtaSnapshot eta = ref.watch(
      riderTripEtaProvider(
        RiderTripEtaInput(
          target: target,
          label: vendorLeg
              ? context.l10n.phaseToStore
              : context.l10n.phaseToCustomer,
        ),
      ),
    );
    final Color legColor = vendorLeg
        ? AppColors.pickupGreen
        : AppColors.dropoffRed;
    final String destinationTitle = vendorLeg
        ? order.storeName
        : context.l10n.customerLabel;
    final String destinationLine = vendorLeg
        ? pickupAddress
        : order.dropoffAddressSingleLine;

    return RiderDriveSheet(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _LegStepper(vendorLeg: vendorLeg, legColor: legColor),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      eta.durationText,
                      style: theme.textTheme.displaySmall?.copyWith(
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
                      style: theme.textTheme.bodyMedium?.copyWith(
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
              if (onCallShop != null) ...<Widget>[
                _OutlineIconButton(
                  icon: Icons.storefront_rounded,
                  tooltip: context.l10n.callShopTooltip,
                  onPressed: busy ? null : onCallShop,
                ),
                const SizedBox(width: 10),
              ],
              _OutlineIconButton(
                icon: Icons.navigation_rounded,
                tooltip: vendorLeg
                    ? context.l10n.navigateToStoreTooltip
                    : context.l10n.openMapsTooltip,
                highlight: true,
                onPressed: busy ? null : onOpenMaps,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: legColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    vendorLeg
                        ? Icons.storefront_rounded
                        : Icons.person_pin_circle_rounded,
                    size: 18,
                    color: legColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              destinationTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: cs.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (order.referenceForDisplay != '—') ...<Widget>[
                            const SizedBox(width: 8),
                            Text(
                              order.referenceForDisplay,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        destinationLine,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          height: 1.35,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (liveDeliveryFeeLkr != null && liveCollectLkr != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.authMist,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.brandPrimary.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      liveTraveledKm != null
                          ? context.l10n.tripKmFee(
                              liveTraveledKm!.toStringAsFixed(1),
                              LkrFormat.money(liveDeliveryFeeLkr!),
                            )
                          : order.productsPaid
                          ? context.l10n.deliveryFeeProductsPaid
                          : context.l10n.deliveryAmount(
                              LkrFormat.money(liveDeliveryFeeLkr!),
                            ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.onBrand.withValues(alpha: 0.78),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.l10n.collectAmount(
                      LkrFormat.money(liveCollectLkr!),
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppColors.onBrand,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else if (showPrepaidNote) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.onlineGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.onlineGreen.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: AppColors.onlineGreen,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.l10n.paidOnlineNothingToCollect,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.onlineGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          _PrimaryAction(
            phase: phase,
            busy: busy,
            onOrderPickedUp: onOrderPickedUp,
            onDelivered: onDelivered,
          ),
        ],
      ),
    );
  }
}

/// 2-step Store → Customer progress pill bar.
class _LegStepper extends StatelessWidget {
  const _LegStepper({required this.vendorLeg, required this.legColor});

  final bool vendorLeg;
  final Color legColor;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final ThemeData theme = Theme.of(context);

    Widget step(String label, bool active, bool completed) {
      final Color fg = active
          ? legColor
          : (completed ? AppColors.onlineGreen : cs.onSurfaceVariant);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: active || completed ? fg : cs.outlineVariant,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ],
      );
    }

    return Row(
      children: <Widget>[
        step(context.l10n.stepStore, vendorLeg, !vendorLeg),
        Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: vendorLeg ? cs.outlineVariant : AppColors.onlineGreen,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        step(context.l10n.stepCustomer, !vendorLeg, false),
      ],
    );
  }
}

class _OutlineIconButton extends StatelessWidget {
  const _OutlineIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.highlight = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Material(
      color: highlight ? cs.primaryContainer : cs.surfaceContainerLow,
      shape: CircleBorder(
        side: BorderSide(
          color: highlight
              ? cs.primary.withValues(alpha: 0.4)
              : cs.outlineVariant,
        ),
      ),
      child: SizedBox(
        width: AppSpacing.touchMin,
        height: AppSpacing.touchMin,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(
            icon,
            color: highlight ? cs.onPrimaryContainer : cs.onSurface,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.phase,
    required this.busy,
    required this.onOrderPickedUp,
    required this.onDelivered,
  });

  final RiderTripPhase phase;
  final bool busy;
  final VoidCallback onOrderPickedUp;
  final VoidCallback onDelivered;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final VoidCallback? onPressed;
    late final Color bg;
    late final IconData icon;

    switch (phase) {
      case RiderTripPhase.navigateToVendor:
      case RiderTripPhase.atVendor:
        label = context.l10n.pickedUpButton;
        onPressed = busy ? null : onOrderPickedUp;
        bg = AppColors.onlineGreen;
        icon = Icons.shopping_bag_rounded;
      case RiderTripPhase.navigateToStop1:
      case RiderTripPhase.atStop1:
      case RiderTripPhase.navigateToStop2:
      case RiderTripPhase.atStop2:
      case RiderTripPhase.navigateToCustomer:
        label = context.l10n.deliveredButton;
        onPressed = busy ? null : onDelivered;
        bg = AppColors.dropoffRed;
        icon = Icons.check_circle_rounded;
      case RiderTripPhase.atCustomer:
        label = context.l10n.confirmDelivered;
        onPressed = busy ? null : onDelivered;
        bg = AppColors.dropoffRed;
        icon = Icons.check_circle_rounded;
    }

    return RiderSlideToConfirm(
      label: label,
      icon: icon,
      color: bg,
      busy: busy,
      onConfirmed: onPressed,
    );
  }
}
