/// Classic: the original navy and copper look (ivory canvas, navy sidebar in
/// both themes, copper accent), kept as an option (decision D-2).
///
/// Source: `packages/tf_ui/lib/src/tokens/colors.dart` and
/// `docs/design/TOKENS.md` as they were before the Tidewater palette commit
/// ba21ab0 (`git show ba21ab0^:packages/tf_ui/lib/src/tokens/colors.dart`).
/// The original set had no raised surface, hover and pressed steps, selected
/// row, chart steps, signal or dark status values, its dark soft colours
/// were translucent, and a few pairs fail the checks added since; every such
/// value is derived and listed in `docs/design/TOKENS.md` section 21.3.
library;

import 'dart:ui' show Brightness, Color;

import '../colors.dart';
import '../palette.dart';

/// The original fixed navy rail (TOKENS section 19 as of 2026-11-01).
const TfSidebarSet classicSidebar = TfSidebarSet(
  background: Color(0xFF0F2747),
  text: Color(0xFFE8EDF7),
  textMuted: Color(0xFFB2B8C5),
  textActive: Color(0xFFE0B08A),
  textDisabled: Color(0xFF8798B0),
  pillActive: Color(0xFF1B3A63),
  pillHover: Color(0xFF16314F),
  divider: Color(0xFF2B4468),
  focusRing: Color(0xFF60A5FA),
  wordmark: Color(0xFFFFFFFF),
);

const TfColorSet classicLight = TfColorSet(
  brightness: Brightness.light,
  background: Color(0xFFFAF8F3),
  surface: Color(0xFFFFFFFF),
  surfaceSubtle: Color(0xFFF1EDE6),
  surfaceRaised: Color(0xFFFFFFFF),
  primary: Color(0xFF0F2747),
  primaryHover: Color(0xFF1B3A63),
  primaryPressed: Color(0xFF0A1B33),
  onPrimary: Color(0xFFFFFFFF),
  onDanger: Color(0xFFFFFFFF),
  onAccent: Color(0xFFFFFFFF),
  accentText: Color(0xFF965E29),
  accentFill: Color(0xFFB87333),
  accentSubtle: Color(0xFFF7ECE2),
  selected: Color(0xFFF3EEE6),
  signalText: Color(0xFF965E29),
  signalFill: Color(0xFFB87333),
  signalSoft: Color(0xFFF7ECE2),
  onSignal: Color(0xFF0B1B32),
  successText: Color(0xFF117D39),
  successFill: Color(0xFF16A34A),
  successSoft: Color(0xFFE7F3EA),
  warningText: Color(0xFF986207),
  warningFill: Color(0xFFC68009),
  warningSoft: Color(0xFFFAF0DE),
  dangerText: Color(0xFFD12222),
  dangerFill: Color(0xFFDC2626),
  dangerSoft: Color(0xFFFBE9E7),
  infoText: Color(0xFF2361EB),
  infoFill: Color(0xFF2563EB),
  infoSoft: Color(0xFFE8EDFB),
  textPrimary: Color(0xFF0F2747),
  textSecondary: Color(0xFF4A5B72),
  textMuted: Color(0xFF5E6C7F),
  textDisabled: Color(0xFF84909D),
  borderDivider: Color(0xFFE6E1D8),
  borderInteractive: Color(0xFF84909D),
  borderStrong: Color(0xFF617083),
  focusRing: Color(0xFF3B82F6),
  tooltip: Color(0xFF0F2747),
  onTooltip: Color(0xFFFFFFFF),
  scrim: Color(0x660F2747),
  chart: [
    Color(0xFFB87333),
    Color(0xFF4A5B72),
    Color(0xFF5E6C7F),
    Color(0xFF717D8C),
    Color(0xFF838E9A),
  ],
  status: TfStatusColors(
    completed: Color(0xFF16A34A),
    inProgress: Color(0xFF2563EB),
    pending: Color(0xFFC68009),
    notStarted: Color(0xFF84909D),
    onHold: Color(0xFF7A5AA8),
    cancelled: Color(0xFFDC2626),
  ),
  priority: TfPriorityColors(
    veryHigh: Color(0xFFB3261E),
    high: Color(0xFFA85410),
    medium: Color(0xFF6B5E16),
    low: Color(0xFF2F5E7A),
    veryLow: Color(0xFF5E6C7F),
  ),
  sidebar: classicSidebar,
);

