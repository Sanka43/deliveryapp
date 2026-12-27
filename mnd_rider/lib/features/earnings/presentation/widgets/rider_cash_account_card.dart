import 'package:mnd_rider/l10n/l10n.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/earnings/data/rider_cash_repository.dart';
import 'package:mnd_rider/features/earnings/domain/rider_cash_limits.dart';
import 'package:mnd_rider/features/earnings/presentation/widgets/rider_cash_handover_confirm_dialog.dart';
import 'package:mnd_rider/features/profile/data/rider_profile_repository.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile.dart';

/// Cash the rider is carrying, how close it is to the limit that stops new
/// jobs, and the single button that asks admin to confirm a handover.
///
/// Replaces the old per-order "cash to remit" card: ride commission and shop
/// product cash are now handed over together in one settlement.
class RiderCashAccountCard extends ConsumerStatefulWidget {
  const RiderCashAccountCard({super.key});

  @override
  ConsumerState<RiderCashAccountCard> createState() =>
      _RiderCashAccountCardState();
}

class _RiderCashAccountCardState extends ConsumerState<RiderCashAccountCard> {
  bool _busy = false;

  Future<void> _requestSettlement(
    int owedLkr,
    int yourEarningLkr,
    List<RiderCashBreakdownLine> breakdown,
    int? minimumLkr,
  ) async {
    final RiderCashHandoverResult? result =
        await showRiderCashHandoverConfirmDialog(
          context,
          owedLkr: owedLkr,
          yourEarningLkr: yourEarningLkr,
          breakdown: breakdown,
          minimumLkr: minimumLkr,
        );
    if (result == null) {
      return;
    }
    setState(() => _busy = true);

    final RiderCashRepository repo = ref.read(riderCashRepositoryProvider);
    String? referenceImageUrl;
    if (result.referenceImageBytes != null) {
      final ({String? error, String? url}) uploaded = await repo
          .uploadReferenceImage(result.referenceImageBytes!);
      if (uploaded.error != null) {
        if (!mounted) {
          return;
        }
        setState(() => _busy = false);
        showRiderSnackBar(context, uploaded.error!);
        return;
      }
      referenceImageUrl = uploaded.url;
    }

    final String? err = await repo.requestSettlement(
      method: 'bank',
      amountLkr: result.amountLkr,
      referenceImageUrl: referenceImageUrl,
    );
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    showRiderSnackBar(context, err ?? context.l10n.handoverRequestedSnack);
  }

