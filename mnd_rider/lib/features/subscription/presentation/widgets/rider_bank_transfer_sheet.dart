import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_photo_picker_tile.dart';
import 'package:mnd_rider/features/subscription/data/rider_plan_repository.dart';
import 'package:mnd_rider/features/subscription/domain/rider_plan.dart';

Future<bool?> showRiderBankTransferSheet(
  BuildContext context, {
  required RiderPlan plan,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (BuildContext ctx) => _RiderBankTransferSheet(plan: plan),
  );
}

class _RiderBankTransferSheet extends ConsumerStatefulWidget {
  const _RiderBankTransferSheet({required this.plan});

  final RiderPlan plan;

  @override
  ConsumerState<_RiderBankTransferSheet> createState() =>
      _RiderBankTransferSheetState();
}

class _RiderBankTransferSheetState
    extends ConsumerState<_RiderBankTransferSheet> {
  final TextEditingController _refController = TextEditingController();
  Uint8List? _slipBytes;
  bool _busy = false;

  // Platform bank details (can also be read from platform_config)
  static const String bankName = 'Commercial Bank of Ceylon';
  static const String accountName = 'MND (PVT) LTD';
  static const String accountNumber = '1000123456';
  static const String branchName = 'Kandy';

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  void _copyAccountNumber() {
    Clipboard.setData(const ClipboardData(text: accountNumber));
    showRiderSnackBar(context, 'Account number copied to clipboard.');
  }

  Future<void> _submit() async {
    if (_slipBytes == null) {
      showRiderSnackBar(context, 'Please attach your bank deposit slip photo.');
      return;
    }

    final String? uid = ref.read(firebaseAuthProvider).currentUser?.uid;
    if (uid == null) {
      showRiderSnackBar(context, 'You must be signed in.');
      return;
    }

    setState(() => _busy = true);

    try {
      // 1. Upload deposit slip photo to storage
      final String downloadUrl = await ref
          .read(firebaseStorageServiceProvider)
          .uploadRiderSubscriptionSlip(
            riderId: uid,
            bytes: _slipBytes!,
          );

      // 2. Submit record to backend
      await ref.read(riderPlanRepositoryProvider).submitBankTransfer(
            planKey: widget.plan.planKey,
            slipImageUrl: downloadUrl,
            reference: _refController.text.trim(),
          );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        showRiderSnackBar(context, userFacingError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.paddingOf(context).bottom + 14,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Drag handle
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

            // Header
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Bank Transfer',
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
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${widget.plan.displayName} • ${LkrFormat.money(widget.plan.priceLkr)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: const Color(0xFFD97706),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Deposit or transfer the exact amount to our bank account below, then upload the receipt slip.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),

            // Bank Account Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.account_balance_rounded,
                        size: 20,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'BRUM Official Account',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFD97706),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _bankDetailRow(theme, 'Bank', bankName),
                  const SizedBox(height: 8),
                  _bankDetailRow(theme, 'Account Name', accountName),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Account Number',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _copyAccountNumber,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                accountNumber,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: cs.onPrimaryContainer,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Icon(
                                Icons.copy_rounded,
                                size: 14,
                                color: cs.onPrimaryContainer,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _bankDetailRow(theme, 'Branch', branchName),
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Total Payable',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        LkrFormat.money(widget.plan.priceLkr),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFD97706),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Reference textfield
            TextField(
              controller: _refController,
              decoration: InputDecoration(
                labelText: 'Deposit Reference / Note (Optional)',
                hintText: 'e.g. Your phone number or deposit ref',
                filled: true,
                fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.25),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),

            const SizedBox(height: 14),

            // Photo picker for bank deposit slip
            Text(
              'Upload Deposit Slip / Receipt *',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            RiderPhotoPickerTile(
              label: 'Deposit Receipt Slip',
              hint: 'Photo of bank slip or CDM transfer receipt',
              icon: Icons.receipt_long_rounded,
              bytes: _slipBytes,
              onPicked: (Uint8List bytes) {
                setState(() => _slipBytes = bytes);
              },
            ),

            const SizedBox(height: 18),

            // Notice
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Admin will verify your slip and activate your subscription shortly.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurface,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Actions
            Row(
              children: <Widget>[
                Expanded(
                  child: TextButton(
                    onPressed: _busy ? null : () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: RiderPrimaryCta(
                    label: 'Submit Slip',
                    busy: _busy,
                    color: const Color(0xFFD97706),
                    onPressed: _busy ? null : _submit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bankDetailRow(ThemeData theme, String label, String value) {
    return Row(
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
