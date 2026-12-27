import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';

class RiderOnlineToggleCard extends StatelessWidget {
  const RiderOnlineToggleCard({
    super.key,
    required this.isOnline,
    required this.onChanged,
  });

  final bool isOnline;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: isOnline
            ? AppColors.onlineGreen.withValues(alpha: 0.12)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: isOnline
              ? AppColors.onlineGreen
              : theme.colorScheme.outlineVariant,
          width: 1.5,
        ),
      ),
      child: SwitchListTile(
        title: Text(
          isOnline
              ? context.l10n.youAreOnlineShort
              : context.l10n.youAreOfflineShort,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          isOnline
              ? context.l10n.readyForDeliveryOffers
              : context.l10n.goOnlineToReceiveJobs,
        ),
        value: isOnline,
        activeThumbColor: AppColors.onlineGreen,
        onChanged: onChanged,
      ),
    );
  }
}
