/// Builds a real Flutter [ThemeData] from a palette's tokens, per
/// `docs/design/TOKENS.md` sections 1-7 and 21. This is the one file allowed
/// to combine tokens into a `ThemeData` — everything else reads
/// `TfColorSet.of`.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/palette.dart';
import 'page_transitions.dart';
import 'scripts.dart';

/// Carries the palette a theme was built from, so the text theme can be
/// rebuilt for a locale with the palette's fonts ([TfTheme.localize]) and
/// widgets can ask which theme is in use.
@immutable
final class TfPaletteTheme extends ThemeExtension<TfPaletteTheme> {
  const TfPaletteTheme(this.palette);

  final TfPalette palette;

  /// The palette of the nearest theme, or the default.
  static TfPalette of(BuildContext context) =>
      Theme.of(context).extension<TfPaletteTheme>()?.palette ??
      TfPalettes.defaultPalette;

  @override
  TfPaletteTheme copyWith({TfPalette? palette}) =>
      TfPaletteTheme(palette ?? this.palette);

  @override
  TfPaletteTheme lerp(TfPaletteTheme? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// Builds the app's light and dark themes.
abstract final class TfTheme {
  /// [palette] defaults to `TfPalettes.defaultPalette`. [locale] selects the
  /// script rules of [TfScripts] (line height, primary font); null is the
  /// Latin scale of TOKENS section 7.
  static ThemeData light({TfPalette? palette, Locale? locale}) {
    final p = palette ?? TfPalettes.defaultPalette;
    return build(p, p.light, locale: locale);
  }

  static ThemeData dark({TfPalette? palette, Locale? locale}) {
    final p = palette ?? TfPalettes.defaultPalette;
    return build(p, p.dark, locale: locale);
  }

  /// [base] with its text theme rebuilt for [locale]. For a theme that is
  /// built before the locale is known: apply it where `Localizations` is
  /// available. Colours, including a chosen accent, and the palette's fonts
  /// are kept.
  static ThemeData localize(ThemeData base, Locale locale) {
    final colors = base.extension<TfColors>()?.set;
    if (colors == null) return base;
    final fonts =
        (base.extension<TfPaletteTheme>()?.palette ?? TfPalettes.defaultPalette)
            .fonts;
    return base.copyWith(textTheme: _textTheme(colors, fonts, locale: locale));
  }

  /// The theme of [palette] drawn with [colors] (one of the palette's sets,
  /// or one with a custom accent applied on top).
  static ThemeData build(
    TfPalette palette,
    TfColorSet colors, {
    Locale? locale,
  }) {
    final textTheme = _textTheme(colors, palette.fonts, locale: locale);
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
        secondary: colors.accentFill,
        onSecondary: colors.onAccent,
        error: colors.dangerFill,
        onError: colors.onDanger,
        surface: colors.surface,
        onSurface: colors.textPrimary,
      ),
      textTheme: textTheme,
      focusColor: colors.focusRing,
      // Section 17.3: one page transition for every platform; on Android it
      // also follows the system back gesture (17.6, P16-L3).
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values)
            p: p == TargetPlatform.android
                ? const TfAndroidPageTransitionsBuilder()
                : const TfPageTransitionsBuilder(),
        },
      ),
      extensions: [TfColors(colors), TfPaletteTheme(palette)],
    );
  }

  /// §7: three roles from the palette's [TfFontSet]: headings, body and
  /// numerals (tabular figures per §7's numeric/tabular row).
  ///
  /// Script support (P9-T02): every style carries a font fallback, so Arabic,
  /// Urdu and Chinese text draws in any locale. In an Arabic or Urdu UI the
  /// Naskh family leads and Latin falls back to the role's family; line
  /// heights follow [TfScripts.adjustHeight].
  static TextTheme _textTheme(
    TfColorSet colors,
    TfFontSet fonts, {
    Locale? locale,
  }) {
    final script = TfScripts.of(locale);
    final naskhLeads = TfScripts.isRtl(script);
    double line(double latin, String family) =>
        TfScripts.adjustHeight(latin * fonts.lineScale(family), script);
    List<String> fallback(String latinFamily) => naskhLeads
        ? [latinFamily, ...fonts.fallback, ...TfScripts.cjkFallback]
        : [...fonts.fallback, TfScripts.naskh, ...TfScripts.cjkFallback];

    TextStyle style(
      String family, {
      required double size,
      required FontWeight weight,
      required double height,
      Color? color,
      List<FontFeature>? features,
    }) =>
        TextStyle(
          fontFamily: naskhLeads ? TfScripts.naskh : family,
          fontFamilyFallback: fallback(family),
          fontSize: size,
          fontWeight: weight,
          height: line(height, family),
          color: color ?? colors.textPrimary,
          fontFeatures: features,
          // A variable family ships as one file; fontWeight alone does not
          // move its wght axis. Naskh is two static files and has none.
          fontVariations:
              naskhLeads ? null : fonts.variations(family, weight, size),
        );

    TextStyle heading({
      required double size,
      required FontWeight weight,
      required double height,
    }) =>
        style(fonts.heading, size: size, weight: weight, height: height);

    TextStyle body({
      required double size,
      required FontWeight weight,
      required double height,
      Color? color,
    }) =>
        style(
          fonts.body,
          size: size,
          weight: weight,
          height: height,
          color: color,
        );

    return TextTheme(
      // Display Heading: heading 48/400, line-height 1.1.
      displayLarge: heading(size: 48, weight: FontWeight.w400, height: 1.1),
      displayMedium: heading(size: 48, weight: FontWeight.w400, height: 1.1),
      displaySmall: heading(size: 32, weight: FontWeight.w400, height: 1.2),
      // Page Heading: heading 32/400, line-height 1.2.
      headlineLarge: heading(size: 32, weight: FontWeight.w400, height: 1.2),
      headlineMedium: heading(size: 32, weight: FontWeight.w400, height: 1.2),
      headlineSmall: heading(size: 20, weight: FontWeight.w400, height: 1.3),
      // Section Heading: heading 20/400, line-height 1.3.
      titleLarge: heading(size: 20, weight: FontWeight.w400, height: 1.3),
      titleMedium: body(size: 14, weight: FontWeight.w500, height: 1.4),
      titleSmall: body(size: 14, weight: FontWeight.w500, height: 1.4),
      // Body: body 16/400, line-height 1.6.
      bodyLarge: body(size: 16, weight: FontWeight.w400, height: 1.6),
      bodyMedium: body(size: 14, weight: FontWeight.w400, height: 1.4),
      // Caption: body 14/400, line-height 1.4, muted.
      bodySmall: body(
        size: 14,
        weight: FontWeight.w400,
        height: 1.4,
        color: colors.textMuted,
      ),
      // Label (UI): body 14/500, line-height 1.4.
      labelLarge: body(size: 14, weight: FontWeight.w500, height: 1.4),
      // Button Text: body 14/500, line-height 1.0.
      labelMedium: body(size: 14, weight: FontWeight.w500, height: 1.0),
      // Numeric / Tabular: numerals 16/500, line-height 1.2, tabular figures
      // (the weight is the palette's numerals weight).
      labelSmall: style(
        fonts.numerals,
        size: 16,
        weight: fonts.numeralsWeight,
        height: 1.2,
        features: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
