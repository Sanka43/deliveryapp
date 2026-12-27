import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/features/auth/domain/rider_profile_document.dart';

/// Floating card shown on Home when the driver is not yet approved to drive.
class RiderPendingApprovalPanel extends StatelessWidget {
  const RiderPendingApprovalPanel({
    super.key,
    required this.profile,
    this.rejected = false,
  });

  final RiderProfileDocument? profile;
  final bool rejected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    final Color accent = rejected
        ? AppColors.dropoffRed
        : AppColors.brandPrimary;
    final String name = profile?.fullName.isNotEmpty == true
        ? profile!.fullName
        : context.l10n.driverFallbackName;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface.withValues(alpha: dark ? 0.96 : 0.99),
        borderRadius: BorderRadius.circular(AppSpacing.sheetRadius),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.38 : 0.10),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                rejected ? Icons.block_rounded : Icons.verified_user_outlined,
                color: accent,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(
                        AppSpacing.pillRadius,
                      ),
                    ),
                    child: Text(
                      rejected
                          ? context.l10n.actionNeededCaps
                          : context.l10n.verificationInProgressCaps,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rejected
                        ? context.l10n.applicationNotApproved
                        : context.l10n.waitingForAdminApproval,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rejected
                        ? context.l10n.contactSupportIfMistake
                        : context.l10n.pendingApprovalHi(name),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      height: 1.4,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
