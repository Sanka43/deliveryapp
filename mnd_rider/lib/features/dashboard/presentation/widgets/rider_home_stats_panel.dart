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
    final RiderActivePlan? activePlan =
        ref.watch(riderActivePlanStreamProvider).valueOrNull;
    final bool hasActivePlan = activePlan?.isActive ?? false;
    final bool hasOpen = stats.openJobsCount > 0;

    void openJobsTab() {
      ref.read(riderShellTabIndexProvider.notifier).state = 1;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface.withValues(alpha: dark ? 0.96 : 0.99),
        borderRadius: BorderRadius.circular(AppSpacing.sheetRadius),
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
        borderRadius: BorderRadius.circular(AppSpacing.sheetRadius),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Subtle sheet handle
              Center(
                child: Container(
                  width: 32,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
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
                              ? '${openJobsLabel(stats.openJobsCount)} nearby'
                              : 'Searching for offers')
                          : 'You\'re offline',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _PassChip(
                    activePlan: activePlan,
                    onTap: () => context.push(RoutePaths.riderPlans),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 3 compact KPI pills
              Row(
                children: <Widget>[
                  Expanded(
                    child: _KpiPill(
                      value: stats.activeOrderCount,
                      label: 'Active',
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
                      label: 'Done',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _KpiPill(
                      value: stats.openJobsCount,
                      label: 'Open',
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
              const SizedBox(height: 10),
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

  static String openJobsLabel(int count) =>
      count == 1 ? '1 open job' : '$count open jobs';
}

class _PassChip extends StatelessWidget {
  const _PassChip({
    required this.activePlan,
    required this.onTap,
  });

  final RiderActivePlan? activePlan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool hasActive = activePlan?.isActive ?? false;
    final bool isTrial = activePlan?.isFreeTrial ?? false;

    final Color bg;
    final Color fg;
    final IconData icon;
    final String label;

    if (!hasActive || activePlan == null) {
      bg = AppColors.onBrand;
      fg = AppColors.brandSecondary;
      icon = Icons.bolt_rounded;
      label = 'Pay per ride';
    } else if (isTrial) {
      bg = AppColors.brandPrimary.withValues(alpha: 0.14);
      fg = AppColors.brandPrimaryDark;
      icon = Icons.card_giftcard_rounded;
      label = 'Trial · ${activePlan!.remainingLabel}';
    } else {
      bg = AppColors.onlineGreen.withValues(alpha: 0.14);
      fg = AppColors.onlineGreen;
      icon = Icons.verified_rounded;
      label = activePlan!.remainingLabel;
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent != null
              ? accent!.withValues(alpha: 0.35)
              : cs.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            '$value',
            style: theme.textTheme.titleMedium?.copyWith(
              color: accent ?? cs.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 17,
              height: 1,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
              ),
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
      borderRadius: BorderRadius.circular(14),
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
    return Material(
      color: AppColors.onBrand,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 17,
                  color: AppColors.brandSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  rates ?? 'Pay per ride',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Plans →',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.brandSecondary,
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
  const _HeroOnlineButton({
    required this.isOnline,
    required this.onPressed,
  });

  final bool isOnline;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    if (isOnline) {
      return Material(
        color: AppColors.onlineGreen,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 46,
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
                      'ONLINE · Accepting offers',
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
                      borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    ),
                    child: Text(
                      'Go Offline',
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
      height: 46,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandPrimary,
          foregroundColor: AppColors.onBrand,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            letterSpacing: 0.4,
          ),
        ),
        icon: const Icon(Icons.power_settings_new_rounded, size: 20),
        label: const Text('GO ONLINE'),
      ),
    );
  }
}
