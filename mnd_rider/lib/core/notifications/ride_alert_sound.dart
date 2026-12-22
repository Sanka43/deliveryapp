import 'package:shared_preferences/shared_preferences.dart';

/// The offer alert sound a driver picks in Settings.
///
/// Each sound has its own Android channel because a channel's sound can't be
/// changed after it is created. The choice lives in [SharedPreferences] so the
/// FCM background isolate can read it while the app is killed.
enum RideAlertSound {
  classic('Classic'),
  bell('Bell'),
  horn('Horn');

  const RideAlertSound(this.label);

  final String label;

  /// `res/raw` resource name (Android notification sound).
  String get rawResource => 'ride_alert_$name';

  /// Flutter asset path relative to `assets/` (audioplayers [AssetSource]).
  String get assetPath => 'sounds/ride_alert_$name.mp3';

  String get channelId => 'mnd_rider_ride_offers_$name';

  String get channelName => 'Ride & delivery offers ($label)';

  static const RideAlertSound fallback = RideAlertSound.classic;

  static RideAlertSound parse(String? raw) {
    for (final RideAlertSound s in RideAlertSound.values) {
      if (s.name == raw) {
        return s;
      }
    }
    return fallback;
  }
}

abstract final class RideAlertSoundStore {
  static const String key = 'mnd_rider_ride_alert_sound';

  static Future<RideAlertSound> read() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return RideAlertSound.parse(prefs.getString(key));
  }

  static Future<void> write(RideAlertSound sound) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, sound.name);
  }
}
