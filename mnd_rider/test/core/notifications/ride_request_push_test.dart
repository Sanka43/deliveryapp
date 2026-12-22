import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/core/notifications/ride_alert_sound.dart';
import 'package:mnd_rider/core/notifications/rider_push_message.dart';
import 'package:shared_preferences/shared_preferences.dart';

RiderPushMessage _parse(Map<String, String> data) =>
    RiderPushMessage.fromRemoteMessage(RemoteMessage(data: data));

void main() {
  final DateTime now = DateTime.fromMillisecondsSinceEpoch(1700000000000);

  group('ride_request', () {
    test('parses to newRideRequest with pickup and fare in the body', () {
      final RiderPushMessage m = _parse(<String, String>{
        'type': 'ride_request',
        'rideId': 'r1',
        'expiresAt': '1700000030000',
        'pickupLabel': 'Kandy Rd',
        'fareLkr': '850',
      });
      expect(m.type, RiderPushType.newRideRequest);
      expect(m.tripId, 'r1');
      expect(m.amountLkr, 850);
      expect(m.expiresAtMs, 1700000030000);
      expect(m.body, 'Pickup: Kandy Rd · Rs. 850');
      expect(m.isOffer, isTrue);
      expect(m.dropReason(now: now), isNull);
    });

    test('dropped when expiresAt is missing, empty or invalid', () {
      for (final String? v in <String?>[null, '', 'soon']) {
        final RiderPushMessage m = _parse(<String, String>{
          'type': 'ride_request',
          'expiresAt': ?v,
        });
        expect(m.dropReason(now: now), isNotNull, reason: 'expiresAt=$v');
      }
    });

    test('dropped when already expired', () {
      final RiderPushMessage m = _parse(<String, String>{
        'type': 'ride_request',
        'expiresAt': '1700000000000',
      });
      expect(m.dropReason(now: now), contains('expired'));
    });

    test('other types are never dropped for expiry', () {
      expect(
        _parse(<String, String>{'type': 'new_order'}).dropReason(now: now),
        isNull,
      );
    });

    test('tap payload round-trips the type', () {
      final RiderPushMessage m = _parse(<String, String>{
        'type': 'ride_request',
        'rideId': 'r1',
        'expiresAt': '1700000030000',
      });
      final RiderPushMessage back =
          RiderPushMessage.fromTapPayload(m.payloadForTap);
      expect(back.type, RiderPushType.newRideRequest);
      expect(back.tripId, 'r1');
    });
  });

  group('RideAlertSound', () {
    test('defaults to classic and persists the choice', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      expect(await RideAlertSoundStore.read(), RideAlertSound.classic);
      await RideAlertSoundStore.write(RideAlertSound.horn);
      expect(await RideAlertSoundStore.read(), RideAlertSound.horn);
    });

    test('unknown stored value falls back to classic', () {
      expect(RideAlertSound.parse('trumpet'), RideAlertSound.classic);
    });

    test('one channel and raw resource per sound', () {
      expect(
        RideAlertSound.values.map((RideAlertSound s) => s.channelId).toSet(),
        <String>{
          'mnd_rider_ride_offers_classic',
          'mnd_rider_ride_offers_bell',
          'mnd_rider_ride_offers_horn',
        },
      );
      expect(RideAlertSound.bell.rawResource, 'ride_alert_bell');
    });
  });
}
