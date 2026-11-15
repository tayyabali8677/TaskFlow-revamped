/// Grove, the default theme (decision D-1): deep evergreen on warm paper with
/// one tangerine signal. Light uses the paper rail (decision D-4); dark keeps
/// the forest rail, lighter than the canvas.
///
/// Source: `docs/design/options-2026-11-15/README.md` section 3A (every light
/// and dark role) and section 8 (the paper rail). Values the README does not
/// give are derived and listed in `docs/design/TOKENS.md` section 21.1.
///
/// Still to do (P11-T01): Grove's own fonts are Newsreader (headings, `opsz`
/// axis) and Figtree (body and numerals), with the `TfSymbols` subset first
/// in the fallback. Until P11 bundles them, Grove uses the shipped Tinos +
/// Inter. [groveTargetFonts] records the target as data (this repo's
/// analyzer turns to-do comments into warnings).
library;

import 'dart:ui' show Brightness, Color;

import '../colors.dart';
import '../palette.dart';

const TfSidebarSet groveSidebarLight = TfSidebarSet(
  background: Color(0xFFEAE4D6),
  text: Color(0xFF1F3A2D),
  textMuted: Color(0xFF475A50),
  textActive: Color(0xFF144A36),
  textDisabled: Color(0xFF8C8A7C),
  pillActive: Color(0xFFC6DAC6),
  pillHover: Color(0xFFD8E1D0),
  divider: Color(0xFFD9D2C0),
  focusRing: Color(0xFF1B6B8A),
  wordmark: Color(0xFF1F3A2D),
);

const TfSidebarSet groveSidebarDark = TfSidebarSet(
  background: Color(0xFF14271E),
  text: Color(0xFFD8E4D8),
  textMuted: Color(0xFF9DB3A4),
  textActive: Color(0xFFF0F6EE),
  textDisabled: Color(0xFF6B8274),
  pillActive: Color(0xFF24493A),
  pillHover: Color(0xFF1C382C),
  divider: Color(0xFF20382C),
  focusRing: Color(0xFF7CC4E8),
  wordmark: Color(0xFFEDF0E6),
);

const TfColorSet groveLight = TfColorSet(
  brightness: Brightness.light,
  background: Color(0xFFF5F2EA),
  surface: Color(0xFFFCFAF5),
  surfaceSubtle: Color(0xFFECE7DB),
  surfaceRaised: Color(0xFFFFFFFF),
  primary: Color(0xFF1B5E45),
  primaryHover: Color(0xFF144A36),
  primaryPressed: Color(0xFF0E3828),
  onPrimary: Color(0xFFFFFFFF),
  onDanger: Color(0xFFFFFFFF),
  onCopper: Color(0xFFFFFFFF),
  copperText: Color(0xFF1B5E45),
  copperFill: Color(0xFF2A7A5A),
  copperSubtle: Color(0xFFDFEBE2),
  selected: Color(0xFFE2EADF),
  signalText: Color(0xFFB14510),
  signalFill: Color(0xFFE55D1F),
  signalSoft: Color(0xFFFBE6D6),
  onSignal: Color(0xFF1A0E07),
  successText: Color(0xFF1C7647),
  successFill: Color(0xFF2E9163),
  successSoft: Color(0xFFE1F0E4),
  warningText: Color(0xFF85580A),
  warningFill: Color(0xFFB87D0A),
  warningSoft: Color(0xFFF7EBCF),
  dangerText: Color(0xFFB3213A),
  dangerFill: Color(0xFFC93047),
  dangerSoft: Color(0xFFF8E1E3),
  infoText: Color(0xFF285E94),
  infoFill: Color(0xFF3C78B5),
  infoSoft: Color(0xFFE1EBF5),
  textPrimary: Color(0xFF17211C),
  textSecondary: Color(0xFF414B44),
  textMuted: Color(0xFF5B655D),
  textDisabled: Color(0xFF9AA195),
  borderDivider: Color(0xFFE2DCCD),
  borderInteractive: Color(0xFF85806F),
  borderStrong: Color(0xFF625D4E),
  focusRing: Color(0xFF1B6B8A),
  tooltip: Color(0xFF17211C),
  onTooltip: Color(0xFFFFFFFF),
  scrim: Color(0x6617211C),
  chart: [
    Color(0xFF2A7A5A),
    Color(0xFF4A524B),
    Color(0xFF666D63),
    Color(0xFF7F867A),
    Color(0xFF8A9185),
  ],
  status: TfStatusColors(
    completed: Color(0xFF2E9163),
    inProgress: Color(0xFFE55D1F),
    pending: Color(0xFFB87D0A),
    notStarted: Color(0xFF85806F),
    onHold: Color(0xFF7A5AA8),
    cancelled: Color(0xFFC93047),
  ),
  priority: TfPriorityColors(
    veryHigh: Color(0xFFB3213A),
    high: Color(0xFFB14510),
    medium: Color(0xFF7B5C0E),
    low: Color(0xFF3F6B58),
    veryLow: Color(0xFF5F685F),
  ),
  sidebar: groveSidebarLight,
);

