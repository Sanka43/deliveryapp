import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/payments/data/payments_repository.dart';
import 'package:mnd_rider/features/payments/domain/payment_account.dart';

/// Every BRUM bank account the admin has switched on.
class BrumBankAccounts extends ConsumerWidget {
  const BrumBankAccounts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    Widget note(String text) => Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        );
    return ref.watch(paymentAccountsProvider).when(
          loading: () => const LinearProgressIndicator(minHeight: 2),
          error: (_, _) => note(
            'Could not load the bank details. Check your connection.',
          ),
          data: (List<PaymentAccount> accounts) => accounts.isEmpty
              ? note('Bank details are not available yet. Contact BRUM.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int i = 0; i < accounts.length; i++) ...<Widget>[
                      if (i > 0) const Divider(height: 24),
                      PaymentAccountDetails(account: accounts[i]),
                    ],
                  ],
                ),
        );
  }
}

/// Bank, name, number (tap to copy) and branch of one account.
class PaymentAccountDetails extends StatelessWidget {
  const PaymentAccountDetails({super.key, required this.account});

  final PaymentAccount account;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: account.accountNumber));
    if (context.mounted) {
      showRiderSnackBar(context, 'Account number copied.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    Widget row(String label, Widget value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: <Widget>[
              Text(
                label,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(alignment: Alignment.centerRight, child: value),
              ),
            ],
          ),
        );
    Widget text(String value) => Text(
          value,
          textAlign: TextAlign.end,
          style:
              theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        row('Bank', text(account.bankName)),
        row('Account name', text(account.accountName)),
        row(
          'Account number',
          InkWell(
            onTap: () => _copy(context),
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      account.accountNumber,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.copy_rounded,
                    size: 16,
                    color: cs.primary,
                    semanticLabel: 'Copy',
                  ),
                ],
              ),
            ),
          ),
        ),
        if (account.branch.isNotEmpty) row('Branch', text(account.branch)),
      ],
    );
  }
}
