import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:mnd_rider/features/subscription/domain/rider_fee.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_fee_line.dart';

void main() {
  test('fee math matches the server', () {
    expect(const RiderFee.percent(10).feeOn(1000), 100);
    expect(const RiderFee.percent(12.5).feeOn(225), 28);
    expect(const RiderFee.percent(10).feeOn(0), 0);
    expect(const RiderFee.fixed(50).feeOn(1000), 50);
    expect(const RiderFee.fixed(50).feeOn(30), 30);
    expect(const RiderFee.plan().feeOn(1000), 0);
  });

  test('config: percent only when valid, else the flat amount', () {
    final RiderFeeRates rates = RiderFeeRates.fromConfig(<String, dynamic>{
      'rideCommissionType': 'percent',
      'rideCommissionLkr': 30,
      'rideCommissionPercent': 10,
      'orderRiderCommissionType': 'percent',
      'orderRiderCommissionLkr': 20,
    });
    expect(rates.ride.feeOn(1000), 100);
    expect(rates.delivery.feeOn(200), 20);
    expect(rates.summary, contains('10% per ride'));
    expect(RiderFeeRates.fromConfig(null).ride.isFree, isTrue);
  });

  test('locked fee is read only for its own rider', () {
    final Map<String, Object> raw = <String, Object>{
      'type': 'percent',
      'value': 10,
      'source': 'per_ride',
      'riderId': 'r1',
    };
    expect(RiderFee.fromLocked(raw, riderId: 'r1')!.feeOn(1000), 100);
    expect(RiderFee.fromLocked(raw, riderId: 'r2'), isNull);
    expect(RiderFee.fromLocked(null, riderId: 'r1'), isNull);
    expect(
      RiderFee.fromLocked(
        <String, Object>{...raw, 'source': 'subscription', 'value': 0},
        riderId: 'r1',
      )!.fromPlan,
      isTrue,
    );
  });

  test('labels say what to hand over and what is kept', () {
    final String cash = RiderFeeLine.labelFor(
      l10n: lookupAppLocalizations(const Locale('en')),
      fee: const RiderFee.percent(10),
      amountLkr: 1000,
      isDelivery: false,
      isCash: true,
    );
    expect(cash, allOf(contains('Hand over'), contains('(10%)'), contains('900')));
    expect(
      RiderFeeLine.labelFor(
      l10n: lookupAppLocalizations(const Locale('en')),
        fee: const RiderFee.percent(10),
        amountLkr: 0,
        isDelivery: true,
      ),
      'BRUM fee: 10% of the delivery fee',
    );
  });
}
