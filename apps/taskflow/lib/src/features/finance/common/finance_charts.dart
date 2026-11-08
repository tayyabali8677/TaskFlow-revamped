/// Two small charts drawn locally (tf_ui has none for money): a donut for a
/// share of spending and a pair of bars for income against expense.
///
/// A chart is a picture of numbers a calculator already produced; it never
/// computes money. Every chart carries one spoken summary, and the screen that
/// shows it also prints the same numbers as text beside it, so nothing is
/// readable only by colour or shape.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

/// One arc of a donut: a share in basis points (hundredths of a percent).
class DonutArc {
  const DonutArc({required this.basisPoints, required this.color});

  final int basisPoints;
  final Color color;
}

class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.arcs,
    required this.semanticLabel,
    this.size = 140,
  });

  final List<DonutArc> arcs;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _DonutPainter(arcs: arcs, track: c.surfaceSubtle),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.arcs, required this.track});

  final List<DonutArc> arcs;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.2;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    var start = -math.pi / 2;
    var used = 0;
    for (final arc in arcs) {
      if (arc.basisPoints <= 0) continue;
      final take =
          used + arc.basisPoints > 10000 ? 10000 - used : arc.basisPoints;
      if (take <= 0) break;
      final sweep = math.pi * 2 * take / 10000;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = arc.color,
      );
      start += sweep;
      used += take;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.arcs.length != arcs.length ||
      old.track != track ||
      [for (final a in old.arcs) a.basisPoints].toString() !=
          [for (final a in arcs) a.basisPoints].toString();
}

/// One horizontal bar: its length is a whole percent of the longest bar.
class BarSpec {
  const BarSpec({required this.percent, required this.color});

  final int percent;
  final Color color;
}

/// Bars one under another (income, expense). Pair each with a text row.
class StackedBars extends StatelessWidget {
  const StackedBars({
    super.key,
    required this.bars,
    required this.semanticLabel,
  });

  final List<BarSpec> bars;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: semanticLabel,
        excludeSemantics: true,
        child: Column(
          children: [
            for (final bar in bars)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(TfRadius.sm),
                  child: SizedBox(
                    height: 12,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: (bar.percent < 0
                                ? 0
                                : bar.percent > 100
                                    ? 100
                                    : bar.percent) /
                            100,
                        heightFactor: 1,
                        child: ColoredBox(color: bar.color),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}
