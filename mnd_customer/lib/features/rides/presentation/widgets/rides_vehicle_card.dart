import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/rides_vehicle_icon.dart';

/// Compact vehicle card for the horizontal "Choose a ride" strip:
/// icon · name · fare · ETA. 112×124 so the next card peeks in.
class RidesVehicleCard extends StatelessWidget {
  const RidesVehicleCard({
    super.key,
    required this.type,
    required this.etaMinutes,
    required this.fareLkr,
    required this.selected,
    required this.onTap,
    this.isNew = false,
    this.fareConfirmed = true,
  });

  final RideVehicleType type;
  final int etaMinutes;
  final int fareLkr;
  final bool selected;
  final bool isNew;

  /// False while server quote is still loading — shows estimate prefix.
  final bool fareConfirmed;
  final VoidCallback onTap;

  static const double width = 112;
  static const double height = 124;

  @override
  Widget build(BuildContext context) {
    const Color accent = RidesColors.accent;
    const Color ink = RidesColors.ink;
    const Color muted = RidesColors.muted;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final BorderRadius radius = BorderRadius.circular(16);

    return Semantics(
      button: true,
      selected: selected,
      label: '${type.label}, $etaMinutes minutes, $fareLkr rupees, '
          '${type.capacity} seats',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: width,
            height: height,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected ? RidesColors.accentSoft : Colors.white,
              borderRadius: radius,
              border: Border.all(
                color: selected ? accent : RidesColors.hairline,
                width: selected ? 2 : 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    RidesVehicleIcon(type: type, size: 40, color: accent),
                    const Spacer(),
                    if (isNew)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'NEW',
                          style: textTheme.labelSmall?.copyWith(
                            color: RidesColors.onAccent,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  type.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ink,
                    height: 1.15,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    fareConfirmed ? 'LKR $fareLkr' : '~ LKR $fareLkr',
                    maxLines: 1,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.2,
                      height: 1.2,
                      color: selected
                          ? RidesColors.accentDark
                          : (fareConfirmed ? ink : muted),
                    ),
                  ),
                ),
                Text(
                  '$etaMinutes min · ${type.capacity} seats',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: muted,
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
