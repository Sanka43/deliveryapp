import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/features/earnings/domain/rider_wallet.dart';
import 'package:mnd_rider/features/earnings/presentation/providers/rider_earnings_from_orders_provider.dart';
import 'package:mnd_rider/features/subscription/domain/rider_plan.dart';

enum RiderPlanPaymentChoice {
  wallet,
  card,
  bankTransfer,
}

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
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Drag Handle
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: cs.onSurface.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Title & Selected Plan Summary
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Choose Payment',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  letterSpacing: -0.3,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${plan.displayName} • ${LkrFormat.money(plan.priceLkr)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Select how you would like to pay for your subscription.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),

          // Option 1: In-App Wallet Balance
          _PaymentOptionCard(
            title: 'Wallet Balance',
            subtitle: hasSufficientWalletBalance
                ? 'Available: ${LkrFormat.money(wallet.balanceLkr.round())} · Instant 1-tap activation'
                : 'Insufficient balance (Available: ${LkrFormat.money(wallet.balanceLkr.round())})',
            icon: Icons.account_balance_wallet_rounded,
            iconBg: hasSufficientWalletBalance
                ? AppColors.successGreen.withValues(alpha: 0.12)
                : cs.onSurface.withValues(alpha: 0.08),
            iconColor: hasSufficientWalletBalance
                ? AppColors.successGreen
                : cs.onSurfaceVariant,
            tag: hasSufficientWalletBalance ? 'INSTANT' : null,
            tagColor: AppColors.successGreen,
            isEnabled: hasSufficientWalletBalance,
            onTap: () => Navigator.of(context).pop(RiderPlanPaymentChoice.wallet),
          ),

          const SizedBox(height: 12),

          // Option 2: Card / Online Payment (PayHere)
          _PaymentOptionCard(
            title: 'Card Payment (Online)',
            subtitle: 'Visa, Mastercard, Genie, eZ Cash · Instant activation',
            icon: Icons.credit_card_rounded,
            iconBg: AppColors.primaryBlue.withValues(alpha: 0.1),
            iconColor: AppColors.primaryBlue,
            tag: 'PAYHERE',
            tagColor: AppColors.primaryBlue,
            isEnabled: true,
            onTap: () => Navigator.of(context).pop(RiderPlanPaymentChoice.card),
          ),

          const SizedBox(height: 12),

          // Option 3: Bank Transfer (Deposit Slip Upload)
          _PaymentOptionCard(
            title: 'Bank Transfer / CDM',
            subtitle: 'Deposit to bank account & upload slip · Admin verified',
            icon: Icons.account_balance_rounded,
            iconBg: const Color(0xFFF59E0B).withValues(alpha: 0.12),
            iconColor: const Color(0xFFD97706),
            tag: 'SLIP UPLOAD',
            tagColor: const Color(0xFFD97706),
            isEnabled: true,
            onTap: () => Navigator.of(context).pop(RiderPlanPaymentChoice.bankTransfer),
          ),

          const SizedBox(height: 16),

          // Cancel Button
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: Text(
              'Cancel',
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
        color: isEnabled ? cs.surface : cs.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isEnabled
              ? cs.outlineVariant.withValues(alpha: 0.6)
              : cs.outlineVariant.withValues(alpha: 0.25),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isEnabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: isEnabled ? cs.onSurface : cs.onSurface.withValues(alpha: 0.5),
                            ),
                          ),
                          if (tag != null) ...<Widget>[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: (tagColor ?? cs.primary).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                tag!,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: tagColor ?? cs.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 9.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isEnabled ? cs.onSurfaceVariant : cs.onSurfaceVariant.withValues(alpha: 0.5),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: isEnabled ? cs.onSurfaceVariant : cs.onSurfaceVariant.withValues(alpha: 0.3),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
