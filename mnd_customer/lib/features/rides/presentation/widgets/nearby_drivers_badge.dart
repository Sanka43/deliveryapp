import 'package:flutter/material.dart';

/// "N nearby" for the selected vehicle category, or "No drivers nearby".
class NearbyDriversBadge extends StatelessWidget {
  const NearbyDriversBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final bool none = count <= 0;
    final Color color = none ? Colors.black54 : const Color(0xFF1B873F);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          none ? Icons.person_off_outlined : Icons.circle,
          size: none ? 14 : 8,
          color: color,
        ),
        const SizedBox(width: 6),
        Text(
          none ? 'No drivers nearby' : '$count nearby',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
