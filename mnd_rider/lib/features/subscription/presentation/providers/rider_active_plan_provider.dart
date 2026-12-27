import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/features/subscription/data/rider_plan_repository.dart';
import 'package:mnd_rider/features/subscription/domain/rider_active_plan.dart';
import 'package:mnd_rider/features/subscription/domain/rider_plan.dart';

/// Stream of the rider's current active subscription plan.
final StreamProvider<RiderActivePlan?> riderActivePlanStreamProvider =
    StreamProvider<RiderActivePlan?>((Ref ref) {
      final User? user = ref.watch(firebaseAuthProvider).currentUser;
      if (user == null) {
        return Stream<RiderActivePlan?>.value(null);
      }
      return ref.watch(riderPlanRepositoryProvider).watchActivePlan(user.uid);
    });

/// Convenience provider: returns true if the rider currently has a valid, active plan.
final Provider<bool> riderHasActivePlanProvider = Provider<bool>((Ref ref) {
  final AsyncValue<RiderActivePlan?> planAsync = ref.watch(
    riderActivePlanStreamProvider,
  );
  return planAsync.valueOrNull?.isActive ?? false;
});

/// Stream of available subscription plans with pricing from platform_config.
final StreamProvider<List<RiderPlan>> riderPlanPricingProvider =
    StreamProvider<List<RiderPlan>>((Ref ref) {
      return ref.watch(riderPlanRepositoryProvider).watchPlanPricing();
    });

/// Stream of any pending bank transfer purchase awaiting Admin approval.
final StreamProvider<Map<String, dynamic>?> riderPendingBankTransferProvider =
    StreamProvider<Map<String, dynamic>?>((Ref ref) {
      final User? user = ref.watch(firebaseAuthProvider).currentUser;
      if (user == null) {
        return Stream<Map<String, dynamic>?>.value(null);
      }
      return ref
          .watch(riderPlanRepositoryProvider)
          .watchPendingBankTransfer(user.uid);
    });
