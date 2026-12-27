import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/features/earnings/domain/rider_wallet.dart';
import 'package:mnd_rider/features/earnings/presentation/providers/rider_earnings_from_orders_provider.dart';
import 'package:mnd_rider/features/subscription/domain/rider_plan.dart';

enum RiderPlanPaymentChoice { wallet, card, bankTransfer }

Future<RiderPlanPaymentChoice?> showRiderPlanPaymentMethodSheet(
  BuildContext context, {
  required RiderPlan plan,
}) {
  return showModalBottomSheet<RiderPlanPaymentChoice>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (BuildContext ctx) => _RiderPlanPaymentMethodSheet(plan: plan),
  );
}

class _RiderPlanPaymentMethodSheet extends ConsumerWidget {
  const _RiderPlanPaymentMethodSheet({required this.plan});

  final RiderPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    final RiderWallet wallet =
        ref.watch(riderWalletProvider).valueOrNull ?? const RiderWallet.empty();
    final bool hasSufficientWalletBalance = wallet.balanceLkr >= plan.priceLkr;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.sheetRadius),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.paddingOf(context).bottom + 14,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: cs.onSurface.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  context.l10n.choosePayment,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                  ),
                  child: Text(
                    '${plan.displayName} • ${LkrFormat.money(plan.priceLkr)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.selectHowToPay,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          _PaymentOptionCard(
            title: context.l10n.walletBalance,
            subtitle: hasSufficientWalletBalance
                ? context.l10n.walletAvailableInstant(
                    LkrFormat.money(wallet.balanceLkr.round()),
                  )
                : context.l10n.walletInsufficient(
                    LkrFormat.money(wallet.balanceLkr.round()),
                  ),
            icon: Icons.account_balance_wallet_rounded,
            iconBg: hasSufficientWalletBalance
                ? AppColors.successGreen.withValues(alpha: 0.12)
                : cs.onSurface.withValues(alpha: 0.08),
            iconColor: hasSufficientWalletBalance
                ? AppColors.successGreen
                : cs.onSurfaceVariant,
            tag: hasSufficientWalletBalance ? context.l10n.instantTag : null,
            tagColor: AppColors.successGreen,
            isEnabled: hasSufficientWalletBalance,
            onTap: () =>
                Navigator.of(context).pop(RiderPlanPaymentChoice.wallet),
          ),
          const SizedBox(height: 8),
          _PaymentOptionCard(
            title: context.l10n.cardPaymentOnline,
            subtitle: context.l10n.cardPaymentSubtitle,
            icon: Icons.credit_card_rounded,
            iconBg: cs.primaryContainer,
            iconColor: cs.onPrimaryContainer,
            tag: 'PAYHERE',
            tagColor: AppColors.brandPrimaryDark,
            isEnabled: true,
            onTap: () => Navigator.of(context).pop(RiderPlanPaymentChoice.card),
          ),
          const SizedBox(height: 8),
          _PaymentOptionCard(
            title: context.l10n.bankTransferCdm,
            subtitle: context.l10n.bankTransferSubtitle,
            icon: Icons.account_balance_rounded,
            iconBg: AppColors.warningAmber.withValues(alpha: 0.12),
            iconColor: AppColors.brandPrimaryDark,
            tag: context.l10n.slipUploadTag,
            tagColor: AppColors.brandPrimaryDark,
            isEnabled: true,
            onTap: () =>
                Navigator.of(context).pop(RiderPlanPaymentChoice.bankTransfer),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: Text(
              context.l10n.cancelButton,
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentOptionCard extends StatelessWidget {
  const _PaymentOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
    this.tag,
    this.tagColor,
    this.isEnabled = true,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;
  final String? tag;
  final Color? tagColor;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: isEnabled
            ? cs.surface
            : cs.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: isEnabled
              ? cs.outlineVariant.withValues(alpha: 0.85)
              : cs.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          onTap: isEnabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: isEnabled
                                    ? cs.onSurface
                                    : cs.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                          if (tag != null) ...<Widget>[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (tagColor ?? cs.primary).withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                tag!,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: tagColor ?? cs.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 9,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isEnabled
                              ? cs.onSurfaceVariant
                              : cs.onSurfaceVariant.withValues(alpha: 0.5),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  color: isEnabled
                      ? cs.onSurfaceVariant
                      : cs.onSurfaceVariant.withValues(alpha: 0.3),
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
