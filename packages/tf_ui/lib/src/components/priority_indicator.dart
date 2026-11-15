/// Priority indicator. A 16px filled glyph from `TfIcons.priority` plus an
/// optional label; colours from `docs/design/TOKENS.md` section 16.2. The
/// glyph's shape carries the level, so colour is never the only signal
/// (CI-INV C-63).
///
/// [TfPriorityIndicator.pill] (P12-T03) is the clearer form for a row with room:
/// a bolder glyph and the level's name inside a quiet pill whose outline is
/// the level's colour. In a palette whose signal rule allows it, High is the
/// one level drawn in the signal (its text variant on the signal's soft
/// background), so the level that matters most stands out in every theme.
library;

import 'package:flutter/material.dart';

import '../theme/theme.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/palette.dart';

final class TfPriorityIndicator extends StatelessWidget {
  const TfPriorityIndicator({
    required this.level,
    required this.semanticLabel,
    this.label,
    this.size = TfIcons.inline,
    super.key,
  }) : pill = false;

  /// The glyph and [label] in an outlined pill: bolder and easier to read at
  /// a glance than the bare glyph, still never colour alone.
  const TfPriorityIndicator.pill({
    required this.level,
    required this.semanticLabel,
    required String this.label,
    this.size = TfIcons.inline,
    super.key,
  }) : pill = true;

  final TfPriorityLevel level;

  /// Accessible description, for example "Priority: High". Required because
  /// the glyph alone says nothing to a screen reader.
  final String semanticLabel;

  /// Visible text next to the glyph. Omit for a glyph-only indicator.
  final String? label;

  /// The glyph size; 16 inline, 20 where the glyph is a row's only marker.
  final double size;

  /// Drawn as an outlined pill with its label (see [TfPriorityIndicator.pill]).
  final bool pill;

  /// Whether [level] is drawn in the signal in [palette] (High only, where the
  /// palette's rule allows the high priority use).
  static bool usesSignal(TfPriorityLevel level, TfPalette palette) =>
      level == TfPriorityLevel.high &&
      palette.signal.allowed.contains(TfSignalUse.highPriority);

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    if (pill) return _pill(context, c);
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              TfIcons.priority[level]!,
              size: size,
              fill: TfIcons.activeFill,
              color: level.colorIn(c),
            ),
            if (label != null) ...[
              const SizedBox(width: TfSpacing.s2),
              Flexible(
                child: Text(
                  label!,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _pill(BuildContext context, TfColorSet c) {
    final signal = usesSignal(level, TfPaletteTheme.of(context));
    final ink = signal ? c.signalText : level.colorIn(c);
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: TfSize.xs),
          padding: const EdgeInsetsDirectional.only(
            start: TfSpacing.s2,
            end: TfSpacing.s3,
          ),
          decoration: BoxDecoration(
            color: signal ? c.signalSoft : c.surface,
            border: Border.all(color: ink),
            borderRadius: BorderRadius.circular(TfSize.xs / 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                TfIcons.priority[level]!,
                size: size,
                fill: TfIcons.activeFill,
                weight: 600,
                color: ink,
              ),
              const SizedBox(width: TfSpacing.s1),
              Flexible(
                child: Text(
                  label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: signal ? c.signalText : c.textPrimary,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
