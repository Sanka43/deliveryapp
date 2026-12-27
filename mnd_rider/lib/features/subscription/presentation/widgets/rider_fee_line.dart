import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/features/subscription/domain/rider_active_plan.dart';
import 'package:mnd_rider/features/subscription/domain/rider_fee.dart';
import 'package:mnd_rider/features/subscription/presentation/providers/rider_active_plan_provider.dart';
import 'package:mnd_rider/features/subscription/presentation/providers/rider_fee_provider.dart';

/// One line telling the rider what BRUM takes from a job and what they keep,
/// shown before they accept. Renders nothing until the rates are known, so a
/// wrong amount is never flashed.
class RiderFeeLine extends ConsumerWidget {
  /// [locked] is the fee fixed at accept time; null for an open offer.
  const RiderFeeLine.ride({
    super.key,
    required int fareLkr,
    required bool this.isCash,
    this.locked,
    this.textAlign = TextAlign.center,
  }) : amountLkr = fareLkr,
       isDelivery = false;

  /// [feeLkr] is the delivery fee, or 0 while it is only known after the trip.
  const RiderFeeLine.delivery({
    super.key,
    required int feeLkr,
    this.textAlign = TextAlign.center,
  }) : amountLkr = feeLkr,
       isDelivery = true,
       isCash = null,
       locked = null;

  final int amountLkr;
  final bool isDelivery;
  final bool? isCash;
  final RiderFee? locked;
  final TextAlign textAlign;

  static String labelFor({
    required AppLocalizations l10n,
    required RiderFee fee,
    required int amountLkr,
    required bool isDelivery,
    bool? isCash,
  }) {
    if (fee.fromPlan) {
      return l10n.feePlanActive;
    }
    if (amountLkr <= 0) {
      return fee.isPercent
          ? (isDelivery
                ? l10n.feeRateOfDelivery(fee.rateLabel)
                : l10n.feeRateOfFare(fee.rateLabel))
          : l10n.feeRate(fee.rateLabel);
    }
    final int charge = fee.feeOn(amountLkr);
    final String rate = fee.isPercent ? ' (${fee.rateLabel})' : '';
    final String keep = l10n.feeYouKeep(LkrFormat.money(amountLkr - charge));
    return (isCash ?? false)
        ? l10n.feeHandOver(LkrFormat.money(charge), rate, keep)
        : l10n.feeCharged(LkrFormat.money(charge), rate, keep);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    RiderFee? fee = locked;
    if (fee == null) {
      final AsyncValue<RiderActivePlan?> plan = ref.watch(
        riderActivePlanStreamProvider,
      );
      final RiderFeeRates? rates = ref.watch(riderFeeRatesProvider).valueOrNull;
      if (!plan.hasValue || rates == null) {
        return const SizedBox.shrink();
      }
      fee = (plan.value?.isActive ?? false)
          ? const RiderFee.plan()
          : (isDelivery ? rates.delivery : rates.ride);
    }
    if (fee.isFree && !fee.fromPlan) {
      return const SizedBox.shrink();
    }
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        labelFor(
          l10n: context.l10n,
          fee: fee,
          amountLkr: amountLkr,
          isDelivery: isDelivery,
          isCash: isCash,
        ),
        textAlign: textAlign,
        style: theme.textTheme.bodySmall?.copyWith(
          color: fee.fromPlan
              ? AppColors.onlineGreen
              : theme.colorScheme.onSurface,
          fontWeight: FontWeight.w700,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