  @override
  Widget build(BuildContext context) {
    final RiderProfile? profile = ref
        .watch(riderProfileStreamProvider)
        .valueOrNull;
    final AsyncValue<List<RiderCashEntry>> entriesAsync = ref.watch(
      riderOutstandingCashProvider,
    );
    final RiderCashSettlement? pending = ref
        .watch(riderPendingCashSettlementProvider)
        .valueOrNull;
    final RiderCashLimits limits =
        ref.watch(riderCashLimitsProvider).valueOrNull ??
        const RiderCashLimits();

    if (entriesAsync.hasError) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          userFacingError(
            entriesAsync.error!,
            fallback: context.l10n.cashInHandLoadError,
          ),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.error,
          ),
        ),
      );
    }

    final List<RiderCashEntry> entries =
        entriesAsync.valueOrNull ?? const <RiderCashEntry>[];
    // Entries stream newest-first, so among the ones still open (eligible for
    // a new settlement) the last is the oldest — the smallest amount a
    // partial handover must cover, matching the backend's oldest-first whole
    // -job selection in riderRequestCashSettlement.
    final List<RiderCashEntry> openEntries = entries
        .where((RiderCashEntry e) => e.status == 'open')
        .toList();
    final int? oldestOpenOwedLkr = openEntries.isEmpty
        ? null
        : openEntries.last.owedLkr;
    final int cashInHand = profile?.cashInHandLkr ?? 0;
    final int owed = profile?.cashOwedToAdminLkr ?? 0;
    final int advanceCredit = profile?.cashAdvanceCreditLkr ?? 0;
    final bool held = profile?.isCashHeld ?? false;
    final int yourEarning = (cashInHand - owed).clamp(0, cashInHand);

    int foodCash = 0;
    int rideCash = 0;
    int productCash = 0;
    int serviceCharge = 0;
    int commission = 0;
    for (final RiderCashEntry e in entries) {
      if (e.isRide) {
        rideCash += e.cashLkr;
      } else {
        foodCash += e.cashLkr;
      }
      productCash += e.productCashLkr;
      serviceCharge += e.serviceChargeLkr;
      commission += e.rideCommissionLkr;
    }
    // Same split as the two owed limits: shop money, and everything that is
    // BRUM's own (ride/delivery fee + service charge).
    final int brumAmount = serviceCharge + commission;
    final int shopOwed = (profile?.cashOwedShopLkr ?? productCash).clamp(
      0,
      owed,
    );
    final int brumOwed = owed - shopOwed;
    final List<RiderCashBreakdownLine> owedBreakdown = <RiderCashBreakdownLine>[
      if (productCash > 0)
        RiderCashBreakdownLine(
          label: context.l10n.shopMoney,
          amountLkr: productCash,
        ),
      if (brumAmount > 0)
        RiderCashBreakdownLine(
          label: context.l10n.brumFeesLabel,
          amountLkr: brumAmount,
        ),
    ];

    // Nothing collected, nothing pending, and no credit to show — don't take
    // up space.
    if (cashInHand <= 0 &&
        entries.isEmpty &&
        pending == null &&
        advanceCredit <= 0) {
      return const SizedBox.shrink();
    }

    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final double ratio = math.max(
      RiderCashLimits.ratio(brumOwed, limits.brumLkr),
      RiderCashLimits.ratio(shopOwed, limits.shopLkr),
    );
    final Color meterColor = held ? AppColors.errorRed : _meterColorFor(ratio);
    final String statusLabel = held
        ? context.l10n.cashHoldCaps
        : ratio >= 0.75
        ? context.l10n.nearLimitCaps
        : context.l10n.activeCaps;

    final bool hasCollected = entries.isNotEmpty || cashInHand > 0;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(
            color: held
                ? AppColors.errorRed.withValues(alpha: 0.45)
                : cs.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: meterColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: meterColor,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              context.l10n.youOweBrum,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: cs.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: meterColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(
                                AppSpacing.pillRadius,
                              ),
                            ),
                            child: Text(
                              statusLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: meterColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 9.5,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: <Widget>[
                          Text(
                            LkrFormat.money(owed),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                              color: meterColor,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (advanceCredit > 0) _CreditPill(creditLkr: advanceCredit),
              ],
            ),
            if (limits.brumLkr > 0) ...<Widget>[
              const SizedBox(height: 14),
              _OwedMeter(
                label: context.l10n.brumFeesLabel,
                owedLkr: brumOwed,
                limitLkr: limits.brumLkr,
              ),
            ],
            if (limits.shopLkr > 0) ...<Widget>[
              const SizedBox(height: 12),
              _OwedMeter(
                label: context.l10n.shopMoney,
                owedLkr: shopOwed,
                limitLkr: limits.shopLkr,
              ),
            ],
            const SizedBox(height: 10),
            Text(
              held
                  ? context.l10n.cashOverLimitHeld
                  : limits.brumLkr <= 0 && limits.shopLkr <= 0
                  ? context.l10n.cashInHandAmount(LkrFormat.money(cashInHand))
                  : context.l10n.cashInHandAmountWithLimit(
                      LkrFormat.money(cashInHand),
                    ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: held ? AppColors.errorRed : cs.onSurfaceVariant,
                fontWeight: held ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (entries.isNotEmpty) ...<Widget>[
              const SizedBox(height: 14),
              _SourceSplit(foodCashLkr: foodCash, rideCashLkr: rideCash),
            ],
            if (hasCollected) ...<Widget>[
              const SizedBox(height: 14),
              Divider(height: 1, color: cs.outlineVariant),
              const SizedBox(height: 14),
              _OwedBreakdown(
                productCashLkr: productCash,
                serviceChargeLkr: serviceCharge,
                rideCommissionLkr: commission,
                owed: owed,
                yourEarningLkr: yourEarning,
              ),
            ],
            if (advanceCredit > 0) ...<Widget>[
              const SizedBox(height: 14),
              _AdvanceCreditBanner(creditLkr: advanceCredit),
            ],
            if (pending != null) ...<Widget>[
              const SizedBox(height: 14),
              _PendingBanner(settlement: pending),
            ] else if (hasCollected) ...<Widget>[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton.icon(
                  onPressed: (_busy || entries.isEmpty)
                      ? null
                      : () => _requestSettlement(
                          owed,
                          yourEarning,
                          owedBreakdown,
                          oldestOpenOwedLkr,
                        ),
                  style: FilledButton.styleFrom(
                    backgroundColor: held ? AppColors.errorRed : cs.primary,
                    foregroundColor: held ? Colors.white : cs.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.buttonRadius,
                      ),
                    ),
                  ),
                  icon: _busy
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: held ? Colors.white : cs.onPrimary,
                          ),
                        )
                      : const Icon(Icons.upload_outlined, size: 18),
                  label: Text(
                    owed > 0
                        ? context.l10n.handoverCashButtonAmount(
                            LkrFormat.money(owed),
                          )
                        : context.l10n.handoverCashButton,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Color _meterColorFor(double ratio) => ratio >= 1.0
    ? AppColors.errorRed
    : ratio >= 0.65
    ? AppColors.warningAmber
    : AppColors.onlineGreen;

/// One owed amount against its own limit.
class _OwedMeter extends StatelessWidget {
  const _OwedMeter({
    required this.label,
    required this.owedLkr,
    required this.limitLkr,
  });

  final String label;
  final int owedLkr;
  final int limitLkr;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final double ratio = RiderCashLimits.ratio(owedLkr, limitLkr);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '${LkrFormat.money(owedLkr)} / ${LkrFormat.money(limitLkr)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: cs.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(_meterColorFor(ratio)),
          ),
        ),
      ],
    );
  }
}

