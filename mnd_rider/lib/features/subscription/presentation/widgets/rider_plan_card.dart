import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/features/subscription/domain/rider_plan.dart';

class RiderPlanCard extends StatelessWidget {
  const RiderPlanCard({
    super.key,
    required this.plan,
    required this.isSelected,
    required this.isCurrentPlan,
    this.isLoading = false,
    required this.onSelect,
    this.isEnabled = true,
  });

  final RiderPlan plan;
  final bool isSelected;
  final bool isCurrentPlan;
  final bool isLoading;
  final VoidCallback onSelect;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    final bool isBestValue = plan.durationDays == 30;
    final bool isPopular = plan.durationDays == 7;

    final int? perDayLkr = plan.durationDays > 1
        ? (plan.priceLkr / plan.durationDays).round()
        : null;

    // Friendly duration label
    final String durationSub = switch (plan.durationDays) {
      1 => context.l10n.duration24h,
      7 => context.l10n.duration1w,
      14 => context.l10n.duration2w,
      30 => context.l10n.duration1m,
      _ => context.l10n.durationDays('${plan.durationDays}'),
    };

    // Calculate savings percentage relative to the 1-day rate if not already provided
    final String? savingsBadge = isBestValue
        ? context.l10n.savePercent('58')
        : plan.durationDays == 14
        ? context.l10n.savePercent('50')
        : isPopular
        ? context.l10n.savePercent('43')
        : null;

    final Color borderColor = isCurrentPlan
        ? AppColors.successGreen
        : isSelected
        ? cs.primary
        : cs.outlineVariant.withValues(alpha: 0.7);

    final Color cardBg = isCurrentPlan
        ? AppColors.successGreen.withValues(alpha: 0.06)
        : isSelected
        ? cs.primary.withValues(alpha: 0.06)
        : cs.surface;

    final String durationTag = '${plan.durationDays}D';

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor,
          width: (isSelected || isCurrentPlan) ? 1.8 : 1.0,
        ),
        boxShadow: <BoxShadow>[
          if (isSelected)
            BoxShadow(
              color: cs.primary.withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: (!isEnabled || isLoading) ? null : onSelect,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: <Widget>[
                // Crisp left duration badge
                _DurationBadge(
                  label: durationTag,
                  isSelected: isSelected,
                  isCurrentPlan: isCurrentPlan,
                ),

                const SizedBox(width: 10),

                // Plan info (Name, badges, and duration subtitle)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            plan.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              letterSpacing: -0.2,
                            ),
                          ),
                          if (isBestValue)
                            _buildPill(
                              label: context.l10n.bestValueBadge,
                              bg: AppColors.onBrand,
                              fg: AppColors.brandSecondary,
                              icon: Icons.star_rounded,
                            )
                          else if (isPopular)
                            _buildPill(
                              label: context.l10n.popularBadge,
                              bg: cs.primaryContainer,
                              fg: cs.onPrimaryContainer,
                              icon: Icons.local_fire_department_rounded,
                            )
                          else if (isCurrentPlan)
                            _buildPill(
                              label: context.l10n.activeCaps,
                              bg: AppColors.successGreen.withValues(
                                alpha: 0.14,
                              ),
                              fg: AppColors.successGreen,
                              icon: Icons.check_circle_rounded,
                            ),
                          if (savingsBadge != null && !isCurrentPlan)
                            _buildPill(
                              label: savingsBadge,
                              bg: AppColors.successGreen.withValues(
                                alpha: 0.12,
                              ),
                              fg: AppColors.successGreen,
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        durationSub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Right-aligned tabular LKR price + per-day subtitle
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      LkrFormat.money(plan.priceLkr),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: isSelected
                            ? (theme.brightness == Brightness.dark
                                  ? cs.primary
                                  : AppColors.brandPrimaryDark)
                            : cs.onSurface,
                        letterSpacing: -0.3,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      perDayLkr != null
                          ? context.l10n.perDayPrice(LkrFormat.money(perDayLkr))
                          : context.l10n.pass24h,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPill({
    required String label,
    required Color bg,
    required Color fg,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _DurationBadge extends StatelessWidget {
  const _DurationBadge({
    required this.label,
    required this.isSelected,
    required this.isCurrentPlan,
  });

  final String label;
  final bool isSelected;
  final bool isCurrentPlan;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Color bg = isCurrentPlan
        ? AppColors.successGreen
        : isSelected
        ? cs.primary
        : cs.surfaceContainerHighest;
    final Color fg = isCurrentPlan
        ? Colors.white
        : isSelected
        ? cs.onPrimary
        : cs.onSurface;

    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: fg,
          fontWeight: FontWeight.w900,
          fontSize: 13,
          letterSpacing: -0.2,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
