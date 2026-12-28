class FirebaseCollections {
  FirebaseCollections._();

  static const String orders = 'orders';
  /// Passenger ride trips (hail / book a ride).
  static const String trips = 'trips';
  /// Phones for an active ride — `trips/{tripId}/contacts/current`
  /// {riderName, riderPhone, customerName, customerPhone}; server-written,
  /// readable by the trip's customer and assigned rider only while the trip is
  /// accepted / arrived / in_progress. Trip doc also carries server-written
  /// `riderSnapshot` and `customerSnapshot` (no phones).
  static const String tripContacts = 'contacts';
  static const String tripContactsDocId = 'current';
  static const String riders = 'riders';
  /// Optional `riders/{uid}` UI language: 'en' | 'si' | 'ta' (missing = 'en').
  static const String riderLocale = 'locale';
  static const String vendors = 'vendors';
  static const String system = 'system';
  static const String orderSequenceDocId = 'order_sequence';
  static const String deviceTokens = 'device_tokens';
  static const String notifications = 'notifications';

  /// Force/optional update gate — doc id per app (`customer`/`rider`/`shop`).
  static const String appConfig = 'app_config';

  /// Subcollection: `vendors/{vendorId}/notifications/{id}`
  static const String vendorNotifications = 'notifications';

  /// Rider wallet: `riders/{riderId}/wallet/summary`
  static const String riderWallet = 'wallet';
  static const String riderWalletSummaryId = 'summary';

  /// `riders/{riderId}/earnings_aggregates/{periodKey}`
  static const String riderEarningsAggregates = 'earnings_aggregates';

  /// `riders/{riderId}/transactions/{transactionId}`
  static const String riderTransactions = 'transactions';

  /// `riders/{riderId}/withdrawals/{withdrawalId}`
  static const String riderWithdrawals = 'withdrawals';

  /// Latest GPS snapshot per rider: `rider_locations/{riderId}`
  static const String riderLocations = 'rider_locations';
  /// `rider_locations` fields used by the nearby-drivers search.
  static const String riderLocationOnline = 'online';
  static const String riderLocationVehicleType = 'vehicleType';
  /// geofire-common geohash, precision 9.
  static const String riderLocationGeohash = 'geohash';
  /// Server timestamp of the last GPS publish.
  static const String riderLocationUpdatedAt = 'locationUpdatedAt';
  /// Server timestamp of the last online heartbeat (app alive, no GPS).
  static const String riderLocationHeartbeatAt = 'heartbeatAt';

  /// `riders/{riderId}/notifications/{notificationId}`
  static const String riderNotifications = 'notifications';

  /// Cash collected but not yet handed to admin:
  /// `riders/{riderId}/cash_ledger/{entryId}`
  static const String riderCashLedger = 'cash_ledger';

  /// Handover requests: `riders/{riderId}/cash_settlements/{settlementId}`
  static const String riderCashSettlements = 'cash_settlements';

  /// Admin-editable fees and limits: `platform_config/fees`
  static const String platformConfig = 'platform_config';
  static const String platformFeesDocId = 'fees';

  /// Rider subscription plans: `platform_config/rider_plans`
  static const String riderPlansDocId = 'rider_plans';

  /// Active plan per rider: `riders/{riderId}/active_plan/current`
  static const String riderActivePlan = 'active_plan';
  static const String riderActivePlanCurrentId = 'current';

  /// In-flight plan purchases: `rider_plan_purchases/{purchaseId}`
  static const String riderPlanPurchases = 'rider_plan_purchases';

  /// BRUM bank accounts and QR images, managed by the admin.
  static const String paymentAccounts = 'payment_accounts';
}
