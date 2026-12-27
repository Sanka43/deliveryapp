import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/core/widgets/rider_skeleton.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/delivery_requests/domain/rider_delivery_request.dart';
import 'package:mnd_rider/features/delivery_requests/presentation/providers/rider_delivery_requests_provider.dart';
import 'package:mnd_rider/features/delivery_requests/presentation/providers/rider_order_accept_provider.dart';
import 'package:mnd_rider/features/orders/presentation/providers/rider_active_order_provider.dart';
import 'package:mnd_rider/features/orders/presentation/widgets/rider_order_type_badges.dart';

/// Manual claim list for the Jobs tab (visible only while online).
class RiderOpenJobsSection extends ConsumerStatefulWidget {
  const RiderOpenJobsSection({super.key});

  @override
  ConsumerState<RiderOpenJobsSection> createState() =>
      _RiderOpenJobsSectionState();
}

class _RiderOpenJobsSectionState extends ConsumerState<RiderOpenJobsSection> {
  String? _acceptingId;

  Future<void> _accept(RiderDeliveryRequest request) async {
    if (_acceptingId != null) {
      return;
    }
    setState(() => _acceptingId = request.orderId);

    final RiderOrderAcceptResult result = await ref.read(
      riderOrderAcceptProvider,
    )(request);

    if (!mounted) {
      return;
    }
    setState(() => _acceptingId = null);

    if (!result.isSuccess) {
      showRiderSnackBar(
        context,
        result.error ?? context.l10n.couldNotAcceptOrder,
      );
      return;
    }
    final String tripId = result.tripOrderId ?? request.orderId;
    if (tripId.isNotEmpty) {
      context.push('${RoutePaths.trip}/$tripId', extra: result.order);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<RiderDeliveryRequest>> asyncJobs = ref.watch(
      openDeliveryRequestsProvider,
    );
    final bool hasActiveDelivery = ref.watch(riderIsBusyProvider);

    return asyncJobs.when(
      loading: () => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: _OpenJobCardSkeleton(),
          ),
          _OpenJobCardSkeleton(),
        ],
      ),
      error: (Object e, _) => _EmptyAvailable(
        title: context.l10n.couldNotLoadJobs,
        body: userFacingError(e),
        onRetry: () => ref.invalidate(rawOpenDeliveryRequestsProvider),
      ),
      data: (List<RiderDeliveryRequest> jobs) {
        if (jobs.isEmpty) {
          return _EmptyAvailable(
            title: context.l10n.noOpenJobsNearby,
            body: context.l10n.stayOnlineForOffers,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: jobs.map((RiderDeliveryRequest job) {
            final bool acceptingThis = _acceptingId == job.orderId;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OpenJobCard(
                job: job,
                busy: acceptingThis,
                blocked: hasActiveDelivery || _acceptingId != null,
                blockedReason: hasActiveDelivery
                    ? context.l10n.finishCurrentDeliveryFirst
                    : null,
                onAccept: () => _accept(job),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _EmptyAvailable extends StatelessWidget {
  const _EmptyAvailable({
    required this.title,
    required this.body,
    this.onRetry,
  });

  final String title;
  final String body;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 22),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        children: <Widget>[
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          if (onRetry != null) ...<Widget>[
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(context.l10n.tryAgainButton),
            ),
          ],
        ],
      ),
    );
  }
}

/// Loading placeholder matching [_OpenJobCard]'s shape so the list doesn't
/// jump when real cards replace it.
class _OpenJobCardSkeleton extends StatelessWidget {
  const _OpenJobCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    RiderSkeletonBox(width: 130, height: 22),
                    SizedBox(height: 8),
                    RiderSkeletonBox(width: 160, height: 18),
                  ],
                ),
              ),
              SizedBox(width: 12),
              RiderSkeletonBox(width: 92, height: 40),
            ],
          ),
          SizedBox(height: 14),
          RiderSkeletonBox(
            width: double.infinity,
            height: 76,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          SizedBox(height: 14),
          RiderSkeletonBox(
            width: double.infinity,
            height: AppSpacing.touchMin,
            borderRadius: BorderRadius.all(
              Radius.circular(AppSpacing.buttonRadius),
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenJobCard extends StatelessWidget {
  const _OpenJobCard({
    required this.job,
    required this.busy,
    required this.blocked,
    required this.onAccept,
    this.blockedReason,
  });

  final RiderDeliveryRequest job;
  final bool busy;
  final bool blocked;
  final String? blockedReason;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final String payout = job.feeAfterTrip
        ? context.l10n.offerFeeAfterTrip
        : LkrFormat.money(job.estimatedEarningsLkr);
    final String acceptLabel = blockedReason ?? context.l10n.claimJobButton;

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
            // Top row: type/distance chips + vendor name on left, tabular LKR payout pill on right
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          _MetaChip(
                            icon: Icons.near_me_outlined,
                            label:
                                '${job.deliveryType.label} · ${job.distanceToPickupLabel}',
                            bg: cs.surfaceContainerHighest,
                            fg: cs.onSurfaceVariant,
                          ),
                          if (job.productsPaid)
                            _MetaChip(
                              icon: Icons.verified_outlined,
                              label: context.l10n.statusPaid,
                              bg: AppColors.onlineGreen.withValues(alpha: 0.12),
                              fg: AppColors.onlineGreen,
                            ),
                          if (job.isEmergency || job.scheduledFor != null)
                            RiderOrderTypeBadges(
                              isEmergency: job.isEmergency,
                              scheduledFor: job.scheduledFor,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        job.vendorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                          letterSpacing: -0.2,
                          height: 1.15,
                        ),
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
                      if (!job.feeAfterTrip)
                        Text(
                          context.l10n.payoutCaps,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onPrimaryContainer.withValues(
                              alpha: 0.75,
                            ),
                            fontWeight: FontWeight.w800,
                            fontSize: 9,
                            letterSpacing: 0.5,
                          ),
                        ),
                      Text(
                        payout,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: cs.onPrimaryContainer,
                          letterSpacing: -0.3,
                          height: 1.15,
                          fontSize: job.feeAfterTrip ? 12.5 : 16,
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
            const SizedBox(height: 12),
            // Middle: vertical route spine
            _RouteStrip(
              pickup: job.pickupAddress,
              dropoff: job.customerAddress,
              routeLabel: job.routeKmLabel,
            ),
            ...<Widget>[
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 14,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      job.itemCount > 0
                          ? context.l10n.orderItemsSummary(job.itemCount)
                          : context.l10n.orderItemsFallback,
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
            const SizedBox(height: 10),
            // Bottom: full-width 44dp Brum Orange Claim Job CTA
            RiderPrimaryCta(
              label: acceptLabel,
              icon: blocked ? null : Icons.bolt_rounded,
              height: 44,
              color: cs.primary,
              foregroundColor: cs.onPrimary,
              busy: busy,
              onPressed: blocked ? null : onAccept,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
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
          Icon(icon, size: 12, color: fg),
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

class _RouteStrip extends StatelessWidget {
  const _RouteStrip({
    required this.pickup,
    required this.dropoff,
    required this.routeLabel,
  });

  final String pickup;
  final String dropoff;
  final String routeLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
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
                    color: AppColors.pickupGreen.withValues(alpha: 0.28),
                    width: 2.5,
                  ),
                ),
              ),
              Container(
                width: 1.5,
                height: 28,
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
                  context.l10n.pickupCaps,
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
                  context.l10n.dropoffCaps,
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
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Text(
              routeLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onSurface,
                fontWeight: FontWeight.w700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
