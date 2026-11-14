/// Colour tokens, transcribed from `docs/design/TOKENS.md` sections 1 to 6,
/// 16 and 19 (palette "Tidewater", revision 2026-11-14).
///
/// Dart field names keep their pre-Tidewater spelling (`copper*`, `onCopper`)
/// so call sites stay stable; in TOKENS.md they are the `accent.*` family.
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
    required this.surfaceRaised,
    required this.primary,
    required this.primaryHover,
    required this.primaryPressed,
    required this.onPrimary,
    required this.onDanger,
    required this.onCopper,
    required this.copperText,
    required this.copperFill,
    required this.copperSubtle,
    required this.selected,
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
    required this.chart,
    required this.sidebar,
  });

  final Brightness brightness;

  // §1 and §2: surfaces and structure.
  final Color background;
  final Color surface;
  final Color surfaceSubtle;

  /// A card or popover lifted one step above [surface] (dark mode separates
  /// layers by lightness, not shadow).
  final Color surfaceRaised;

  /// The primary button fill and the accent drawn as a mark (checked boxes,
  /// selected tab underline). The same value as [copperText].
  final Color primary;

  /// [primary] hovered and pressed. Light steps darker, dark steps lighter on
  /// hover and a little deeper on press, so [onPrimary] stays at 4.5:1.
  final Color primaryHover;
  final Color primaryPressed;

  /// Label colour on a [primary] fill.
  final Color onPrimary;

  /// Label colour on a [dangerText] fill (destructive button).
  final Color onDanger;

  /// An icon drawn on `copperFill` (the FAB glyph). Icons only: the fill is
  /// tuned for 3:1, not text contrast.
  final Color onCopper;

  // §3: the accent. Text for words; fill for bars, icons and indicators.
  final Color copperText;
  final Color copperFill;
  final Color copperSubtle;

  /// Background of a selected row or list item.
  final Color selected;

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

  /// Chart marks: index 0 is the lead (the accent), 1 to 4 are neutral steps.
  /// A sixth series reuses step 4. One accent per chart (TOKENS section 6b).
  final List<Color> chart;

  /// The desktop sidebar (TOKENS section 19): light in light mode, darker than
  /// the canvas in dark mode.
  final TfSidebarSet sidebar;

  /// Fill of a tooltip, in both themes (§16).
  static const Color tooltip = Color(0xFF0F231E);

  /// Text and icons on a [tooltip].
  static const Color onTooltip = Color(0xFFFFFFFF);

  /// The hairline round a tooltip (white at 20%), and its secondary text
  /// (white at 70%).
  static const Color tooltipHairline = Color(0x33FFFFFF);
  static const Color onTooltipMuted = Color(0xB3FFFFFF);

  /// The veil behind a modal dialog or sheet. Ink at 40% in light, near-black
  /// at 60% in dark, so the page behind stays legible but clearly inactive.
  /// Decorative: it carries no text, so it has no contrast pair
  /// (`docs/handoff/DEVIATIONS.md`, P1-T06).
  Color get scrim => brightness == Brightness.dark
      ? const Color(0x99030907)
      : const Color(0x660F231E);

  static const TfColorSet light = TfColorSet(
    brightness: Brightness.light,
    background: Color(0xFFF5F9F7),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFE9F1ED),
    surfaceRaised: Color(0xFFFFFFFF),
    primary: Color(0xFF0B7A71),
    primaryHover: Color(0xFF096159),
    primaryPressed: Color(0xFF074A44),
    onPrimary: Color(0xFFFFFFFF),
    onDanger: Color(0xFFFFFFFF),
    onCopper: Color(0xFFFFFFFF),
    copperText: Color(0xFF0B7A71),
    copperFill: Color(0xFF0E9488),
    copperSubtle: Color(0xFFE2F4F0),
    selected: Color(0xFFE2F3EE),
    successText: Color(0xFF2B7A33),
    successFill: Color(0xFF3E9B47),
    successSoft: Color(0xFFE6F3E4),
    warningText: Color(0xFF8A5A00),
    warningFill: Color(0xFFC58100),
    warningSoft: Color(0xFFFBF0D6),
    dangerText: Color(0xFFC42B2B),
    dangerFill: Color(0xFFD23A3A),
    dangerSoft: Color(0xFFFCE9E6),
    infoText: Color(0xFF1A62B0),
    infoFill: Color(0xFF2B7BD0),
    infoSoft: Color(0xFFE4EFFA),
    textPrimary: Color(0xFF0F231E),
    textSecondary: Color(0xFF3B544D),
    textMuted: Color(0xFF4F685F),
    textDisabled: Color(0xFF8CA39A),
    borderDivider: Color(0xFFD9E6E0),
    borderInteractive: Color(0xFF6F8A81),
    borderStrong: Color(0xFF51695F),
    focusRing: Color(0xFF0E8A80),
    chart: [
      Color(0xFF0E9488),
      Color(0xFF4C6A61),
      Color(0xFF6A877D),
      Color(0xFF6D897F),
      Color(0xFF7A968C),
    ],
    sidebar: TfSidebarSet.light,
  );

  static const TfColorSet dark = TfColorSet(
    brightness: Brightness.dark,
    background: Color(0xFF08100E),
    surface: Color(0xFF15251F),
    surfaceSubtle: Color(0xFF22392F),
    surfaceRaised: Color(0xFF1C3029),
    primary: Color(0xFF3CC9B5),
    primaryHover: Color(0xFF62D8C7),
    primaryPressed: Color(0xFF2BAE9C),
    onPrimary: Color(0xFF06201C),
    onDanger: Color(0xFF0A1311),
    onCopper: Color(0xFF06201C),
    copperText: Color(0xFF3CC9B5),
    copperFill: Color(0xFF3CC9B5),
    copperSubtle: Color(0xFF163B35),
    selected: Color(0xFF183832),
    successText: Color(0xFF6FCB7A),
    successFill: Color(0xFF6FCB7A),
    successSoft: Color(0xFF15301C),
    warningText: Color(0xFFE8B04A),
    warningFill: Color(0xFFE8B04A),
    warningSoft: Color(0xFF33290F),
    dangerText: Color(0xFFF27A72),
    dangerFill: Color(0xFFF27A72),
    dangerSoft: Color(0xFF3A1E1D),
    infoText: Color(0xFF6DB4EE),
    infoFill: Color(0xFF6DB4EE),
    infoSoft: Color(0xFF14283B),
    textPrimary: Color(0xFFE5F1ED),
    textSecondary: Color(0xFFB3C7C0),
    textMuted: Color(0xFF93ABA3),
    textDisabled: Color(0xFF62796F),
    borderDivider: Color(0xFF2E453B),
    borderInteractive: Color(0xFF65807A),
    borderStrong: Color(0xFF8FA89F),
    focusRing: Color(0xFF5FD8C8),
    chart: [
      Color(0xFF3CC9B5),
      Color(0xFFA5BDB5),
      Color(0xFF8CA79E),
      Color(0xFF71897F),
      Color(0xFF68827A),
    ],
    sidebar: TfSidebarSet.dark,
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
  completed(Color(0xFF3E9B47), Color(0xFF6FCB7A)),
  inProgress(Color(0xFF2B7BD0), Color(0xFF6DB4EE)),
  pending(Color(0xFFC58100), Color(0xFFE8B04A)),
  notStarted(Color(0xFF6F8A81), Color(0xFF93ABA3)),
  onHold(Color(0xFF7A5AA8), Color(0xFFB096DA)),
  cancelled(Color(0xFFD23A3A), Color(0xFFF27A72));

  const TfStatusTone(this.color, this.darkColor);

  /// Light-theme values (TOKENS.md 16.1).
  final Color color;

  /// Dark-theme values: lighter, slightly desaturated steps of the same hues,
  /// not copies of the light ones.
  final Color darkColor;

  /// The colour to draw in [brightness].
  Color colorFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkColor : color;
}

