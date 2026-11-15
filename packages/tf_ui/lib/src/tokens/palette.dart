/// Themes the person can pick (P10, `docs/design/TOKENS.md` section 21).
///
/// A [TfPalette] is data only: an id, its light and dark [TfColorSet] (which
/// already carry the sidebar, status, priority and chart tokens), its fonts
/// and its signal rule. [TfPalettes] is the ordered registry the Appearance
/// screen lists. Each palette's values live in its own file under
/// `palettes/`; nothing else in the app writes a colour.
library;

import 'dart:ui' show Brightness, Color;

import 'package:flutter/foundation.dart';

import 'colors.dart';
import 'palettes/classic.dart';
import 'palettes/grove.dart';
import 'palettes/tidewater.dart';

/// Where a palette is listed in the picker. The order here is the order of
/// the groups on screen; a group with no palette is not shown.
enum TfPaletteGroup {
  /// The default and the most liked look.
  recommended,

  /// Cool, quiet palettes (P11: Alpine Ledger, Velvet Graphite).
  calm,

  /// Warm, earthy palettes (P11: Ember Moss, Kiln).
  warm,

  /// Black and white minimal (P11: Etch).
  minimal,

  /// Looks the app shipped before, kept for anyone who liked them.
  previous,
}

/// The three type roles of a palette (TOKENS section 7). Family names must
/// be declared in `packages/tf_ui/pubspec.yaml` (a test checks it).
@immutable
final class TfFontSet {
  const TfFontSet({
    required this.heading,
    required this.body,
    String? numerals,
    this.fallback = const [],
    this.variableWeight = const {},
  }) : _numerals = numerals;

  /// Page and section headings, the wordmark.
  final String heading;

  /// Everything else: body, labels, buttons, captions.
  final String body;

  final String? _numerals;

  /// Tabular figures (money, counts, timers). Defaults to [body].
  String get numerals => _numerals ?? body;

  /// Families tried, in order, after the role's own family and before the
  /// script fallbacks (Naskh, CJK) of `TfScripts`. Empty until P11 adds the
  /// symbol subset.
  final List<String> fallback;

  /// Families that ship as one variable file with a `wght` axis: their weight
  /// must be set through `FontVariation`, `fontWeight` alone does not move it.
  final Set<String> variableWeight;

  /// Every family this set names, for the registry test.
  Set<String> get families => {heading, body, numerals, ...fallback};
}

/// Where a palette's signal colour may appear (P11-T05 writes the source
/// scan; P10 records the rule with the palette).
enum TfSignalUse {
  /// The "due today" label.
  todayLabel,

  /// The now line in the time grid.
  nowLine,

  /// The in-progress status dot.
  inProgress,

  /// The high priority glyph.
  highPriority,

  /// The one bright moment of a screen.
  brightMoment,
}

/// Which tokens are the signal, and where it may be used.
@immutable
final class TfSignalRule {
  const TfSignalRule({required this.allowed, this.sharesAccent = false});

  /// The places the signal may appear. Never buttons, links, tabs,
  /// selection, charts or decoration.
  final Set<TfSignalUse> allowed;

  /// True when the palette has no separate signal hue and the signal tokens
  /// repeat the accent (Tidewater, Classic).
  final bool sharesAccent;

  /// The text token of the signal in [colors] (words: 4.5:1).
  Color text(TfColorSet colors) => colors.signalText;

  /// The fill token of the signal in [colors] (marks: 3:1).
  Color fill(TfColorSet colors) => colors.signalFill;
}

/// One theme: light and dark colours, fonts and the signal rule.
@immutable
final class TfPalette {
  const TfPalette({
    required this.id,
    required this.name,
    required this.group,
    required this.light,
    required this.dark,
    required this.fonts,
    required this.signal,
  });

  /// Stored in preferences (`appearance.theme`); never shown, never renamed.
  final String id;

  /// The display name. A proper name, shown as is in every language.
  final String name;

  final TfPaletteGroup group;
  final TfColorSet light;
  final TfColorSet dark;
  final TfFontSet fonts;
  final TfSignalRule signal;

  /// The set for [brightness].
  TfColorSet colorsFor(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  @override
  String toString() => 'TfPalette($id)';
}

/// The palettes the app ships, in picker order.
abstract final class TfPalettes {
  static const TfPalette grove = grovePalette;
  static const TfPalette tidewater = tidewaterPalette;
  static const TfPalette classic = classicPalette;

  /// Every palette, in the order the picker lists them within a group.
  static const List<TfPalette> all = [grove, tidewater, classic];

  /// The default (decision D-1).
  static const String defaultId = 'grove';

  static const TfPalette defaultPalette = grove;

  /// The palette with [id], or null for an unknown or removed id.
  static TfPalette? byId(String? id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// The palette with [id], or the default when it is unknown or removed.
  static TfPalette resolve(String? id) => byId(id) ?? defaultPalette;

  /// The groups that have at least one palette, in screen order, each with
  /// its palettes in [all] order.
  static List<(TfPaletteGroup, List<TfPalette>)> grouped() => [
        for (final g in TfPaletteGroup.values)
          if (all.any((p) => p.group == g))
            (
              g,
              [
                for (final p in all)
                  if (p.group == g) p
              ]
            ),
      ];
}
