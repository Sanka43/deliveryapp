import 'package:cloud_firestore/cloud_firestore.dart';

/// Active subscription state of the rider: `riders/{uid}/active_plan/current`.
class RiderActivePlan {
  const RiderActivePlan({
    required this.planKey,
    required this.planTitle,
    required this.durationDays,
    required this.priceLkr,
    required this.status,
    required this.expiresAt,
    this.isFreeTrial = false,
    this.purchasedAt,
    this.lastPurchaseId,
  });

  final String planKey;
  final String planTitle;
  final int durationDays;
  final int priceLkr;
  final String status;
  final DateTime expiresAt;
  final bool isFreeTrial;
  final DateTime? purchasedAt;
  final String? lastPurchaseId;

  bool get isActive {
    final bool activeStatus = status.trim().toLowerCase() == 'active';
    return activeStatus && expiresAt.isAfter(DateTime.now());
  }

  Duration get remainingDuration {
    final DateTime now = DateTime.now();
    if (!isActive) return Duration.zero;
    return expiresAt.difference(now);
  }

  String get remainingLabel {
    if (!isActive) {
      return 'Expired';
    }
    final Duration rem = remainingDuration;
    final int days = rem.inDays;
    if (days >= 2) {
      return '$days days remaining';
    }
    final int hours = rem.inHours;
    if (hours >= 1) {
      return '$hours hr${hours > 1 ? "s" : ""} remaining';
    }
    final int minutes = rem.inMinutes;
    return '$minutes min remaining';
  }

  factory RiderActivePlan.fromFirestore(Map<String, dynamic> data) {
    DateTime parseTs(Object? raw) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is DateTime) return raw;
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    final String key = (data['planKey'] as String?)?.trim() ?? '';
    final bool isTrial = data['isFreeTrial'] == true || key == 'plan_free_trial';

    return RiderActivePlan(
      planKey: key,
      planTitle: (data['planTitle'] as String?)?.trim() ?? (isTrial ? '3-Day Free Trial' : 'Active Plan'),
      durationDays: (data['durationDays'] as num?)?.toInt() ?? (isTrial ? 3 : 1),
      priceLkr: (data['priceLkr'] as num?)?.toInt() ?? 0,
      status: (data['status'] as String?)?.trim() ?? 'expired',
      expiresAt: parseTs(data['expiresAt']),
      isFreeTrial: isTrial,
      purchasedAt: data['purchasedAt'] != null ? parseTs(data['purchasedAt']) : null,
      lastPurchaseId: (data['lastPurchaseId'] as String?)?.trim(),
    );
  }
}
