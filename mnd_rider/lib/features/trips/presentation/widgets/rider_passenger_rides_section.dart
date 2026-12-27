import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/orders/presentation/providers/rider_active_order_provider.dart';
import 'package:mnd_rider/features/profile/data/rider_profile_repository.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_fee_line.dart';
import 'package:mnd_rider/features/trips/data/rider_trips_repository.dart';

/// Passenger ride offers + active trip progress controls.
class RiderPassengerRidesSection extends ConsumerWidget {
  const RiderPassengerRidesSection({super.key});

  static String _humanStatus(BuildContext context, String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'searching':
        return context.l10n.rideStatusSearching;
      case 'accepted':
        return context.l10n.rideStatusHeadToPickup;
      case 'arrived':
        return context.l10n.rideStatusArrived;
      case 'in_progress':
        return context.l10n.rideStatusInProgress;
      case 'completed':
        return context.l10n.statusCompleted;
      case 'cancelled':
        return context.l10n.statusCancelled;
      default:
        return raw.replaceAll('_', ' ');
    }
  }

  void _openRide(BuildContext context, RiderPassengerTrip t) {
    context.push('${RoutePaths.ride}/${t.id}', extra: t);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<RiderPassengerTrip>> open = ref.watch(
      matchedOpenPassengerTripsProvider,
    );
    final AsyncValue<List<RiderPassengerTrip>> active = ref.watch(
      myActivePassengerTripsProvider,
    );
    final List<RiderPassengerTrip> recentlyCompleted =
        ref.watch(myRecentlyCompletedPassengerTripsProvider).valueOrNull ??
        const <RiderPassengerTrip>[];
    final RiderProfile? profile = ref
        .watch(riderProfileStreamProvider)
        .valueOrNull;
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    final List<RiderPassengerTrip> activeList =
        active.valueOrNull ?? const <RiderPassengerTrip>[];
    final List<RiderPassengerTrip> openList =
        open.valueOrNull ?? const <RiderPassengerTrip>[];
    final bool loading = active.isLoading || open.isLoading;

    // Rider opted out of new ride offers and has nothing active or recently
    // finished — keep the Jobs tab clean instead of showing an always-empty
    // section.
    if (profile != null &&
        !profile.acceptsPassengerRides &&
        activeList.isEmpty &&
        recentlyCompleted.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          context.l10n.passengerRidesTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        if (loading && activeList.isEmpty && openList.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (active.hasError)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('${active.error}'),
          ),
        ...activeList.map((RiderPassengerTrip t) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _RideTile(
              title: '${t.pickupLabel}  →  ${t.dropoffLabel}',
              vehicleType: t.vehicleType,
              statusLabel: _humanStatus(context, t.status),
              fareLabel: LkrFormat.money(t.estimatedFareLkr),
              actionLabel: context.l10n.continueButton,
              onTap: () => _openRide(context, t),
            ),
          );
        }),
        // A ride that just finished (or got cancelled) stays visible here
        // briefly instead of disappearing the instant it leaves the active
        // list above — the same confirmation "My deliveries" already gives
        // for a completed order. Cash trips whose payment wasn't confirmed
        // yet still need a way back to that step, so this stays tappable.
        ...recentlyCompleted.map((RiderPassengerTrip t) {
          final bool needsCashConfirm =
              !t.isOnlinePayment &&
              t.isWaitingForPayment &&
              !t.isQrBeingChecked;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _RideTile(
              title: '${t.pickupLabel}  →  ${t.dropoffLabel}',
              vehicleType: t.vehicleType,
              statusLabel: needsCashConfirm
                  ? (t.isQrRejected
                        ? context.l10n.qrPaymentRejected
                        : context.l10n.confirmPaymentStatus)
                  : t.isQrBeingChecked
                  ? context.l10n.qrPaymentBeingChecked
                  : t.unpaidReported && !t.isPaid
                  ? context.l10n.notPaidReported
                  : _humanStatus(context, t.status),
              fareLabel: LkrFormat.money(t.estimatedFareLkr),
              accentColor: needsCashConfirm ? AppColors.warningAmber : null,
              onTap: () => _openRide(context, t),
            ),
          );
        }),
        if (open.hasError)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('${open.error}'),
          ),
        if (!loading && openList.isEmpty && activeList.isEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: AppSpacing.sectionGap),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Text(
              context.l10n.noPassengerRides,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          )
        else ...<Widget>[
          ...openList.map((RiderPassengerTrip t) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _RideCard(
                vehicleType: t.vehicleType,
                distanceKm: t.distanceKm,
                fareLkr: t.estimatedFareLkr,
                isOnlinePayment: t.isOnlinePayment,
                isQr: t.choseQr,
                pickup: t.pickupLabel,
                dropoff: t.dropoffLabel,
                driverNote: t.driverNote,
                action: RiderPrimaryCta(
                  label: ref.watch(riderIsBusyProvider)
                      ? context.l10n.busyOnAnotherJob
                      : context.l10n.acceptRide,
                  icon: ref.watch(riderIsBusyProvider)
                      ? null
                      : Icons.local_taxi_rounded,
                  height: 44,
                  color: cs.primary,
                  foregroundColor: cs.onPrimary,
                  onPressed: ref.watch(riderIsBusyProvider)
                      ? null
                      : () async {
                          final String? err = await ref
                              .read(riderTripsRepositoryProvider)
                              .claimTrip(t.id);
                          if (!context.mounted) {
                            return;
                          }
                          if (err != null) {
                            showRiderSnackBar(context, err);
                            return;
                          }
                          showRiderSnackBar(context, context.l10n.rideAccepted);
                          context.push('${RoutePaths.ride}/${t.id}', extra: t);
                        },
                ),
              ),
            );
          }),
          const SizedBox(height: AppSpacing.sectionGap),
        ],
      ],
    );
  }
}

