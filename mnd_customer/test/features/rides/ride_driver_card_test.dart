import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/features/rides/data/trip_contacts_repository.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/ride_trip.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/ride_in_progress_card.dart';

Future<void> _pump(
  WidgetTester t,
  Map<String, dynamic> data, {
  TripContacts? contacts,
}) {
  return t.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        tripContactsProvider.overrideWith(
          (Ref ref, String id) => Stream<TripContacts?>.value(contacts),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RideInProgressCard(
              trip: RideTrip.fromDoc('t1', data),
              etaText: '4 min',
            ),
          ),
        ),
      ),
    ),
  );
}

const Map<String, dynamic> _base = <String, dynamic>{
  'status': 'accepted',
  'vehicleType': 'bike',
  'assignedRiderId': 'r1',
};

void main() {
  testWidgets('shows driver details and phone from contacts',
      (WidgetTester t) async {
    await _pump(
      t,
      <String, dynamic>{
        ..._base,
        'riderSnapshot': <String, dynamic>{
          'name': 'Kamal Perera',
          'photoUrl': null,
          'vehicleNumber': 'bcd-1234',
          'vehicleType': 'bike',
          'rating': 4.8,
        },
      },
      contacts: const TripContacts(riderPhone: '0771234567'),
    );
    await t.pump();
    expect(find.byType(RideDriverCard), findsOneWidget);
    expect(find.text('Kamal Perera'), findsOneWidget);
    expect(find.text('KP'), findsOneWidget);
    expect(find.text('BCD-1234'), findsOneWidget);
    expect(find.text('⭐ 4.8'), findsOneWidget);
    expect(find.text('0771234567'), findsOneWidget);
    expect(find.bySemanticsLabel('Call driver'), findsOneWidget);
  });

  testWidgets('hides rating and phone when missing, keeps Call',
      (WidgetTester t) async {
    await _pump(t, <String, dynamic>{
      ..._base,
      'riderSnapshot': <String, dynamic>{'name': 'Nimal', 'rating': null},
    });
    await t.pump();
    expect(find.text('Nimal'), findsOneWidget);
    expect(find.textContaining('⭐'), findsNothing);
    expect(find.byIcon(Icons.phone_rounded), findsOneWidget);
  });

  testWidgets('old trips without a snapshot render as before',
      (WidgetTester t) async {
    await _pump(t, _base);
    await t.pump();
    expect(find.byType(RideDriverCard), findsNothing);
    expect(find.byIcon(Icons.phone_rounded), findsOneWidget);
  });
}
