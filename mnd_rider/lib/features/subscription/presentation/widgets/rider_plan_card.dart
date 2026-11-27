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
      1 => '24 Hours • Unlimited jobs',
      7 => '1 Week • Unlimited jobs',
      14 => '2 Weeks • Unlimited jobs',
      30 => '1 Month • Unlimited jobs',
      _ => '${plan.durationDays} Days • Unlimited jobs',
    };

    // Calculate savings percentage relative to the 1-day rate if not already provided
    final String? savingsBadge = isBestValue
        ? 'SAVE 58%'
        : plan.durationDays == 14
            ? 'SAVE 50%'
            : isPopular
                ? 'SAVE 43%'
                : null;

    final Color borderColor = isCurrentPlan
        ? AppColors.successGreen
        : isSelected
            ? AppColors.primaryBlue
            : cs.outlineVariant.withValues(alpha: 0.55);

    final Color cardBg = isCurrentPlan
        ? AppColors.successGreen.withValues(alpha: 0.05)
        : isSelected
            ? AppColors.primaryBlue.withValues(alpha: 0.04)
            : cs.surface;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor,
          width: (isSelected || isCurrentPlan) ? 2.0 : 1.0,
        ),
        boxShadow: <BoxShadow>[
          if (isSelected)
            BoxShadow(
              color: AppColors.primaryBlue.withValues(alpha: 0.10),
              blurRadius: 14,
              offset: const Offset(0, 4),
            )
          else
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: (!isEnabled || isLoading) ? null : onSelect,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: <Widget>[
                // Custom Selection Radio / Active Indicator
                _buildRadioIndicator(context),

                const SizedBox(width: 14),

                // Plan info (Duration, per-day rate, and badges)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            plan.displayName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              letterSpacing: -0.2,
                            ),
                          ),
                          if (isBestValue) ...<Widget>[
                            const SizedBox(width: 8),
                            _buildPill(
                              label: 'BEST VALUE',
                              bg: const Color(0xFF0F172A),
                              fg: Colors.white,
                              icon: Icons.star_rounded,
                            ),
                          ] else if (isPopular) ...<Widget>[
                            const SizedBox(width: 8),
                            _buildPill(
                              label: 'POPULAR',
                              bg: AppColors.primaryBlue.withValues(alpha: 0.12),
                              fg: AppColors.primaryBlue,
                              icon: Icons.local_fire_department_rounded,
                            ),
                          ] else if (isCurrentPlan) ...<Widget>[
                            const SizedBox(width: 8),
                            _buildPill(
                              label: 'ACTIVE',
                              bg: AppColors.successGreen.withValues(alpha: 0.14),
                              fg: AppColors.successGreen,
                              icon: Icons.check_circle_rounded,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        perDayLkr != null
                            ? 'Rs. $perDayLkr / day · $durationSub'
                            : durationSub,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // Price and optional savings tag
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      LkrFormat.money(plan.priceLkr),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: isSelected ? AppColors.primaryBlue : cs.onSurface,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (savingsBadge != null && !isCurrentPlan) ...<Widget>[
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.successGreen.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          savingsBadge,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.successGreen,
                            fontWeight: FontWeight.w800,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRadioIndicator(BuildContext context) {
    if (isCurrentPlan) {
      return Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: AppColors.successGreen,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
      );
    }

    if (isSelected) {
      return Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          color: AppColors.primaryBlue,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
      );
    }

    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.8),
          width: 1.6,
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
