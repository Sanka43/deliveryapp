import 'package:flutter/material.dart';

/// BRUM Customer — web-beta premium delivery palette.
class AppColors {
  AppColors._();

  static const Color brandPrimary = Color(0xFFFF8A00);
  static const Color brandPrimaryDark = Color(0xFFE06F00);
  static const Color brandPrimaryLight = Color(0xFFFFB04D);

  static const Color brandSecondary = Color(0xFFFFCE04);
  static const Color accentPurple = Color(0xFF7C3AED);

  /// Logo yellow — accent only (add buttons, badges, highlights).
  static const Color accentYellow = Color(0xFFFFCE04);
  static const Color accentYellowSoft = Color(0xFFFFE066);

  /// Text/icon colour ON top of brandPrimary (brown).
  static const Color onBrand = Color(0xFF2E0A00);
  static const Color neutralDark = Color(0xFF262626);

  static const Color primaryBlue = brandPrimary;
  static const Color secondaryBlue = brandPrimaryDark;

  /// Page canvas — clean off-white (web beta).
  static const Color backgroundCanvas = Color(0xFFFFFBF0);
  static const Color homeBlueTop = Color(0xFFFFF3C2);
  static const Color homeBlueMid = Color(0xFFFFFBF0);
  static const Color homeBlueBottom = Color(0xFFFFFBF0);
  static const Color surface = Color(0xFFFAFAFA);
  static const Color surfaceElevated = Color(0xFFFFFFFF);
  static const Color homeMutedFill = Color(0xFFF7F0DC);
  static const Color textPrimary = Color(0xFF2E0A00);
  static const Color textSecondary = Color(0xFF7A6A63);

  /// Auth / hero brand panel (web beta left pane).
  static const Color authBrandBlue = Color(0xFFFF8A00);
  static const Color heroNavy = Color(0xFF2E0A00);
  static const Color heroNavyDeep = Color(0xFF1A0600);

  /// Explore Services pastel cards.
  static const Color serviceFood = Color(0xFFFFE4D6);
  static const Color serviceGroceries = Color(0xFFD8F5E8);
  static const Color serviceRides = Color(0xFFFFF6D6);
  static const Color serviceJobs = Color(0xFFE8DFFB);

  /// Section accent bars.
  static const Color accentRecommended = Color(0xFF22C55E);
  static const Color accentNearby = brandPrimary;

  static const Color lightBackground = surface;
  static const Color darkBackground = Color(0xFF262626);

  static const Color cartBarBackground = Color(0xFF262626);

  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color offerOrange = Color(0xFFF97316);
  static const Color error = Color(0xFFDC2626);

  /// Product card circular add button (reference UI).
  static const Color productAddLime = Color(0xFFD4F534);

  static const double cardRadiusSm = 10;
  static const double cardRadiusMd = 14;
  static const double cardRadiusLg = 18;

  /// Buttons, inputs, and compact chips share this radius.
  static const double buttonRadius = 10;

  static const LinearGradient brandGradient = LinearGradient(
    colors: <Color>[brandPrimary, brandPrimaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: <Color>[
      homeBlueTop,
      homeBlueMid,
      backgroundCanvas,
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: <double>[0.0, 0.5, 1.0],
  );

  /// Home screen — subtle cool wash matching web beta.
  static const LinearGradient homeCanvasGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[
      Color(0xFFFFFFFF),
      backgroundCanvas,
      backgroundCanvas,
    ],
    stops: <double>[0.0, 0.35, 1.0],
  );

  static const LinearGradient heroNavyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      heroNavy,
      Color(0xFF3D1200),
      heroNavyDeep,
    ],
  );

  static const LinearGradient authBrandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      Color(0xFFFFB04D),
      authBrandBlue,
      Color(0xFFE06F00),
    ],
  );

  static List<BoxShadow> get cardShadow => <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get shadowElevated => <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get searchBarShadow => <BoxShadow>[
        BoxShadow(
          color: brandPrimary.withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 2),
        ),
      ];

  static Color get glassFill => Colors.white.withValues(alpha: 0.72);
  static Color get glassBorder => Colors.white.withValues(alpha: 0.35);
}
