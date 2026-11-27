import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/core/services/app_update_service.dart';

void main() {
  group('compareAppVersions', () {
    test('returns negative when first version is older', () {
      expect(compareAppVersions('1.0.6', '1.0.7'), isNegative);
      expect(compareAppVersions('1.0.0', '1.1.0'), isNegative);
      expect(compareAppVersions('0.9.9', '1.0.0'), isNegative);
      expect(compareAppVersions('1.2.3', '1.2.4'), isNegative);
    });

    test('returns positive when first version is newer', () {
      expect(compareAppVersions('1.0.7', '1.0.6'), isPositive);
      expect(compareAppVersions('2.0.0', '1.9.9'), isPositive);
      expect(compareAppVersions('1.10.0', '1.9.0'), isPositive);
    });

    test('returns zero when versions are identical', () {
      expect(compareAppVersions('1.0.6', '1.0.6'), 0);
      expect(compareAppVersions('1.0', '1.0.0'), 0);
      expect(compareAppVersions('2.0.0.0', '2.0'), 0);
    });

    test('ignores build metadata and pre-release identifiers', () {
      expect(compareAppVersions('1.0.6+12', '1.0.6+15'), 0);
      expect(compareAppVersions('1.0.6+12', '1.0.7+1'), isNegative);
      expect(compareAppVersions('1.0.6-beta', '1.0.6-rc1'), 0);
      expect(compareAppVersions('1.0.6-beta+1', '1.0.7'), isNegative);
    });

    test('handles whitespace and varying dot segment lengths gracefully', () {
      expect(compareAppVersions('  1.0.6  ', '1.0.7'), isNegative);
      expect(compareAppVersions('1.0.0.1', '1.0.0.2'), isNegative);
      expect(compareAppVersions('1.0.1', '1.0'), isPositive);
    });
  });
}
