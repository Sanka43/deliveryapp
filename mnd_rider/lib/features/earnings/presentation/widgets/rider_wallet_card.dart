import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/features/earnings/domain/rider_wallet.dart';

/// Hero wallet card — warm espresso card with Brum Orange Withdraw CTA.
class RiderWalletCard extends StatelessWidget {
  const RiderWalletCard({
    super.key,
    required this.wallet,
    required this.onWithdraw,
    required this.onHistory,
    this.loading = false,
    this.errorMessage,
    this.withdrawEnabled = true,
  });

  final RiderWallet wallet;
  final VoidCallback onWithdraw;
  final VoidCallback onHistory;
  final bool loading;
  final String? errorMessage;
  final bool withdrawEnabled;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    final Color cardBg = dark ? cs.surfaceContainerHigh : AppColors.onBrand;
    final Color mutedText = dark ? cs.onSurfaceVariant : AppColors.mutedOnNavy;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius + 2),
        border: Border.all(
          color: AppColors.brandPrimary.withValues(alpha: dark ? 0.25 : 0.3),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.26 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (loading)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (errorMessage != null) ...<Widget>[
              Text(
                errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    context.l10n.availableBalanceCaps,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: mutedText,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brandPrimary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                  ),
                  child: Text(
                    context.l10n.onlineJobsCaps,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.brandSecondary,
                      fontWeight: FontWeight.w800,
                      fontSize: 9.5,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              LkrFormat.moneyDecimal(wallet.balanceLkr),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 24,
                letterSpacing: -0.4,
                height: 1.1,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _Meta(
                      label: context.l10n.lifetimeEarned,
                      value: LkrFormat.moneyDecimal(wallet.lifetimeEarnedLkr),
                      mutedColor: mutedText,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  Expanded(
                    child: _Meta(
                      label: context.l10n.pendingPayout,
                      value: LkrFormat.moneyDecimal(
                        wallet.pendingWithdrawalLkr,
                      ),
                      mutedColor: mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 44,
                    child: FilledButton(
                      onPressed: withdrawEnabled && !loading
                          ? onWithdraw
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brandPrimary,
                        foregroundColor: AppColors.onBrand,
                        disabledBackgroundColor: AppColors.brandPrimary
                            .withValues(alpha: 0.35),
                        disabledForegroundColor: AppColors.onBrand.withValues(
                          alpha: 0.6,
                        ),
                      ),
                      child: Text(context.l10n.withdrawButton),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: onHistory,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(context.l10n.ledgerButton),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({
    required this.label,
    required this.value,
    required this.mutedColor,
  });

  final String label;
  final String value;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: mutedColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
