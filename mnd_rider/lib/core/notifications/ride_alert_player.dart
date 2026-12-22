import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:mnd_rider/core/notifications/ride_alert_sound.dart';

/// Plays the driver's chosen alert sound inside the app: looped while an
/// offer sheet is open, or once for a Settings preview.
class RideAlertPlayer {
  RideAlertPlayer();

  final AudioPlayer _player = AudioPlayer(playerId: 'ride_alert');

  Future<void> startLoop() async {
    await _play(await RideAlertSoundStore.read(), ReleaseMode.loop);
  }

  Future<void> preview(RideAlertSound sound) => _play(sound, ReleaseMode.stop);

  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('RideAlertPlayer.stop: $e');
    }
  }

  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }

  Future<void> _play(RideAlertSound sound, ReleaseMode mode) async {
    try {
      await _player.stop();
      await _player.setReleaseMode(mode);
      await _player.play(AssetSource(sound.assetPath));
    } catch (e) {
      // Sound is a nice-to-have on top of the visible sheet and haptics.
      debugPrint('RideAlertPlayer.play: $e');
    }
  }
}
