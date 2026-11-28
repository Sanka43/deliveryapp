import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';

class AppTheme {
  AppTheme._();

  static TextTheme _textTheme(Brightness brightness) {
    final TextTheme base = brightness == Brightness.light
        ? GoogleFonts.plusJakartaSansTextTheme()
        : GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme);
    return base.apply(
      bodyColor: brightness == Brightness.light ? AppColors.textPrimary : Colors.white,
      displayColor: brightness == Brightness.light ? AppColors.textPrimary : Colors.white,
    );
  }

  /// Plus Jakarta Sans has no Sinhala/Tamil glyphs. Flutter's web renderer
  /// (Skia/CanvasKit) does not reliably substitute a `fontFamilyFallback`
  /// font per missing glyph for these scripts (tested: Noto Sans
  /// Sinhala/Tamil registered as a fallback family renders tofu boxes; the
  /// same font used as the *primary* family renders correctly) — so instead
  /// of a fallback list, the whole text theme's font family is swapped for
  /// si/ta locales. Call this from below `Localizations` (e.g. in
  /// `MaterialApp.builder`) so `locale` here is the final resolved locale,
  /// not the possibly-null app-level locale override.
  static ThemeData applyLocalizedFont(ThemeData base, Locale locale) {
    switch (locale.languageCode) {
      case 'si':
        return base.copyWith(
          textTheme: GoogleFonts.notoSansSinhalaTextTheme(base.textTheme),
          primaryTextTheme:
              GoogleFonts.notoSansSinhalaTextTheme(base.primaryTextTheme),
        );
      case 'ta':
        return base.copyWith(
          textTheme: GoogleFonts.notoSansTamilTextTheme(base.textTheme),
          primaryTextTheme:
              GoogleFonts.notoSansTamilTextTheme(base.primaryTextTheme),
        );
      default:
        return base;
    }
  }

  static ThemeData get lightTheme {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.brandPrimary,
      brightness: Brightness.light,
      primary: AppColors.brandPrimary,
      onPrimary: AppColors.onBrand,
      surface: AppColors.backgroundCanvas,
    );

    final TextTheme text = _textTheme(Brightness.light);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.backgroundCanvas,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        indicatorColor: AppColors.brandPrimary.withValues(alpha: 0.2),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (Set<WidgetState> states) {
            if (states.contains(WidgetState.selected)) {
              return text.labelMedium?.copyWith(
                color: AppColors.brandPrimaryDark,
                fontWeight: FontWeight.w700,
              );
            }
            return text.labelMedium?.copyWith(color: AppColors.textSecondary);
          },
        ),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>(
          (Set<WidgetState> states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: AppColors.brandPrimaryDark);
            }
            return const IconThemeData(color: AppColors.textSecondary);
          },
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandPrimary,
          foregroundColor: AppColors.onBrand,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.brandPrimaryDark),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.brandPrimary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceElevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.cardRadiusMd),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.cardRadiusMd),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      ),
      dividerColor: Colors.black.withValues(alpha: 0.06),
    );
  }

  static ThemeData get darkTheme {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.brandPrimary,
      brightness: Brightness.dark,
      primary: AppColors.brandPrimary,
      onPrimary: AppColors.onBrand,
      surface: AppColors.neutralDark,
    );
    final TextTheme text = _textTheme(Brightness.dark);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandPrimary,
          foregroundColor: AppColors.onBrand,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
