import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/core/widgets/rider_error_state.dart';
import 'package:mnd_rider/core/widgets/rider_skeleton.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_approval_provider.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_dashboard_provider.dart';
import 'package:mnd_rider/features/earnings/presentation/widgets/rider_cash_hold_banner.dart';
import 'package:mnd_rider/features/jobs/presentation/widgets/rider_open_jobs_section.dart';
import 'package:mnd_rider/features/orders/data/rider_orders_repository.dart';
import 'package:mnd_rider/features/orders/domain/rider_order_detail.dart';
import 'package:mnd_rider/features/orders/presentation/providers/rider_active_order_provider.dart';
import 'package:mnd_rider/features/orders/presentation/widgets/rider_order_type_badges.dart';
import 'package:mnd_rider/features/shell/presentation/providers/rider_shell_tab_provider.dart';
import 'package:mnd_rider/features/shell/presentation/widgets/rider_floating_nav_bar.dart';
import 'package:mnd_rider/features/trips/presentation/widgets/rider_passenger_rides_section.dart';

enum _JobsFilter { all, deliveries, rides }

class RiderJobsTabPage extends ConsumerStatefulWidget {
  const RiderJobsTabPage({super.key});

  static String humanStatus(BuildContext context, String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'ready_for_pickup':
      case 'ready':
        return context.l10n.statusReadyForPickup;
      case 'picked_up':
        return context.l10n.pickedUpButton;
      case 'on_the_way':
      case 'out_for_delivery':
        return context.l10n.statusOnTheWay;
      case 'delivered':
        return context.l10n.deliveredButton;
      case 'accepted':
        return context.l10n.statusAccepted;
      case 'assigned':
        return context.l10n.statusAssigned;
      default:
        return raw.replaceAll('_', ' ');
    }
  }

  @override
  ConsumerState<RiderJobsTabPage> createState() => _RiderJobsTabPageState();
}

class _RiderJobsTabPageState extends ConsumerState<RiderJobsTabPage> {
  _JobsFilter _filter = _JobsFilter.all;

