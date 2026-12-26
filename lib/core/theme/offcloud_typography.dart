import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography scale matching the Offcloud Mobile design system:
/// - Manrope for display, headlines, and titles
/// - Geist for body and UI labels
/// - Geist Mono for codes, request IDs, sizes, infohashes, and API keys
class OffcloudTypography {
  const OffcloudTypography._();

  static const List<FontFeature> tabularNums = [FontFeature.tabularFigures()];

  static TextStyle _manrope({
    required double fontSize,
    required FontWeight fontWeight,
    required double lineHeight,
    required double letterSpacing,
    Color? color,
  }) {
    return GoogleFonts.manrope(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: lineHeight / fontSize,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static TextStyle _geist({
    required double fontSize,
    required FontWeight fontWeight,
    required double lineHeight,
    required double letterSpacing,
    Color? color,
    bool tabular = false,
  }) {
    return GoogleFonts.geist(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: lineHeight / fontSize,
      letterSpacing: letterSpacing,
      color: color,
      fontFeatures: tabular ? tabularNums : null,
    );
  }

  static TextStyle _geistMono({
    required double fontSize,
    required FontWeight fontWeight,
    required double lineHeight,
    required double letterSpacing,
    Color? color,
  }) {
    return GoogleFonts.geistMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: lineHeight / fontSize,
      letterSpacing: letterSpacing,
      color: color,
      fontFeatures: tabularNums,
    );
  }

  static TextStyle displayLg([Color? color]) => _manrope(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    lineHeight: 42,
    letterSpacing: -0.5,
    color: color,
  );

  static TextStyle displayLgMobile([Color? color]) => _manrope(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    lineHeight: 34,
    letterSpacing: -0.4,
    color: color,
  );

  static TextStyle displayMonoMobile([Color? color]) => _geistMono(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    lineHeight: 34,
    letterSpacing: 1.6,
    color: color,
  );

  static TextStyle headlineLg([Color? color]) => _manrope(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    lineHeight: 30,
    letterSpacing: -0.3,
    color: color,
  );

  static TextStyle headlineMd([Color? color]) => _manrope(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    lineHeight: 26,
    letterSpacing: -0.2,
    color: color,
  );

  static TextStyle titleMd([Color? color]) => _manrope(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    lineHeight: 22,
    letterSpacing: -0.1,
    color: color,
  );

  static TextStyle bodyMd([Color? color]) => _geist(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    lineHeight: 20,
    letterSpacing: 0,
    color: color,
  );

  static TextStyle bodySm([Color? color, bool tabular = false]) => _geist(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    lineHeight: 16,
    letterSpacing: 0,
    color: color,
    tabular: tabular,
  );

  static TextStyle labelLg([Color? color, bool tabular = false]) => _geist(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    lineHeight: 18,
    letterSpacing: 0,
    color: color,
    tabular: tabular,
  );

  static TextStyle labelSm([Color? color, bool tabular = false]) => _geist(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    lineHeight: 14,
    letterSpacing: 0.3,
    color: color,
    tabular: tabular,
  );

  static TextStyle monoMd([Color? color]) => _geistMono(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    lineHeight: 18,
    letterSpacing: 0,
    color: color,
  );

  static TextStyle monoSm([Color? color]) => _geistMono(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    lineHeight: 15,
    letterSpacing: 0,
    color: color,
  );

  static TextTheme buildTextTheme(Color onSurface, Color onSurfaceVariant) {
    return TextTheme(
      displayLarge: displayLg(onSurface),
      displayMedium: displayLgMobile(onSurface),
      headlineLarge: headlineLg(onSurface),
      headlineMedium: headlineMd(onSurface),
      titleMedium: titleMd(onSurface),
      bodyMedium: bodyMd(onSurface),
      bodySmall: bodySm(onSurfaceVariant),
      labelLarge: labelLg(onSurface),
      labelSmall: labelSm(onSurfaceVariant),
    );
  }
}
