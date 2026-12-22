import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/app/widgets/app_update_gate.dart';
import 'package:mnd_delivery_app/core/services/app_update_service.dart';
import 'package:mnd_delivery_app/l10n/generated/app_localizations.dart';

void main() {
  int taps = 0;
  setUp(() => taps = 0);

  Future<void> pumpGate(
    WidgetTester tester,
    Future<RequiredAppUpdate?> Function() check, {
    bool Function()? isBusy,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (BuildContext context, Widget? child) =>
            AppUpdateGate(check: check, isBusy: isBusy, child: child!),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: TextButton(
              onPressed: () => taps++,
              child: const Text('Use app'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('blocks the app until updated, with no way to skip',
      (WidgetTester tester) async {
    int updates = 0;
    await pumpGate(
      tester,
      () async => RequiredAppUpdate(start: () async => updates++),
    );

    expect(find.text('Update now'), findsOneWidget);
    expect(find.text('Later'), findsNothing);
    await tester.tap(find.text('Use app'), warnIfMissed: false);
    expect(taps, 0);

    await tester.tap(find.text('Update now'));
    await tester.pumpAndSettle();
    expect(updates, 1);
    expect(find.text('Update now'), findsOneWidget);

    // The user can try again after cancelling in Google Play.
    await tester.tap(find.text('Update now'));
    await tester.pumpAndSettle();
    expect(updates, 2);
  });

  testWidgets('back closes the app and keeps the popup',
      (WidgetTester tester) async {
    final List<String> calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        calls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await pumpGate(tester, () async => RequiredAppUpdate(start: () async {}));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(calls, contains('SystemNavigator.pop'));
    expect(find.text('Update now'), findsOneWidget);
  });

  testWidgets('leaves the app usable when there is no update',
      (WidgetTester tester) async {
    await pumpGate(tester, () async => null);
    expect(find.text('Update now'), findsNothing);
    await tester.tap(find.text('Use app'));
    expect(taps, 1);
  });

  testWidgets('a failed check does not block and is retried on return',
      (WidgetTester tester) async {
    int checks = 0;
    bool busy = true;
    await pumpGate(
      tester,
      () async {
        checks++;
        if (checks == 1) throw Exception('offline');
        return RequiredAppUpdate(start: () async {});
      },
      isBusy: () => busy,
    );
    await tester.tap(find.text('Use app'));
    expect(taps, 1);

    // Not during a ride.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(checks, 1);

    busy = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Update now'), findsOneWidget);
  });

  test('app_config decides when Google Play has no answer', () {
    bool required(String latest, String min, {bool storeHasNoUpdate = false}) =>
        isConfigUpdateRequired(
          current: '1.0.10',
          latest: latest,
          minSupported: min,
          storeHasNoUpdate: storeHasNoUpdate,
        );

    expect(required('1.0.11', ''), isTrue);
    expect(required('1.0.10', ''), isFalse);
    expect(required('', ''), isFalse);
    expect(required('1.0.11', '', storeHasNoUpdate: true), isFalse);
    expect(required('1.0.11', '1.0.11', storeHasNoUpdate: true), isTrue);
  });
}
