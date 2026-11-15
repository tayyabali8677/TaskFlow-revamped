/// Status indicator, F-02 item 22. An 8px dot (or, with [showGlyph], the
/// filled glyph of `TfIcons.status`) and a label. The six tones are those of
/// `docs/design/TOKENS.md` section 16.1, never the board's "On track / At
/// risk / Blocked". Statuses are user-editable, so [TfStatusIndicator.custom]
/// takes a caller colour; the label always comes from the caller.
///
/// [TfStatusIndicator.pill] (P12-T03) puts the tone's glyph and the label in a
/// quiet outlined pill for rows with room. In a palette whose signal rule
/// allows it, In progress is marked with the signal fill (a mark, 3:1): the
/// status that says "this is happening now".
library;

import 'package:flutter/material.dart';

import '../theme/theme.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/palette.dart';

final class TfStatusIndicator extends StatelessWidget {
  const TfStatusIndicator({
    required TfStatusTone this.tone,
    required this.label,
    this.showGlyph = false,
    super.key,
  })  : customColor = null,
        pill = false;

  /// The tone's glyph and [label] in an outlined pill.
  const TfStatusIndicator.pill({
    required TfStatusTone this.tone,
    required this.label,
    super.key,
  })  : customColor = null,
        showGlyph = true,
        pill = true;

  /// A user-defined status with its own [color]. It has no glyph, so the dot
  /// is always used.
  const TfStatusIndicator.custom({
    required Color color,
    required this.label,
    super.key,
  })  : tone = null,
        customColor = color,
        showGlyph = false,
        pill = false;

  final TfStatusTone? tone;
  final Color? customColor;
  final String label;

  /// Use the tone's glyph instead of a dot, so colour is not the only signal.
  final bool showGlyph;

  /// Drawn as an outlined pill (see [TfStatusIndicator.pill]).
  final bool pill;

  Color colorIn(TfColorSet c) => customColor ?? tone!.colorIn(c);

  /// Whether [tone] is marked with the signal in [palette].
  static bool usesSignal(TfStatusTone? tone, TfPalette palette) =>
      tone == TfStatusTone.inProgress &&
      palette.signal.allowed.contains(TfSignalUse.inProgress);

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    if (pill) return _pill(context, c);
    final color = colorIn(c);
    final Widget mark = showGlyph && tone != null
        ? Icon(
            TfIcons.status[tone]!,
            size: TfIcons.inline,
            fill: TfIcons.activeFill,
            color: color,
          )
        : DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: 8),
          );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: TfIcons.inline,
          child: Center(child: mark),
        ),
        const SizedBox(width: TfSpacing.s3),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: c.textPrimary),
          ),
        ),
      ],
    );
  }

  Widget _pill(BuildContext context, TfColorSet c) {
    final mark = usesSignal(tone, TfPaletteTheme.of(context))
        ? c.signalFill
        : colorIn(c);
    return Container(
      constraints: const BoxConstraints(minHeight: TfSize.xs),
      padding: const EdgeInsetsDirectional.only(
        start: TfSpacing.s2,
        end: TfSpacing.s3,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderInteractive),
        borderRadius: BorderRadius.circular(TfSize.xs / 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            TfIcons.status[tone]!,
            size: TfIcons.inline,
            fill: TfIcons.activeFill,
            color: mark,
          ),
          const SizedBox(width: TfSpacing.s1),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
