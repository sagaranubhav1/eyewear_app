import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Single source of truth for font families, sizes, weights and text styles.
///
/// Weight rules:
/// - Display / page titles: semibold to bold
/// - Names, prices, key numbers: bold
/// - Body, descriptions, subtitles: regular
/// - Labels and chips: semibold
class AppTypography {
  AppTypography._();

  static final AppTypography instance = AppTypography._();

  static const String sansFamily = 'Plus Jakarta Sans';
  static const String displayFamily = 'Fraunces';

  static const double size2xs = 11;
  static const double sizeXs = 12;
  static const double sizeSm = 13;
  static const double sizeMd = 15;
  static const double sizeLg = 16;
  static const double sizeXl = 18;
  static const double size2xl = 22;
  static const double size3xl = 28;
  static const double size4xl = 32;
  static const double sizeHero = 48;

  late final TextStyle displayHero = _display(
    size: sizeHero,
    weight: FontWeight.w600,
    height: 1.12,
    color: Colors.white,
  );
  late final TextStyle displayLg = _display(
    size: size4xl,
    weight: FontWeight.w600,
    height: 1.15,
  );
  late final TextStyle displayMd = _display(
    size: size3xl,
    weight: FontWeight.w600,
    height: 1.18,
  );
  late final TextStyle displaySm = _display(
    size: size2xl,
    weight: FontWeight.w600,
    height: 1.2,
  );
  late final TextStyle brandMark = _display(
    size: sizeXl,
    weight: FontWeight.w600,
    letterSpacing: 6,
    color: AppColors.gold,
  );
  late final TextStyle brandMarkSm = _display(
    size: sizeMd,
    weight: FontWeight.w600,
    letterSpacing: 4,
    color: AppColors.gold,
  );

  late final TextStyle headline = _sans(
    size: size2xl,
    weight: FontWeight.w700,
    height: 1.25,
  );
  late final TextStyle title = _sans(
    size: sizeLg,
    weight: FontWeight.w700,
    height: 1.3,
  );
  late final TextStyle titleSm = _sans(
    size: sizeMd,
    weight: FontWeight.w700,
    height: 1.3,
  );
  late final TextStyle body = _sans(
    size: sizeMd,
    weight: FontWeight.w400,
    height: 1.45,
  );
  late final TextStyle bodyStrong = _sans(
    size: sizeMd,
    weight: FontWeight.w700,
    height: 1.4,
  );
  late final TextStyle bodyMuted = _sans(
    size: sizeMd,
    weight: FontWeight.w400,
    height: 1.45,
    color: AppColors.muted,
  );
  late final TextStyle meta = _sans(
    size: sizeSm,
    weight: FontWeight.w500,
    height: 1.4,
    color: AppColors.inkSoft,
  );
  late final TextStyle label = _sans(
    size: sizeSm,
    weight: FontWeight.w600,
    height: 1.3,
  );
  late final TextStyle caption = _sans(
    size: sizeSm,
    weight: FontWeight.w400,
    height: 1.4,
    color: AppColors.muted,
  );
  late final TextStyle overline = _sans(
    size: sizeXs,
    weight: FontWeight.w700,
    letterSpacing: 1.2,
    height: 1.3,
    color: Colors.white70,
  );
  late final TextStyle button = _sans(
    size: sizeMd,
    weight: FontWeight.w600,
    height: 1.2,
  );
  late final TextStyle pinKey = _sans(
    size: size2xl,
    weight: FontWeight.w700,
  );
  late final TextStyle toastTitle = _sans(
    size: sizeMd,
    weight: FontWeight.w700,
    height: 1.3,
  );
  late final TextStyle toastBody = _sans(
    size: sizeSm,
    weight: FontWeight.w400,
    height: 1.4,
    color: AppColors.muted,
  );
  late final TextStyle nav = _sans(
    size: sizeMd,
    weight: FontWeight.w500,
    height: 1.3,
    color: Colors.white,
  );
  late final TextStyle navMuted = _sans(
    size: sizeSm,
    weight: FontWeight.w400,
    height: 1.35,
    color: Colors.white70,
  );

  late final TextTheme textTheme = TextTheme(
    displayLarge: displayHero.copyWith(color: AppColors.ink),
    displayMedium: displayLg,
    displaySmall: displayMd,
    headlineLarge: displayMd,
    headlineMedium: headline,
    headlineSmall: headline,
    titleLarge: title,
    titleMedium: titleSm,
    titleSmall: titleSm,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: caption,
    labelLarge: button,
    labelMedium: label,
    labelSmall: caption,
  );

  TextStyle _sans({
    required double size,
    required FontWeight weight,
    Color color = AppColors.ink,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  TextStyle _display({
    required double size,
    required FontWeight weight,
    Color color = AppColors.ink,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}

extension AppTypographyContext on BuildContext {
  AppTypography get typography => AppTypography.instance;
}
