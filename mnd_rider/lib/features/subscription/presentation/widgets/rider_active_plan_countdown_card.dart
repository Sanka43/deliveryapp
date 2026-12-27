import 'package:mnd_rider/l10n/l10n.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/features/subscription/domain/rider_active_plan.dart';
import 'package:mnd_rider/features/subscription/presentation/providers/rider_active_plan_provider.dart';

/// Card showing the rider's active subscription plan with a real-time ticking countdown timer.
class RiderActivePlanCountdownCard extends ConsumerStatefulWidget {
  const RiderActivePlanCountdownCard({
    super.key,
    this.margin = const EdgeInsets.symmetric(vertical: 8),
    this.showExtendButton = true,
  });

  final EdgeInsetsGeometry margin;
  final bool showExtendButton;

  @override
  ConsumerState<RiderActivePlanCountdownCard> createState() =>
      _RiderActivePlanCountdownCardState();
}

class _RiderActivePlanCountdownCardState
    extends ConsumerState<RiderActivePlanCountdownCard> {
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    // Tick every 1 second to update the digital countdown
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<RiderActivePlan?> activePlanAsync = ref.watch(
      riderActivePlanStreamProvider,
    );
    final RiderActivePlan? plan = activePlanAsync.valueOrNull;

    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    final bool hasActivePlan = plan != null && plan.isActive;

    if (!hasActivePlan) {
      return _buildNoActivePlanCard(context, plan);
    }

    final Duration rem = plan.remainingDuration;
    final int totalSeconds = rem.inSeconds;
    final bool isExpiringSoon = rem.inHours < 24;

    final int days = rem.inDays;
    final int hours = rem.inHours % 24;
    final int minutes = rem.inMinutes % 60;
    final int seconds = rem.inSeconds % 60;

    final Color accentColor = isExpiringSoon
        ? AppColors.warningAmber
        : (plan.isFreeTrial
              ? AppColors.brandPrimaryDark
              : AppColors.successGreen);

    // Compute progress ratio (remaining / total) safely
    double progress = 1.0;
    try {
      final DateTime? purchased = plan.purchasedAt;
      if (purchased != null) {
        final int totalMs = plan.expiresAt.difference(purchased).inMilliseconds;
        if (totalMs > 0) {
          final int elapsedMs = DateTime.now()
              .difference(purchased)
              .inMilliseconds;
          final double ratio = 1.0 - (elapsedMs / totalMs);
          progress = ratio.isNaN || ratio.isInfinite
              ? 1.0
              : ratio.clamp(0.0, 1.0);
        }
      } else {
        final int totalMs = plan.durationDays * 24 * 3600 * 1000;
        if (totalMs > 0) {
          final double ratio = (totalSeconds * 1000) / totalMs;
          progress = ratio.isNaN || ratio.isInfinite
              ? 1.0
              : ratio.clamp(0.0, 1.0);
        }
      }
    } catch (_) {
      progress = 1.0;
    }

    final String expiryText = DateFormat(
      'd MMM yyyy, hh:mm a',
    ).format(plan.expiresAt);

    return Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1.25,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Header: Title + Status Pill
            Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    plan.isFreeTrial
                        ? Icons.card_giftcard_rounded
                        : (isExpiringSoon
                              ? Icons.hourglass_top_rounded
                              : Icons.verified_rounded),
                    color: accentColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        plan.isFreeTrial
                            ? context.l10n.freeTrial3Day
                            : plan.planTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        context.l10n.unlimitedRidesZeroCommission,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isExpiringSoon
                            ? context.l10n.expiringSoon
                            : context.l10n.activeBadge,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Digital Countdown Timer Display
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                _buildCountdownBox(
                  context,
                  days,
                  context.l10n.countdownDays,
                  accentColor,
                ),
                _buildSeparator(context),
                _buildCountdownBox(
                  context,
                  hours,
                  context.l10n.countdownHours,
                  accentColor,
                ),
                _buildSeparator(context),
                _buildCountdownBox(
                  context,
                  minutes,
                  context.l10n.countdownMins,
                  accentColor,
                ),
                _buildSeparator(context),
                _buildCountdownBox(
                  context,
                  seconds,
                  context.l10n.countdownSecs,
                  accentColor,
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: cs.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              ),
            ),

            const SizedBox(height: 12),

            // Expiry Date + Extend Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.event_available_outlined,
                        size: 15,
                        color: cs.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          context.l10n.validUntil(expiryText),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.showExtendButton)
                  TextButton.icon(
                    onPressed: () => context.push(RoutePaths.riderPlans),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(
                      context.l10n.extendButton,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      visualDensity: VisualDensity.compact,
                      foregroundColor: accentColor,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdownBox(
    BuildContext context,
    int value,
    String label,
    Color accentColor,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        child: Column(
          children: <Widget>[
            Text(
              value.toString().padLeft(2, '0'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: cs.onSurface,
                letterSpacing: -0.5,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: cs.onSurfaceVariant,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeparator(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Text(
        ':',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: Theme.of(
            context,
          ).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
      ),
    );
  }

  Widget _buildNoActivePlanCard(BuildContext context, RiderActivePlan? plan) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    final bool wasExpired = plan != null && !plan.isActive;

    return Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.errorRed.withValues(alpha: 0.35),
          width: 1.25,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.errorRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.timer_off_outlined,
                    color: AppColors.errorRed,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        wasExpired
                            ? context.l10n.subscriptionExpired
                            : context.l10n.noActiveSubscription,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        context.l10n.payPerRideNote,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    wasExpired
                        ? context.l10n.expiredBadge
                        : context.l10n.inactiveBadge,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.errorRed,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              context.l10n.planOptionalExplainer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () => context.push(RoutePaths.riderPlans),
                icon: const Icon(Icons.flash_on_rounded, size: 18),
                label: Text(
                  context.l10n.chooseSubscriptionPlan,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
