import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_home_stats_provider.dart';
import 'package:mnd_rider/features/shell/presentation/providers/rider_shell_tab_provider.dart';
import 'package:mnd_rider/features/subscription/domain/rider_active_plan.dart';
import 'package:mnd_rider/features/subscription/presentation/providers/rider_active_plan_provider.dart';
import 'package:mnd_rider/features/subscription/presentation/providers/rider_fee_provider.dart';

/// Unified Driver Command Sheet docked at the bottom of the Home map.
///
/// Houses the app's single primary Go Online / Go Offline control, compact
/// Active/Done/Open KPI pills, and integrated pass status without stacked boxes.
class RiderHomeStatsPanel extends ConsumerWidget {
  const RiderHomeStatsPanel({
    super.key,
    required this.stats,
    required this.isOnline,
    this.onOnlineChanged,
  });

  final RiderHomeStats stats;
  final bool isOnline;
  final ValueChanged<bool>? onOnlineChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    final RiderActivePlan? activePlan = ref
        .watch(riderActivePlanStreamProvider)
        .valueOrNull;
    final bool hasActivePlan = activePlan?.isActive ?? false;
    final bool hasOpen = stats.openJobsCount > 0;

    void openJobsTab() {
      ref.read(riderShellTabIndexProvider.notifier).state = 1;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface.withValues(alpha: dark ? 0.96 : 0.99),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isOnline
              ? AppColors.onlineGreen.withValues(alpha: 0.45)
              : cs.outlineVariant,
          width: isOnline ? 1.5 : 1,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.42 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(30),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Status headline + inline Pass pill
              Row(
                children: <Widget>[
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: isOnline
                          ? AppColors.onlineGreen
                          : AppColors.offlineGrey,
                      shape: BoxShape.circle,
                      boxShadow: isOnline
                          ? <BoxShadow>[
                              BoxShadow(
                                color: AppColors.onlineGreen.withValues(
                                  alpha: 0.45,
                                ),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isOnline
                          ? (hasOpen
                                ? context.l10n.openJobsNearby(
                                    stats.openJobsCount,
                                  )
                                : context.l10n.searchingForOffers)
                          : context.l10n.youAreOfflineShort,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  // Without a plan the pay-per-ride strip below links to plans.
                  if (hasActivePlan) ...<Widget>[
                    const SizedBox(width: 8),
                    _PassChip(
                      activePlan: activePlan!,
                      onTap: () => context.push(RoutePaths.riderPlans),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              // 3 KPI tiles
              Row(
                children: <Widget>[
                  Expanded(
                    child: _KpiPill(
                      value: stats.activeOrderCount,
                      label: context.l10n.activeBadge,
                      accent: stats.activeOrderCount > 0
                          ? AppColors.onlineGreen
                          : null,
                      onTap: stats.activeOrderCount > 0 ? openJobsTab : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _KpiPill(
                      value: stats.completedToday,
                      label: context.l10n.kpiDone,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _KpiPill(
                      value: stats.openJobsCount,
                      label: context.l10n.kpiOpen,
                      accent: hasOpen ? cs.primary : null,
                      onTap: openJobsTab,
                    ),
                  ),
                ],
              ),
              if (!hasActivePlan) ...<Widget>[
                const SizedBox(height: 10),
                _PayPerRideStrip(
                  rates: ref.watch(riderFeeRatesProvider).valueOrNull?.summary,
                  onTap: () => context.push(RoutePaths.riderPlans),
                ),
              ],
              const SizedBox(height: 14),
              // Single hero Go Online / Go Offline control
              _HeroOnlineButton(
                isOnline: isOnline,
                onPressed: onOnlineChanged == null
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        onOnlineChanged!(!isOnline);
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PassChip extends StatelessWidget {
  const _PassChip({required this.activePlan, required this.onTap});

  final RiderActivePlan activePlan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isTrial = activePlan.isFreeTrial;

    final Color bg;
    final Color fg;
    final IconData icon;
    final String label;

    if (isTrial) {
      bg = AppColors.brandPrimary.withValues(alpha: 0.14);
      fg = AppColors.brandPrimaryDark;
      icon = Icons.card_giftcard_rounded;
      label = context.l10n.trialRemaining(activePlan.remainingLabel);
    } else {
      bg = AppColors.onlineGreen.withValues(alpha: 0.14);
      fg = AppColors.onlineGreen;
      icon = Icons.verified_rounded;
      label = activePlan.remainingLabel;
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiPill extends StatelessWidget {
  const _KpiPill({
    required this.value,
    required this.label,
    this.accent,
    this.onTap,
  });

  final int value;
  final String label;
  final Color? accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    final Widget content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: accent != null
            ? accent!.withValues(alpha: 0.1)
            : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent != null
              ? accent!.withValues(alpha: 0.35)
              : cs.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '$value',
            style: theme.textTheme.titleMedium?.copyWith(
              color: accent ?? cs.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 22,
              height: 1,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return content;
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: content,
    );
  }
}

/// Riders without a plan pay per job; the plan is an optional way out of it.
class _PayPerRideStrip extends StatelessWidget {
  const _PayPerRideStrip({required this.rates, required this.onTap});

  /// Null until the rates load.
  final String? rates;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Material(
      color: cs.primaryContainer,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 17,
                  color: AppColors.onBrand,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  rates ?? context.l10n.payPerRide,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                context.l10n.plansArrow,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroOnlineButton extends StatelessWidget {
  const _HeroOnlineButton({required this.isOnline, required this.onPressed});

  final bool isOnline;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    if (isOnline) {
      return Material(
        color: AppColors.onlineGreen,
        borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Color(0xFFBBF7D0),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.l10n.onlineAcceptingOffers,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.pillRadius,
                      ),
                    ),
                    child: Text(
                      context.l10n.goOfflineButton,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.onlineGreen,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 56,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandPrimary,
          foregroundColor: AppColors.onBrand,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
          ),
          textStyle: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            letterSpacing: 0.4,
          ),
        ),
        icon: const Icon(Icons.power_settings_new_rounded, size: 22),
        label: Text(context.l10n.goOnlineCaps),
      ),
    );
  }
}
