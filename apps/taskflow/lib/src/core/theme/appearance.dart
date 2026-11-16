/// What the user chose under Settings > Appearance (S-85), and the maths that
/// keeps every choice readable.
///
/// Pure Dart plus colour maths: no providers and no storage here, so the rules
/// are testable without a widget. The stored form is a handful of strings in
/// `device_preferences` (per device: a phone and a PC may want different text
/// sizes), read and written by `appearance_providers.dart`.
///
/// **Accent.** Every theme (palette, TOKENS section 21) has its own accent;
/// the default choice, "Theme default", keeps it. A person may override it
/// with a colour from a short list or a typed hex value, on top of any
/// theme, but TOKENS' contrast rules
/// are not negotiable: the accent fill must reach 3:1 against the surface (it
/// is drawn as icons, bars and indicators) and the accent text 4.5:1 on the
/// page and surface colours. A chosen colour that fails is moved along its
/// lightness until it passes, never refused for being pretty, and the screen
/// says so ([AccentResolution.adjusted]). The default is the palette's token
/// set itself, untouched.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

/// The text sizes offered, as a multiplier of the system text size.
const List<double> appearanceTextScales = [0.9, 1.0, 1.15, 1.3, 1.5];

/// "Theme default": the chosen theme's own accent, no override (P10).
const String defaultAccentId = 'theme';

/// The default accent id before P10, when Tidewater's teal was the only
/// palette. A stored `teal` is read as [defaultAccentId], so nobody keeps an
/// unwanted teal override on another theme; the explicit teal is
/// `teal-accent`. (Before 2026-11-14 the default was `copper`; a stored
/// `copper` is the explicit copper choice below.)
const String legacyDefaultAccentId = 'teal';

/// One accent a person can pick without typing a value.
@immutable
final class AccentChoice {
  const AccentChoice(this.id, this.color);

  /// Stored in preferences; never shown.
  final String id;

  /// The colour asked for. The fill actually drawn may be adjusted per theme.
  final Color color;
}

/// The curated overrides ("Theme default" is not one: it has no colour of its
/// own). Red and amber are left out on purpose: they are the danger and
/// warning colours, and an accent that looks like an error on every button
/// teaches people to ignore errors.
const List<AccentChoice> curatedAccents = [
  AccentChoice('teal-accent', Color(0xFF0E9488)),
  AccentChoice('copper', Color(0xFFB87333)),
  AccentChoice('navy', Color(0xFF1B3A63)),
  AccentChoice('blue', Color(0xFF2563EB)),
  AccentChoice('green', Color(0xFF16A34A)),
  AccentChoice('purple', Color(0xFF7A5AA8)),
  AccentChoice('slate', Color(0xFF617083)),
];

/// The saved appearance of this device.
@immutable
final class AppearanceSettings {
  const AppearanceSettings({
    this.themeMode = ThemeMode.system,
    this.density = TfDensity.comfortable,
    this.textScale = 1.0,
    this.accent = defaultAccentId,
  });

  static const AppearanceSettings defaults = AppearanceSettings();

  final ThemeMode themeMode;

  /// The default density of desktop controls and task rows. A task list that
  /// has its own remembered density keeps it.
  final TfDensity density;

  /// Multiplier on the system text size; one of [appearanceTextScales].
  final double textScale;

  /// [defaultAccentId], a curated id (see [curatedAccents]) or a hex colour
  /// such as `#B8735A`.
  final String accent;

  AppearanceSettings copyWith({
    ThemeMode? themeMode,
    TfDensity? density,
    double? textScale,
    String? accent,
  }) =>
      AppearanceSettings(
        themeMode: themeMode ?? this.themeMode,
        density: density ?? this.density,
        textScale: textScale ?? this.textScale,
        accent: accent ?? this.accent,
      );

  @override
  bool operator ==(Object other) =>
      other is AppearanceSettings &&
      other.themeMode == themeMode &&
      other.density == density &&
      other.textScale == textScale &&
      other.accent == accent;

