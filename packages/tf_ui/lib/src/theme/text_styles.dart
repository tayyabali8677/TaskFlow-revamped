/// Text styles beyond the Material [TextTheme] roles (P11-T03).
library;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Helpers that build a [TextStyle] from the palette in use.
abstract final class TfTextStyles {
  /// The numerals role: big figures, money totals, counts and timers, drawn in
  /// the palette's numerals family (`TfFontSet.numerals`, which is the body
  /// family unless the palette names a scoreboard face such as Etch's Big
  /// Shoulders Display) with tabular figures, so columns of numbers line up.
  ///
  /// It starts from the theme's numeric style, so the script rules of
  /// `TfScripts` (Naskh in an Arabic or Urdu UI, with the taller line height),
  /// the symbol fallback and the variable weight axis all apply.
  /// [size] defaults to 16. [weight] defaults to the palette's numerals weight.
  static TextStyle numerals(
    BuildContext context, {
    double? size,
    FontWeight? weight,
    Color? color,
  }) {
    final base = Theme.of(context).textTheme.labelSmall!;
    final fonts = TfPaletteTheme.of(context).fonts;
    final family = base.fontFamily ?? fonts.numerals;
    final w = weight ?? base.fontWeight ?? FontWeight.w500;
    final s = size ?? base.fontSize ?? 16;
    // The base style has no variations when it was built for a static family
    // (Naskh leads in an Arabic or Urdu UI): keep it that way.
    final variations =
        base.fontVariations == null ? null : fonts.variations(family, w, s);
    return base.copyWith(
      fontSize: s,
      fontWeight: w,
      color: color,
      fontVariations: variations,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
