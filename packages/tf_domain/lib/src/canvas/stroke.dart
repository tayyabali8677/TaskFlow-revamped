/// Freehand strokes for the whiteboard (P7-T15).
///
/// A stroke is a flat list of numbers `[x0, y0, x1, y1, ...]` in scene units.
/// It is stored as JSON text (the sync wire is JSON) and replaced whole when
/// it changes. Reading is forgiving: a damaged value is no stroke, never an
/// error, because it arrives from another device.
library;

import 'dart:convert';
import 'dart:math' as math;

/// The most points a stroke keeps. A longer one is simplified harder.
const int maxStrokePoints = 2000;

/// Encodes [points] (x, y pairs) as JSON, rounded to a tenth of a unit.
String encodeStroke(List<double> points) {
  final even = points.length - points.length % 2;
  return jsonEncode([
    for (var i = 0; i < even; i++) (points[i] * 10).roundToDouble() / 10,
  ]);
}

/// The points of a stored stroke, or null when [json] is missing or damaged
/// (not a list of finite numbers, or an odd count).
List<double>? decodeStroke(String? json) {
  if (json == null || json.isEmpty) return null;
  final Object? raw;
  try {
    raw = jsonDecode(json);
  } on FormatException {
    return null;
  }
  if (raw is! List || raw.length.isOdd) return null;
  final out = <double>[];
  for (final v in raw) {
    if (v is! num || !v.isFinite) return null;
    out.add(v.toDouble());
  }
  return out;
}

/// Ramer-Douglas-Peucker: removes the points that lie within [epsilon] of the
/// line between the points around them, keeping the first and last. Iterative,
/// so a long stroke cannot overflow the stack.
List<double> simplifyStroke(List<double> points, double epsilon) {
  final n = points.length ~/ 2;
  if (n <= 2 || epsilon <= 0) return List.of(points);
  final keep = List<bool>.filled(n, false);
  keep[0] = true;
  keep[n - 1] = true;
  final ranges = <(int, int)>[(0, n - 1)];
  while (ranges.isNotEmpty) {
    final (lo, hi) = ranges.removeLast();
    var worst = -1.0;
    var worstAt = -1;
    for (var i = lo + 1; i < hi; i++) {
      final d = _distanceToSegment(
        points[2 * i],
        points[2 * i + 1],
        points[2 * lo],
        points[2 * lo + 1],
        points[2 * hi],
        points[2 * hi + 1],
      );
      if (d > worst) {
        worst = d;
        worstAt = i;
      }
    }
    if (worstAt >= 0 && worst > epsilon) {
      keep[worstAt] = true;
      ranges.add((lo, worstAt));
      ranges.add((worstAt, hi));
    }
  }
  return [
    for (var i = 0; i < n; i++)
      if (keep[i]) ...[points[2 * i], points[2 * i + 1]],
  ];
}

/// Simplifies until the stroke has at most [maxPoints] points, doubling the
/// tolerance each round. Starts at [epsilon].
List<double> simplifyToLimit(
  List<double> points, {
  double epsilon = 0.8,
  int maxPoints = maxStrokePoints,
}) {
  var out = simplifyStroke(points, epsilon);
  var e = epsilon;
  while (out.length ~/ 2 > maxPoints) {
    e *= 2;
    out = simplifyStroke(out, e);
  }
  return out;
}

double _distanceToSegment(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by,
) {
  final dx = bx - ax;
  final dy = by - ay;
  final len2 = dx * dx + dy * dy;
  if (len2 == 0) {
    final ex = px - ax;
    final ey = py - ay;
    return math.sqrt(ex * ex + ey * ey);
  }
  var t = ((px - ax) * dx + (py - ay) * dy) / len2;
  t = t < 0 ? 0 : (t > 1 ? 1 : t);
  final cx = ax + t * dx - px;
  final cy = ay + t * dy - py;
  return math.sqrt(cx * cx + cy * cy);
}

/// The smallest box around a stroke as (minX, minY, maxX, maxY), or null for
/// a stroke with no points.
({double minX, double minY, double maxX, double maxY})? strokeBounds(
  List<double> points,
) {
  if (points.length < 2) return null;
  var minX = points[0];
  var maxX = points[0];
  var minY = points[1];
  var maxY = points[1];
  for (var i = 2; i + 1 < points.length; i += 2) {
    final x = points[i];
    final y = points[i + 1];
    if (x < minX) minX = x;
    if (x > maxX) maxX = x;
    if (y < minY) minY = y;
    if (y > maxY) maxY = y;
  }
  return (minX: minX, minY: minY, maxX: maxX, maxY: maxY);
}

/// A stroke moved by ([dx], [dy]).
List<double> shiftStroke(List<double> points, double dx, double dy) => [
      for (var i = 0; i + 1 < points.length; i += 2) ...[
        points[i] + dx,
        points[i + 1] + dy,
      ],
    ];
