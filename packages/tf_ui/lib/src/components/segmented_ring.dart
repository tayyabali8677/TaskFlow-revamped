/// Segmented progress ring (P12-T08, the Etch "scoreboard" signature): one
/// segment per item of the day, filled for each one done, with the figure in
/// the middle.
///
/// The ring is decoration over a sentence: [semanticLabel] says the same thing
/// in words ("3 of 7 done"), and the drawing is hidden from screen readers.
/// Past [maxSegments] items a segment stands for a share of them, so a long
/// day still reads as a ring and not a grey circle. The fill sweeps in once
/// when it first appears; under reduced motion it is drawn at once.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/motion.dart';

/// How many segments to draw and how many of them are filled, for [done] of
/// [total] items with at most [maxSegments] segments. With nothing due there
/// is one empty segment (a plain track). Filled rounds down, except that any
/// progress fills at least one segment and only all done fills every one.
({int segments, int filled}) segmentedRingFill(
  int done,
  int total, {
  int maxSegments = 24,
}) {
  assert(maxSegments >= 1, 'maxSegments must be at least 1');
  if (total <= 0) return (segments: 1, filled: 0);
  final d = done.clamp(0, total);
  if (total <= maxSegments) return (segments: total, filled: d);
  if (d == total) return (segments: maxSegments, filled: maxSegments);
  var filled = d * maxSegments ~/ total;
  if (d > 0 && filled == 0) filled = 1;
  if (filled >= maxSegments) filled = maxSegments - 1;
  return (segments: maxSegments, filled: filled);
}

final class TfSegmentedRing extends StatelessWidget {
  const TfSegmentedRing({
    required this.done,
    required this.total,
    required this.semanticLabel,
    this.size = 96,
    this.strokeWidth = 8,
    this.maxSegments = 24,
    this.child,
    super.key,
  });

  /// Items finished.
  final int done;

  /// Items in the day (done and still open).
  final int total;

  /// The same progress in words, for screen readers.
  final String semanticLabel;

  /// Outer diameter.
  final double size;
  final double strokeWidth;

  /// The most segments drawn before one stands for a share of the items.
  final int maxSegments;

  /// Drawn in the middle, usually the big figure.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final fill = segmentedRingFill(done, total, maxSegments: maxSegments);
    return Semantics(
      container: true,
      label: semanticLabel,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: fill.filled.toDouble()),
                duration: motion.reduced ? Duration.zero : motion.deliberate,
                curve: motion.standard,
                builder: (context, filled, _) => CustomPaint(
                  size: Size.square(size),
                  painter: SegmentedRingPainter(
                    segments: fill.segments,
                    filled: filled,
                    strokeWidth: strokeWidth,
                    doneColor: c.accentFill,
                    todoColor: c.borderDivider,
                    // Arcs run clockwise from the top in both directions:
                    // a clock face does not mirror in a right-to-left UI.
                  ),
                ),
              ),
            ),
            if (child != null)
              Padding(
                padding: EdgeInsets.all(strokeWidth * 1.5),
                child: ExcludeSemantics(
                  child: FittedBox(fit: BoxFit.scaleDown, child: child),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Paints [segments] arcs from twelve o'clock, the first [filled] (fractional
/// while the fill animates) in [doneColor].
final class SegmentedRingPainter extends CustomPainter {
  const SegmentedRingPainter({
    required this.segments,
    required this.filled,
    required this.strokeWidth,
    required this.doneColor,
    required this.todoColor,
  });

  final int segments;
  final double filled;
  final double strokeWidth;
  final Color doneColor;
  final Color todoColor;

  /// The gap between two segments, in radians (none for a single segment).
  double get gap => segments <= 1 ? 0 : math.min(0.08, math.pi / segments);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(strokeWidth / 2, strokeWidth / 2) &
        Size(size.width - strokeWidth, size.height - strokeWidth);
    final sweep = 2 * math.pi / segments;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;
    for (var i = 0; i < segments; i++) {
      final start = -math.pi / 2 + i * sweep + gap / 2;
      final length = sweep - gap;
      paint.color = todoColor;
      canvas.drawArc(rect, start, length, false, paint);
      final part = (filled - i).clamp(0.0, 1.0);
      if (part > 0) {
        paint.color = doneColor;
        canvas.drawArc(rect, start, length * part, false, paint);
      }
    }
  }

  @override
  bool shouldRepaint(SegmentedRingPainter old) =>
      old.segments != segments ||
      old.filled != filled ||
      old.strokeWidth != strokeWidth ||
      old.doneColor != doneColor ||
      old.todoColor != todoColor;
}
