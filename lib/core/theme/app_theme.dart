import 'package:material_ui/material_ui.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';

/// Spacing and corner radius constants from the design system.
class OffcloudMetrics {
  const OffcloudMetrics._();

  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 12;
  static const double gutterLg = 16;
  static const double gutterXl = 20;
  static const double section = 24;
  static const double pageMargin = 16;

  static const double radiusSm = 4;
  static const double radiusMd = 6;
  static const double radiusLg = 8;
  static const double radiusFull = 9999;

  static const Duration stateChangeDuration = Duration(milliseconds: 100);
  static const Duration surfaceEnterDuration = Duration(milliseconds: 200);
  static const Duration surfaceExitDuration = Duration(milliseconds: 150);
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light, OffcloudColors.light);

  static ThemeData dark() => _build(Brightness.dark, OffcloudColors.dark);

  static ThemeData _build(Brightness brightness, OffcloudColors c) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primaryContainer,
      onPrimaryContainer: c.onPrimaryContainer,
      secondary: c.secondary,
      onSecondary: c.onSecondary,
      secondaryContainer: c.secondaryContainer,
      onSecondaryContainer: c.onSecondaryContainer,
      tertiary: c.tertiary,
      onTertiary: c.onTertiary,
      tertiaryContainer: c.tertiaryContainer,
      onTertiaryContainer: c.onTertiaryContainer,
      error: c.error,
      onError: c.onError,
      errorContainer: c.errorContainer,
      onErrorContainer: c.onErrorContainer,
      surface: c.surface,
      onSurface: c.onSurface,
      surfaceContainerLowest: c.surfaceContainerLowest,
      surfaceContainerLow: c.surfaceContainerLow,
      surfaceContainer: c.surfaceContainer,
      surfaceContainerHigh: c.surfaceContainerHigh,
      surfaceContainerHighest: c.surfaceContainerHighest,
      onSurfaceVariant: c.onSurfaceVariant,
      outline: c.outline,
      outlineVariant: c.outlineVariant,
      inverseSurface: c.inverseSurface,
      onInverseSurface: c.inverseOnSurface,
      inversePrimary: c.inversePrimary,
    );

    final textTheme = OffcloudTypography.buildTextTheme(
      c.onSurface,
      c.onSurfaceVariant,
    );

    final shapeSm = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
    );
    final shapeMd = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.surface,
      textTheme: textTheme,
      extensions: [c],
      dividerColor: c.outlineVariant,
      dividerTheme: DividerThemeData(
        color: c.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: c.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
          side: BorderSide(color: c.outlineVariant, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.surfaceContainerHighest,
          disabledForegroundColor: c.onSurfaceVariant,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          minimumSize: const Size(0, 42),
          shape: shapeSm,
          textStyle: OffcloudTypography.labelLg(c.onPrimary, true),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surfaceContainerLowest,
          foregroundColor: c.onSurface,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          minimumSize: const Size(0, 40),
          side: BorderSide(color: c.outlineVariant, width: 1),
          shape: shapeSm,
          textStyle: OffcloudTypography.labelLg(c.onSurface, true),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        hintStyle: OffcloudTypography.bodyMd(c.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
          borderSide: BorderSide(color: c.outlineVariant, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
          borderSide: BorderSide(color: c.outlineVariant, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
          borderSide: BorderSide(color: c.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
          borderSide: BorderSide(color: c.error, width: 1.5),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusSm),
        ),
        side: BorderSide(color: c.outline, width: 1.25),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.primary;
          return Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(c.onPrimary),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.inverseSurface,
        contentTextStyle: OffcloudTypography.bodyMd(c.inverseOnSurface),
        behavior: SnackBarBehavior.floating,
        shape: shapeMd,
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceContainerLowest,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OffcloudMetrics.radiusMd),
          side: BorderSide(color: c.outlineVariant, width: 1),
        ),
        titleTextStyle: OffcloudTypography.titleMd(c.onSurface),
        contentTextStyle: OffcloudTypography.bodyMd(c.onSurfaceVariant),
      ),
    );
  }
}
