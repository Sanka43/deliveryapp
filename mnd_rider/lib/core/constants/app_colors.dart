import 'package:flutter/material.dart';

/// Brand, semantic, and surface tokens for Brum Driver.
///
/// Aligned with the Brum Customer warm orange/yellow/espresso palette.
/// Prefer [ThemeData.colorScheme] / [TextTheme] in widgets. Use these constants
/// for brand/semantic accents and for building [AppTheme] schemes.
class AppColors {
  AppColors._();

  // Brand (warm orange/yellow/espresso — aligned with Brum Customer)
  static const Color brandPrimary = Color(0xFFFF8A00);
  static const Color brandPrimaryDark = Color(0xFFE06F00);
  static const Color brandPrimaryLight = Color(0xFFFFB04D);
  static const Color brandSecondary = Color(0xFFFFCE04);
  static const Color onBrand = Color(0xFF2E0A00);

  // Legacy aliases kept for compatibility across existing widgets
  static const Color primaryBlue = brandPrimary;
  static const Color primaryBlueDark = brandPrimaryDark;
  static const Color accentBlue = brandPrimaryLight;

  /// Auth / hero night panel (warm dark espresso).
  static const Color heroNavy = Color(0xFF2E0A00);
  static const Color heroNavyDeep = Color(0xFF1A0600);
  static const Color authMist = Color(0xFFFFF3C2);
  static const Color authInkLift = Color(0xFF2E0A00);
  static const Color splashTop = Color(0xFFFFF6D6);
  static const Color splashMid = Color(0xFFFFFBF0);

  // Semantics
  static const Color onlineGreen = Color(0xFF16A34A);
  static const Color successGreen = onlineGreen;
  static const Color offlineGrey = Color(0xFF64748B);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color errorRed = Color(0xFFDC2626);

  // Light surfaces (warm cream off-white — matching customer app)
  static const Color canvas = Color(0xFFFFFBF0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF7F0DC);
  static const Color textCharcoal = Color(0xFF2E0A00);
  static const Color textMuted = Color(0xFF7A6A63);
  static const Color borderLight = Color(0xFFEDE4CE);
  static const Color primaryContainerLight = Color(0xFFFFE8C2);
  static const Color onPrimaryContainerLight = Color(0xFF5C2800);

  // Dark surfaces (warm charcoal/espresso — not cold blue or pure black)
  static const Color darkCanvas = Color(0xFF14110F);
  static const Color darkSurface = Color(0xFF1D1815);
  static const Color darkSurfaceLow = Color(0xFF181411);
  static const Color darkSurfaceMid = Color(0xFF26201B);
  static const Color darkSurfaceHigh = Color(0xFF302822);
  static const Color darkOnSurface = Color(0xFFFAF5EE);
  static const Color darkOnSurfaceVariant = Color(0xFFB8ABA2);
  static const Color darkOutline = Color(0xFF4A3F37);
  static const Color darkOutlineVariant = Color(0xFF362E28);
  static const Color darkPrimary = Color(0xFFFF9F33);
  static const Color darkOnPrimary = Color(0xFF2E0A00);
  static const Color darkPrimaryContainer = Color(0xFF4D2400);
  static const Color darkOnPrimaryContainer = Color(0xFFFFE8C2);
  static const Color darkError = Color(0xFFFF7A87);

  // Operational / map chrome (warm dark espresso sheets)
  static const Color sheetNavy = Color(0xFF2E0A00);
  static const Color sheetNavyDeep = Color(0xFF1A0600);
  static const Color mutedOnNavy = Color(0xFFD6C2B8);
  static const Color pickupGreen = Color(0xFF1B8A3E);
  static const Color dropoffRed = Color(0xFFE03B2F);
}
