import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/core/notifications/rider_push_message.dart';
import 'package:mnd_rider/core/services/firebase/firebase_messaging_service.dart';

void main() {
  test('app info write uses an int pushSchema and only allowed fields', () {
    final Map<String, dynamic> f = riderAppInfoFields(' 1.0.11 ');
    expect(f.keys.toSet(), <String>{'appVersion', 'pushSchema', 'updatedAt'});
    expect(f['pushSchema'], isA<int>());
    expect(f['pushSchema'], 2);
    expect(f['appVersion'], '1.0.11');
    expect((riderAppInfoFields('x' * 40)['appVersion'] as String).length, 32);
  });

  test('data-only delivery_request parses, rings, and never expires', () {
    final RiderPushMessage m = RiderPushMessage.fromRemoteMessage(
      const RemoteMessage(data: <String, dynamic>{
        'type': 'delivery_request',
        'orderId': 'o1',
        'title': 'New delivery',
        'body': 'Pickup: Shop · Rs. 450',
      }),
    );
    expect(m.type, RiderPushType.newDeliveryRequest);
    expect(m.isOffer, isTrue);
    expect(m.title, 'New delivery');
    expect(m.dropReason(now: DateTime(2100)), isNull);
  });
}
