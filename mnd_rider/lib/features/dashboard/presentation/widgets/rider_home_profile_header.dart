import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/widgets/rider_map_chrome.dart';
import 'package:mnd_rider/features/shell/presentation/providers/rider_shell_tab_provider.dart';

/// Top-of-map chrome: compact Driver Identity/Status pill + Today's Earnings HUD.
///
/// Going online/offline lives exclusively in the bottom Driver Command Sheet so
/// there are never duplicate online switches across the screen.
class RiderHomeProfileHeader extends ConsumerWidget {
  const RiderHomeProfileHeader({
    super.key,
    required this.isOnline,
    required this.todayEarningsLkr,
    this.onOnlineChanged,
  });

  final bool isOnline;
  final double todayEarningsLkr;

  /// Kept for backwards-compatibility with callers; toggle lives in the bottom sheet.
  final ValueChanged<bool>? onOnlineChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    return Row(
      children: <Widget>[
        Semantics(
          button: true,
          label: 'Driver profile and status',
          child: RiderMapChrome(
            borderRadius: 24,
            padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
            onTap: () {
              ref.read(riderShellTabIndexProvider.notifier).state = 3;
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isDark
                            ? cs.primary.withValues(alpha: 0.18)
                            : AppColors.onBrand,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.two_wheeler_rounded,
                        size: 18,
                        color: isDark ? cs.primary : AppColors.brandSecondary,
                      ),
                    ),
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: isOnline
                              ? AppColors.onlineGreen
                              : AppColors.offlineGrey,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: cs.surface,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 9),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Brum Driver',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                        fontSize: 12.5,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      isOnline ? 'Online' : 'Offline',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isOnline
                            ? AppColors.onlineGreen
                            : cs.onSurfaceVariant,
                        fontSize: 10.5,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label:
                  "Today's earnings, ${LkrFormat.moneyDecimal(todayEarningsLkr)}. Tap to view earnings details",
              child: RiderMapChrome(
                borderRadius: 24,
                padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
                onTap: () {
                  ref.read(riderShellTabIndexProvider.notifier).state = 2;
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isDark
                            ? cs.primary.withValues(alpha: 0.18)
                            : cs.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 17,
                        color: isDark
                            ? cs.primary
                            : AppColors.onPrimaryContainerLight,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            'TODAY',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                              color: cs.onSurfaceVariant,
                              fontSize: 10,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            LkrFormat.moneyDecimal(todayEarningsLkr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                              letterSpacing: 0,
                              height: 1.1,
                              fontSize: 15,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
