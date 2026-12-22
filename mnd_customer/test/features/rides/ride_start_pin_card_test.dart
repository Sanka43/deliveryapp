import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_trip.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/ride_in_progress_card.dart';

Future<void> _pump(
  WidgetTester t,
  String status, {
  bool required = true,
  String? pin = '4821',
  VoidCallback? onRetry,
}) {
  return t.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RideInProgressCard(
              trip: RideTrip.fromDoc('t1', <String, dynamic>{
                'status': status,
                'vehicleType': 'bike',
                'startPinRequired': required,
              }),
              etaText: null,
              dropoffPin: '1357',
              startPin: pin,
              onRetryStartPin: onRetry,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('the Start PIN shows only once the rider has arrived',
      (WidgetTester t) async {
    await _pump(t, 'accepted');
    expect(find.text('4821'), findsNothing);
    expect(find.text('1357'), findsNothing);

    await _pump(t, 'arrived');
    expect(find.text('4821'), findsOneWidget);
    expect(find.text('1357'), findsNothing);

    await _pump(t, 'in_progress');
    expect(find.text('4821'), findsNothing);
    expect(find.text('1357'), findsOneWidget);
  });

  testWidgets('rides without a Start PIN look the same as before',
      (WidgetTester t) async {
    await _pump(t, 'arrived', required: false);
    expect(find.text('START PIN'), findsNothing);
    expect(find.text('1357'), findsOneWidget);
  });

  testWidgets('a PIN that fails to load can be retried',
      (WidgetTester t) async {
    int retries = 0;
    await _pump(t, 'arrived', pin: null, onRetry: () => retries++);
    await t.tap(find.textContaining('Try again'));
    expect(retries, 1);
  });
}