/// The five priority levels as a visual tone (§16.2).
enum TfPriorityLevel {
  veryHigh(Color(0xFFB3261E), Color(0xFFF27A72)),
  high(Color(0xFFA4500C), Color(0xFFE69452)),
  medium(Color(0xFF6E5A00), Color(0xFFD0BC4E)),
  low(Color(0xFF1F6283), Color(0xFF6FB0D2)),
  veryLow(Color(0xFF51695F), Color(0xFF93ABA3));

  const TfPriorityLevel(this.color, this.darkColor);

  /// Light-theme values (TOKENS.md 16.2).
  final Color color;

  /// Dark-theme values: lighter steps of the same hues, each at least 3:1 on
  /// both dark surfaces.
  final Color darkColor;

  Color colorFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkColor : color;
}

/// The desktop sidebar's colours for one theme (TOKENS section 19, revised
/// 2026-11-14): a light mint rail in light mode, a rail darker than the canvas
/// in dark mode.
@immutable
final class TfSidebarSet {
  const TfSidebarSet({
    required this.background,
    required this.text,
    required this.textMuted,
    required this.textActive,
    required this.textDisabled,
    required this.pillActive,
    required this.pillHover,
    required this.divider,
    required this.focusRing,
    required this.wordmark,
  });

  final Color background;
  final Color text;
  final Color textMuted;
  final Color textActive;
  final Color textDisabled;
  final Color pillActive;
  final Color pillHover;
  final Color divider;
  final Color focusRing;
  final Color wordmark;

  static const TfSidebarSet light = TfSidebarSet(
    background: Color(0xFFEBF3EF),
    text: Color(0xFF1C3A33),
    textMuted: Color(0xFF4B665E),
    textActive: Color(0xFF085F57),
    textDisabled: Color(0xFF7A9188),
    pillActive: Color(0xFFD0E8E1),
    pillHover: Color(0xFFDDEEE8),
    divider: Color(0xFFD3E1DB),
    focusRing: Color(0xFF0E8A80),
    wordmark: Color(0xFF0F231E),
  );

  static const TfSidebarSet dark = TfSidebarSet(
    background: Color(0xFF060C0B),
    text: Color(0xFFC7D9D3),
    textMuted: Color(0xFF93ABA3),
    textActive: Color(0xFF6BE0D0),
    textDisabled: Color(0xFF62796F),
    pillActive: Color(0xFF14302B),
    pillHover: Color(0xFF0D1E1B),
    divider: Color(0xFF1E302B),
    focusRing: Color(0xFF5FD8C8),
    wordmark: Color(0xFFE5F1ED),
  );
}

/// The sidebar colours of the nearest theme.
abstract final class TfSidebarColors {
  static TfSidebarSet of(BuildContext context) =>
      TfColorSet.of(context).sidebar;
}
