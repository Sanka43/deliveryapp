import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/core/utils/geohash.dart';

void main() {
  test('matches known geohashes', () {
    expect(encodeGeohash(57.64911, 10.40744, precision: 11), 'u4pruydqqvj');
    expect(encodeGeohash(6.9271, 79.8612).length, 9);
    expect(encodeGeohash(42.6, -5.6, precision: 5), 'ezs42');
  });
}
