import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/features/language/domain/rider_language.dart';
import 'package:mnd_rider/features/language/presentation/providers/rider_locale_provider.dart';
import 'package:mnd_rider/features/language/presentation/widgets/first_run_language_gate.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProviderContainer _container(List<Locale> phone) => ProviderContainer(
  overrides: [phoneLocalesProvider.overrideWithValue(phone)],
);

void main() {
  group('resolveRiderLanguage', () {
    test('phone si/ta becomes the default', () {
      expect(resolveRiderLanguage(null, const [Locale('si', 'LK')]), RiderLanguage.si);
      expect(resolveRiderLanguage(null, const [Locale('en'), Locale('ta')]), RiderLanguage.ta);
    });
    test('other phone languages fall back to en', () {
      expect(resolveRiderLanguage(null, const [Locale('fr')]), RiderLanguage.en);
      expect(resolveRiderLanguage(null, const []), RiderLanguage.en);
    });
    test('saved choice beats phone; junk is ignored', () {
      expect(resolveRiderLanguage('en', const [Locale('si')]), RiderLanguage.en);
      expect(resolveRiderLanguage('fr', const [Locale('ta')]), RiderLanguage.ta);
      expect(resolveRiderLanguage('', const []), RiderLanguage.en);
    });
  });

  group('localeProvider persistence', () {
    test('choice survives a restart; followPhone removes the key', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ProviderContainer a = _container(const [Locale('en')]);
      expect((await a.read(localeProvider.future)).followsPhone, isTrue);
      await a.read(localeProvider.notifier).setLanguage(RiderLanguage.ta);
      a.dispose();

      final ProviderContainer b = _container(const [Locale('en')]);
      final RiderLocaleState restored = await b.read(localeProvider.future);
      expect(restored.language, RiderLanguage.ta);
      expect(restored.followsPhone, isFalse);

      await b.read(localeProvider.notifier).followPhone();
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(kRiderLocalePrefKey), isFalse);
      expect(b.read(localeProvider).value!.language, RiderLanguage.en);
      b.dispose();
    });
  });

  group('first-run picker', () {
    Widget app(ProviderContainer c) => UncontrolledProviderScope(
      container: c,
      child: Consumer(
        builder: (BuildContext context, WidgetRef ref, _) => MaterialApp(
          locale: ref.watch(localeProvider).valueOrNull?.language.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const FirstRunLanguageGate(child: Text('HOME')),
        ),
      ),
    );

    testWidgets('shows once, picking switches UI, then never again', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ProviderContainer c = _container(const [Locale('en')]);
      await tester.pumpWidget(app(c));
      await tester.pumpAndSettle();
      expect(find.text('Choose your language'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('language-si')));
      await tester.pumpAndSettle();
      expect(find.text('ඔබේ භාෂාව තෝරන්න'), findsOneWidget);

      await tester.tap(find.text('ඉදිරියට'));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      c.dispose();

      final ProviderContainer again = _container(const [Locale('en')]);
      await tester.pumpWidget(app(again));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(find.text('ඔබේ භාෂාව තෝරන්න'), findsNothing);
      again.dispose();
    });

    testWidgets('skip keeps phone default and hides the screen', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ProviderContainer c = _container(const [Locale('ta')]);
      await tester.pumpWidget(app(c));
      await tester.pumpAndSettle();
      await tester.tap(find.text('தவிர்'));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(c.read(localeProvider).value!.followsPhone, isTrue);
      c.dispose();
    });
  });
}
