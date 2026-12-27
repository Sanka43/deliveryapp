import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/widgets/rider_branded_dialog.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_fee_line.dart';
import 'package:mnd_rider/features/trips/data/rider_trips_repository.dart';

/// Shown in place of the driving CTA once a ride's final leg completes —
/// a route/cost recap, plus how the customer paid: "Cash received", or
/// "QR payment" to show BRUM's QR (checked by the admin afterwards).
class RiderRideSummarySheet extends StatefulWidget {
  const RiderRideSummarySheet({
    super.key,
    required this.trip,
    this.onConfirmCashPayment,
    this.onQrPayment,
    this.onReportUnpaid,
    this.onDone,
  });

  final RiderPassengerTrip trip;

  /// Returns an error message on failure, or null on success.
  final Future<String?> Function()? onConfirmCashPayment;

  /// Opens BRUM's QR for the customer to scan.
  final VoidCallback? onQrPayment;

  /// Tells BRUM the customer did not pay. Same return as
  /// [onConfirmCashPayment].
  final Future<String?> Function()? onReportUnpaid;

  /// Offered only once the payment is confirmed or reported.
  final VoidCallback? onDone;

  @override
  State<RiderRideSummarySheet> createState() => _RiderRideSummarySheetState();
}

class _RiderRideSummarySheetState extends State<RiderRideSummarySheet> {
  bool _confirming = false;
  String? _error;

  Future<void> _confirmPayment() async {
    if (widget.trip.isQrBeingChecked) {
      final bool ok = await showRiderConfirmDialog(
        context,
        title: context.l10n.cashInHandTitle,
        message: context.l10n.cashInHandMessage,
        confirmLabel: context.l10n.yesIHaveCash,
        cancelLabel: context.l10n.goBackButton,
        isDestructive: true,
      );
      if (!ok || !mounted) {
        return;
      }
    }
    await _run(widget.onConfirmCashPayment);
  }

  Future<void> _reportUnpaid() async {
    final bool ok = await showRiderConfirmDialog(
      context,
      title: context.l10n.customerDidntPayTitle,
      message: context.l10n.customerDidntPayMessage,
      confirmLabel: context.l10n.reportButton,
      cancelLabel: context.l10n.goBackButton,
      isDestructive: true,
    );
    if (ok && mounted) {
      await _run(widget.onReportUnpaid);
    }
  }

