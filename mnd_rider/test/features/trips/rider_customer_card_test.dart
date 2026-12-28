import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/features/trips/data/rider_trips_repository.dart';
import 'package:mnd_rider/features/trips/presentation/widgets/rider_customer_card.dart';
import 'package:mnd_rider/l10n/l10n.dart';

Widget _host(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('shows passenger details and calls', (WidgetTester t) async {
    int calls = 0;
    await t.pumpWidget(_host(RiderCustomerCard(
      name: 'Sunil',
      phone: '0771112222',
      pickup: 'Kandy',
      drop: 'Peradeniya',
      onCall: () => calls++,
    )));
    expect(find.text('Sunil'), findsOneWidget);
    expect(find.text('0771112222'), findsOneWidget);
    expect(find.textContaining('Kandy'), findsOneWidget);
    expect(find.textContaining('Peradeniya'), findsOneWidget);
    await t.tap(find.byKey(const Key('rider_customer_call')));
    expect(calls, 1);
  });

  testWidgets('old trips without a name or phone still render',
      (WidgetTester t) async {
    await t.pumpWidget(_host(const RiderCustomerCard(
      name: '',
      phone: '',
      pickup: 'A',
      drop: 'B',
    )));
    expect(find.text('Passenger'), findsWidgets);
    expect(find.byKey(const Key('rider_customer_call')), findsNothing);
  });

  testWidgets('Sinhala labels', (WidgetTester t) async {
    await t.pumpWidget(_host(
      const RiderCustomerCard(name: 'x', phone: '', pickup: 'A', drop: 'B'),
      locale: const Locale('si'),
    ));
    expect(find.text('මගියා'), findsOneWidget);
  });

  test('customerSnapshot parses, and is empty on old trips', () {
    expect(
      RiderPassengerTrip.fromDoc('t', <String, dynamic>{
        'customerSnapshot': <String, dynamic>{'name': ' Sunil '},
      }).customerName,
      'Sunil',
    );
    expect(RiderPassengerTrip.fromDoc('t', <String, dynamic>{}).customerName, '');
  });
}
