import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/features/subscription/domain/rider_active_plan.dart';
import 'package:mnd_rider/features/subscription/domain/rider_plan.dart';

void main() {
  group('RiderPlan', () {
    test('displayName and durationLabel format correctly', () {
      const RiderPlan p1 = RiderPlan(planKey: 'plan_1day', durationDays: 1, priceLkr: 200, title: '1-Day');
      expect(p1.displayName, '1 Day Plan');
      expect(p1.durationLabel, '24 Hours');

      const RiderPlan p7 = RiderPlan(planKey: 'plan_7day', durationDays: 7, priceLkr: 800, title: '7-Day');
      expect(p7.displayName, '7 Days Plan');
      expect(p7.durationLabel, '7 Days');
    });

    test('fromMap parses map safely with fallbacks', () {
      final RiderPlan plan = RiderPlan.fromMap('custom', <String, dynamic>{
        'durationDays': 14,
        'priceLkr': 1400,
        'title': 'Fortnightly',
      });
      expect(plan.planKey, 'custom');
      expect(plan.durationDays, 14);
      expect(plan.priceLkr, 1400);
      expect(plan.originalPriceLkr, isNull);
      expect(plan.hasDiscount, isFalse);
      expect(plan.discountPercent, 0);
      expect(plan.title, 'Fortnightly');
    });

    test('calculates discount and savings when originalPriceLkr is set', () {
      final RiderPlan discounted = RiderPlan.fromMap('plan_30day', <String, dynamic>{
        'durationDays': 30,
        'priceLkr': 2500,
        'originalPriceLkr': 3000,
        'title': '30-Day Plan',
      });
      expect(discounted.hasDiscount, isTrue);
      expect(discounted.savingsLkr, 500);
      expect(discounted.discountPercent, 17); // (500 / 3000) * 100 ~ 17%
      expect(discounted.originalPriceLkr, 3000);
    });

    test('hasDiscount is false when original price is lower than or equal to selling price', () {
      final RiderPlan noDiscount = RiderPlan.fromMap('plan_1day', <String, dynamic>{
        'durationDays': 1,
        'priceLkr': 200,
        'originalPriceLkr': 200,
        'title': '1-Day Plan',
      });
      expect(noDiscount.hasDiscount, isFalse);
      expect(noDiscount.discountPercent, 0);
      expect(noDiscount.savingsLkr, 0);
    });
  });

  group('RiderActivePlan', () {
    test('isActive returns true only when status is active and expiresAt is in future', () {
      final RiderActivePlan active = RiderActivePlan(
        planKey: 'plan_7day',
        planTitle: '7-Day Plan',
        durationDays: 7,
        priceLkr: 800,
        status: 'active',
        expiresAt: DateTime.now().add(const Duration(days: 3)),
      );
      expect(active.isActive, isTrue);

      final RiderActivePlan expired = RiderActivePlan(
        planKey: 'plan_7day',
        planTitle: '7-Day Plan',
        durationDays: 7,
        priceLkr: 800,
        status: 'active',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 5)),
      );
      expect(expired.isActive, isFalse);

      final RiderActivePlan cancelled = RiderActivePlan(
        planKey: 'plan_7day',
        planTitle: '7-Day Plan',
        durationDays: 7,
        priceLkr: 800,
        status: 'cancelled',
        expiresAt: DateTime.now().add(const Duration(days: 3)),
      );
      expect(cancelled.isActive, isFalse);
    });

    test('remainingLabel returns human friendly string', () {
      final RiderActivePlan multiDay = RiderActivePlan(
        planKey: 'plan_7day',
        planTitle: '7-Day Plan',
        durationDays: 7,
        priceLkr: 800,
        status: 'active',
        expiresAt: DateTime.now().add(const Duration(days: 4, hours: 2)),
      );
      expect(multiDay.remainingLabel, contains('days remaining'));

      final RiderActivePlan hourly = RiderActivePlan(
        planKey: 'plan_1day',
        planTitle: '1-Day Plan',
        durationDays: 1,
        priceLkr: 200,
        status: 'active',
        expiresAt: DateTime.now().add(const Duration(hours: 5)),
      );
      expect(hourly.remainingLabel, contains('hrs remaining'));
    });

    test('remainingDuration returns zero for expired plan and exact duration for active plan', () {
      final RiderActivePlan expired = RiderActivePlan(
        planKey: 'plan_1day',
        planTitle: '1-Day Plan',
        durationDays: 1,
        priceLkr: 200,
        status: 'expired',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 10)),
      );
      expect(expired.remainingDuration, Duration.zero);

      final DateTime futureDate = DateTime.now().add(const Duration(days: 2, hours: 3, minutes: 4));
      final RiderActivePlan active = RiderActivePlan(
        planKey: 'plan_7day',
        planTitle: '7-Day Plan',
        durationDays: 7,
        priceLkr: 800,
        status: 'active',
        expiresAt: futureDate,
      );
      final Duration rem = active.remainingDuration;
      expect(rem.inDays, 2);
      expect(rem.inHours % 24, 3);
      expect(rem.inMinutes % 60, anyOf(3, 4));
    });
  });
}