IconData _vehicleIconFor(String vehicleType) {
  switch (vehicleType.trim().toLowerCase()) {
    case 'bike':
    case 'motorbike':
      return Icons.two_wheeler_rounded;
    case 'three_wheeler':
    case 'tuk':
    case 'tuktuk':
      return Icons.electric_rickshaw_rounded;
    default:
      return Icons.directions_car_rounded;
  }
}

/// Compact row tile matching the "My deliveries" list style — used for
/// rides that are already active or finished, where tapping just opens
/// the trip. Open (unclaimed) ride offers keep the fuller [_RideCard]
/// below since accepting is a distinct action, not just a view.
class _RideTile extends StatelessWidget {
  const _RideTile({
    required this.title,
    required this.vehicleType,
    required this.statusLabel,
    required this.fareLabel,
    required this.onTap,
    this.actionLabel,
    this.accentColor,
  });

  final String title;
  final String vehicleType;
  final String statusLabel;
  final String fareLabel;
  final VoidCallback onTap;
  final String? actionLabel;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final Color badgeColor = accentColor ?? cs.primary;

    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            border: Border.all(
              color: accentColor?.withValues(alpha: 0.45) ?? cs.outlineVariant,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _vehicleIconFor(vehicleType),
                  size: 20,
                  color: badgeColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(
                              AppSpacing.pillRadius,
                            ),
                          ),
                          child: Text(
                            statusLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: badgeColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            fareLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (actionLabel != null) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    actionLabel!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ] else
                Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _RideCard extends StatelessWidget {
  const _RideCard({
    required this.vehicleType,
    required this.distanceKm,
    required this.fareLkr,
    required this.isOnlinePayment,
    required this.isQr,
    required this.pickup,
    required this.dropoff,
    required this.driverNote,
    required this.action,
  });

  final String vehicleType;
  final double distanceKm;
  final int fareLkr;
  final bool isOnlinePayment;
  final bool isQr;
  final String pickup;
  final String dropoff;
  final String? driverNote;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Top row: vehicle & payment chips on left, tabular LKR fare pill on right
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      _RideChip(
                        icon: _vehicleIconFor(vehicleType),
                        label: context.l10n.vehicleDistanceChip(
                          vehicleType.toUpperCase(),
                          distanceKm.toStringAsFixed(1),
                        ),
                        bg: cs.surfaceContainerHighest,
                        fg: cs.onSurface,
                      ),
                      _RideChip(
                        icon: isOnlinePayment
                            ? Icons.credit_card_rounded
                            : isQr
                            ? Icons.qr_code_2_rounded
                            : Icons.payments_outlined,
                        label: isOnlinePayment
                            ? context.l10n.paidOnline
                            : isQr
                            ? context.l10n.qrPayment
                            : context.l10n.collectCash,
                        bg: isOnlinePayment
                            ? AppColors.onlineGreen.withValues(alpha: 0.12)
                            : AppColors.brandSecondary.withValues(alpha: 0.28),
                        fg: isOnlinePayment
                            ? AppColors.onlineGreen
                            : AppColors.onBrand,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: cs.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        context.l10n.estFareCaps,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: cs.onPrimaryContainer.withValues(alpha: 0.75),
                          fontWeight: FontWeight.w800,
                          fontSize: 9,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        LkrFormat.money(fareLkr),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: cs.onPrimaryContainer,
                          fontSize: 16,
                          height: 1.15,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            RiderFeeLine.ride(
              fareLkr: fareLkr,
              isCash: !isOnlinePayment,
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: 12),
            // Middle: vertical route spine
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.pickupGreen,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.pickupGreen.withValues(
                              alpha: 0.28,
                            ),
                            width: 2.5,
                          ),
                        ),
                      ),
                      Container(
                        width: 1.5,
                        height: 26,
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        color: cs.outlineVariant,
                      ),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.dropoffRed,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.dropoffRed.withValues(alpha: 0.28),
                            width: 2.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          context.l10n.pickupLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.pickupGreen,
                            fontWeight: FontWeight.w800,
                            fontSize: 9.5,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          pickup,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.l10n.dropoffLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.dropoffRed,
                            fontWeight: FontWeight.w800,
                            fontSize: 9.5,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          dropoff,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if ((driverNote ?? '').isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.sticky_note_2_outlined,
                    size: 14,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      driverNote!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (action != null) ...<Widget>[
              const SizedBox(height: 14),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class _RideChip extends StatelessWidget {
  const _RideChip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                fontSize: 11,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
