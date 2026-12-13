import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_delivery_app/core/utils/money_format.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_network_image.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/payment_account.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/ride_payment_providers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';

Future<void> showRideQrPaySheet(
  BuildContext context, {
  required int amountLkr,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (_) => RideQrPaySheet(amountLkr: amountLkr),
  );
}

/// BRUM's QR and bank details for paying a finished ride. The driver sends
/// the payment for checking, so this sheet only has to show where to pay.
class RideQrPaySheet extends ConsumerWidget {
  const RideQrPaySheet({super.key, required this.amountLkr});

  final int amountLkr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Pay this amount',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: RidesColors.muted),
          ),
          Text(
            MoneyFormat.lkr(amountLkr, showDecimals: false),
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              color: RidesColors.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 16),
          ref.watch(paymentAccountsProvider).when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (Object _, StackTrace __) => Column(
                  children: <Widget>[
                    _note(
                      textTheme,
                      'Could not load the bank details. Check your connection.',
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(paymentAccountsProvider),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
                data: (List<PaymentAccount> accounts) => accounts.isEmpty
                    ? _note(
                        textTheme,
                        'QR payment is not available right now. Please pay the '
                        'driver in cash.',
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (final PaymentAccount a in accounts)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _AccountCard(account: a),
                            ),
                          _note(
                            textTheme,
                            'After you pay, show the payment screen to your '
                            'driver. They send it to BRUM for checking.',
                          ),
                        ],
                      ),
              ),
        ],
      ),
    );
  }

  Widget _note(TextTheme textTheme, String text) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: textTheme.bodyMedium?.copyWith(
        color: RidesColors.ink,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _AccountCard extends StatefulWidget {
  const _AccountCard({required this.account});

  final PaymentAccount account;

  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.account.accountNumber));
    if (mounted) {
      // Shown in place: a snackbar would sit hidden behind this sheet.
      setState(() => _copied = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final PaymentAccount a = widget.account;

    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: <Widget>[
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(color: RidesColors.muted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: textTheme.bodyMedium?.copyWith(
                    color: RidesColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );

    return RidesTile(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (a.qrImageUrl.isNotEmpty) ...<Widget>[
            Center(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.all(10),
                child: Semantics(
                  image: true,
                  label: 'QR code for ${a.bankName}',
                  child: MndNetworkImage(
                    imageUrl: a.qrImageUrl,
                    width: 240,
                    height: 240,
                    fit: BoxFit.contain,
                    errorChild: const SizedBox(
                      width: 240,
                      height: 80,
                      child: Center(
                        child: Text(
                          'Could not load the QR.\nUse the bank details below.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: RidesColors.ink),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          row('Bank', a.bankName),
          row('Account name', a.accountName),
          row('Account number', a.accountNumber),
          if (a.branch.isNotEmpty) row('Branch', a.branch),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _copy,
              icon: Icon(
                _copied ? Icons.check_rounded : Icons.copy_rounded,
                size: 18,
              ),
              label: Text(_copied ? 'Copied' : 'Copy account number'),
            ),
          ),
        ],
      ),
    );
  }
}