const TfColorSet classicDark = TfColorSet(
  brightness: Brightness.dark,
  background: Color(0xFF060A12),
  surface: Color(0xFF111B2E),
  surfaceSubtle: Color(0xFF1B263B),
  surfaceRaised: Color(0xFF192538),
  primary: Color(0xFFE8EDF7),
  primaryHover: Color(0xFFFFFFFF),
  primaryPressed: Color(0xFFC9D3E6),
  onPrimary: Color(0xFF0B1220),
  onDanger: Color(0xFF0B1220),
  onAccent: Color(0xFF0B1220),
  accentText: Color(0xFFD28B57),
  accentFill: Color(0xFFD28B57),
  accentSubtle: Color(0xFF302D35),
  selected: Color(0xFF1E2A40),
  signalText: Color(0xFFD28B57),
  signalFill: Color(0xFFD28B57),
  signalSoft: Color(0xFF302D35),
  onSignal: Color(0xFF0B1220),
  successText: Color(0xFF22C55E),
  successFill: Color(0xFF22C55E),
  successSoft: Color(0xFF143636),
  warningText: Color(0xFFFBBF24),
  warningFill: Color(0xFFFBBF24),
  warningSoft: Color(0xFF37352C),
  dangerText: Color(0xFFF16060),
  dangerFill: Color(0xFFF16060),
  dangerSoft: Color(0xFF352232),
  infoText: Color(0xFF5392F7),
  infoFill: Color(0xFF5392F7),
  infoSoft: Color(0xFF182C4E),
  textPrimary: Color(0xFFE8EDF7),
  textSecondary: Color(0xFFB2B8C5),
  textMuted: Color(0xFF9DA4B1),
  textDisabled: Color(0xFF727988),
  borderDivider: Color(0xFF2D3649),
  borderInteractive: Color(0xFF727988),
  borderStrong: Color(0xFF9DA4B1),
  focusRing: Color(0xFF60A5FA),
  tooltip: Color(0xFF0F2747),
  onTooltip: Color(0xFFFFFFFF),
  scrim: Color(0x99050A14),
  chart: [
    Color(0xFFD28B57),
    Color(0xFFB2B8C5),
    Color(0xFF9DA4B1),
    Color(0xFF858D9C),
    Color(0xFF727988),
  ],
  status: TfStatusColors(
    completed: Color(0xFF22C55E),
    inProgress: Color(0xFF5392F7),
    pending: Color(0xFFFBBF24),
    notStarted: Color(0xFF9DA4B1),
    onHold: Color(0xFFB096DA),
    cancelled: Color(0xFFF16060),
  ),
  priority: TfPriorityColors(
    veryHigh: Color(0xFFF0746C),
    high: Color(0xFFE39052),
    medium: Color(0xFFCDB84C),
    low: Color(0xFF6AA6C8),
    veryLow: Color(0xFF9DA4B1),
  ),
  sidebar: classicSidebar,
);

const TfPalette classicPalette = TfPalette(
  id: 'classic',
  name: 'Classic',
  group: TfPaletteGroup.previous,
  light: classicLight,
  dark: classicDark,
  fonts: TfFontSet(
    heading: 'Tinos',
    body: 'Inter',
    fallback: ['TfSymbols'],
    variableWeight: {'Inter'},
  ),
  signal: TfSignalRule(
    sharesAccent: true,
    allowed: {TfSignalUse.todayLabel, TfSignalUse.nowLine},
  ),
);
