/// The marks of the analytics charts, drawn locally (no chart package).
///
/// Painters only draw. What a chart MEANS (its spoken summary and the same
/// numbers as text) is built by the chart widgets next to each painter and is
/// shown beside it, so nothing here is the only carrier of a value: the
/// painter is excluded from semantics and colour never stands alone (values
/// are written on or beside the marks, legends name every series).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

/// The one lead accent of every chart, for the series the chart is about. It
/// is the first of the theme's chart tokens (TOKENS section 6b).
Color chartLead(TfColorSet c) => c.chart[0];

/// A neutral step for every series that is not the lead: the other chart
/// tokens, tuned in each theme to sit apart from the accent and from each
/// other. A step past the last one reuses the ramp.
Color chartNeutral(TfColorSet c, int step) {
  final neutrals = c.chart.length - 1;
  return c.chart[1 + step % neutrals];
}

/// The lead accent first, then the neutral steps. A chart picks the lead for
/// the series it is about and neutral steps for the rest; each series is also
/// named by a legend entry, a label or the numbers table, so colour never
/// carries it alone.
List<Color> chartSeriesColors(TfColorSet c) => [
      chartLead(c),
      for (var i = 0; i < c.chart.length - 1; i++) chartNeutral(c, i),
    ];

/// A draw-in for a chart: runs once, on first paint, over `deliberate` with the
/// standard curve, and not at all under reduced motion. [builder] gets the
/// progress from 0 to 1 for the painter.
class ChartDrawIn extends StatefulWidget {
  const ChartDrawIn({super.key, required this.builder});

  final Widget Function(BuildContext context, double progress) builder;

  @override
  State<ChartDrawIn> createState() => _ChartDrawInState();
}

class _ChartDrawInState extends State<ChartDrawIn>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _curve;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final motion = TfMotion.of(context);
    if (motion.reduced) return;
    final controller = AnimationController(
      vsync: this,
      duration: motion.deliberate,
    );
    _controller = controller;
    _curve = CurvedAnimation(parent: controller, curve: motion.standard);
    controller.forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = _curve;
    if (curve == null) return widget.builder(context, 1);
    return AnimatedBuilder(
      animation: curve,
      builder: (context, _) => widget.builder(context, curve.value),
    );
  }
}

