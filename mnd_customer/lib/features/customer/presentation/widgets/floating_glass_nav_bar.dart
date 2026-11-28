import 'package:flutter/material.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_pressable.dart';
import 'package:mnd_delivery_app/l10n/generated/app_localizations.dart';

/// Destinations of the customer bottom bar, left → right.
///
/// [rides] is the raised centre action (primary service). [jobs] and [rides]
/// open full-screen flows; the rest are tabs of the customer shell.
enum CustomerNavDestination { home, jobs, rides, orders, account }

/// Bottom navigation — docked white bar with a raised centre "Rides" action.
///
/// 5 buttons: Home · Jobs · Rides (centre) · Orders · Account.
/// Notifications intentionally live in the Home header, not in this bar.
class FloatingGlassNavBar extends StatelessWidget {
  const FloatingGlassNavBar({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// Currently active tab, or `null` when none of the bar's tabs is active.
  final CustomerNavDestination? selected;
  final ValueChanged<CustomerNavDestination> onSelected;

  static const double barHeight = 62;

  /// How far the raised centre button pokes above the bar.
  static const double centerOverhang = 18;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double bottom = MediaQuery.paddingOf(context).bottom;

    Widget tab(
      CustomerNavDestination d,
      IconData icon,
      IconData selectedIcon,
      String label,
    ) {
      return Expanded(
        child: _NavTab(
          icon: icon,
          selectedIcon: selectedIcon,
          label: label,
          selected: selected == d,
          onTap: () => onSelected(d),
        ),
      );
    }

    return SizedBox(
      height: barHeight + bottom + centerOverhang,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: <Widget>[
          // Docked bar surface.
          Container(
            height: barHeight + bottom,
            padding: EdgeInsets.only(bottom: bottom),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              border: Border(
                top: BorderSide(
                  color: Colors.black.withValues(alpha: 0.05),
                ),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 24,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            child: Row(
              children: <Widget>[
                tab(
                  CustomerNavDestination.home,
                  Icons.home_outlined,
                  Icons.home_rounded,
                  l10n.navHome,
                ),
                tab(
                  CustomerNavDestination.jobs,
                  Icons.work_outline_rounded,
                  Icons.work_rounded,
                  l10n.navJobs,
                ),
                // Space reserved for the raised Rides button.
                const Expanded(child: SizedBox.shrink()),
                tab(
                  CustomerNavDestination.orders,
                  Icons.receipt_long_outlined,
                  Icons.receipt_long_rounded,
                  l10n.navOrders,
                ),
                tab(
                  CustomerNavDestination.account,
                  Icons.settings_outlined,
                  Icons.settings_rounded,
                  l10n.navSettings,
                ),
              ],
            ),
          ),
          // Raised centre action + its label.
          Positioned(
            bottom: bottom + 6,
            child: _CenterAction(
              label: l10n.navRides,
              onTap: () => onSelected(CustomerNavDestination.rides),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color =
        selected ? AppColors.brandPrimaryDark : AppColors.textSecondary;
    return MndPressable(
      onTap: onTap,
      scale: 0.94,
      child: SizedBox(
        height: FloatingGlassNavBar.barHeight,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 36,
              height: 30,
              alignment: Alignment.center,
              child: Icon(selected ? selectedIcon : icon, size: 24, color: color),
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontSize: 11,
                      height: 1.1,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterAction extends StatelessWidget {
  const _CenterAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MndPressable(
      onTap: onTap,
      scale: 0.94,
      child: SizedBox(
        width: 76,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    AppColors.brandPrimaryLight,
                    AppColors.brandPrimary,
                  ],
                ),
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.brandPrimary.withValues(alpha: 0.45),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.local_taxi_rounded,
                size: 26,
                color: AppColors.onBrand,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.brandPrimaryDark,
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom inset reserved for the nav bar (incl. raised button + safe area).
double floatingNavTotalHeight(BuildContext context) {
  return FloatingGlassNavBar.barHeight +
      FloatingGlassNavBar.centerOverhang +
      MediaQuery.paddingOf(context).bottom +
      8;
}
