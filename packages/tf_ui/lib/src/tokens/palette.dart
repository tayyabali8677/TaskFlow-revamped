/// Themes the person can pick (P10, `docs/design/TOKENS.md` section 21).
///
/// A [TfPalette] is data only: an id, its light and dark [TfColorSet] (which
/// already carry the sidebar, status, priority and chart tokens), its fonts
/// and its signal rule. [TfPalettes] is the ordered registry the Appearance
/// screen lists. Each palette's values live in its own file under
/// `palettes/`; nothing else in the app writes a colour.
library;

import 'dart:ui' show Brightness, Color, FontVariation, FontWeight;

import 'package:flutter/foundation.dart';

import 'colors.dart';
import 'palettes/alpine_ledger.dart';
import 'palettes/classic.dart';
import 'palettes/ember_moss.dart';
import 'palettes/etch.dart';
import 'palettes/grove.dart';
import 'palettes/hero.dart';
import 'palettes/kiln.dart';
import 'palettes/tidewater.dart';
import 'palettes/velvet_graphite.dart';

/// Where a palette is listed in the picker. The order here is the order of
/// the groups on screen; a group with no palette is not shown.
enum TfPaletteGroup {
  /// The default and the most liked look.
  recommended,

  /// Cool, quiet palettes: Alpine Ledger, Velvet Graphite.
  calm,

  /// Warm, earthy palettes: Ember Moss, Kiln.
  warm,

  /// Black and white minimal: Etch.
  minimal,

  /// Bold, game-flavoured looks: Hero.
  bold,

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
    this.numeralsWeight = FontWeight.w500,
    this.fallback = const [],
    this.variableWeight = const {},
    this.opticalSize = const {},
    this.lineHeightScale = const {},
  }) : _numerals = numerals;

  /// Page and section headings, the wordmark.
  final String heading;

  /// Everything else: body, labels, buttons, captions.
  final String body;

  final String? _numerals;

  /// Tabular figures (money, counts, timers). Defaults to [body].
  String get numerals => _numerals ?? body;

  /// The weight of the numerals role (a scoreboard face such as Etch's Big
  /// Shoulders Display ships at 800 only).
  final FontWeight numeralsWeight;

  /// Families tried, in order, after the role's own family and before the
  /// script fallbacks (Naskh, CJK) of `TfScripts`. Every palette lists
  /// `TfSymbols` first (P11-T02), so a currency sign its fonts lack, the
  /// Pakistani rupee sign above all, never draws as an empty box.
  final List<String> fallback;

  /// Families that ship as one variable file with a `wght` axis: their weight
  /// must be set through `FontVariation`, `fontWeight` alone does not move it.
  final Set<String> variableWeight;

  /// Families with an optical size axis (`opsz`) and its range: the style sets
  /// the axis to the font size, clamped to the range (Newsreader 6 to 72,
  /// Fraunces 9 to 144).
  final Map<String, (double, double)> opticalSize;

  /// A per-family multiplier for the line heights of TOKENS section 7 (P11-T03).
  /// The scale is Inter-based; a face with a small x-height or a wide, tall
  /// set looks cramped or loose at the same ratio. Families not listed use 1.
  /// The script rule of `TfScripts` is applied on top.
  final Map<String, double> lineHeightScale;

  /// The multiplier for [family].
  double lineScale(String family) => lineHeightScale[family] ?? 1.0;

  /// The `fontVariations` of a style in [family] at [weight] and [size]: the
  /// `wght` axis for a variable family (`fontWeight` alone does not move it)
  /// and `opsz` for a family with an optical size axis. Null for a static
  /// family.
  List<FontVariation>? variations(
      String family, FontWeight weight, double size) {
    final out = <FontVariation>[
      if (variableWeight.contains(family))
        FontVariation.weight(weight.value.toDouble()),
      if (opticalSize[family] case (final lo, final hi))
        FontVariation.opticalSize(size.clamp(lo, hi)),
    ];
    return out.isEmpty ? null : out;
  }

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
  static const TfPalette alpineLedger = alpineLedgerPalette;
  static const TfPalette velvetGraphite = velvetGraphitePalette;
  static const TfPalette emberMoss = emberMossPalette;
  static const TfPalette kiln = kilnPalette;
  static const TfPalette etch = etchPalette;
  static const TfPalette hero = heroPalette;
  static const TfPalette tidewater = tidewaterPalette;
  static const TfPalette classic = classicPalette;

  /// Every palette, in the order the picker lists them within a group
  /// (groups in [TfPaletteGroup] order: Recommended, Calm, Warm, Minimal,
  /// Bold, Previous looks).
  static const List<TfPalette> all = [
    grove,
    alpineLedger,
    velvetGraphite,
    emberMoss,
    kiln,
    etch,
    hero,
    tidewater,
    classic,
  ];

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
