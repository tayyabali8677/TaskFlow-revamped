/// Builds a real Flutter [ThemeData] from the tokens, per
/// `docs/design/TOKENS.md` sections 1-7. This is the one file allowed to
/// combine tokens into a `ThemeData` — everything else reads `TfColorSet.of`.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';

/// Builds the app's light and dark themes.
abstract final class TfTheme {
  static ThemeData light() => _build(TfColorSet.light);
  static ThemeData dark() => _build(TfColorSet.dark);

  static ThemeData _build(TfColorSet colors) {
    final textTheme = _textTheme(colors);
    return ThemeData(
      brightness: colors.brightness,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      cardColor: colors.surface,
      dividerColor: colors.borderDivider,
      colorScheme: ColorScheme(
        brightness: colors.brightness,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        secondary: colors.copperFill,
        onSecondary: colors.onPrimary,
        error: colors.dangerFill,
        onError: Colors.white,
        surface: colors.surface,
        onSurface: colors.textPrimary,
      ),
      textTheme: textTheme,
      focusColor: colors.focusRing,
      extensions: [TfColors(colors)],
    );
  }

  /// §7: two families, Tinos for headings, Inter for everything else.
  /// Tabular figures for numeric text per §7's numeric/tabular row.
  static TextTheme _textTheme(TfColorSet colors) {
    TextStyle tinos({
      required double size,
      required FontWeight weight,
      required double height,
    }) =>
        TextStyle(
          fontFamily: 'Tinos',
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: colors.textPrimary,
        );

    TextStyle inter({
      required double size,
      required FontWeight weight,
      required double height,
      Color? color,
      List<FontFeature>? features,
    }) =>
        TextStyle(
          fontFamily: 'Inter',
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: color ?? colors.textPrimary,
          fontFeatures: features,
          // Inter ships as one variable file; fontWeight alone does not move
          // its wght axis.
          fontVariations: [FontVariation.weight(weight.value.toDouble())],
        );

    return TextTheme(
      // Display Heading: Tinos 48/400, line-height 1.1.
      displayLarge: tinos(size: 48, weight: FontWeight.w400, height: 1.1),
      displayMedium: tinos(size: 48, weight: FontWeight.w400, height: 1.1),
      displaySmall: tinos(size: 32, weight: FontWeight.w400, height: 1.2),
      // Page Heading: Tinos 32/400, line-height 1.2.
      headlineLarge: tinos(size: 32, weight: FontWeight.w400, height: 1.2),
      headlineMedium: tinos(size: 32, weight: FontWeight.w400, height: 1.2),
      headlineSmall: tinos(size: 20, weight: FontWeight.w400, height: 1.3),
      // Section Heading: Tinos 20/400, line-height 1.3.
      titleLarge: tinos(size: 20, weight: FontWeight.w400, height: 1.3),
      titleMedium: inter(size: 14, weight: FontWeight.w500, height: 1.4),
      titleSmall: inter(size: 14, weight: FontWeight.w500, height: 1.4),
      // Body: Inter 16/400, line-height 1.6.
      bodyLarge: inter(size: 16, weight: FontWeight.w400, height: 1.6),
      bodyMedium: inter(size: 14, weight: FontWeight.w400, height: 1.4),
      // Caption: Inter 14/400, line-height 1.4, muted.
      bodySmall: inter(
        size: 14,
        weight: FontWeight.w400,
        height: 1.4,
        color: colors.textMuted,
      ),
      // Label (UI): Inter 14/500, line-height 1.4.
      labelLarge: inter(size: 14, weight: FontWeight.w500, height: 1.4),
      // Button Text: Inter 14/500, line-height 1.0.
      labelMedium: inter(size: 14, weight: FontWeight.w500, height: 1.0),
      // Numeric / Tabular: Inter 16/500, line-height 1.2, tabular figures.
      labelSmall: inter(
        size: 16,
        weight: FontWeight.w500,
        height: 1.2,
        features: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
