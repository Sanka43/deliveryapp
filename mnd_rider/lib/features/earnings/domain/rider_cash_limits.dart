/// What a rider may owe before new jobs stop, from `platform_config/fees`.
/// The two limits are separate and 0 means no limit. Mirrors `cashOwedLimits`
/// in functions/src/platformConfig.ts.
class RiderCashLimits {
  const RiderCashLimits({
    this.brumLkr = defaultLkr,
    this.shopLkr = defaultLkr,
  });

  /// Configs saved before the split carry one limit, used for both.
  factory RiderCashLimits.fromFees(Map<String, dynamic>? fees) {
    final Object? old =
        fees?['maxRiderCashOwedLkr'] ?? fees?['maxRiderCashInHandLkr'];
    return RiderCashLimits(
      brumLkr: _read(fees?['maxRiderBrumOwedLkr'] ?? old),
      shopLkr: _read(fees?['maxRiderShopOwedLkr'] ?? old),
    );
  }

  static const int defaultLkr = 7000;

  /// Ride and delivery fees plus service charge.
  final int brumLkr;

  /// Shop product cash from COD orders.
  final int shopLkr;

  static int _read(Object? raw) =>
      raw is num && raw >= 0 ? raw.round() : defaultLkr;

  /// How full [owed] is against [limit], 0 to 1. No limit is never full.
  static double ratio(int owed, int limit) =>
      limit <= 0 ? 0 : (owed / limit).clamp(0.0, 1.0).toDouble();
}
