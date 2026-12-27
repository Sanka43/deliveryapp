import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/features/earnings/domain/rider_delivery_stats.dart';
import 'package:mnd_rider/features/earnings/presentation/widgets/rider_earnings_stats_grid.dart';
import 'package:mnd_rider/l10n/l10n.dart';

void main() {
  for (final String code in <String>['en', 'si', 'ta']) {
    for (final double scale in <double>[1.0, 1.3]) {
      testWidgets('stat tiles fit at 360dp ($code, x$scale)', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(code),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const <LocalizationsDelegate<Object>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 800),
                textScaler: TextScaler.linear(scale),
              ),
              child: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: RiderEarningsStatsGrid(
                    stats: RiderDeliveryStats(
                      totalDeliveries: 128,
                      todayDeliveries: 6,
                      weekDeliveries: 31,
                      monthDeliveries: 104,
                      avgEarningPerTripLkr: 412.5,
                      bestDayEarningsLkr: 5200,
                      bestDayLabel: 'Sat',
                    ),
                    weekGrowthPercent: 12.4,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
