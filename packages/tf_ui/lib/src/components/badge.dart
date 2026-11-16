/// Badge, F-02 item 20, and the quiet count that replaces it in navigation.
/// `docs/design/TOKENS.md` section 16: 20px tall, 6px horizontal padding,
/// full-round; neutral, accent (info) and success variants. Per
/// `docs/design/README.md` a count is muted text unless it needs action now,
/// so [TfCount] is what navigation uses; there are no red count badges.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/metrics.dart';

enum TfBadgeVariant { neutral, accent, success }

final class TfBadge extends StatelessWidget {
  /// A numeric badge. Over [maxCount] it reads `99+`; zero is hidden unless
  /// [showZero].
  const TfBadge.count({
    required int this.count,
    this.variant = TfBadgeVariant.neutral,
    this.maxCount = 99,
    this.showZero = false,
    this.semanticLabel,
    super.key,
  })  : label = null,
        _dot = false;

  /// A text badge such as "New" or "Updated". [label] comes from the caller.
  const TfBadge.label({
    required String this.label,
    this.variant = TfBadgeVariant.neutral,
    this.semanticLabel,
    super.key,
  })  : count = null,
        maxCount = 99,
        showZero = false,
        _dot = false;

  /// A bare 8px dot. [semanticLabel] says what it means.
  const TfBadge.dot({
    required String this.semanticLabel,
    this.variant = TfBadgeVariant.accent,
    super.key,
  })  : count = null,
        label = null,
        maxCount = 99,
        showZero = false,
        _dot = true;

  static const double height = TfSize.xs - 4;

  final int? count;
  final String? label;
  final TfBadgeVariant variant;
  final int maxCount;
  final bool showZero;
  final String? semanticLabel;
  final bool _dot;

  (Color fill, Color text) _colors(TfColorSet c) => switch (variant) {
        TfBadgeVariant.neutral => (c.surfaceSubtle, c.textSecondary),
        TfBadgeVariant.accent => (c.infoSoft, c.infoText),
        TfBadgeVariant.success => (c.successSoft, c.successText),
      };

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final (fill, textColor) = _colors(c);

    if (_dot) {
      return Semantics(
        label: semanticLabel,
        child: DecoratedBox(
          decoration: BoxDecoration(color: textColor, shape: BoxShape.circle),
          child: const SizedBox.square(dimension: 8),
        ),
      );
    }

    final n = count;
    if (n != null && n <= 0 && !showZero) return const SizedBox.shrink();
    final text = n != null ? (n > maxCount ? '$maxCount+' : '$n') : label!;

    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        excluding: semanticLabel != null,
        child: Container(
          height: height,
          constraints: const BoxConstraints(minWidth: height),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(height / 2),
          ),
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            // Only bites when a parent limits the width (a long tag in a
            // narrow table cell); otherwise the badge is as wide as its text.
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(fontSize: 12, height: 1.0, color: textColor),
          ),
        ),
      ),
    );
  }
}

/// A quiet count: muted tabular text, no fill. Hidden at zero.
final class TfCount extends StatelessWidget {
  const TfCount({
    required this.count,
    this.maxCount = 99,
    this.semanticLabel,
    this.color,
    super.key,
  });

  final int count;
  final int maxCount;
  final String? semanticLabel;

  /// Overrides the muted text colour, for surfaces that are not the page
  /// canvas (the sidebar passes its own `textMuted`).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final c = TfColorSet.of(context);
    final text = count > maxCount ? '$maxCount+' : '$count';
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        excluding: semanticLabel != null,
        child: Text(
          text,
          maxLines: 1,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: color ?? c.textMuted,
              ),
        ),
      ),
    );
  }
}