/// Cash in hand split by where it came from — a rider mixing food deliveries
/// and passenger rides carries one running total, but recognises the two
/// sources separately.
class _SourceSplit extends StatelessWidget {
  const _SourceSplit({required this.foodCashLkr, required this.rideCashLkr});

  final int foodCashLkr;
  final int rideCashLkr;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    Widget stat(String label, int amountLkr) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              LkrFormat.money(amountLkr),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: <Widget>[
          stat(context.l10n.foodDeliveriesLabel, foodCashLkr),
          Container(width: 1, height: 30, color: cs.outlineVariant),
          const SizedBox(width: 12),
          stat(context.l10n.ridesLabel, rideCashLkr),
        ],
      ),
    );
  }
}

/// The owed breakdown (shop money, then BRUM's fee + service charge), plus the rider's own kept earning
/// shown with equal prominence — not just a caption underneath.
class _OwedBreakdown extends StatelessWidget {
  const _OwedBreakdown({
    required this.productCashLkr,
    required this.serviceChargeLkr,
    required this.rideCommissionLkr,
    required this.owed,
    required this.yourEarningLkr,
  });

  final int productCashLkr;
  final int serviceChargeLkr;
  final int rideCommissionLkr;
  final int owed;
  final int yourEarningLkr;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    Widget itemLine(String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    Widget tile({
      required String label,
      required int amountLkr,
      required Color color,
    }) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                LkrFormat.money(amountLkr),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final int brumAmount = serviceChargeLkr + rideCommissionLkr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (productCashLkr > 0 || brumAmount > 0) ...<Widget>[
          if (productCashLkr > 0)
            itemLine(context.l10n.shopMoney, LkrFormat.money(productCashLkr)),
          if (brumAmount > 0)
            itemLine(context.l10n.brumFeesLabel, LkrFormat.money(brumAmount)),
          const SizedBox(height: 6),
        ],
        Row(
          children: <Widget>[
            tile(
              label: context.l10n.toAdminCaps,
              amountLkr: owed,
              color: AppColors.warningAmber,
            ),
            const SizedBox(width: 10),
            tile(
              label: context.l10n.yourKeepCaps,
              amountLkr: yourEarningLkr,
              color: AppColors.onlineGreen,
            ),
          ],
        ),
      ],
    );
  }
}

/// Compact top-of-card indicator so a standing advance credit is visible at
/// a glance without reading down to [_AdvanceCreditBanner]'s explanation.
class _CreditPill extends StatelessWidget {
  const _CreditPill({required this.creditLkr});

  final int creditLkr;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.onlineGreen.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.savings_outlined,
            size: 14,
            color: AppColors.onlineGreen,
          ),
          const SizedBox(width: 4),
          Text(
            context.l10n.creditBadge(LkrFormat.money(creditLkr)),
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.onlineGreen,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rupees the rider previously deposited beyond what they owed at the time
/// (e.g. rounding up for a bank deposit machine that only takes round
/// hundreds) — held as credit and automatically netted off future owed
/// amounts, so it's shown here purely for the rider's own peace of mind.
class _AdvanceCreditBanner extends StatelessWidget {
  const _AdvanceCreditBanner({required this.creditLkr});

  final int creditLkr;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.onlineGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.savings_outlined,
            size: 18,
            color: AppColors.onlineGreen,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.creditFromOverDeposit(LkrFormat.money(creditLkr)),
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingBanner extends StatelessWidget {
  const _PendingBanner({required this.settlement});

  final RiderCashSettlement settlement;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningAmber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.hourglass_top, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.waitingAdminConfirmAmount(
                LkrFormat.money(settlement.amountLkr),
              ),
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