TextPainter _text(String s, TextStyle style, {double? maxWidth}) {
  final p = TextPainter(
    text: TextSpan(text: s, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth ?? double.infinity);
  return p;
}

/// A nice upper bound for an axis whose largest value is [max].
double niceMax(double max) {
  if (max <= 0) return 1;
  final exp = math.pow(10, (math.log(max) / math.ln10).floor()).toDouble();
  final f = max / exp;
  final step = f <= 1 ? 1 : (f <= 2 ? 2 : (f <= 5 ? 5 : 10));
  return step * exp;
}

String _short(double v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

/// Axes shared by the bar and line charts: a baseline, a top gridline with its
/// value, and a few x labels.
class _Frame {
  _Frame(
    this.size,
    this.style,
    this.axis,
    this.maxY,
    this.xLabels, {
    this.minY = 0,
    this.left = 34,
    this.label,
  });

  final Size size;
  final TextStyle style;
  final Color axis;
  final double maxY;

  /// The bottom of the value axis: zero, or below it for a series that goes
  /// negative (net worth with debts).
  final double minY;
  final List<String> xLabels;

  /// Width kept for the value labels on the left; money needs more than a
  /// count does.
  final double left;

  /// Writes an axis value (a compact amount); null writes plain numbers.
  final String Function(double value)? label;

  static const double bottom = 20;
  static const double top = 8;

  double yAt(double v) {
    final span = maxY - minY;
    return span <= 0
        ? plot.bottom
        : plot.bottom - plot.height * ((v - minY) / span);
  }

  Rect get plot =>
      Rect.fromLTRB(left, top, size.width - 4, size.height - bottom);

  void draw(Canvas canvas) {
    final paint = Paint()
      ..color = axis
      ..strokeWidth = 1;
    final r = plot;
    canvas.drawLine(r.bottomLeft, r.bottomRight, paint);
    canvas.drawLine(r.topLeft, r.topRight, paint..color = axis.withAlpha(90));
    String text(double v) =>
        label != null ? label!(v) : (v == 0 ? '0' : _short(v));
    final top = _text(text(maxY), style, maxWidth: left - 4);
    top.paint(canvas, Offset(left - 4 - top.width, r.top - top.height / 2));
    final low = _text(text(minY), style, maxWidth: left - 4);
    low.paint(canvas, Offset(left - 4 - low.width, r.bottom - low.height / 2));
    if (minY < 0 && maxY > 0) {
      // The zero line of a series that crosses it.
      final y = yAt(0);
      canvas.drawLine(
          Offset(r.left, y), Offset(r.right, y), paint..color = axis);
      final zero = _text(text(0), style, maxWidth: left - 4);
      zero.paint(canvas, Offset(left - 4 - zero.width, y - zero.height / 2));
    }
  }

  void drawX(Canvas canvas, double Function(int i) xAt) {
    if (xLabels.isEmpty) return;
    final n = xLabels.length;
    final picks = n <= 2 ? [for (var i = 0; i < n; i++) i] : [0, n ~/ 2, n - 1];
    for (final i in picks) {
      final t = _text(xLabels[i], style, maxWidth: size.width / 3);
      final x = (xAt(i) - t.width / 2).clamp(0.0, size.width - t.width);
      t.paint(canvas, Offset(x, size.height - bottom + 4));
    }
  }
}

/// Grouped vertical bars: [series] holds one list of values per series, all
/// the same length as [xLabels].
class BarsPainter extends CustomPainter {
  BarsPainter({
    required this.series,
    required this.colors,
    required this.xLabels,
    required this.style,
    required this.axis,
    this.showValues = false,
    this.progress = 1,
    this.leftGutter = 34,
    this.axisLabel,
    this.mirror = false,
  });

  final List<List<double>> series;
  final List<Color> colors;
  final List<String> xLabels;
  final TextStyle style;
  final Color axis;
  final bool showValues;

  /// Width of the value labels on the left, and how they are written.
  final double leftGutter;
  final String Function(double value)? axisLabel;

  /// Draws the first x position at the right (a right-to-left layout).
  final bool mirror;

  /// Draw-in progress from 0 to 1; the bars grow from the baseline.
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final all = series.expand((s) => s);
    final maxY = niceMax(all.isEmpty ? 1 : all.reduce(math.max));
    final f = _Frame(size, style, axis, maxY, xLabels,
        left: leftGutter, label: axisLabel)
      ..draw(canvas);
    final r = f.plot;
    final n = xLabels.length;
    if (n == 0) return;
    final slot = r.width / n;
    final group = slot * 0.72;
    final bar = group / series.length;
    for (var i = 0; i < n; i++) {
      final x0 = r.left + slot * (mirror ? n - 1 - i : i) + (slot - group) / 2;
      for (var s = 0; s < series.length; s++) {
        final v = series[s][i];
        final h = r.height * (v / maxY) * progress;
        if (h <= 0) continue;
        final rect = Rect.fromLTWH(x0 + bar * s, r.bottom - h, bar - 1, h);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(2),
            topRight: const Radius.circular(2),
          ),
          Paint()..color = colors[s % colors.length],
        );
        if (showValues && bar >= 14 && progress >= 1) {
          final t = _text(_short(v), style);
          t.paint(canvas, Offset(rect.center.dx - t.width / 2, rect.top - 12));
        }
      }
    }
    f.drawX(
      canvas,
      (i) => r.left + slot * (mirror ? n - 1 - i : i) + slot / 2,
    );
  }

  @override
  bool shouldRepaint(BarsPainter old) =>
      old.series != series ||
      old.colors != colors ||
      old.xLabels != xLabels ||
      old.progress != progress ||
      old.mirror != mirror;
}

