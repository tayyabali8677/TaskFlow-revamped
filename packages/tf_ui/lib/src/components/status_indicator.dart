/// Status indicator, F-02 item 22. An 8px dot (or, with [showGlyph], the
/// filled glyph of `TfIcons.status`) and a label. The six tones are those of
/// `docs/design/TOKENS.md` section 16.1, never the board's "On track / At
/// risk / Blocked". Statuses are user-editable, so [TfStatusIndicator.custom]
/// takes a caller colour; the label always comes from the caller.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';

final class TfStatusIndicator extends StatelessWidget {
  const TfStatusIndicator({
    required TfStatusTone this.tone,
    required this.label,
    this.showGlyph = false,
    super.key,
  }) : customColor = null;

  /// A user-defined status with its own [color]. It has no glyph, so the dot
  /// is always used.
  const TfStatusIndicator.custom({
    required Color color,
    required this.label,
    super.key,
  })  : tone = null,
        customColor = color,
        showGlyph = false;

  final TfStatusTone? tone;
  final Color? customColor;
  final String label;

  /// Use the tone's glyph instead of a dot, so colour is not the only signal.
  final bool showGlyph;

  Color colorIn(Brightness b) => customColor ?? tone!.colorFor(b);

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final color = colorIn(c.brightness);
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
}