const TfColorSet groveDark = TfColorSet(
  brightness: Brightness.dark,
  background: Color(0xFF0B100D),
  surface: Color(0xFF17201B),
  surfaceSubtle: Color(0xFF212C26),
  surfaceRaised: Color(0xFF1E2923),
  primary: Color(0xFF86D4A7),
  primaryHover: Color(0xFFA3E2BC),
  primaryPressed: Color(0xFF6BC693),
  onPrimary: Color(0xFF0A2016),
  onDanger: Color(0xFF1F0C0F),
  onCopper: Color(0xFF0A2016),
  copperText: Color(0xFF86D4A7),
  copperFill: Color(0xFF4DB07F),
  copperSubtle: Color(0xFF1A3328),
  selected: Color(0xFF1B3126),
  signalText: Color(0xFFFF8F5E),
  signalFill: Color(0xFFFF7B45),
  signalSoft: Color(0xFF38200F),
  onSignal: Color(0xFF1F0C04),
  successText: Color(0xFF6CCB98),
  successFill: Color(0xFF6CCB98),
  successSoft: Color(0xFF15301F),
  warningText: Color(0xFFE8B64C),
  warningFill: Color(0xFFE8B64C),
  warningSoft: Color(0xFF33290F),
  dangerText: Color(0xFFF2808B),
  dangerFill: Color(0xFFF2808B),
  dangerSoft: Color(0xFF3A1E22),
  infoText: Color(0xFF7DB5EC),
  infoFill: Color(0xFF7DB5EC),
  infoSoft: Color(0xFF16283B),
  textPrimary: Color(0xFFEDF0E6),
  textSecondary: Color(0xFFBAC3B5),
  textMuted: Color(0xFF98A394),
  textDisabled: Color(0xFF66705F),
  borderDivider: Color(0xFF2E3A32),
  borderInteractive: Color(0xFF6B796F),
  borderStrong: Color(0xFF95A498),
  focusRing: Color(0xFF7CC4E8),
  tooltip: Color(0xFF2A372F),
  onTooltip: Color(0xFFFFFFFF),
  scrim: Color(0x99060A08),
  chart: [
    Color(0xFF4DB07F),
    Color(0xFFB6C0B1),
    Color(0xFF98A394),
    Color(0xFF7D8A7A),
    Color(0xFF6B7868),
  ],
  status: TfStatusColors(
    completed: Color(0xFF6CCB98),
    inProgress: Color(0xFFFF7B45),
    pending: Color(0xFFE8B64C),
    notStarted: Color(0xFF98A394),
    onHold: Color(0xFFB096DA),
    cancelled: Color(0xFFF2808B),
  ),
  priority: TfPriorityColors(
    veryHigh: Color(0xFFF2808B),
    high: Color(0xFFFF8F5E),
    medium: Color(0xFFD8B04A),
    low: Color(0xFF7CBFA0),
    veryLow: Color(0xFF98A394),
  ),
  sidebar: groveSidebarDark,
);

/// Grove's intended fonts, bundled by P11-T01. Not used yet: the families are
/// not in `pubspec.yaml`, and the registry test only allows declared ones.
const TfFontSet groveTargetFonts = TfFontSet(
  heading: 'Newsreader',
  body: 'Figtree',
  fallback: ['TfSymbols'],
  variableWeight: {'Newsreader', 'Figtree'},
);

const TfPalette grovePalette = TfPalette(
  id: 'grove',
  name: 'Grove',
  group: TfPaletteGroup.recommended,
  light: groveLight,
  dark: groveDark,
  // Temporary (see above): the target is Newsreader + Figtree.
  fonts: TfFontSet(
    heading: 'Tinos',
    body: 'Inter',
    variableWeight: {'Inter'},
  ),
  signal: TfSignalRule(
    allowed: {
      TfSignalUse.todayLabel,
      TfSignalUse.nowLine,
      TfSignalUse.inProgress,
      TfSignalUse.highPriority,
      TfSignalUse.brightMoment,
    },
  ),
);
