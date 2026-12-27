import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/features/earnings/domain/rider_delivery_stats.dart';

class RiderEarningsStatsGrid extends StatelessWidget {
  const RiderEarningsStatsGrid({
    super.key,
    required this.stats,
    required this.weekGrowthPercent,
  });

  final RiderDeliveryStats stats;
  final double weekGrowthPercent;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 520;
        final int crossAxisCount = wide ? 4 : 2;
        final List<Widget> tiles = <Widget>[
          _StatTile(
            icon: Icons.local_shipping_outlined,
            label: context.l10n.todayLabel,
            value: '${stats.todayDeliveries}',
            caption: context.l10n.statCaptionDeliveries,
          ),
          _StatTile(
            icon: Icons.calendar_view_week_outlined,
            label: context.l10n.thisWeekLabel,
            value: '${stats.weekDeliveries}',
            caption: context.l10n.statCaptionDeliveries,
          ),
          _StatTile(
            icon: Icons.payments_outlined,
            label: context.l10n.avgPerTripShort,
            value: LkrFormat.moneyDecimal(stats.avgEarningPerTripLkr),
            caption: context.l10n.statCaptionEarnings,
          ),
          _StatTile(
            icon: Icons.trending_up_rounded,
            label: context.l10n.wowGrowth,
            value:
                '${weekGrowthPercent >= 0 ? '+' : ''}${weekGrowthPercent.toStringAsFixed(1)}%',
            caption: context.l10n.vsLastWeek,
            accent: weekGrowthPercent >= 0
                ? AppColors.onlineGreen
                : AppColors.errorRed,
          ),
        ];
        // Rows sized to content (no fixed aspect ratio) so long si/ta labels
        // can wrap to two lines without overflowing the tile.
        final List<Widget> rows = <Widget>[];
        for (int i = 0; i < tiles.length; i += crossAxisCount) {
          if (rows.isNotEmpty) rows.add(const SizedBox(height: 10));
          final List<Widget> cells = <Widget>[];
          for (int j = i; j < i + crossAxisCount; j++) {
            if (j > i) cells.add(const SizedBox(width: 10));
            cells.add(
              Expanded(child: j < tiles.length ? tiles[j] : const SizedBox()),
            );
          }
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: cells,
              ),
            ),
          );
        }
        return Column(mainAxisSize: MainAxisSize.min, children: rows);
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final Color highlight = accent ?? cs.primary;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 20, color: highlight),
            const SizedBox(height: 12),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: highlight,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            Text(
              caption,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
