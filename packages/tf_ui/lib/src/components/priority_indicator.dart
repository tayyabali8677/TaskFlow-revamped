/// Priority indicator. A 16px filled glyph from `TfIcons.priority` plus an
/// optional label; colours from `docs/design/TOKENS.md` section 16.2. The
/// glyph's shape carries the level, so colour is never the only signal
/// (CI-INV C-63).
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';

final class TfPriorityIndicator extends StatelessWidget {
  const TfPriorityIndicator({
    required this.level,
    required this.semanticLabel,
    this.label,
    this.size = TfIcons.inline,
    super.key,
  });

  final TfPriorityLevel level;

  /// Accessible description, for example "Priority: High". Required because
  /// the glyph alone says nothing to a screen reader.
  final String semanticLabel;

  /// Visible text next to the glyph. Omit for a glyph-only indicator.
  final String? label;

  /// The glyph size; 16 inline, 20 where the glyph is a row's only marker.
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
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
              color: level.colorFor(c.brightness),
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
}
