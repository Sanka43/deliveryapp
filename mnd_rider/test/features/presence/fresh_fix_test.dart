import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/features/presence/data/rider_presence_repository.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 22, 21, 0);
  test('last known fix within 2 minutes is used', () {
    expect(isFreshFix(now.subtract(const Duration(seconds: 119)), now), isTrue);
  });
  test('last known fix older than 2 minutes is skipped', () {
    expect(isFreshFix(now.subtract(const Duration(minutes: 3)), now), isFalse);
  });
}
