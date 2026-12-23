import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/nearby_drivers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/nearby_drivers_badge.dart';

Future<void> _pump(WidgetTester t, int count) => t.pumpWidget(
      MaterialApp(home: Scaffold(body: NearbyDriversBadge(count: count))),
    );

void main() {
  testWidgets('shows the driver count', (WidgetTester t) async {
    await _pump(t, 3);
    expect(find.text('3 nearby'), findsOneWidget);
    expect(find.text('No drivers nearby'), findsNothing);
  });

  testWidgets('shows the empty state at zero', (WidgetTester t) async {
    await _pump(t, 0);
    expect(find.text('No drivers nearby'), findsOneWidget);
  });

  test('parses the callable response and skips bad pins', () {
    final NearbyDrivers d = NearbyDrivers.fromMap(<String, dynamic>{
      'count': 2,
      'drivers': <dynamic>[
        <String, dynamic>{'lat': 6.9, 'lng': 79.8},
        <String, dynamic>{'lat': null},
      ],
    }, 'bike');
    expect(d.count, 2);
    expect(d.drivers.single.vehicleType, 'bike');
    expect(NearbyDrivers.fromMap(<String, dynamic>{}, 'car').count, 0);
  });
}
