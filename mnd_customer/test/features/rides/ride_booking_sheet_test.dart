import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/ride_driver_note.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/rides_vehicle_card.dart';

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('vehicles show as a horizontal strip of small cards', (
    WidgetTester tester,
  ) async {
    String selected = RideVehicleType.values.first.firestoreValue;
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) => SizedBox(
            height: RidesVehicleCard.height,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: RideVehicleType.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, int i) {
                final RideVehicleType t = RideVehicleType.values[i];
                return RidesVehicleCard(
                  type: t,
                  etaMinutes: 5,
                  fareLkr: 500,
                  selected: selected == t.firestoreValue,
                  onTap: () => setState(() => selected = t.firestoreValue),
                );
              },
            ),
          ),
        ),
      ),
    );
    final ListView list = tester.widget(find.byType(ListView));
    expect(list.scrollDirection, Axis.horizontal);
    final Size card = tester.getSize(find.byType(RidesVehicleCard).first);
    expect(card, const Size(RidesVehicleCard.width, RidesVehicleCard.height));

    await tester.tap(find.byType(RidesVehicleCard).at(1));
    await tester.pump();
    expect(selected, RideVehicleType.values[1].firestoreValue);

    await tester.drag(find.byType(ListView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(
      tester.widget<RidesVehicleCard>(find.byType(RidesVehicleCard).last).type,
      RideVehicleType.values.last,
    );
  });

  testWidgets('driver note is collapsed until Add note is tapped', (
    WidgetTester tester,
  ) async {
    final TextEditingController c = TextEditingController();
    addTearDown(c.dispose);
    bool open = false;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) =>
              RideDriverNote(
            controller: c,
            open: open,
            onOpen: () => setState(() => open = true),
            onDone: () => setState(() => open = false),
          ),
        ),
      ),
    );
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Add note for driver'), findsOneWidget);

    await tester.tap(find.text('Add note for driver'));
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Gate 2');
    await tester.tap(find.byTooltip('Done'));
    await tester.pump();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Note: Gate 2'), findsOneWidget);
  });
}