  @override
  int get hashCode => Object.hash(themeMode, density, textScale, accent);
}

/// Preference keys, namespaced so they never clash with view state.
abstract final class AppearanceKeys {
  static const themeMode = 'appearance.themeMode';
  static const density = 'appearance.density';
  static const textScale = 'appearance.textScale';
  static const accent = 'appearance.accent';

  static const all = [themeMode, density, textScale, accent];
}

/// Parses `#RRGGBB` or `RRGGBB` (any case). Null for anything else; there is
/// no alpha: an accent is opaque.
Color? parseHexColor(String text) {
  final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(text.trim());
  if (m == null) return null;
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

/// `#RRGGBB`, upper case.
String hexOf(Color color) {
  final v = color.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// The stored accent as a colour, or null for "Theme default" and for a value
/// that is neither a curated id nor a valid hex.
Color? accentColorOf(String accent) {
  for (final c in curatedAccents) {
    if (c.id == accent) return c.color;
  }
  return parseHexColor(accent);
}

/// Cleans a stored accent: a known id, a normalised hex, or the default (the
/// pre-P10 default `teal` included).
String normaliseAccent(String? raw) {
  if (raw == null || raw == legacyDefaultAccentId) return defaultAccentId;
  if (raw == defaultAccentId) return raw;
  for (final c in curatedAccents) {
    if (c.id == raw) return raw;
  }
  final parsed = parseHexColor(raw);
  return parsed == null ? defaultAccentId : hexOf(parsed);
}

/// Reads the settings; a missing or damaged value falls back to its default.
Future<AppearanceSettings> loadAppearance(
  Future<String?> Function(String key) read,
) async {
  const d = AppearanceSettings.defaults;
  final mode = await read(AppearanceKeys.themeMode);
  final density = await read(AppearanceKeys.density);
  final scale = double.tryParse(await read(AppearanceKeys.textScale) ?? '');
  return AppearanceSettings(
    themeMode: ThemeMode.values.asNameMap()[mode] ?? d.themeMode,
    density: TfDensity.values.asNameMap()[density] ?? d.density,
    textScale: scale != null && appearanceTextScales.contains(scale)
        ? scale
        : d.textScale,
    accent: normaliseAccent(await read(AppearanceKeys.accent)),
  );
}

// ─── Contrast ───────────────────────────────────────────────────────────

double _channel(double v) =>
    v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

/// WCAG relative luminance of an opaque colour.
double relativeLuminance(Color c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

/// WCAG contrast ratio, 1 to 21.
double contrastRatio(Color a, Color b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

/// Moves [color] along its lightness, darker when [darken] and lighter
/// otherwise, until it reaches [minimum] against every colour in [against].
/// Returns [color] itself when it already does, and the nearest reachable
/// extreme when none does.
Color ensureContrast(
  Color color,
  List<Color> against,
  double minimum, {
  required bool darken,
}) {
  bool ok(Color c) => against.every((b) => contrastRatio(c, b) >= minimum);
  if (ok(color)) return color;
  final hsl = HSLColor.fromColor(color);
  var lightness = hsl.lightness;
  Color candidate = color;
  while (true) {
    lightness += darken ? -0.01 : 0.01;
    if (lightness < 0 || lightness > 1) {
      return candidate;
    }
    candidate = hsl.withLightness(lightness).toColor();
    if (ok(candidate)) return candidate;
  }
}

/// What a requested accent turned into for one theme.
@immutable
final class AccentResolution {
  const AccentResolution({
    required this.fill,
    required this.text,
    required this.adjusted,
  });

  /// Bars, icons, indicators: 3:1 against the surface.
  final Color fill;

  /// Words in the accent: 4.5:1 against the page and the surface.
  final Color text;

  /// Whether [fill] differs from the colour that was asked for.
  final bool adjusted;
}

/// Resolves [requested] for [base]'s theme.
AccentResolution resolveAccent(TfColorSet base, Color requested) {
  final light = base.brightness == Brightness.light;
  final fill = ensureContrast(
    requested,
    [base.surface],
    3.0,
    darken: light,
  );
  final text = ensureContrast(
    fill,
    [base.surface, base.background],
    4.5,
    darken: light,
  );
  return AccentResolution(
    fill: fill,
    text: text,
    adjusted: fill.toARGB32() != requested.toARGB32(),
  );
}

/// [base] with the copper family replaced by [accent]. "Theme default"
/// returns [base] untouched, so a person who never opens this screen sees
/// exactly the palette's tokens.
TfColorSet applyAccent(TfColorSet base, String accent) {
  final requested = accentColorOf(accent);
  if (requested == null || accent == defaultAccentId) return base;
  final r = resolveAccent(base, requested);
  final dark = base.brightness == Brightness.dark;
  final onFill = onColourFor(r.fill);
  final onText = onColourFor(r.text);
  // The label must also read on the fill: step the text away from it (it
  // only moves further from the page, so its 4.5:1 there holds).
  final text = ensureContrast(r.text, [onText], 4.5, darken: !dark);
  // Hover and pressed of the primary button: steps toward the label's
  // opposite, re-checked so the label stays at 4.5:1 in every state.
  final towardInk = base.textPrimary;
  final hover = ensureContrast(
    Color.lerp(text, towardInk, 0.18)!,
    [onText],
    4.5,
    darken: !dark,
  );
  final pressed = ensureContrast(
    dark
        ? Color.lerp(text, base.onPrimary, 0.14)!
        : Color.lerp(text, towardInk, 0.34)!,
    [onText],
    4.5,
    darken: !dark,
  );
  return base.copyWith(
    primary: text,
    primaryHover: hover,
    primaryPressed: pressed,
    onPrimary: onText,
    onAccent: onFill,
    accentText: text,
    accentFill: r.fill,
    accentSubtle: dark
        ? r.fill.withValues(alpha: 0.16)
        : Color.alphaBlend(r.fill.withValues(alpha: 0.14), base.surface),
    selected: Color.alphaBlend(
      r.fill.withValues(alpha: dark ? 0.22 : 0.18),
      base.surface,
    ),
    focusRing: text,
    chart: [r.fill, ...base.chart.skip(1)],
  );
}

/// White or ink, whichever reads better on [fill] (a label or an icon). The
/// two are the default palette's light raised surface (white) and its dark
/// on-primary ink.
Color onColourFor(Color fill) {
  final white = TfColorSet.light.surfaceRaised;
  final ink = TfColorSet.dark.onPrimary;
  return contrastRatio(white, fill) >= contrastRatio(ink, fill) ? white : ink;
}

/// The app's light or dark theme in [palette] (default: the default palette)
/// with the chosen accent applied on top.
ThemeData appearanceTheme(
  Brightness brightness,
  String accent, {
  TfPalette? palette,
}) {
  final p = palette ?? TfPalettes.defaultPalette;
  final set = p.colorsFor(brightness);
  return TfTheme.build(p, applyAccent(set, accent));
}

/// The text scaler for the chosen size on top of the system's. 1.0 leaves the
/// system scaler (which may be non-linear on Android 14) untouched.
TextScaler composeTextScaler(TextScaler system, double factor) {
  if (factor == 1.0) return system;
  return _ScaledTextScaler(system, factor);
}

final class _ScaledTextScaler extends TextScaler {
  const _ScaledTextScaler(this._inner, this._factor);

  final TextScaler _inner;
  final double _factor;

  @override
  double scale(double fontSize) => _inner.scale(fontSize) * _factor;

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is _ScaledTextScaler &&
      other._inner == _inner &&
      other._factor == _factor;

  @override
  int get hashCode => Object.hash(_inner, _factor);
}
