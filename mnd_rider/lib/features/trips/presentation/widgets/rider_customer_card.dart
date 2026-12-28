import 'package:flutter/material.dart';
import 'package:mnd_rider/l10n/l10n.dart';

/// Passenger details on ride navigation: name, phone, pickup, drop and a
/// Call button that opens the phone dialer.
class RiderCustomerCard extends StatelessWidget {
  const RiderCustomerCard({
    super.key,
    required this.name,
    required this.phone,
    required this.pickup,
    required this.drop,
    this.onCall,
  });

  final String name;
  final String phone;
  final String pickup;
  final String drop;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;
    final String shown =
        name.trim().isEmpty ? context.l10n.customerCardFallbackName : name;

    Widget place(IconData icon, Color color, String label, String value) =>
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: '$label: ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: value),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: cs.onSurface),
                ),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.l10n.customerCardTitle,
                      style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      shown,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (phone.isNotEmpty)
                      Text(
                        phone,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (onCall != null)
                Semantics(
                  button: true,
                  label: context.l10n.callPassenger,
                  child: IconButton.filled(
                    key: const Key('rider_customer_call'),
                    onPressed: onCall,
                    icon: const Icon(Icons.phone_rounded),
                  ),
                ),
            ],
          ),
          place(Icons.trip_origin_rounded, Colors.green,
              context.l10n.customerCardPickup, pickup),
          place(Icons.place_rounded, cs.error, context.l10n.customerCardDrop,
              drop),
        ],
      ),
    );
  }
}
