/// Builds a real Flutter [ThemeData] from the tokens, per
/// `docs/design/TOKENS.md` sections 1-7. This is the one file allowed to
/// combine tokens into a `ThemeData` — everything else reads `TfColorSet.of`.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import 'page_transitions.dart';
import 'scripts.dart';

/// Builds the app's light and dark themes.
abstract final class TfTheme {
  /// [locale] selects the script rules of [TfScripts] (line height, primary
  /// font); null is the Latin scale of TOKENS section 7.
  static ThemeData light({Locale? locale}) =>
      _build(TfColorSet.light, locale: locale);
  static ThemeData dark({Locale? locale}) =>
      _build(TfColorSet.dark, locale: locale);

  /// [base] with its text theme rebuilt for [locale]. For a theme that is
  /// built before the locale is known: apply it where `Localizations` is
  /// available. Colours, including a chosen accent, are kept.
  static ThemeData localize(ThemeData base, Locale locale) {
    final colors = base.extension<TfColors>()?.set;
    if (colors == null) return base;
    return base.copyWith(textTheme: _textTheme(colors, locale: locale));
  }

  static ThemeData _build(TfColorSet colors, {Locale? locale}) {
    final textTheme = _textTheme(colors, locale: locale);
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
        onSecondary: colors.onCopper,
        error: colors.dangerFill,
        onError: colors.onDanger,
        surface: colors.surface,
        onSurface: colors.textPrimary,
      ),
      textTheme: textTheme,
      focusColor: colors.focusRing,
      // Section 17.3: one page transition for every platform.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values)
            p: const TfPageTransitionsBuilder(),
        },
      ),
      extensions: [TfColors(colors)],
    );
  }

  /// §7: two families, Tinos for headings, Inter for everything else.
  /// Tabular figures for numeric text per §7's numeric/tabular row.
  ///
  /// Script support (P9-T02): every style carries a font fallback, so Arabic,
  /// Urdu and Chinese text draws in any locale. In an Arabic or Urdu UI the
  /// Naskh family leads and Latin falls back to Tinos or Inter; line heights
  /// follow [TfScripts.adjustHeight].
  static TextTheme _textTheme(TfColorSet colors, {Locale? locale}) {
    final script = TfScripts.of(locale);
    final naskhLeads = TfScripts.isRtl(script);
    double line(double latin) => TfScripts.adjustHeight(latin, script);
    List<String> fallback(String latinFamily) => naskhLeads
        ? [latinFamily, ...TfScripts.cjkFallback]
        : [TfScripts.naskh, ...TfScripts.cjkFallback];

    TextStyle tinos({
      required double size,
      required FontWeight weight,
      required double height,
    }) =>
        TextStyle(
          fontFamily: naskhLeads ? TfScripts.naskh : 'Tinos',
          fontFamilyFallback: fallback('Tinos'),
          fontSize: size,
          fontWeight: weight,
          height: line(height),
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
          fontFamily: naskhLeads ? TfScripts.naskh : 'Inter',
          fontFamilyFallback: fallback('Inter'),
          fontSize: size,
          fontWeight: weight,
          height: line(height),
          color: color ?? colors.textPrimary,
          fontFeatures: features,
          // Inter ships as one variable file; fontWeight alone does not move
          // its wght axis. Naskh is two static files and has none.
          fontVariations: naskhLeads
              ? null
              : [FontVariation.weight(weight.value.toDouble())],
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
