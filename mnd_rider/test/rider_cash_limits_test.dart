import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/features/earnings/domain/rider_cash_limits.dart';

void main() {
  RiderCashLimits read(Map<String, dynamic>? fees) =>
      RiderCashLimits.fromFees(fees);

  test('reads the two limits separately', () {
    final RiderCashLimits l = read(<String, dynamic>{
      'maxRiderBrumOwedLkr': 1000,
      'maxRiderShopOwedLkr': 0,
      'maxRiderCashOwedLkr': 5000,
    });
    expect(l.brumLkr, 1000);
    expect(l.shopLkr, 0);
  });

  test('uses the old single limit for both until the split is saved', () {
    final RiderCashLimits l =
        read(<String, dynamic>{'maxRiderCashOwedLkr': 5000});
    expect(l.brumLkr, 5000);
    expect(l.shopLkr, 5000);
    expect(
      read(<String, dynamic>{'maxRiderCashInHandLkr': 3000}).shopLkr,
      3000,
    );
  });

  test('falls back to the default for missing or bad values', () {
    expect(read(null).brumLkr, RiderCashLimits.defaultLkr);
    expect(
      read(<String, dynamic>{'maxRiderBrumOwedLkr': -1}).brumLkr,
      RiderCashLimits.defaultLkr,
    );
  });

  test('ratio is capped at full and empty without a limit', () {
    expect(RiderCashLimits.ratio(500, 1000), 0.5);
    expect(RiderCashLimits.ratio(5000, 1000), 1.0);
    expect(RiderCashLimits.ratio(5000, 0), 0);
  });
}
