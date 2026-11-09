/// The burndown of a sprint as a small line chart: the ideal pace (dashed)
/// and what really remains (solid). Colour is not the only difference: the
/// ideal line is dashed. The chart carries a text summary for screen readers
/// and a table-like line under it for anyone who cannot see the lines.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

class BurndownChart extends StatelessWidget {
  const BurndownChart({
    super.key,
    required this.points,
    required this.total,
    required this.unit,
    required this.today,
  });

  final List<SprintBurndownPoint> points;
  final int total;
  final SprintBurndownUnit unit;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final measured = [
      for (final p in points)
        if (p.actual != null) p,
    ];
    final last = measured.isEmpty ? null : measured.last;
    final unitWord = unit == SprintBurndownUnit.points
        ? l10n.sprintUnitPoints
        : l10n.sprintUnitTasks;
    final summary = points.isEmpty
        ? l10n.sprintChartNone
        : last == null
            ? l10n.sprintChartNotStarted(total, unitWord)
            : l10n.sprintChartSummary(
                last.actual!,
                total,
                unitWord,
                last.ideal.round(),
              );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          image: true,
          label: summary,
          child: ExcludeSemantics(
            child: SizedBox(
              height: 160,
              child: CustomPaint(
                painter: _BurndownPainter(
                  points: points,
                  total: total,
                  ideal: c.textMuted,
                  actual: c.primary,
                  grid: c.borderDivider,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        Wrap(
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s1,
          children: [
            _Legend(
                color: c.primary,
                dashed: false,
                label: l10n.sprintLegendActual),
            _Legend(
                color: c.textMuted,
                dashed: true,
                label: l10n.sprintLegendIdeal),
          ],
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(summary, style: text.bodySmall),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.dashed,
    required this.label,
  });

  final Color color;
  final bool dashed;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 24,
            height: 8,
            child: CustomPaint(painter: _LegendPainter(color, dashed)),
          ),
          const SizedBox(width: TfSpacing.s2),
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      );
}

class _LegendPainter extends CustomPainter {
  _LegendPainter(this.color, this.dashed);

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(
          Offset(x, y), Offset((x + 4).clamp(0, size.width), y), paint);
    }
  }

  @override
  bool shouldRepaint(_LegendPainter old) =>
      old.color != color || old.dashed != dashed;
}

class _BurndownPainter extends CustomPainter {
  _BurndownPainter({
    required this.points,
    required this.total,
    required this.ideal,
    required this.actual,
    required this.grid,
  });

  final List<SprintBurndownPoint> points;
  final int total;
  final Color ideal;
  final Color actual;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final top = total <= 0 ? 1 : total;
    double x(int i) =>
        points.length == 1 ? 0 : size.width * i / (points.length - 1);
    double y(num v) => size.height - size.height * (v / top).clamp(0, 1);
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    canvas
      ..drawLine(
          Offset(0, size.height), Offset(size.width, size.height), gridPaint)
      ..drawLine(Offset.zero, Offset(0, size.height), gridPaint);
    final idealPaint = Paint()
      ..color = ideal
      ..strokeWidth = 2;
    for (var i = 0; i < points.length - 1; i++) {
      final a = Offset(x(i), y(points[i].ideal));
      final b = Offset(x(i + 1), y(points[i + 1].ideal));
      final length = (b - a).distance;
      final steps = (length / 8).ceil();
      for (var s = 0; s < steps; s++) {
        final from = Offset.lerp(a, b, s / steps)!;
        final to = Offset.lerp(a, b, (s + 0.5) / steps)!;
        canvas.drawLine(from, to, idealPaint);
      }
    }
    final actualPaint = Paint()
      ..color = actual
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final path = Path();
    var started = false;
    for (var i = 0; i < points.length; i++) {
      final a = points[i].actual;
      if (a == null) continue;
      final o = Offset(x(i), y(a));
      if (!started) {
        path.moveTo(o.dx, o.dy);
        started = true;
      } else {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawCircle(o, 3, Paint()..color = actual);
    }
    canvas.drawPath(path, actualPaint);
  }

  @override
  bool shouldRepaint(_BurndownPainter old) =>
      old.points != points || old.total != total;
}
