/// Colour tokens: the shape of one theme's colours (`docs/design/TOKENS.md`
/// sections 1 to 6, 16 and 19). The VALUES live in one const file per palette
/// under `palettes/` (TOKENS section 21); nothing in this file is a colour.
///
/// Dart field names keep their pre-Tidewater spelling (`copper*`, `onAccent`)
/// so call sites stay stable; in TOKENS.md they are the `accent.*` family.
library;

import 'package:flutter/material.dart';

import 'palettes/grove.dart';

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
    required this.onAccent,
    required this.accentText,
    required this.accentFill,
    required this.accentSubtle,
    required this.selected,
    required this.signalText,
    required this.signalFill,
    required this.signalSoft,
    required this.onSignal,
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
    required this.tooltip,
    required this.onTooltip,
    required this.scrim,
    required this.chart,
    required this.status,
    required this.priority,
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
  /// selected tab underline).
  final Color primary;

  /// [primary] hovered and pressed, each keeping [onPrimary] at 4.5:1.
  final Color primaryHover;
  final Color primaryPressed;

  /// Label colour on a [primary] fill.
  final Color onPrimary;

  /// Label colour on a [dangerText] fill (destructive button).
  final Color onDanger;

  /// An icon drawn on `accentFill` (the FAB glyph). Icons only: the fill is
  /// tuned for 3:1, not text contrast.
  final Color onAccent;

  // §3: the accent. Text for words; fill for bars, icons and indicators.
  final Color accentText;
  final Color accentFill;
  final Color accentSubtle;

  /// Background of a selected row or list item.
  final Color selected;

  /// The signal (TOKENS section 21, "signal rule"): the one colour that says
  /// "today, now, this matters". [signalText] is for words (4.5:1),
  /// [signalFill] for marks such as the now line (3:1), [signalSoft] a
  /// background for [signalText], [onSignal] a label on [signalFill]. Where
  /// it may appear is the palette's `TfSignalRule`.
  final Color signalText;
  final Color signalFill;
  final Color signalSoft;
  final Color onSignal;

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

  /// Fill of a tooltip (§16): a dark surface in both themes.
  final Color tooltip;

  /// Text and icons on a [tooltip].
  final Color onTooltip;

  /// The hairline round a tooltip ([onTooltip] at 20%), and its secondary
  /// text ([onTooltip] at 70%).
  Color get tooltipHairline => onTooltip.withValues(alpha: 0.2);
  Color get onTooltipMuted => onTooltip.withValues(alpha: 0.7);

  /// The veil behind a modal dialog or sheet (translucent). Decorative: it
  /// carries no text, so it has no contrast pair
  /// (`docs/handoff/DEVIATIONS.md`, P1-T06).
  final Color scrim;

  /// Chart marks: index 0 is the lead (the accent), 1 to 4 are neutral steps.
  /// A sixth series reuses step 4. One accent per chart (TOKENS section 6b).
  final List<Color> chart;

  /// The six seeded task statuses (§16.1) in this theme.
  final TfStatusColors status;

  /// The five priority levels (§16.2) in this theme.
  final TfPriorityColors priority;

  /// The desktop sidebar (TOKENS section 19).
  final TfSidebarSet sidebar;

  /// The default palette's light set (`TfPalettes.defaultPalette`).
  static const TfColorSet light = groveLight;

  /// The default palette's dark set.
  static const TfColorSet dark = groveDark;

  /// The set carried by the nearest theme built by `TfTheme`.
  static TfColorSet of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<TfColors>()?.set ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  /// This set with the given tokens replaced (a custom accent, a test).
  TfColorSet copyWith({
    Color? primary,
    Color? primaryHover,
    Color? primaryPressed,
    Color? onPrimary,
    Color? onAccent,
    Color? accentText,
    Color? accentFill,
    Color? accentSubtle,
    Color? selected,
    Color? focusRing,
    List<Color>? chart,
    TfSidebarSet? sidebar,
  }) =>
      TfColorSet(
        brightness: brightness,
        background: background,
        surface: surface,
        surfaceSubtle: surfaceSubtle,
        surfaceRaised: surfaceRaised,
        primary: primary ?? this.primary,
        primaryHover: primaryHover ?? this.primaryHover,
        primaryPressed: primaryPressed ?? this.primaryPressed,
        onPrimary: onPrimary ?? this.onPrimary,
        onDanger: onDanger,
        onAccent: onAccent ?? this.onAccent,
        accentText: accentText ?? this.accentText,
        accentFill: accentFill ?? this.accentFill,
        accentSubtle: accentSubtle ?? this.accentSubtle,
        selected: selected ?? this.selected,
        signalText: signalText,
        signalFill: signalFill,
        signalSoft: signalSoft,
        onSignal: onSignal,
        successText: successText,
        successFill: successFill,
        successSoft: successSoft,
        warningText: warningText,
        warningFill: warningFill,
        warningSoft: warningSoft,
        dangerText: dangerText,
        dangerFill: dangerFill,
        dangerSoft: dangerSoft,
        infoText: infoText,
        infoFill: infoFill,
        infoSoft: infoSoft,
        textPrimary: textPrimary,
        textSecondary: textSecondary,
        textMuted: textMuted,
        textDisabled: textDisabled,
        borderDivider: borderDivider,
        borderInteractive: borderInteractive,
        borderStrong: borderStrong,
        focusRing: focusRing ?? this.focusRing,
        tooltip: tooltip,
        onTooltip: onTooltip,
        scrim: scrim,
        chart: chart ?? this.chart,
        status: status,
        priority: priority,
        sidebar: sidebar ?? this.sidebar,
      );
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
/// business logic — the app maps one to the other. The colour comes from the
/// theme's [TfColorSet.status].
enum TfStatusTone {
  completed,
  inProgress,
  pending,
  notStarted,
  onHold,
  cancelled;

