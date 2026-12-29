import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';

/// Typography styles derived from the Yatrio Transit design system.
///
/// Uses `Alatsi` for brand display/headlines, `Instrument Sans` for functional UI,
/// and `Spline Sans Mono` for route numbers, ETAs, and tabular metrics.
abstract final class AppTextStyles {
  static bool useGoogleFonts = true;

  static TextStyle _alatsi({
    required double fontSize,
    required double height,
    required double letterSpacing,
    Color color = AppColors.mainText,
  }) {
    final base = TextStyle(
      fontFamilyFallback: const ['Roboto', 'Noto Sans', 'sans-serif'],
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: height / fontSize,
      letterSpacing: letterSpacing,
      color: color,
    );
    if (!useGoogleFonts) return base;
    return GoogleFonts.alatsi(textStyle: base);
  }

  static TextStyle _instrumentSans({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    double letterSpacing = 0,
    Color color = AppColors.mainText,
  }) {
    final base = TextStyle(
      fontFamilyFallback: const ['Roboto', 'Noto Sans', 'sans-serif'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height / fontSize,
      letterSpacing: letterSpacing,
      color: color,
    );
    if (!useGoogleFonts) return base;
    return GoogleFonts.instrumentSans(textStyle: base);
  }

  static TextStyle _splineMono({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    Color color = AppColors.mainText,
  }) {
    final base = TextStyle(
      fontFamilyFallback: const ['monospace'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height / fontSize,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color,
    );
    if (!useGoogleFonts) return base;
    return GoogleFonts.splineSansMono(textStyle: base);
  }

  static TextStyle get displayLg =>
      _alatsi(fontSize: 44, height: 50, letterSpacing: -0.5);

  static TextStyle get displayLgMobile =>
      _alatsi(fontSize: 32, height: 38, letterSpacing: -0.25);

  static TextStyle get headlineLg =>
      _alatsi(fontSize: 28, height: 34, letterSpacing: -0.2);

  static TextStyle get headlineLgMobile =>
      _alatsi(fontSize: 24, height: 30, letterSpacing: -0.15);

  static TextStyle get headlineMd => _instrumentSans(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 26,
    letterSpacing: -0.1,
  );

  static TextStyle get titleLg =>
      _instrumentSans(fontSize: 18, fontWeight: FontWeight.w600, height: 24);

  static TextStyle get titleMd =>
      _instrumentSans(fontSize: 16, fontWeight: FontWeight.w600, height: 22);

  static TextStyle get titleSm =>
      _instrumentSans(fontSize: 14, fontWeight: FontWeight.w600, height: 20);

  static TextStyle get bodyLg =>
      _instrumentSans(fontSize: 16, fontWeight: FontWeight.w400, height: 24);

  static TextStyle get bodyMd =>
      _instrumentSans(fontSize: 14, fontWeight: FontWeight.w400, height: 20);

  static TextStyle get bodySm => _instrumentSans(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16,
    letterSpacing: 0.1,
    color: AppColors.secondaryText,
  );

  static TextStyle get labelLg => _instrumentSans(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 20,
    letterSpacing: 0.1,
  );

  static TextStyle get labelMd => _instrumentSans(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 18,
    letterSpacing: 0.1,
  );

  static TextStyle get labelSm => _instrumentSans(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 14,
    letterSpacing: 0.2,
  );

  static TextStyle get monoMd =>
      _splineMono(fontSize: 13, fontWeight: FontWeight.w500, height: 18);

  static TextStyle get monoRouteCode =>
      _splineMono(fontSize: 18, fontWeight: FontWeight.w600, height: 24);
}
