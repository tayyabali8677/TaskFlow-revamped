/// The theme picker on Settings > Appearance (P10-T03): every palette of
/// `TfPalettes`, grouped (Recommended, then the later groups, then Previous
/// looks), each a card with a mini Today drawn in light AND dark from the
/// palette's own tokens, its name and a one-line character.
///
/// The previews are drawn shapes, not real screens, and are hidden from
/// screen readers: each card is one button with one label ("Grove.
/// Evergreen on warm paper..."), marked selected, with a visible check and
/// an "In use" word so the choice never rests on colour alone.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

/// The group heading, in the screen's language.
String paletteGroupTitle(AppLocalizations l10n, TfPaletteGroup g) =>
    switch (g) {
      TfPaletteGroup.recommended => l10n.appearPaletteGroupRecommended,
      TfPaletteGroup.calm => l10n.appearPaletteGroupCalm,
      TfPaletteGroup.warm => l10n.appearPaletteGroupWarm,
      TfPaletteGroup.minimal => l10n.appearPaletteGroupMinimal,
      TfPaletteGroup.bold => l10n.appearPaletteGroupBold,
      TfPaletteGroup.previous => l10n.appearPaletteGroupPrevious,
    };

/// A palette's one-line character. A palette added without its line shows
/// none rather than another palette's.
String paletteCharacter(AppLocalizations l10n, TfPalette p) => switch (p.id) {
      'grove' => l10n.appearPaletteGroveLine,
      'alpine_ledger' => l10n.appearPaletteAlpineLedgerLine,
      'velvet_graphite' => l10n.appearPaletteVelvetGraphiteLine,
      'ember_moss' => l10n.appearPaletteEmberMossLine,
      'kiln' => l10n.appearPaletteKilnLine,
      'etch' => l10n.appearPaletteEtchLine,
      'hero' => l10n.appearPaletteHeroLine,
      'tidewater' => l10n.appearPaletteTidewaterLine,
      'classic' => l10n.appearPaletteClassicLine,
      _ => '',
    };

/// Content width from which the theme cards sit two to a row (P12-T06: the
/// Appearance page is long).
const double themeGridTwoColumnWidth = 840;

class ThemePicker extends StatelessWidget {
  const ThemePicker({
    required this.selectedId,
    required this.onSelected,
    super.key,
  });

