/// Android notification channel identifiers for rider push.
abstract final class RiderPushChannels {
  static const String defaultChannelId = 'mnd_rider_default';
  static const String defaultChannelName = 'Brum Driver';
  static const String defaultChannelDescription =
      'Delivery requests, order updates, and earnings';

  /// Pre-1.0.11 single offers channel, deleted on start. Offers now use one
  /// channel per sound (see `RideAlertSound.channelId`).
  static const String legacyOffersChannelId = 'mnd_rider_offers';
  static const String offersChannelDescription = 'New delivery job alerts';

  static const String earningsChannelId = 'mnd_rider_earnings';
  /// English fallback; the shown name comes from `earningsTitle` l10n.
  static const String earningsChannelName = 'Earnings';
  static const String earningsChannelDescription = 'Payout and earnings updates';
}
