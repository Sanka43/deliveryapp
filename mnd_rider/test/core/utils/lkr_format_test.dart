import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';

void main() {
  test('money groups thousands like the server', () {
    expect(LkrFormat.money(0), 'Rs. 0');
    expect(LkrFormat.money(850), 'Rs. 850');
    expect(LkrFormat.money(1250), 'Rs. 1,250');
    expect(LkrFormat.money(1249.6), 'Rs. 1,250');
    expect(LkrFormat.money(1234567), 'Rs. 1,234,567');
    expect(LkrFormat.money(-1500), 'Rs. -1,500');
  });

  test('moneyDecimal keeps cents only when present', () {
    expect(LkrFormat.moneyDecimal(1250), 'Rs. 1,250');
    expect(LkrFormat.moneyDecimal(1250.5), 'Rs. 1,250.50');
    expect(LkrFormat.moneyDecimal(99.99), 'Rs. 99.99');
  });
}
