/// Pure geometry for the canvas: the pan and zoom transform, hit testing,
/// resize handles, snapping and keyboard navigation between items.
///
/// Everything here is arithmetic on [Offset], [Rect] and [Size]: no widgets,
/// no state, no knowledge of what an item means. Two coordinate spaces are
/// used throughout. **Scene** coordinates belong to the content and never
/// change when the view pans or zooms; **viewport** coordinates are pixels in
/// the widget. [TfCanvasTransform] converts between them.
library;

import 'dart:math' as math;
import 'dart:ui';

/// The smallest and largest zoom a canvas allows by default.
const double tfCanvasMinScale = 0.1;
const double tfCanvasMaxScale = 4;

/// Maps scene coordinates to viewport coordinates:
/// `viewport = scene * scale + offset`.
final class TfCanvasTransform {
  const TfCanvasTransform({this.scale = 1, this.offset = Offset.zero})
      : assert(scale > 0);

  static const TfCanvasTransform identity = TfCanvasTransform();

  final double scale;

  /// Where the scene origin lies in the viewport.
  final Offset offset;

  Offset toScene(Offset viewportPoint) => (viewportPoint - offset) / scale;

  Offset toViewport(Offset scenePoint) => scenePoint * scale + offset;

  Rect rectToViewport(Rect scene) => Rect.fromPoints(
        toViewport(scene.topLeft),
        toViewport(scene.bottomRight),
      );

  /// The part of the scene that is visible in a viewport of [viewport] size.
  Rect visibleScene(Size viewport) => Rect.fromPoints(
        toScene(Offset.zero),
        toScene(Offset(viewport.width, viewport.height)),
      );

  TfCanvasTransform panned(Offset viewportDelta) =>
      TfCanvasTransform(scale: scale, offset: offset + viewportDelta);

  /// Zooms by [factor] keeping the scene point under [focal] (a viewport
  /// point) where it is. The result is clamped to [min] and [max].
  TfCanvasTransform zoomedAt(
    Offset focal,
    double factor, {
    double min = tfCanvasMinScale,
    double max = tfCanvasMaxScale,
  }) =>
      withScaleAt(focal, scale * factor, min: min, max: max);

  /// Like [zoomedAt] with an absolute target scale.
  TfCanvasTransform withScaleAt(
    Offset focal,
    double target, {
    double min = tfCanvasMinScale,
    double max = tfCanvasMaxScale,
  }) {
    final next = target.clamp(min, max).toDouble();
    final anchor = toScene(focal);
    return TfCanvasTransform(scale: next, offset: focal - anchor * next);
  }