  @override
  Widget build(BuildContext context) {
    final RiderDashboardState dash = ref.watch(riderDashboardProvider);
    final bool approved = ref.watch(riderIsApprovedToDriveProvider);
    final AsyncValue<List<RiderAssignedOrder>> assigned = ref.watch(
      assignedRiderOrdersProvider,
    );
    final String? activeId = ref.watch(activeRiderOrderIdProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: RefreshIndicator(
        color: cs.primary,
        onRefresh: () async {
          ref.invalidate(assignedRiderOrdersProvider);
          ref.invalidate(openRiderJobsProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverAppBar(
              pinned: true,
              floating: false,
              automaticallyImplyLeading: false,
              backgroundColor: theme.scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              titleSpacing: AppSpacing.screenPadding,
              title: Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      context.l10n.jobsTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (approved) _ReadOnlyStatusBadge(isOnline: dash.isOnline),
                ],
              ),
              actions: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: IconButton.outlined(
                    tooltip: context.l10n.tripHistoryTooltip,
                    onPressed: () => context.push(RoutePaths.history),
                    style: IconButton.styleFrom(
                      side: BorderSide(color: cs.outlineVariant),
                    ),
                    icon: const Icon(Icons.history_rounded, size: 20),
                  ),
                ),
              ],
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                4,
                AppSpacing.screenPadding,
                16 + riderFloatingNavTotalHeight(context),
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate(<Widget>[
                  // Modern segmented filter bar
                  _JobsFilterBar(
                    selected: _filter,
                    onChanged: (_JobsFilter next) {
                      setState(() => _filter = next);
                    },
                  ),
                  const SizedBox(height: 16),
                  if (!approved) ...<Widget>[
                    _NoticeBanner(
                      tone: AppColors.warningAmber,
                      title: context.l10n.approvalPending,
                      body: context.l10n.adminMustApprove,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (activeId != null) ...<Widget>[
                    ref
                        .watch(riderOrderDetailProvider(activeId))
                        .when(
                          data: (RiderOrderDetail? order) {
                            if (order == null) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _ActiveTripBanner(
                                storeName: order.storeName,
                                status: RiderJobsTabPage.humanStatus(
                                  context,
                                  order.status,
                                ),
                                reference: order.referenceForDisplay,
                                onContinue: () => context.push(
                                  '${RoutePaths.trip}/${order.id}',
                                  extra: order,
                                ),
                              ),
                            );
                          },
                          loading: () => const Padding(
                            padding: EdgeInsets.only(bottom: 16),
                            child: LinearProgressIndicator(minHeight: 2),
                          ),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                  ],
                  const RiderUnpaidRideBanner(
                    margin: EdgeInsets.only(bottom: 16),
                  ),
                  const RiderCashHoldBanner(
                    margin: EdgeInsets.only(bottom: 16),
                  ),
                  if (approved &&
                      (_filter == _JobsFilter.all ||
                          _filter == _JobsFilter.deliveries)) ...<Widget>[
                    _SectionLabel(
                      title: context.l10n.openDeliveries,
                      trailing: dash.isOnline
                          ? context.l10n.liveLabel
                          : context.l10n.offlineLabel,
                    ),
                    const SizedBox(height: 10),
                    if (!dash.isOnline)
                      _OfflineNoticeCard(
                        onOpenHome: () {
                          ref.read(riderShellTabIndexProvider.notifier).state =
                              0;
                        },
                      )
                    else
                      const RiderOpenJobsSection(),
                    const SizedBox(height: 22),
                  ],
                  if (approved &&
                      (_filter == _JobsFilter.all ||
                          _filter == _JobsFilter.rides)) ...<Widget>[
                    const RiderPassengerRidesSection(),
                    const SizedBox(height: 22),
                  ],
                  if (_filter != _JobsFilter.rides) ...<Widget>[
                    _SectionLabel(
                      title: context.l10n.myDeliveries,
                      trailingAction: TextButton(
                        onPressed: () => context.push(RoutePaths.history),
                        style: TextButton.styleFrom(
                          foregroundColor: cs.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(context.l10n.viewAllButton),
                      ),
                    ),
                    const SizedBox(height: 10),
                    assigned.when(
                      data: (List<RiderAssignedOrder> list) {
                        if (list.isEmpty) {
                          return _EmptyDeliveries(
                            isOnline: dash.isOnline,
                            approved: approved,
                          );
                        }
                        return Column(
                          children: list.map((RiderAssignedOrder o) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _AssignedOrderTile(
                                storeName: o.storeName,
                                status: RiderJobsTabPage.humanStatus(
                                  context,
                                  o.status,
                                ),
                                amount: LkrFormat.money(o.totalLkr),
                                isEmergency: o.isEmergency,
                                scheduledFor: o.scheduledFor,
                                onTap: () => context.push(
                                  '${RoutePaths.orderDetail}/${o.id}',
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                      loading: () => const RiderSkeletonList(
                        count: 2,
                        showLeading: false,
                        padding: EdgeInsets.zero,
                      ),
                      error: (Object e, _) {
                        if (!approved || isFirestorePermissionDenied(e)) {
                          return _EmptyDeliveries(
                            isOnline: dash.isOnline,
                            approved: approved,
                          );
                        }
                        return RiderErrorState(
                          message: userFacingError(
                            e,
                            fallback: context.l10n.couldNotLoadDeliveries,
                          ),
                          onRetry: () =>
                              ref.invalidate(assignedRiderOrdersProvider),
                        );
                      },
                    ),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyStatusBadge extends StatelessWidget {
  const _ReadOnlyStatusBadge({required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    final Color tone = isOnline ? AppColors.onlineGreen : AppColors.offlineGrey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            isOnline ? context.l10n.onlineLabel : context.l10n.offlineLabel,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tone,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _JobsFilterBar extends StatelessWidget {
  const _JobsFilterBar({required this.selected, required this.onChanged});

  final _JobsFilter selected;
  final ValueChanged<_JobsFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: _JobsFilter.values.map((_JobsFilter item) {
            final bool isSelected = item == selected;
            final String label = switch (item) {
              _JobsFilter.all => context.l10n.filterAllJobs,
              _JobsFilter.deliveries => context.l10n.filterDeliveries,
              _JobsFilter.rides => context.l10n.filterPassengerRides,
            };
            return Expanded(
              child: Material(
                color: isSelected
                    ? (dark ? cs.primary : AppColors.onBrand)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => onChanged(item),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: isSelected
                            ? (dark ? AppColors.onBrand : Colors.white)
                            : cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _OfflineNoticeCard extends StatelessWidget {
  const _OfflineNoticeCard({required this.onOpenHome});

  final VoidCallback onOpenHome;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.explore_outlined,
                color: cs.onSurfaceVariant,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.l10n.youAreOffline,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.l10n.goOnlineForOffers,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onOpenHome,
              style: TextButton.styleFrom(
                foregroundColor: cs.primary,
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
              child: Text(context.l10n.homeArrowButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    this.trailing,
    this.trailingAction,
  });

  final String title;
  final String? trailing;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
              color: cs.onSurface,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ?trailingAction,
      ],
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.tone,
    required this.title,
    required this.body,
  });

  final Color tone;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveTripBanner extends StatelessWidget {
  const _ActiveTripBanner({
    required this.storeName,
    required this.status,
    required this.reference,
    required this.onContinue,
  });

  final String storeName;
  final String status;
  final String reference;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.onBrand,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.brandPrimary.withValues(alpha: 0.35),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onContinue,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.brandSecondary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              context.l10n.activeDeliveryCaps,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.brandSecondary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        storeName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$status${reference != '—' ? ' · $reference' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedOnNavy,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brandPrimary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        context.l10n.continueButton,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.onBrand,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AppColors.onBrand,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AssignedOrderTile extends StatelessWidget {
  const _AssignedOrderTile({
    required this.storeName,
    required this.status,
    required this.amount,
    required this.onTap,
    this.isEmergency = false,
    this.scheduledFor,
  });

  final String storeName;
  final String status;
  final String amount;
  final VoidCallback onTap;
  final bool isEmergency;
  final DateTime? scheduledFor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  color: cs.onPrimaryContainer,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      storeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      status,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isEmergency || scheduledFor != null) ...<Widget>[
                      const SizedBox(height: 6),
                      RiderOrderTypeBadges(
                        isEmergency: isEmergency,
                        scheduledFor: scheduledFor,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    amount,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyDeliveries extends StatelessWidget {
  const _EmptyDeliveries({required this.isOnline, required this.approved});

  final bool isOnline;
  final bool approved;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final String body = !approved
        ? context.l10n.assignedAfterApproval
        : isOnline
        ? context.l10n.acceptedJobsAppearHere
        : context.l10n.goOnlineToClaim;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Text(
        body,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w500,
          height: 1.4,
        ),
      ),
    );
  }
}