  Future<void> _run(Future<String?> Function()? action) async {
    if (action == null) {
      return;
    }
    setState(() {
      _confirming = true;
      _error = null;
    });
    final String? err = await action();
    if (!mounted) {
      return;
    }
    setState(() {
      _confirming = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final RiderPassengerTrip trip = widget.trip;
    final bool cash = !trip.isOnlinePayment;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(
              Icons.check_circle_rounded,
              color: AppColors.onlineGreen,
              size: 26,
            ),
            const SizedBox(width: 10),
            Text(
              context.l10n.rideCompletedTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    LkrFormat.money(trip.estimatedFareLkr),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                      letterSpacing: 0,
                    ),
                  ),
                  if (trip.extraFareLkr > 0)
                    Text(
                      context.l10n.includesLongerDropoff(
                        LkrFormat.money(trip.extraFareLkr),
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  if (trip.waitingFareLkr > 0)
                    Text(
                      context.l10n.includesWaiting(
                        LkrFormat.money(trip.waitingFareLkr),
                        trip.waitingMins,
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.route_rounded, size: 15, color: cs.onSurface),
                  const SizedBox(width: 5),
                  Text(
                    context.l10n.kmValue(trip.distanceKm.toStringAsFixed(1)),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        RiderFeeLine.ride(
          fareLkr: trip.estimatedFareLkr,
          isCash: cash && !trip.isQrBeingChecked,
          locked: trip.riderFee,
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: 16),
        _RouteRow(
          color: AppColors.pickupGreen,
          label: context.l10n.pickupTitle,
          address: trip.pickupLabel,
        ),
        const SizedBox(height: 10),
        _RouteRow(
          color: AppColors.dropoffRed,
          label: context.l10n.dropoffTitle,
          address: trip.dropoffLabel,
        ),
        const SizedBox(height: 18),
        ..._paymentSection(theme, cash: cash),
        if (widget.onDone != null && !trip.isWaitingForPayment) ...<Widget>[
          const SizedBox(height: 10),
          SizedBox(
            height: AppSpacing.ctaHeight,
            child: OutlinedButton(
              onPressed: widget.onDone,
              child: Text(context.l10n.doneButton),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _paymentSection(ThemeData theme, {required bool cash}) {
    final RiderPassengerTrip trip = widget.trip;
    final ColorScheme cs = theme.colorScheme;
    if (trip.isPaid) {
      return <Widget>[
        _PaymentConfirmedBanner(
          amountLkr: trip.estimatedFareLkr,
          how: trip.isBankQr
              ? context.l10n.amountQrConfirmed(
                  LkrFormat.money(trip.estimatedFareLkr),
                )
              : cash
              ? context.l10n.amountCashConfirmed(
                  LkrFormat.money(trip.estimatedFareLkr),
                )
              : context.l10n.amountPaidOnline(
                  LkrFormat.money(trip.estimatedFareLkr),
                ),
        ),
      ];
    }
    if (trip.isQrBeingChecked) {
      return <Widget>[
        _Notice(context.l10n.qrCheckingWait),
        if (cash && widget.onConfirmCashPayment != null) ...<Widget>[
          const SizedBox(height: 10),
          SizedBox(
            height: AppSpacing.ctaHeight,
            child: OutlinedButton.icon(
              onPressed: _confirming ? null : _confirmPayment,
              icon: const Icon(Icons.payments_rounded),
              label: Text(context.l10n.cashReceived),
            ),
          ),
        ],
        ..._errorText(theme),
      ];
    }
    if (trip.isRefunded) {
      return <Widget>[_Notice(context.l10n.paymentRefunded)];
    }
    final bool canConfirmCash = cash && widget.onConfirmCashPayment != null;
    // The customer chose QR at booking, so that is the main button.
    final bool qrFirst = trip.choseQr && widget.onQrPayment != null;
    return <Widget>[
      if (trip.unpaidReported) ...<Widget>[
        _Notice(context.l10n.reportedUnpaid),
        const SizedBox(height: 10),
      ],
      if (trip.isQrRejected) ...<Widget>[
        _Notice(
          trip.qrRejectReason.isEmpty
              ? '${context.l10n.qrPaymentRejected}.'
              : context.l10n.qrRejectedWithReason(trip.qrRejectReason),
          color: cs.error,
        ),
        const SizedBox(height: 10),
      ],
      if (qrFirst) ...<Widget>[
        RiderPrimaryCta(
          label: context.l10n.qrPayment,
          icon: Icons.qr_code_2_rounded,
          height: AppSpacing.ctaHeightLg,
          onPressed: _confirming ? null : widget.onQrPayment,
        ),
        if (canConfirmCash) ...<Widget>[
          const SizedBox(height: 10),
          SizedBox(
            height: AppSpacing.ctaHeightLg,
            child: FilledButton.tonalIcon(
              onPressed: _confirming ? null : _confirmPayment,
              icon: const Icon(Icons.payments_rounded),
              label: Text(context.l10n.cashReceived),
            ),
          ),
        ],
      ] else ...<Widget>[
        if (canConfirmCash)
          RiderPrimaryCta(
            label: context.l10n.cashReceived,
            icon: Icons.payments_rounded,
            busy: _confirming,
            height: AppSpacing.ctaHeightLg,
            onPressed: _confirming ? null : _confirmPayment,
          )
        else
          _Notice(
            cash
                ? context.l10n.paymentNotConfirmedYet
                : context.l10n.customerPaysOnlineNow,
          ),
        if (widget.onQrPayment != null) ...<Widget>[
          const SizedBox(height: 10),
          SizedBox(
            height: AppSpacing.ctaHeightLg,
            child: FilledButton.tonalIcon(
              onPressed: _confirming ? null : widget.onQrPayment,
              icon: const Icon(Icons.qr_code_2_rounded),
              label: Text(context.l10n.qrPayment),
            ),
          ),
        ],
      ],
      if (widget.onReportUnpaid != null && trip.isWaitingForPayment)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: TextButton(
            onPressed: _confirming ? null : _reportUnpaid,
            child: Text(
              context.l10n.customerDidntPay,
              style: TextStyle(color: cs.error),
            ),
          ),
        ),
      ..._errorText(theme),
    ];
  }

  List<Widget> _errorText(ThemeData theme) => <Widget>[
    if (_error != null) ...<Widget>[
      const SizedBox(height: 8),
      Text(
        _error!,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    ],
  ];
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: color ?? cs.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PaymentConfirmedBanner extends StatelessWidget {
  const _PaymentConfirmedBanner({required this.amountLkr, required this.how});

  final int amountLkr;
  final String how;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.onlineGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        border: Border.all(color: AppColors.onlineGreen.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.onlineGreen,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              how,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.onlineGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.color,
    required this.label,
    required this.address,
  });

  final Color color;
  final String label;
  final String address;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
