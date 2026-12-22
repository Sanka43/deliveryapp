import 'package:flutter/material.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';

/// How the customer will pay: cash, bank transfer, BRUM QR or card
/// (card shows "Coming soon" until PayHere is switched on).
class RidePaymentPicker extends StatelessWidget {
  const RidePaymentPicker({
    super.key,
    required this.selected,
    required this.cardEnabled,
    required this.cardLocked,
    required this.onChanged,
  });

  final String selected;

  /// False shows card payment as "Coming soon".
  final bool cardEnabled;

  /// True until the customer has one completed, paid ride.
  final bool cardLocked;

  /// Null while the booking is being sent.
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final bool lockedCard = cardEnabled && cardLocked;
    final String hint = switch (selected) {
      RideConstants.paymentQr =>
        'Scan the BRUM QR with your bank app when the ride ends',
      RideConstants.paymentBank =>
        'Transfer to the BRUM bank account when the ride ends',
      RideConstants.paymentPayHere => 'Pay by card in the app after the ride',
      _ => lockedCard
          ? 'Card payment unlocks after your first paid ride'
          : 'Pay the driver in cash when the ride ends',
    };
    Widget option(
      String value,
      String label,
      IconData icon, {
      bool available = true,
      String? badge,
      String? unavailableMessage,
    }) {
      return Expanded(
        child: _PaymentButton(
          label: label,
          badge: badge,
          icon: icon,
          selected: selected == value,
          enabled: available && onChanged != null,
          onTap: () => onChanged?.call(value),
          onDisabledTap: unavailableMessage == null
              ? null
              : () => showMndSnackBar(context, unavailableMessage),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            option(
              RideConstants.paymentCash,
              'Cash',
              Icons.payments_outlined,
            ),
            const SizedBox(width: 6),
            option(
              RideConstants.paymentBank,
              'Bank',
              Icons.account_balance_outlined,
            ),
            const SizedBox(width: 6),
            option(RideConstants.paymentQr, 'QR', Icons.qr_code_2_rounded),
            const SizedBox(width: 6),
            option(
              RideConstants.paymentPayHere,
              'Card',
              Icons.credit_card_rounded,
              available: cardEnabled && !cardLocked,
              badge: cardEnabled ? null : 'Coming soon',
              unavailableMessage: !cardEnabled
                  ? 'Card payment is coming soon.'
                  : (cardLocked
                      ? 'Card payment unlocks after your first paid ride.'
                      : null),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Icon(
              lockedCard && selected == RideConstants.paymentCash
                  ? Icons.lock_outline_rounded
                  : Icons.info_outline_rounded,
              size: 14,
              color: RidesColors.muted,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                hint,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: RidesColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PaymentButton extends StatelessWidget {
  const _PaymentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.onDisabledTap,
    this.badge,
    this.enabled = true,
  });

  final String label;

  /// Small corner badge, e.g. "Soon".
  final String? badge;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  /// Explains why a disabled chip can't be picked.
  final VoidCallback? onDisabledTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool on = selected && enabled;
    final BorderRadius radius = BorderRadius.circular(22);

    return Semantics(
      button: true,
      selected: on,
      enabled: enabled,
      label: badge == null ? label : '$label, coming soon',
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Opacity(
            opacity: enabled ? 1 : 0.4,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: enabled ? onTap : onDisabledTap,
                borderRadius: radius,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: on ? RidesColors.accentSoft : Colors.white,
                    borderRadius: radius,
                    border: Border.all(
                      color: on ? RidesColors.accent : RidesColors.hairline,
                      width: on ? 2 : 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        icon,
                        size: 16,
                        color: on ? RidesColors.accentDark : RidesColors.muted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: textTheme.bodySmall?.copyWith(
                              color: on ? RidesColors.ink : RidesColors.muted,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (badge != null)
            Positioned(
              top: -7,
              right: 2,
              child: IgnorePointer(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(RidesColors.stopAmber),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge!,
                    style: textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
