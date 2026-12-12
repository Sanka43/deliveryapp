import 'package:mnd_rider/core/utils/lkr_format.dart';

/// What a rider pays BRUM for one job. Mirrors functions/src/riderFeeLogic.ts,
/// which is what actually charges; this copy only tells the rider beforehand.
///
/// A plan is optional: riders on an active plan pay nothing per job, everyone
/// else pays a flat amount or a percentage, whichever the admin picked.
class RiderFee {
  const RiderFee.fixed(int lkr)
      : isPercent = false,
        value = lkr,
        fromPlan = false;

  const RiderFee.percent(num percent)
      : isPercent = true,
        value = percent,
        fromPlan = false;

  /// Covered by the rider's plan.
  const RiderFee.plan()
      : isPercent = false,
        value = 0,
        fromPlan = true;

  final bool isPercent;

  /// Whole rupees when fixed, 0-100 when percent.
  final num value;
  final bool fromPlan;

  /// Rate from `platform_config/fees`. Anything but a valid percent setup
  /// falls back to the flat amount, same as the server.
  factory RiderFee.fromConfig({
    required Object? type,
    required Object? fixedLkr,
    required Object? percent,
  }) {
    if (type == 'percent' && percent is num && percent >= 0 && percent <= 100) {
      return RiderFee.percent(percent);
    }
    final num lkr = fixedLkr is num && fixedLkr.isFinite ? fixedLkr : 0;
    return RiderFee.fixed(lkr <= 0 ? 0 : lkr.round());
  }

  /// The `riderFee` the server locked on an accepted job, or null when there
  /// is none yet, it is malformed, or it belongs to another rider.
  static RiderFee? fromLocked(Object? raw, {required String? riderId}) {
    if (raw is! Map) {
      return null;
    }
    final Object? value = raw['value'];
    if (raw['riderId'] != riderId || value is! num || value < 0) {
      return null;
    }
    if (raw['source'] == 'subscription') {
      return const RiderFee.plan();
    }
    return switch (raw['type']) {
      'percent' when value <= 100 => RiderFee.percent(value),
      'fixed' => RiderFee.fixed(value.round()),
      _ => null,
    };
  }

  /// Whole rupees BRUM keeps out of [amountLkr]. Never above it.
  int feeOn(int amountLkr) {
    if (amountLkr <= 0) {
      return 0;
    }
    final int raw =
        isPercent ? (amountLkr * value / 100).round() : value.round();
    return raw.clamp(0, amountLkr);
  }

  bool get isFree => value <= 0;

  /// `10%` or `LKR 50`.
  String get rateLabel {
    if (!isPercent) {
      return LkrFormat.money(value.round());
    }
    return value == value.roundToDouble() ? '${value.round()}%' : '$value%';
  }
}

/// Current per-job rates for riders without a plan.
class RiderFeeRates {
  const RiderFeeRates({required this.ride, required this.delivery});

  final RiderFee ride;
  final RiderFee delivery;

  factory RiderFeeRates.fromConfig(Map<String, dynamic>? data) {
    return RiderFeeRates(
      ride: RiderFee.fromConfig(
        type: data?['rideCommissionType'],
        fixedLkr: data?['rideCommissionLkr'],
        percent: data?['rideCommissionPercent'],
      ),
      delivery: RiderFee.fromConfig(
        type: data?['orderRiderCommissionType'],
        fixedLkr: data?['orderRiderCommissionLkr'],
        percent: data?['orderRiderCommissionPercent'],
      ),
    );
  }

  /// `LKR 50 per ride · 10% per delivery`.
  String get summary => ride.isFree && delivery.isFree
      ? 'No BRUM fee right now'
      : '${ride.rateLabel} per ride · ${delivery.rateLabel} per delivery';
}
