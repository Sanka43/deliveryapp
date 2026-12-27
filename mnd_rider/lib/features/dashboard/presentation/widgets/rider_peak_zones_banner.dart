import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_peak_zones_provider.dart';

/// "🔥 Busy near you" hint on the home map. Hidden when there are no fresh
/// peak cells nearby. [onTap] lets the page pan the map to the zone.
class RiderPeakZonesBanner extends ConsumerWidget {
  const RiderPeakZonesBanner({
    super.key,
    required this.isOnline,
    this.onTap,
    this.margin = EdgeInsets.zero,
  });

  final bool isOnline;
  final ValueChanged<RiderPeakZone>? onTap;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<RiderPeakZone> zones =
        ref.watch(riderPeakZonesProvider).valueOrNull ??
        const <RiderPeakZone>[];
    if (zones.isEmpty) return const SizedBox.shrink();
    final RiderPeakZone top = zones.first;
    final String area = top.label?.trim().isNotEmpty == true
        ? top.label!.trim()
        : context.l10n.nearbyAreaFallback;
    final String more = zones.length > 1
        ? context.l10n.moreZones('${zones.length - 1}')
        : '';
    final String km = top.distanceKm.toStringAsFixed(1);
    final ColorScheme cs = Theme.of(context).colorScheme;

    return Padding(
      padding: margin,
      child: Material(
        color: Colors.deepOrange.shade600,
        borderRadius: BorderRadius.circular(14),
        elevation: 3,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap == null ? null : () => onTap!(top),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                const Text('🔥', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        context.l10n.peakZoneBusy(area),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        isOnline
                            ? context.l10n.kmAwayMore(km, more)
                            : context.l10n.kmAwayMoreGoOnline(km, more),
                        style: TextStyle(
                          color: cs.onPrimary.withValues(alpha: 0.9),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
