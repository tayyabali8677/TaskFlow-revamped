/// Colour tokens, transcribed from `docs/design/TOKENS.md` sections 1 to 6 and
/// 16.
///
/// Nothing here is a colour TOKENS.md does not contain, with two marked
/// exceptions: the dark theme's on-primary, and its soft/subtle backgrounds,
/// which are the family's fill at 16% opacity.
library;

import 'package:flutter/material.dart';

/// One complete set of colour tokens for a theme.
@immutable
final class TfColorSet {
  const TfColorSet({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.primary,
    required this.onPrimary,
    required this.onDanger,
    required this.onCopper,
    required this.copperText,
    required this.copperFill,
    required this.copperSubtle,
    required this.successText,
    required this.successFill,
    required this.successSoft,
    required this.warningText,
    required this.warningFill,
    required this.warningSoft,
    required this.dangerText,
    required this.dangerFill,
    required this.dangerSoft,
    required this.infoText,
    required this.infoFill,
    required this.infoSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDisabled,
    required this.borderDivider,
    required this.borderInteractive,
    required this.borderStrong,
    required this.focusRing,
  });

  final Brightness brightness;

  // §1 and §2: surfaces and structure.
  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color primary;

  /// Label colour on a [primary] fill.
  final Color onPrimary;

  /// Label colour on a [dangerText] fill (destructive button).
  final Color onDanger;

  /// An icon drawn on `copperFill` (white in light, `#0B1220` in dark). Icons
  /// only: white on `#B87333` is 3.79:1, below text contrast.
  final Color onCopper;

  // §3: copper. Text for words; fill for bars, icons and indicators.
  final Color copperText;
  final Color copperFill;
  final Color copperSubtle;

  // §4: semantic families, each with text, fill and a soft background.
  final Color successText;
  final Color successFill;
  final Color successSoft;
  final Color warningText;
  final Color warningFill;
  final Color warningSoft;
  final Color dangerText;
  final Color dangerFill;
  final Color dangerSoft;
  final Color infoText;
  final Color infoFill;
  final Color infoSoft;

  // §5: text.
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textDisabled;

  // §6: borders.
  final Color borderDivider;
  final Color borderInteractive;
  final Color borderStrong;
  final Color focusRing;

  /// Fill of a tooltip, in both themes (§16).
  static const Color tooltip = Color(0xFF0F2747);

  /// The veil behind a modal dialog or sheet. Navy at 40% in light, near-black
  /// at 60% in dark, so the page behind stays legible but clearly inactive.
  /// Decorative: it carries no text, so it has no contrast pair
  /// (`docs/handoff/DEVIATIONS.md`, P1-T06).
  Color get scrim => brightness == Brightness.dark
      ? const Color(0x99050A14)
      : const Color(0x660F2747);

  static const TfColorSet light = TfColorSet(
    brightness: Brightness.light,
    background: Color(0xFFFAF8F3),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF1EDE6),
    primary: Color(0xFF0F2747),
    onPrimary: Color(0xFFFFFFFF),
    onDanger: Color(0xFFFFFFFF),
    onCopper: Color(0xFFFFFFFF),
    copperText: Color(0xFFA0642C),
    copperFill: Color(0xFFB87333),
    copperSubtle: Color(0xFFE0B08A),
    successText: Color(0xFF12843C),
    successFill: Color(0xFF16A34A),
    successSoft: Color(0xFFE7F3EA),
    warningText: Color(0xFF9D6507),
    warningFill: Color(0xFFC68009),
    warningSoft: Color(0xFFFAF0DE),
    dangerText: Color(0xFFDC2626),
    dangerFill: Color(0xFFDC2626),
    dangerSoft: Color(0xFFFBE9E7),
    infoText: Color(0xFF2563EB),
    infoFill: Color(0xFF2563EB),
    infoSoft: Color(0xFFE8EDFB),
    textPrimary: Color(0xFF0F2747),
    textSecondary: Color(0xFF4A5B72),
    textMuted: Color(0xFF617083),
    textDisabled: Color(0xFF84909D),
    borderDivider: Color(0xFFE6E1D8),
    borderInteractive: Color(0xFF84909D),
    borderStrong: Color(0xFF617083),
    focusRing: Color(0xFF3B82F6),
  );

  static const TfColorSet dark = TfColorSet(
    brightness: Brightness.dark,
    background: Color(0xFF0B1220),
    surface: Color(0xFF111B2E),
    surfaceSubtle: Color(0xFF1B263B),
    primary: Color(0xFFE8EDF7),
    onPrimary: Color(0xFF0B1220),
    onDanger: Color(0xFF0B1220),
    onCopper: Color(0xFF0B1220),
    copperText: Color(0xFFD28B57),
    copperFill: Color(0xFFD28B57),
    copperSubtle: Color(0x29D28B57),
    successText: Color(0xFF22C55E),
    successFill: Color(0xFF22C55E),
    successSoft: Color(0x2922C55E),
    warningText: Color(0xFFFBBF24),
    warningFill: Color(0xFFFBBF24),
    warningSoft: Color(0x29FBBF24),
    dangerText: Color(0xFFEF4444),
    dangerFill: Color(0xFFEF4444),
    dangerSoft: Color(0x29EF4444),
    infoText: Color(0xFF3B82F6),
    infoFill: Color(0xFF3B82F6),
    infoSoft: Color(0x293B82F6),
    textPrimary: Color(0xFFE8EDF7),
    textSecondary: Color(0xFFB2B8C5),
    textMuted: Color(0xFF9DA4B1),
    textDisabled: Color(0xFF727988),
    borderDivider: Color(0xFF2B3446),
    borderInteractive: Color(0xFF727988),
    borderStrong: Color(0xFF9DA4B1),
    focusRing: Color(0xFF60A5FA),
  );

  /// The set carried by the nearest theme built by `TfTheme`.
  static TfColorSet of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<TfColors>()?.set ??
        (theme.brightness == Brightness.dark ? dark : light);
  }
}