  /// A transform that shows all of [content] inside [viewport] with [padding]
  /// around it, never magnifying beyond 1 (a lone small node is not blown up).
  /// An empty or degenerate [content] gives [identity].
  static TfCanvasTransform fit(
    Rect content,
    Size viewport, {
    double padding = 32,
    double min = tfCanvasMinScale,
    double max = 1,
  }) {
    if (content.isEmpty ||
        !content.isFinite ||
        viewport.width <= 0 ||
        viewport.height <= 0) {
      return identity;
    }
    final availW = math.max(1.0, viewport.width - 2 * padding);
    final availH = math.max(1.0, viewport.height - 2 * padding);
    final s = math
        .min(availW / content.width, availH / content.height)
        .clamp(min, max)
        .toDouble();
    final center = content.center * s;
    return TfCanvasTransform(
      scale: s,
      offset: Offset(viewport.width / 2, viewport.height / 2) - center,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TfCanvasTransform &&
      other.scale == scale &&
      other.offset == offset;

  @override
  int get hashCode => Object.hash(scale, offset);

  @override
  String toString() => 'TfCanvasTransform($scale, $offset)';
}

/// The eight resize handles of a selected item.
enum TfCanvasHandle {
  topLeft,
  top,
  topRight,
  right,
  bottomRight,
  bottom,
  bottomLeft,
  left;

  bool get movesLeft => this == topLeft || this == left || this == bottomLeft;
  bool get movesRight =>
      this == topRight || this == right || this == bottomRight;
  bool get movesTop => this == topLeft || this == top || this == topRight;
  bool get movesBottom =>
      this == bottomLeft || this == bottom || this == bottomRight;

  /// Where the handle sits on [rect].
  Offset anchorOn(Rect rect) => Offset(
        movesLeft
            ? rect.left
            : movesRight
                ? rect.right
                : rect.center.dx,
        movesTop
            ? rect.top
            : movesBottom
                ? rect.bottom
                : rect.center.dy,
      );
}

/// [start] resized by dragging [handle] by [delta] (scene units).
///
/// An edge never crosses its opposite edge: the rectangle stops at
/// [minSize], keeping the edge that did not move in place.
Rect resizeRect(
  Rect start,
  TfCanvasHandle handle,
  Offset delta, {
  Size minSize = const Size(24, 24),
}) {
  var left = start.left;
  var top = start.top;
  var right = start.right;
  var bottom = start.bottom;
  if (handle.movesLeft) left = math.min(left + delta.dx, right - minSize.width);
  if (handle.movesRight) {
    right = math.max(right + delta.dx, left + minSize.width);
  }
  if (handle.movesTop) top = math.min(top + delta.dy, bottom - minSize.height);
  if (handle.movesBottom) {
    bottom = math.max(bottom + delta.dy, top + minSize.height);
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

/// The handle of [rect] under [scenePoint], if any. [radius] is in scene
/// units (a handle's pixel size divided by the zoom, so it stays easy to hit
/// when zoomed out). The corner handles win over the edge handles.
TfCanvasHandle? hitHandle(Rect rect, Offset scenePoint, double radius) {
  const order = [
    TfCanvasHandle.topLeft,
    TfCanvasHandle.topRight,
    TfCanvasHandle.bottomRight,
    TfCanvasHandle.bottomLeft,
    TfCanvasHandle.top,
    TfCanvasHandle.right,
    TfCanvasHandle.bottom,
    TfCanvasHandle.left,
  ];
  for (final h in order) {
    if ((h.anchorOn(rect) - scenePoint).distance <= radius) return h;
  }
  return null;
}

/// Something with an id and a place in the scene, for the hit-testing
/// helpers. The canvas items implement it.
abstract interface class TfCanvasPlaced {
  String get id;
  Rect get rect;
}

/// The topmost item under [scenePoint]. Later items in [items] are drawn on
/// top, so the search runs from the end. [slop] widens every item's hit area
/// (scene units), which keeps thin items tappable.
T? hitTestItems<T extends TfCanvasPlaced>(
  List<T> items,
  Offset scenePoint, {
  double slop = 0,
}) {
  for (var i = items.length - 1; i >= 0; i--) {
    if (items[i].rect.inflate(slop).contains(scenePoint)) return items[i];
  }
  return null;
}

/// Ids of the items that intersect [sceneRect] (a marquee), in draw order.
List<String> itemsInRect<T extends TfCanvasPlaced>(
  List<T> items,
  Rect sceneRect,
) =>
    [
      for (final item in items)
        if (item.rect.overlaps(sceneRect)) item.id,
    ];

/// The smallest rectangle containing every item, or null when there are none.
Rect? boundsOf(Iterable<Rect> rects) {
  Rect? out;
  for (final r in rects) {
    out = out == null ? r : out.expandToInclude(r);
  }
  return out;
}

/// A direction on the canvas, for keyboard navigation and nudging.
enum TfCanvasDirection {
  left(Offset(-1, 0)),
  right(Offset(1, 0)),
  up(Offset(0, -1)),
  down(Offset(0, 1));

  const TfCanvasDirection(this.vector);
  final Offset vector;
}

/// The item to move keyboard focus to when the user presses an arrow key on
/// [from].
///
/// Candidates must lie in the half-plane the arrow points to and inside a
/// 90 degree cone around it; among them the nearest wins, with the off-axis
/// distance counted double so a neighbour in line beats a closer one off to
/// the side. Null when nothing lies that way. Deterministic: ties break on
/// the lower index.
T? neighbourInDirection<T extends TfCanvasPlaced>(
  List<T> items,
  T from,
  TfCanvasDirection direction,
) {
  final origin = from.rect.center;
  T? best;
  var bestScore = double.infinity;
  for (final item in items) {
    if (item.id == from.id) continue;
    final d = item.rect.center - origin;
    final along = d.dx * direction.vector.dx + d.dy * direction.vector.dy;
    if (along <= 0) continue;
    final across =
        (d.dx * direction.vector.dy - d.dy * direction.vector.dx).abs();
    if (across > along) continue; // outside the 90 degree cone
    final score = along + 2 * across;
    if (score < bestScore) {
      bestScore = score;
      best = item;
    }
  }
  return best;
}

/// The item that comes first in reading order (top to bottom, then left to
/// right), the place keyboard focus starts.
T? firstInReadingOrder<T extends TfCanvasPlaced>(List<T> items) {
  T? best;
  for (final item in items) {
    if (best == null) {
      best = item;
      continue;
    }
    final a = item.rect;
    final b = best.rect;
    if (a.top < b.top || (a.top == b.top && a.left < b.left)) best = item;
  }
  return best;
}

/// One alignment guide found while snapping: a vertical line at scene x
/// ([isVertical]) or a horizontal line at scene y.
final class TfSnapGuide {
  const TfSnapGuide({required this.isVertical, required this.position});

  final bool isVertical;
  final double position;

  @override
  bool operator ==(Object other) =>
      other is TfSnapGuide &&
      other.isVertical == isVertical &&
      other.position == position;

  @override
  int get hashCode => Object.hash(isVertical, position);
}

final class TfSnapResult {
  const TfSnapResult(this.rect, this.guides);

  /// The rectangle after snapping.
  final Rect rect;

  /// The guides it snapped to, for drawing while dragging.
  final List<TfSnapGuide> guides;
}

/// Snaps a moving rectangle to other items' edges and centres, and to a grid.
///
/// Guide snapping wins over the grid on an axis, because aligning with a
/// neighbour is what the person is looking at. [guideThreshold] is in
/// viewport pixels and is divided by the zoom at the call, so the pull feels
/// the same at every zoom level.
final class TfCanvasSnapper {
  const TfCanvasSnapper({this.grid, this.guideThreshold = 6})
      : assert(grid == null || grid > 0);

  /// Grid cell size in scene units, or null for no grid.
  final double? grid;
  final double guideThreshold;

  static const TfCanvasSnapper none = TfCanvasSnapper(guideThreshold: 0);

  /// Snaps a point (used for resize edges and node centres) to the grid.
  Offset snapPoint(Offset p) {
    final g = grid;
    if (g == null) return p;
    return Offset(
        (p.dx / g).roundToDouble() * g, (p.dy / g).roundToDouble() * g);
  }

  /// Snaps [moving] against [others] at zoom [scale].
  TfSnapResult snapMove(
    Rect moving,
    Iterable<Rect> others, {
    double scale = 1,
  }) {
    final threshold = guideThreshold / scale;
    final xs = _axis(
      [moving.left, moving.center.dx, moving.right],
      [
        for (final o in others) ...[o.left, o.center.dx, o.right],
      ],
      threshold,
      grid,
    );
    final ys = _axis(
      [moving.top, moving.center.dy, moving.bottom],
      [
        for (final o in others) ...[o.top, o.center.dy, o.bottom],
      ],
      threshold,
      grid,
    );
    return TfSnapResult(
      moving.shift(Offset(xs.shift, ys.shift)),
      [
        if (xs.guide != null)
          TfSnapGuide(isVertical: true, position: xs.guide!),
        if (ys.guide != null)
          TfSnapGuide(isVertical: false, position: ys.guide!),
      ],
    );
  }

  /// Snaps a resized rectangle: only the edges [handle] moves are adjusted.
  Rect snapResize(
    Rect resized,
    TfCanvasHandle handle,
    Iterable<Rect> others, {
    double scale = 1,
    Size minSize = const Size(24, 24),
  }) {
    final threshold = guideThreshold / scale;
    double edge(double value, List<double> targets) {
      final hit = _nearest(value, targets, threshold);
      if (hit != null) return hit;
      final g = grid;
      return g == null ? value : (value / g).roundToDouble() * g;
    }

    final xTargets = [
      for (final o in others) ...[o.left, o.center.dx, o.right],
    ];
    final yTargets = [
      for (final o in others) ...[o.top, o.center.dy, o.bottom],
    ];
    var left = resized.left;
    var top = resized.top;
    var right = resized.right;
    var bottom = resized.bottom;
    if (handle.movesLeft) left = edge(left, xTargets);
    if (handle.movesRight) right = edge(right, xTargets);
    if (handle.movesTop) top = edge(top, yTargets);
    if (handle.movesBottom) bottom = edge(bottom, yTargets);
    if (right - left < minSize.width) {
      if (handle.movesLeft) {
        left = right - minSize.width;
      } else {
        right = left + minSize.width;
      }
    }
    if (bottom - top < minSize.height) {
      if (handle.movesTop) {
        top = bottom - minSize.height;
      } else {
        bottom = top + minSize.height;
      }
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  static double? _nearest(double value, List<double> targets, double limit) {
    double? best;
    var bestDistance = limit;
    for (final t in targets) {
      final d = (t - value).abs();
      if (d <= bestDistance) {
        bestDistance = d;
        best = t;
      }
    }
    return best;
  }

  static ({double shift, double? guide}) _axis(
    List<double> mine,
    List<double> targets,
    double threshold,
    double? grid,
  ) {
    var bestShift = 0.0;
    double? guide;
    var bestDistance = threshold;
    for (final m in mine) {
      for (final t in targets) {
        final d = (t - m).abs();
        if (d <= bestDistance) {
          bestDistance = d;
          bestShift = t - m;
          guide = t;
        }
      }
    }
    if (guide != null) return (shift: bestShift, guide: guide);
    if (grid != null) {
      // The leading edge goes to the grid.
      final snapped = (mine.first / grid).roundToDouble() * grid;
      return (shift: snapped - mine.first, guide: null);
    }
    return (shift: 0, guide: null);
  }
}