/// One or more lines over the same x positions.
class LinesPainter extends CustomPainter {
  LinesPainter({
    required this.series,
    required this.colors,
    required this.xLabels,
    required this.style,
    required this.axis,
    this.fillFirst = false,
    this.dashedLast = false,
    this.progress = 1,
    this.leftGutter = 34,
    this.axisLabel,
    this.allowNegative = false,
    this.mirror = false,
  });

  final List<List<double>> series;
  final List<Color> colors;
  final List<String> xLabels;
  final TextStyle style;
  final Color axis;
  final bool fillFirst;

  /// Width of the value labels on the left, and how they are written.
  final double leftGutter;
  final String Function(double value)? axisLabel;

  /// Lets the value axis go below zero (a net worth with debts); otherwise
  /// the axis starts at zero.
  final bool allowNegative;

  /// Draws the first x position at the right (a right-to-left layout).
  final bool mirror;

  /// Draws the last series dashed (an ideal pace).
  final bool dashedLast;

  /// Draw-in progress from 0 to 1; each line is drawn up to this share of its
  /// length.
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final all = series.expand((s) => s);
    final top = all.isEmpty ? 0.0 : all.reduce(math.max);
    final low = all.isEmpty ? 0.0 : all.reduce(math.min);
    final negative = allowNegative && low < 0;
    final maxY = negative ? (top <= 0 ? 0.0 : niceMax(top)) : niceMax(top);
    final minY = negative ? -niceMax(-low) : 0.0;
    final f = _Frame(size, style, axis, maxY, xLabels,
        minY: minY, left: leftGutter, label: axisLabel)
      ..draw(canvas);
    final r = f.plot;
    final n = xLabels.length;
    if (n == 0) return;
    double xAt(int i) {
      final x = n == 1 ? r.center.dx : r.left + r.width * i / (n - 1);
      return mirror ? r.left + r.right - x : x;
    }

    double yAt(double v) => f.yAt(v);
    for (var s = 0; s < series.length; s++) {
      final path = Path();
      for (var i = 0; i < n; i++) {
        final p = Offset(xAt(i), yAt(series[s][i]));
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      final color = colors[s % colors.length];
      if (fillFirst && s == 0) {
        final base = yAt(0.clamp(minY, maxY).toDouble());
        final area = Path.from(path)
          ..lineTo(xAt(n - 1), base)
          ..lineTo(xAt(0), base)
          ..close();
        canvas.drawPath(
          area,
          Paint()..color = color.withAlpha((36 * progress).round()),
        );
      }
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round;
      if (dashedLast && s == series.length - 1 && series.length > 1) {
        for (final m in path.computeMetrics()) {
          var d = 0.0;
          while (d < m.length) {
            canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
            d += 11;
          }
        }
      } else if (progress >= 1) {
        canvas.drawPath(path, paint);
      } else {
        for (final m in path.computeMetrics()) {
          canvas.drawPath(m.extractPath(0, m.length * progress), paint);
        }
      }
      if (n <= 31 && progress >= 1) {
        for (var i = 0; i < n; i++) {
          canvas.drawCircle(
            Offset(xAt(i), yAt(series[s][i])),
            2.5,
            Paint()..color = color,
          );
        }
      }
    }
    f.drawX(canvas, xAt);
  }

  @override
  bool shouldRepaint(LinesPainter old) =>
      old.series != series ||
      old.colors != colors ||
      old.xLabels != xLabels ||
      old.progress != progress ||
      old.mirror != mirror;
}

/// A ring split by [values].
class DonutPainter extends CustomPainter {
  DonutPainter({
    required this.values,
    required this.colors,
    required this.hole,
    this.progress = 1,
  });

  /// Draw-in progress from 0 to 1; the ring sweeps round from the top.
  final double progress;

  final List<double> values;
  final List<Color> colors;

