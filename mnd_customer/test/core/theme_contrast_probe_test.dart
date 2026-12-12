import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/theme/app_theme.dart';

void main() {
  testWidgets('ThemeMode.light stays readable even when OS prefers dark',
      (WidgetTester tester) async {
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    addTearDown(() {
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue();
    });

    late ThemeData theme;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        home: Builder(
          builder: (BuildContext context) {
            theme = Theme.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(theme.brightness, Brightness.light);

    // Store pages put the fixed text colour on the themed scaffold.
    final double storeGap = (theme.scaffoldBackgroundColor.computeLuminance() -
            AppColors.textPrimary.computeLuminance())
        .abs();
    expect(storeGap, greaterThan(0.2));

    // Profile pages put themed text on a white scaffold.
    final Color bodyColor =
        theme.textTheme.bodyLarge?.color ?? theme.colorScheme.onSurface;
    expect(bodyColor.computeLuminance(), lessThan(0.4));

    expect(theme.inputDecorationTheme.fillColor, isNotNull);
  });
}
