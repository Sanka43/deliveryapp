import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/constants/firebase_collections.dart';
import 'package:mnd_rider/features/subscription/domain/rider_active_plan.dart';
import 'package:mnd_rider/features/subscription/domain/rider_plan.dart';

final Provider<RiderPlanRepository> riderPlanRepositoryProvider =
    Provider<RiderPlanRepository>((Ref ref) {
  return RiderPlanRepository(
    firestore: ref.watch(firestoreProvider),
    functions: ref.watch(firebaseFunctionsProvider),
  );
});

class PlanCheckoutResponse {
  const PlanCheckoutResponse({
    required this.purchaseId,
    required this.checkoutUrl,
    required this.checkoutPageUrl,
  });

  final String purchaseId;
  final String checkoutUrl;
  final String checkoutPageUrl;
}

class RiderPlanRepository {
  const RiderPlanRepository({
    required FirebaseFirestore firestore,
    required FirebaseFunctions functions,
  })  : _firestore = firestore,
        _functions = functions;

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  /// Default fallback plans if Firestore config document has not been created yet.
  static const List<RiderPlan> defaultPlans = <RiderPlan>[
    RiderPlan(planKey: 'plan_1day', durationDays: 1, priceLkr: 200, title: '1-Day Plan'),
    RiderPlan(planKey: 'plan_7day', durationDays: 7, priceLkr: 800, title: '7-Day Plan'),
    RiderPlan(planKey: 'plan_14day', durationDays: 14, priceLkr: 1400, title: '14-Day Plan'),
    RiderPlan(planKey: 'plan_30day', durationDays: 30, priceLkr: 2500, title: '30-Day Plan'),
  ];

  /// Stream of plan prices configured in admin panel (`platform_config/rider_plans`).
  Stream<List<RiderPlan>> watchPlanPricing() {
    return _firestore
        .collection(FirebaseCollections.platformConfig)
        .doc(FirebaseCollections.riderPlansDocId)
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snap) {
      if (!snap.exists || snap.data() == null) {
        return defaultPlans;
      }
      final Map<String, dynamic> data = snap.data()!;
      final List<RiderPlan> plans = <RiderPlan>[];
      final List<String> orderedKeys = <String>[
        'plan_1day',
        'plan_7day',
        'plan_14day',
        'plan_30day',
      ];
      for (final String key in orderedKeys) {
        final Object? raw = data[key];
        if (raw is Map<String, dynamic>) {
          plans.add(RiderPlan.fromMap(key, raw));
        } else {
          final RiderPlan fallback = defaultPlans.firstWhere(
            (RiderPlan p) => p.planKey == key,
            orElse: () => RiderPlan(planKey: key, durationDays: 1, priceLkr: 200, title: key),
          );
          plans.add(fallback);
        }
      }
      return plans;
    });
  }

  /// Stream of active plan for a specific rider.
  Stream<RiderActivePlan?> watchActivePlan(String riderUid) {
    if (riderUid.isEmpty) {
      return Stream<RiderActivePlan?>.value(null);
    }
    return _firestore
        .collection(FirebaseCollections.riders)
        .doc(riderUid)
        .collection(FirebaseCollections.riderActivePlan)
        .doc(FirebaseCollections.riderActivePlanCurrentId)
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snap) {
      if (!snap.exists || snap.data() == null) {
        return null;
      }
      return RiderActivePlan.fromFirestore(snap.data()!);
    });
  }

  /// Calls Cloud Function `claimRiderFreeTrial` to activate 3-day trial.
  Future<void> claimFreeTrial() async {
    final HttpsCallable callable = _functions.httpsCallable('claimRiderFreeTrial');
    await callable.call<dynamic>();
  }

  /// Calls Cloud Function `createRiderPlanCheckout` to initiate payment.
  Future<PlanCheckoutResponse> createCheckout(String planKey) async {
    final HttpsCallable callable = _functions.httpsCallable('createRiderPlanCheckout');
    final HttpsCallableResult<dynamic> result = await callable.call<dynamic>(
      <String, dynamic>{'planKey': planKey},
    );
    final Map<String, dynamic> data =
        Map<String, dynamic>.from(result.data as Map<dynamic, dynamic>);
    return PlanCheckoutResponse(
      purchaseId: data['purchaseId'] as String? ?? '',
      checkoutUrl: data['checkoutUrl'] as String? ?? '',
      checkoutPageUrl: data['checkoutPageUrl'] as String? ?? '',
    );
  }

  /// Calls Cloud Function `verifyRiderPlanPurchase` to verify activation status or complete sandbox payment.
  Future<Map<String, dynamic>> verifyPayment(
    String purchaseId, {
    bool sandboxComplete = false,
  }) async {
    final HttpsCallable callable = _functions.httpsCallable('verifyRiderPlanPurchase');
    final HttpsCallableResult<dynamic> result = await callable.call<dynamic>(
      <String, dynamic>{
        'purchaseId': purchaseId,
        'sandboxComplete': sandboxComplete,
      },
    );
    return Map<String, dynamic>.from(result.data as Map<dynamic, dynamic>);
  }

  /// Calls Cloud Function `buyRiderPlanWithWallet` to purchase plan from wallet balance.
  Future<Map<String, dynamic>> buyWithWallet(String planKey) async {
    final HttpsCallable callable = _functions.httpsCallable('buyRiderPlanWithWallet');
    final HttpsCallableResult<dynamic> result = await callable.call<dynamic>(
      <String, dynamic>{'planKey': planKey},
    );
    return Map<String, dynamic>.from(result.data as Map<dynamic, dynamic>);
  }

  /// Calls Cloud Function `submitRiderPlanBankTransfer` to submit a deposit slip for approval.
  Future<Map<String, dynamic>> submitBankTransfer({
    required String planKey,
    required String slipImageUrl,
    String? reference,
  }) async {
    final HttpsCallable callable = _functions.httpsCallable('submitRiderPlanBankTransfer');
    final HttpsCallableResult<dynamic> result = await callable.call<dynamic>(
      <String, dynamic>{
        'planKey': planKey,
        'slipImageUrl': slipImageUrl,
        if (reference != null && reference.trim().isNotEmpty)
          'reference': reference.trim(),
      },
    );
    return Map<String, dynamic>.from(result.data as Map<dynamic, dynamic>);
  }

  /// Watch any pending bank transfer purchase awaiting Admin approval.
  Stream<Map<String, dynamic>?> watchPendingBankTransfer(String riderUid) {
    if (riderUid.isEmpty) {
      return Stream<Map<String, dynamic>?>.value(null);
    }
    return _firestore
        .collection('rider_plan_purchases')
        .where('riderId', isEqualTo: riderUid)
        .where('paymentProvider', isEqualTo: 'bank_transfer')
        .where('status', isEqualTo: 'pending_approval')
        .limit(1)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
      if (snap.docs.isEmpty) return null;
      return snap.docs.first.data();
    });
  }
}
