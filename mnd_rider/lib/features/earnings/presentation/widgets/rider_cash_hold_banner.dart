import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/features/earnings/presentation/providers/rider_cash_hold_provider.dart';
import 'package:mnd_rider/features/shell/presentation/providers/rider_shell_tab_provider.dart';

/// Earnings is shell tab 2 — where the cash card and Settle button live.
const int _earningsTabIndex = 2;

/// Shown wherever a rider would otherwise expect jobs to appear, explaining
/// why they stopped. Renders nothing until the cash hold is actually on.
class RiderCashHoldBanner extends ConsumerWidget {
  const RiderCashHoldBanner({super.key, this.margin = EdgeInsets.zero});

  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(riderCashHoldActiveProvider)) {
      return const SizedBox.shrink();
    }
    final int owed = ref.watch(riderCashOwedProvider);
    return _JobsPausedBanner(
      margin: margin,
      title: context.l10n.jobsPausedHandoverTitle,
      message: owed > 0
          ? context.l10n.handToAdminAmount(LkrFormat.money(owed))
          : context.l10n.handToAdminGeneric,
      onTap: () => ref.read(riderShellTabIndexProvider.notifier).state =
          _earningsTabIndex,
    );
  }
}

/// Same spot, other reason: the last ride's payment is not confirmed yet.
class RiderUnpaidRideBanner extends ConsumerWidget {
  const RiderUnpaidRideBanner({super.key, this.margin = EdgeInsets.zero});

  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? tripId = ref.watch(riderUnpaidTripIdProvider);
    if (tripId == null) {
      return const SizedBox.shrink();
    }
    return _JobsPausedBanner(
      margin: margin,
      title: context.l10n.jobsPausedPaymentTitle,
      message: context.l10n.tapToConfirmLastRidePayment,
      onTap: () => context.push('${RoutePaths.ride}/$tripId'),
    );
  }
}

class _JobsPausedBanner extends StatelessWidget {
  const _JobsPausedBanner({
    required this.margin,
    required this.title,
    required this.message,
    required this.onTap,
  });

  final EdgeInsetsGeometry margin;
  final String title;
  final String message;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.errorRed,
          borderRadius: BorderRadius.circular(16),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.errorRed.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.pause_circle_filled_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          message,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
