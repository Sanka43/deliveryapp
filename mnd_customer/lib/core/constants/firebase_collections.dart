class FirebaseCollections {
  FirebaseCollections._();

  /// Auth-backed profiles (customer, vendor, rider, admin); path `customers/{uid}`.
  static const String customers = 'customers';
  static const String riders = 'riders';
  /// Optional `riders/{uid}` UI language: 'en' | 'si' | 'ta' (missing = 'en').
  static const String riderLocale = 'locale';
  static const String vendors = 'vendors';
  static const String products = 'products';
  static const String admins = 'admins';
  static const String banners = 'banners';
  /// Optional overlay button map on a [banners] doc (see DATABASE.md 3.5).
  static const String bannerButton = 'button';
  static const String bannerButtonEnabled = 'enabled';
  static const String bannerButtonText = 'text';
  static const String bannerButtonAction = 'action';
  static const String bannerButtonActionType = 'type';
  static const String bannerButtonActionValue = 'value';
  static const String bannerButtonPosition = 'position';
  static const String bannerButtonOffset = 'offset';
  static const String bannerButtonStyle = 'style';
  /// Vendor standalone offers (admin-approved); shown on customer home + store pages.
  static const String offers = 'offers';
  /// Broad groups (Food, Grocery) for vendor registration — `label`, `order`, `active`.
  static const String shopCategories = 'shop_categories';
  /// Specific kinds under [shopCategories] — `label`, `order`, `active`, `categoryId`.
  static const String shopTypes = 'shop_types';
  /// Grocery product aisle labels for shop form + customer chips — `label`, `order`, `active`.
  static const String groceryAisles = 'grocery_aisles';
  static const String orders = 'orders';
  /// Customer→shop ratings after delivery; doc id = order id (one rating per order).
  static const String storeRatings = 'store_ratings';
  /// Customer→rider ratings after a delivery or a completed ride; doc id =
  /// order id or trip id (one rating per order/trip).
  static const String riderRatings = 'rider_ratings';
  /// Global counters / config (`order_sequence` doc holds monotonic `value` for tracking numbers).
  static const String system = 'system';
  static const String orderSequenceDocId = 'order_sequence';
  static const String notifications = 'notifications';
  static const String deviceTokens = 'device_tokens';

  /// One chat thread per customer with support staff; doc id = customer uid.
  /// Subcollection `messages/{messageId}` holds the conversation.
  static const String supportThreads = 'support_threads';
  static const String supportMessages = 'messages';

  /// Force/optional update gate — doc id per app (`customer`/`rider`/`shop`).
  static const String appConfig = 'app_config';

  /// Subcollection under [customers] / `{uid}` / saved_addresses / `{addressId}`.
  static const String savedAddresses = 'saved_addresses';

  /// Local employment listings (BRUM Jobs module).
  static const String jobs = 'jobs';
  static const String jobApplications = 'job_applications';
  static const String savedJobs = 'saved_jobs';
  static const String jobReports = 'job_reports';

  /// Live GPS only (no PII) — `rider_locations/{riderId}`.
  static const String riderLocations = 'rider_locations';
  /// `rider_locations` fields used by the nearby-drivers search.
  static const String riderLocationOnline = 'online';
  static const String riderLocationVehicleType = 'vehicleType';
  /// geofire-common geohash, precision 9.
  static const String riderLocationGeohash = 'geohash';
  /// Server timestamp of the last GPS publish.
  static const String riderLocationUpdatedAt = 'locationUpdatedAt';

  /// Server-only per-user rate-limit counters: `rate_limits/{uid}`.
  static const String rateLimits = 'rate_limits';

  /// Passenger ride trips (Uber-like booking).
  static const String trips = 'trips';
  /// Customer-only start PIN — `trips/{tripId}/start_pin/code` (server-written).
  static const String tripStartPin = 'start_pin';
  /// Phones for an active ride — `trips/{tripId}/contacts/current`
  /// {riderName, riderPhone, customerName, customerPhone}; server-written,
  /// readable by the trip's customer and assigned rider only while the trip is
  /// accepted / arrived / in_progress. Trip doc also carries server-written
  /// `riderSnapshot` and `customerSnapshot` (no phones).
  static const String tripContacts = 'contacts';
  static const String tripContactsDocId = 'current';
  /// Short-lived fare quotes created by `quoteRideFare` Cloud Function.
  static const String rideFareQuotes = 'ride_fare_quotes';
  /// Admin-managed base / per-km / min rates — doc id `rates`.
  static const String rideFareConfig = 'ride_fare_config';
  static const String rideFareRatesDocId = 'rates';

  /// BRUM bank accounts and QR images, managed by the admin.
  static const String paymentAccounts = 'payment_accounts';

  /// `riders/{riderId}/withdrawals/{withdrawalId}`
  static const String riderWithdrawals = 'withdrawals';
}