/// Carries a [TfColorSet] through [ThemeData.extensions].
@immutable
final class TfColors extends ThemeExtension<TfColors> {
  const TfColors(this.set);

  final TfColorSet set;

  @override
  TfColors copyWith({TfColorSet? set}) => TfColors(set ?? this.set);

  /// Token sets do not interpolate: a half-light, half-dark set is a palette
  /// nobody designed. Snap at the midpoint.
  @override
  TfColors lerp(TfColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// The six seeded task statuses as a visual tone (§16.1).
///
/// A tone rather than the domain's `TaskStatus`, so this package stays free of
/// business logic — the app maps one to the other.
enum TfStatusTone {
  completed(Color(0xFF16A34A)),
  inProgress(Color(0xFF2563EB)),
  pending(Color(0xFFC68009)),
  notStarted(Color(0xFF84909D)),
  onHold(Color(0xFF7A5AA8)),
  cancelled(Color(0xFFDC2626));

  const TfStatusTone(this.color);

  /// TOKENS.md defines status colours for the light theme only. Dark reuses
  /// them until TOKENS.md defines dark values.
  final Color color;

  /// The colour to draw in [brightness].
  Color colorFor(Brightness brightness) => color;
}

/// The five priority levels as a visual tone (§16.2).
enum TfPriorityLevel {
  veryHigh(Color(0xFFB3261E), Color(0xFFF0746C)),
  high(Color(0xFFA85410), Color(0xFFE39052)),
  medium(Color(0xFF6B5E16), Color(0xFFCDB84C)),
  low(Color(0xFF2F5E7A), Color(0xFF6AA6C8)),
  veryLow(Color(0xFF617083), Color(0xFF617083));

  const TfPriorityLevel(this.color, this.darkColor);

  /// Light-theme values (TOKENS.md 16.2).
  final Color color;

  /// Dark-theme values. TOKENS.md defines light values only, and four of the
  /// light values fall below 3:1 on the dark surface, so these are lighter
  /// steps of the same hues (each at least 3:1 on both dark surfaces; logged
  /// in docs/handoff/DEVIATIONS.md). Very low keeps its value, which passes.
  final Color darkColor;

  Color colorFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkColor : color;
}

/// The desktop sidebar's colours: a fixed navy in both themes (TOKENS section
/// 19, added 2026-11-01). Fixed because the dark theme's `primary` is near
/// white; `TfColorSet.tooltip` is the same precedent.
abstract final class TfSidebarColors {
  static const Color background = Color(0xFF0F2747);
  static const Color text = Color(0xFFE8EDF7);
  static const Color textActive = Color(0xFFE0B08A);
  static const Color textDisabled = Color(0xFF8798B0);
  static const Color textMuted = Color(0xFFB2B8C5);
  static const Color pillActive = Color(0xFF1B3A63);
  static const Color pillHover = Color(0xFF16314F);
  static const Color divider = Color(0xFF2B4468);
  static const Color focusRing = Color(0xFF60A5FA);
  static const Color wordmark = Color(0xFFFFFFFF);
}
