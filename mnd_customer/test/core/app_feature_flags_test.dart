import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/core/config/app_feature_flags.dart';

void main() {
  group('AppFeatureFlags', () {
    test('defaults to Rides and Jobs launch mode with Food & Grocery disabled', () {
      expect(AppFeatureFlags.enableFoodAndGrocery, isFalse);
      expect(AppFeatureFlags.enableRides, isTrue);
      expect(AppFeatureFlags.enableJobs, isTrue);
    });
  });
}