  /// The surface colour, so a gap shows between slices.
  final Color hole;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;
    final side = math.min(size.width, size.height);
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side - 12,
      height: side - 12,
    );
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = 2 * math.pi * progress * values[i] / total;
      if (sweep <= 0) continue;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = side * 0.2,
      );
      // A thin gap in the surface colour between slices.
      canvas.drawArc(
        rect,
        start,
        0.012,
        false,
        Paint()
          ..color = hole
          ..style = PaintingStyle.stroke
          ..strokeWidth = side * 0.2,
      );
      start += 2 * math.pi * progress * values[i] / total;
    }
  }

  @override
  bool shouldRepaint(DonutPainter old) =>
      old.values != values || old.colors != colors || old.progress != progress;
}

/// Points on a plane, x from 1 to [xMax].
class ScatterPainter extends CustomPainter {
  ScatterPainter({
    required this.points,
    required this.color,
    required this.style,
    required this.axis,
    this.xMax = 5,
    this.progress = 1,
  });

  /// Draw-in progress from 0 to 1; the points grow to full size.
  final double progress;

  final List<Offset> points;
  final Color color;
  final TextStyle style;
  final Color axis;
  final int xMax;

  @override
  void paint(Canvas canvas, Size size) {
    final maxY = niceMax(
      points.isEmpty ? 1 : points.map((p) => p.dy).reduce(math.max),
    );
    final labels = [for (var i = 1; i <= xMax; i++) '$i'];
    final f = _Frame(size, style, axis, maxY, labels)..draw(canvas);
    final r = f.plot;
    double xAt(int i) => r.left + r.width * i / (xMax - 1);
    for (final p in points) {
      canvas.drawCircle(
        Offset(xAt(p.dx.round() - 1), r.bottom - r.height * (p.dy / maxY)),
        5 * progress,
        Paint()..color = color.withAlpha(190),
      );
    }
    for (var i = 0; i < xMax; i++) {
      final t = _text(labels[i], style);
      t.paint(
        canvas,
        Offset(
          (xAt(i) - t.width / 2).clamp(0.0, size.width - t.width),
          size.height - _Frame.bottom + 4,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(ScatterPainter old) =>
      old.points != points || old.progress != progress;
}

/// Cells of a 7 x 24 grid, [levels] from 0 (none) to 4 (most), with a short
/// name for each row on the left.
class HeatPainter extends CustomPainter {
  HeatPainter({
    required this.levels,
    required this.rowLabels,
    required this.base,
    required this.empty,
    required this.style,
    this.progress = 1,
  });

  /// Draw-in progress from 0 to 1; the cells fade in.
  final double progress;

  final List<List<int>> levels;
  final List<String> rowLabels;
  final Color base;
  final Color empty;
  final TextStyle style;

  static const double gutter = 34;

  @override
  void paint(Canvas canvas, Size size) {
    final rows = levels.length;
    final cols = levels.isEmpty ? 0 : levels.first.length;
    if (rows == 0 || cols == 0) return;
    const gap = 2.0;
    final w = size.width - gutter;
    final cw = (w - gap * (cols - 1)) / cols;
    final ch = (size.height - 16 - gap * (rows - 1)) / rows;
    for (var r = 0; r < rows; r++) {
      if (r < rowLabels.length) {
        final t = _text(rowLabels[r], style, maxWidth: gutter - 4);
        t.paint(canvas, Offset(0, r * (ch + gap) + (ch - t.height) / 2));
      }
      for (var c = 0; c < cols; c++) {
        final level = levels[r][c];
        final color = level == 0
            ? empty
            : base.withAlpha(
                ((60 + (level * 48).clamp(0, 195)) * progress).round(),
              );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(gutter + c * (cw + gap), r * (ch + gap), cw, ch),
            const Radius.circular(2),
          ),
          Paint()..color = color,
        );
      }
    }
    for (final h in [0, 6, 12, 18, 23]) {
      if (h >= cols) continue;
      final t = _text('$h', style);
      t.paint(
        canvas,
        Offset(
          (gutter + h * (cw + gap) + cw / 2 - t.width / 2)
              .clamp(0.0, size.width - t.width),
          size.height - 12,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(HeatPainter old) =>
      old.levels != levels || old.progress != progress;
}
