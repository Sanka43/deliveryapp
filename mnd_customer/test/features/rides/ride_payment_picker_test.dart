import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_trip.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/ride_payment_picker.dart';

void main() {
  Future<List<String>> pump(
    WidgetTester tester, {
    required bool cardEnabled,
    bool cardLocked = false,
  }) async {
    final List<String> picked = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 290,
              child: RidePaymentPicker(
                selected: RideConstants.paymentCash,
                cardEnabled: cardEnabled,
                cardLocked: cardLocked,
                onChanged: picked.add,
              ),
            ),
          ),
        ),
      ),
    );
    return picked;
  }

  testWidgets('cash, bank and QR can be picked, card is coming soon', (
    WidgetTester tester,
  ) async {
    final List<String> picked = await pump(tester, cardEnabled: false);
    expect(find.text('Coming soon'), findsOneWidget);
    await tester.tap(find.text('Bank'));
    await tester.tap(find.text('QR'));
    await tester.tap(find.text('Card'));
    await tester.pump();
    expect(find.text('Card payment is coming soon.'), findsOneWidget);
    await tester.tap(find.text('Cash'));
    expect(picked, <String>['bank', 'qr', 'cash']);
  });

  testWidgets('card works once the admin turns it on', (
    WidgetTester tester,
  ) async {
    final List<String> picked = await pump(tester, cardEnabled: true);
    expect(find.text('Coming soon'), findsNothing);
    await tester.tap(find.text('Card'));
    expect(picked, <String>['payhere']);
  });

  test('a QR booking keeps its choice when booked again', () {
    final RideTrip trip = RideTrip.fromDoc('t', <String, dynamic>{
      'paymentMethod': 'cash',
      'paymentChoice': 'qr',
    });
    expect(trip.bookingPaymentMethod, RideConstants.paymentQr);
  });
}
