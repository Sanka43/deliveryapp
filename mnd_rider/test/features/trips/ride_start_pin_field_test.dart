import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:mnd_rider/features/trips/data/rider_trips_repository.dart';
import 'package:mnd_rider/features/trips/presentation/widgets/ride_start_pin_field.dart';

Widget _host(Future<RideStartOutcome> Function(String) onSubmit) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        
      home: Scaffold(body: RideStartPinField(onSubmit: onSubmit)),
    );

void main() {
  testWidgets('submits automatically on the 4th digit', (WidgetTester t) async {
    final List<String> sent = <String>[];
    await t.pumpWidget(_host((String p) async {
      sent.add(p);
      return const RideStartOutcome();
    }));
    await t.enterText(find.byKey(const Key('ride_start_pin_input')), '123');
    await t.pump();
    expect(sent, isEmpty);
    await t.enterText(find.byKey(const Key('ride_start_pin_input')), '1234');
    await t.pump();
    expect(sent, <String>['1234']);
  });

  testWidgets('wrong PIN shows error and clears', (WidgetTester t) async {
    await t.pumpWidget(_host((String p) async =>
        const RideStartOutcome(error: 'x', requiresPin: true)));
    await t.enterText(find.byKey(const Key('ride_start_pin_input')), '9999');
    await t.pump();
    expect(find.textContaining('Wrong PIN'), findsOneWidget);
    final TextField f = t.widget(find.byType(TextField));
    expect(f.controller!.text, isEmpty);
  });

  testWidgets('lockout disables the field', (WidgetTester t) async {
    await t.pumpWidget(_host((String p) async =>
        const RideStartOutcome(error: 'x', requiresPin: true, isLocked: true)));
    await t.enterText(find.byKey(const Key('ride_start_pin_input')), '9999');
    await t.pump();
    expect(find.textContaining('Too many wrong PINs'), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    await t.pump(const Duration(minutes: 2));
    expect(t.widget<TextField>(find.byType(TextField)).enabled, isTrue);
  });
}