  /// The colour to draw in [colors].
  Color colorIn(TfColorSet colors) => colors.status.of(this);
}

/// The status colours of one theme (§16.1). Dark sets carry their own,
/// lighter values, never copies of the light ones.
@immutable
final class TfStatusColors {
  const TfStatusColors({
    required this.completed,
    required this.inProgress,
    required this.pending,
    required this.notStarted,
    required this.onHold,
    required this.cancelled,
  });

  final Color completed;
  final Color inProgress;
  final Color pending;
  final Color notStarted;
  final Color onHold;
  final Color cancelled;

  Color of(TfStatusTone tone) => switch (tone) {
        TfStatusTone.completed => completed,
        TfStatusTone.inProgress => inProgress,
        TfStatusTone.pending => pending,
        TfStatusTone.notStarted => notStarted,
        TfStatusTone.onHold => onHold,
        TfStatusTone.cancelled => cancelled,
      };
}

/// The five priority levels as a visual tone (§16.2).
enum TfPriorityLevel {
  veryHigh,
  high,
  medium,
  low,
  veryLow;

  /// The colour to draw in [colors].
  Color colorIn(TfColorSet colors) => colors.priority.of(this);
}

/// The priority colours of one theme (§16.2): 4.5:1 text on the canvas, the
/// surface and the selected row, because priority often renders as a label.
@immutable
final class TfPriorityColors {
  const TfPriorityColors({
    required this.veryHigh,
    required this.high,
    required this.medium,
    required this.low,
    required this.veryLow,
  });

  final Color veryHigh;
  final Color high;
  final Color medium;
  final Color low;
  final Color veryLow;

  Color of(TfPriorityLevel level) => switch (level) {
        TfPriorityLevel.veryHigh => veryHigh,
        TfPriorityLevel.high => high,
        TfPriorityLevel.medium => medium,
        TfPriorityLevel.low => low,
        TfPriorityLevel.veryLow => veryLow,
      };
}

/// The desktop sidebar's colours for one theme (TOKENS section 19).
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

  /// The default palette's light rail.
  static const TfSidebarSet light = groveSidebarLight;

  /// The default palette's dark rail.
  static const TfSidebarSet dark = groveSidebarDark;
}

/// The sidebar colours of the nearest theme.
abstract final class TfSidebarColors {
  static TfSidebarSet of(BuildContext context) =>
      TfColorSet.of(context).sidebar;
}
