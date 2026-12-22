import 'package:flutter/material.dart';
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

/// BRUM's QR for paying a finished ride. The driver sends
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
                      'Could not load the QR. Check your connection.',
                    ),
                    TextButton(
                      onPressed: () => ref.invalidate(paymentAccountsProvider),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
                data: (List<PaymentAccount> accounts) => !accounts.any(_hasQr)
                    ? _note(
                        textTheme,
                        'QR payment is not available right now. Please pay the '
                        'driver in cash.',
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (final PaymentAccount a in accounts.where(_hasQr))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _QrImage(account: a),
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

  static bool _hasQr(PaymentAccount a) => a.qrImageUrl.isNotEmpty;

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

class _QrImage extends StatelessWidget {
  const _QrImage({required this.account});

  final PaymentAccount account;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(10),
        child: Semantics(
          image: true,
          label: 'BRUM payment QR code',
          child: MndNetworkImage(
            imageUrl: account.qrImageUrl,
            width: 260,
            height: 260,
            fit: BoxFit.contain,
            errorChild: const SizedBox(
              width: 260,
              height: 80,
              child: Center(
                child: Text(
                  "Could not load the QR.\nScan the one on your driver's phone.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: RidesColors.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
