/// Centralized feature flags for BRUM Customer App.
///
/// Controls service availability across UI, routes, and home feeds.
class AppFeatureFlags {
  AppFeatureFlags._();

  /// Controls Food & Grocery ordering (restaurants, groceries, cart, store feeds).
  ///
  /// Set to `false` for the initial Play Store production launch (Rides & Jobs only).
  /// Set to `true` to immediately re-enable Food & Grocery delivery.
  static const bool enableFoodAndGrocery = bool.fromEnvironment(
    'ENABLE_FOOD_GROCERY',
    defaultValue: false,
  );

  /// Rides booking service status.
  static const bool enableRides = true;

  /// Jobs marketplace service status.
  static const bool enableJobs = true;
}
