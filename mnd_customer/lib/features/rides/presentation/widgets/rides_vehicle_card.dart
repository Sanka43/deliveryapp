import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/rides_vehicle_icon.dart';

/// Full-width vehicle row — icon · name + ETA/seats · fare (easy to compare
/// in a vertical list, nothing gets truncated).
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

  /// Height of one vehicle row.
  static const double rowHeight = 68;

  @override
  Widget build(BuildContext context) {
    const Color accent = RidesColors.accent;
    const Color ink = RidesColors.ink;
    const Color muted = RidesColors.muted;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final BorderRadius radius = BorderRadius.circular(18);

    return Semantics(
      button: true,
      selected: selected,
      label: '${type.label}, $etaMinutes minutes, $fareLkr rupees, '
          '${type.capacity} seats',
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
            height: rowHeight,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected ? RidesColors.accentSoft : Colors.white,
              borderRadius: radius,
              border: Border.all(
                color: selected ? accent : RidesColors.hairline,
                width: selected ? 2 : 1.2,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white
                        : accent.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: RidesVehicleIcon(type: type, size: 30, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              type.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                                color: ink,
                              ),
                            ),
                          ),
                          if (isNew) ...<Widget>[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'NEW',
                                style: textTheme.labelSmall?.copyWith(
                                  color: RidesColors.onAccent,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: muted,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '$etaMinutes min',
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: muted,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${type.capacity}',
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  fareConfirmed ? 'LKR $fareLkr' : '~ LKR $fareLkr',
                  maxLines: 1,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                    color: selected
                        ? RidesColors.accentDark
                        : (fareConfirmed ? ink : muted),
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? accent : Colors.transparent,
                    border: Border.all(
                      color: selected ? accent : RidesColors.hairline,
                      width: 2,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: RidesColors.onAccent,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
