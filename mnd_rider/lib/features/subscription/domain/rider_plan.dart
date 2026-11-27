/// Available plan durations for rider subscriptions.
class RiderPlan {
  const RiderPlan({
    required this.planKey,
    required this.durationDays,
    required this.priceLkr,
    this.originalPriceLkr,
    required this.title,
  });

  final String planKey;
  final int durationDays;
  final int priceLkr;
  final int? originalPriceLkr;
  final String title;

  bool get hasDiscount =>
      originalPriceLkr != null && originalPriceLkr! > priceLkr && priceLkr > 0;

  int get savingsLkr => hasDiscount ? (originalPriceLkr! - priceLkr) : 0;

  int get discountPercent {
    if (!hasDiscount || originalPriceLkr! <= 0) return 0;
    return (((originalPriceLkr! - priceLkr) / originalPriceLkr!) * 100).round();
  }

  String get displayName {
    if (durationDays == 1) return '1 Day Plan';
    if (durationDays == 7) return '7 Days Plan';
    if (durationDays == 14) return '14 Days Plan';
    if (durationDays == 30) return '30 Days Plan';
    return '$durationDays Days Plan';
  }

  String get durationLabel {
    if (durationDays == 1) return '24 Hours';
    return '$durationDays Days';
  }

  factory RiderPlan.fromMap(String key, Map<String, dynamic> data) {
    final int? orig = (data['originalPriceLkr'] as num?)?.toInt();
    return RiderPlan(
      planKey: key,
      durationDays: (data['durationDays'] as num?)?.toInt() ?? 1,
      priceLkr: (data['priceLkr'] as num?)?.toInt() ?? 0,
      originalPriceLkr: orig != null && orig > 0 ? orig : null,
      title: (data['title'] as String?)?.trim() ?? '',
    );
  }
}
