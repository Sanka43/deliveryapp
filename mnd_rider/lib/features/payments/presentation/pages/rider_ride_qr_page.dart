import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_photo_picker_tile.dart';
import 'package:mnd_rider/features/payments/data/payments_repository.dart';
import 'package:mnd_rider/features/payments/domain/payment_account.dart';
import 'package:mnd_rider/features/payments/presentation/widgets/payment_account_details.dart';

/// The rider shows this to the customer, who scans BRUM's QR and types the
/// amount. The rider then sends the reference or a slip photo for checking.
/// Pops true once sent.
class RiderRideQrPage extends ConsumerStatefulWidget {
  const RiderRideQrPage({
    super.key,
    required this.tripId,
    required this.amountLkr,
  });

  final String tripId;
  final int amountLkr;

  @override
  ConsumerState<RiderRideQrPage> createState() => _RiderRideQrPageState();
}

class _RiderRideQrPageState extends ConsumerState<RiderRideQrPage> {
  final TextEditingController _reference = TextEditingController();
  Uint8List? _slip;
  String? _selectedId;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String reference = _reference.text.trim();
    if (_slip == null && !isUsablePaymentReference(reference)) {
      setState(() => _error = reference.isEmpty
          ? 'Type the reference number or take a photo of the payment.'
          : 'That reference number is too short.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final String? err = await ref.read(rideQrPaymentRepositoryProvider).submit(
          tripId: widget.tripId,
          reference: reference,
          slipBytes: _slip,
        );
    if (!mounted) {
      return;
    }
    if (err == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('QR payment')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Customer pays',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  LkrFormat.money(widget.amountLkr),
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ref.watch(paymentAccountsProvider).when(
                    loading: () => const SizedBox(
                      height: 280,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => Column(
                      children: <Widget>[
                        const Text(
                          'Could not load the QR. Check your connection.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(paymentAccountsProvider),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                    data: _buildAccounts,
                  ),
              const SizedBox(height: 24),
              Text(
                'After the customer pays',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                "Type the reference number from the customer's bank app, or "
                'take a photo of it.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _reference,
                enabled: !_busy,
                maxLength: 60,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'Reference number',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              RiderPhotoPickerTile(
                label: 'Payment photo',
                hint: "The customer's payment screen or slip",
                icon: Icons.receipt_long_rounded,
                bytes: _slip,
                onPicked: (Uint8List bytes) => setState(() {
                  _slip = bytes;
                  _error = null;
                }),
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
                ),
              ],
              const SizedBox(height: 20),
              RiderPrimaryCta(
                label: 'Send for checking',
                icon: Icons.send_rounded,
                busy: _busy,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: 10),
              Text(
                'BRUM checks the bank account, then adds your share to your '
                'wallet. You can take other rides meanwhile.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccounts(List<PaymentAccount> accounts) {
    if (accounts.isEmpty) {
      return const Text(
        'BRUM has no QR or bank account set up yet. Collect cash for this '
        'ride.',
        textAlign: TextAlign.center,
      );
    }
    final PaymentAccount selected = accounts.firstWhere(
      (PaymentAccount a) => a.id == _selectedId,
      orElse: () => accounts.firstWhere(
        (PaymentAccount a) => a.hasQr,
        orElse: () => accounts.first,
      ),
    );
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (accounts.length > 1) ...<Widget>[
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: <Widget>[
              for (final PaymentAccount a in accounts)
                ChoiceChip(
                  label: Text(a.bankName),
                  selected: a.id == selected.id,
                  onSelected: (_) => setState(() => _selectedId = a.id),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (selected.hasQr) ...<Widget>[
          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 320),
              // White in dark mode too: scanners need the light margin.
              color: Colors.white,
              padding: const EdgeInsets.all(12),
              child: AspectRatio(
                aspectRatio: 1,
                child: Image.network(
                  selected.qrImageUrl,
                  key: ValueKey<String>(selected.qrImageUrl),
                  fit: BoxFit.contain,
                  semanticLabel: 'QR code for ${selected.bankName}',
                  loadingBuilder: (_, Widget child, ImageChunkEvent? p) =>
                      p == null
                          ? child
                          : const Center(child: CircularProgressIndicator()),
                  errorBuilder: (_, _, _) => const Center(
                    child: Text(
                      'Could not load the QR.\nUse the bank details below.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black87),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          ),
          child: PaymentAccountDetails(account: selected),
        ),
      ],
    );
  }
}