  final String selectedId;
  final ValueChanged<TfPalette> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.appearPaletteLabel,
      child: FocusTraversalGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (group, palettes) in TfPalettes.grouped()) ...[
              Padding(
                padding: const EdgeInsets.only(
                  top: TfSpacing.s3,
                  bottom: TfSpacing.s2,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    paletteGroupTitle(l10n, group),
                    key: ValueKey('theme-group-${group.name}'),
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: c.textSecondary),
                  ),
                ),
              ),
              LayoutBuilder(
                builder: (context, box) {
                  final cards = [
                    for (final p in palettes)
                      ThemeCard(
                        palette: p,
                        selected: p.id == selectedId,
                        onTap: () => onSelected(p),
                      ),
                  ];
                  if (box.maxWidth < themeGridTwoColumnWidth) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final card in cards)
                          Padding(
                            padding:
                                const EdgeInsets.only(bottom: TfSpacing.s3),
                            child: card,
                          ),
                      ],
                    );
                  }
                  // Two to a row, in reading order; an odd one out keeps
                  // half the width.
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < cards.length; i += 2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: cards[i]),
                              const SizedBox(width: TfSpacing.s3),
                              Expanded(
                                child: i + 1 < cards.length
                                    ? cards[i + 1]
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One theme: the two previews, then the name, the character and, when in
/// use, a check and "In use". Side by side on a wide card, stacked on a
/// narrow one.
class ThemeCard extends StatelessWidget {
  const ThemeCard({
    required this.palette,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final TfPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final character = paletteCharacter(l10n, palette);
    final label = character.isEmpty
        ? palette.name
        : l10n.appearPaletteRowLabel(palette.name, character);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      child: TfInteractive(
        key: ValueKey('theme-${palette.id}'),
        onActivate: onTap,
        builder: (context, state) {
          final text = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      palette.name,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: TfSpacing.s2),
                    Icon(
                      TfIcons.check,
                      key: ValueKey('theme-check-${palette.id}'),
                      size: TfIcons.inline,
                      color: c.accentText,
                    ),
                    const SizedBox(width: TfSpacing.s1),
                    Flexible(
                      child: Text(
                        l10n.appearPaletteInUse,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: c.accentText),
                      ),
                    ),
                  ],
                ],
              ),
              if (character.isNotEmpty) ...[
                const SizedBox(height: TfSpacing.s1),
                Text(
                  character,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: c.textSecondary),
                ),
              ],
            ],
          );
          return AnimatedContainer(
            duration: TfMotion.of(context).fast,
            padding: const EdgeInsets.all(TfSpacing.s3),
            decoration: BoxDecoration(
              color: state.hovered ? c.surfaceSubtle : c.surface,
              borderRadius: BorderRadius.circular(TfRadius.md),
              border: Border.all(
                color: selected ? c.primary : c.borderInteractive,
                width: selected ? 2 : 1,
              ),
              boxShadow: tfFocusRing(c, focused: state.focused),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final previews = _PreviewPair(palette: palette);
                if (box.maxWidth >= 520) {
                  return Row(
                    children: [
                      SizedBox(
                          width: 2 * _miniWidth + TfSpacing.s2,
                          child: previews),
                      const SizedBox(width: TfSpacing.s4),
                      Expanded(child: text),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    previews,
                    const SizedBox(height: TfSpacing.s3),
                    text,
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

const double _miniWidth = 148;
const double _miniHeight = 92;

/// The light and the dark mini Today, side by side.
class _PreviewPair extends StatelessWidget {
  const _PreviewPair({required this.palette});

  final TfPalette palette;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Row(
          children: [
            Expanded(
              child: MiniToday(
                key: ValueKey('theme-preview-${palette.id}-light'),
                colors: palette.light,
                fonts: palette.fonts,
              ),
            ),
            const SizedBox(width: TfSpacing.s2),
            Expanded(
              child: MiniToday(
                key: ValueKey('theme-preview-${palette.id}-dark'),
                colors: palette.dark,
                fonts: palette.fonts,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A miniature Today in [colors]: the sidebar strip with its active pill, the
/// title in the heading font with the signal rule, one task row on a card,
/// one primary button and one chart bar. Fixed size, unaffected by the text
/// size setting (it is a picture, not text to read).
class MiniToday extends StatelessWidget {
  const MiniToday({required this.colors, required this.fonts, super.key});

  final TfColorSet colors;
  final TfFontSet fonts;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final s = c.sidebar;
    Widget bar(Color color, double width, {double height = 4}) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(height / 2),
          ),
        );
    return MediaQuery.withNoTextScaling(
      child: AspectRatio(
        aspectRatio: _miniWidth / _miniHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(TfRadius.sm),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.background,
              border: Border.all(color: c.borderDivider),
              borderRadius: BorderRadius.circular(TfRadius.sm),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sidebar strip: wordmark, the active pill, two idle rows.
                Container(
                  width: 30,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: s.background,
                    border: BorderDirectional(
                      end: BorderSide(color: s.divider),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(s.wordmark, 14),
                      const SizedBox(height: 8),
                      Container(
                        height: 9,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        alignment: AlignmentDirectional.centerStart,
                        decoration: BoxDecoration(
                          color: s.pillActive,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: bar(s.textActive, 12, height: 3),
                      ),
                      const SizedBox(height: 5),
                      bar(s.text, 14, height: 3),
                      const SizedBox(height: 5),
                      bar(s.textMuted, 10, height: 3),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(7, 5, 7, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            bar(c.signalFill, 3, height: 12),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                context.l10n.appearPaletteSampleTitle,
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                softWrap: false,
                                style: TextStyle(
                                  fontFamily: fonts.heading,
                                  fontFamilyFallback: [
                                    ...fonts.fallback,
                                    TfScripts.naskh,
                                    ...TfScripts.cjkFallback,
                                  ],
                                  fontSize: 13,
                                  height: 1.1,
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        // One task row on a card: check, title, due today.
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: c.borderDivider),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: c.borderInteractive,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: FractionallySizedBox(
                                    widthFactor: 0.8,
                                    child: bar(c.textPrimary, 0, height: 3),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              bar(c.signalText, 12, height: 3),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // One primary button.
                            Container(
                              width: 34,
                              height: 12,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.primary,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: bar(c.onPrimary, 18, height: 3),
                            ),
                            const Spacer(),
                            // One chart bar: the lead and two neutral steps.
                            bar(c.chart[2], 5, height: 8),
                            const SizedBox(width: 2),
                            bar(c.chart[1], 5, height: 12),
                            const SizedBox(width: 2),
                            bar(c.chart.first, 5, height: 18),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
