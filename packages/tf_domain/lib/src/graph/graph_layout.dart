/// Node placement for the graph views (P7-T10, T11, T16).
///
/// * [layeredLayout]: left-to-right layers for a dependency graph. Cycles are
///   tolerated: the arcs that close one are left out of the layering (and
///   reported) so the graph still draws.
/// * [treeLayout]: a left-to-right tree for the mind map.
/// * [forceLayout]: a seeded force layout for the knowledge graph.
///
/// All are pure and deterministic: the same input (and seed) gives the same
/// positions on every run and device. Positions are the top-left corner of a
/// node's box, in scene units.
library;

import 'dart:math' as math;

import 'graph_core.dart';

/// A node position (top-left of its box).
final class LayoutSpot {
  const LayoutSpot(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is LayoutSpot && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '($x, $y)';
}

/// Positions and the size of the area they occupy.
final class GraphLayoutResult {
  const GraphLayoutResult({
    required this.spots,
    required this.width,
    required this.height,
    this.layerOf = const {},
    this.leftOut = const [],
  });

  static const GraphLayoutResult empty =
      GraphLayoutResult(spots: {}, width: 0, height: 0);

  final Map<String, LayoutSpot> spots;
  final double width;
  final double height;

  /// For a layered layout: the column of each node.
  final Map<String, int> layerOf;

  /// Arcs a layered layout ignored because they close a cycle.
  final List<GraphArc> leftOut;
}

/// Left-to-right layers: a node sits one column right of its furthest
/// predecessor, and the rows inside a column are ordered to keep arcs short
/// (barycentre sweeps, ties by id).
GraphLayoutResult layeredLayout(
  Iterable<String> nodes,
  Iterable<GraphArc> arcs, {
  double nodeWidth = 168,
  double nodeHeight = 56,
  double gapX = 72,
  double gapY = 24,
  int sweeps = 4,
}) {
  final g = GraphIndex(nodes, arcs);
  if (g.nodes.isEmpty) return GraphLayoutResult.empty;

  // Drop the arcs that close a cycle: a depth-first walk in id order, an arc
  // to a node still on the walk is a back arc.
  final back = _backArcs(g);
  final usable = [
    for (final a in g.arcs)
      if (a.from != a.to && !back.contains(a)) a,
  ];
  final dag = GraphIndex(g.nodes, usable);

  final layerOf = <String, int>{};
  for (final id in orderTopologically(dag.nodes, dag.arcs).order) {
    var layer = 0;
    for (final p in dag.predecessors[id]!) {
      final l = layerOf[p]! + 1;
      if (l > layer) layer = l;
    }
    layerOf[id] = layer;
  }

  final columnCount = layerOf.values.fold<int>(0, math.max) + 1;
  final columns = List.generate(columnCount, (_) => <String>[]);
  for (final id in dag.nodes) {
    columns[layerOf[id]!].add(id);
  }

  // Barycentre ordering. The first pass keeps id order.
  final row = <String, double>{};
  void number() {
    for (final c in columns) {
      for (var i = 0; i < c.length; i++) {
        row[c[i]] = i.toDouble();
      }
    }
  }

  number();
  void sweep(bool forward) {
    final range = forward
        ? List.generate(columnCount, (i) => i)
        : List.generate(columnCount, (i) => columnCount - 1 - i);
    for (final ci in range) {
      final col = columns[ci];
      final key = <String, double>{};
      for (final id in col) {
        final neighbours =
            forward ? dag.predecessors[id]! : dag.successors[id]!;
        if (neighbours.isEmpty) {
          key[id] = row[id]!;
        } else {
          var sum = 0.0;
          for (final n in neighbours) {
            sum += row[n]!;
          }
          key[id] = sum / neighbours.length;
        }
      }
      col.sort((a, b) {
        final c = key[a]!.compareTo(key[b]!);
        return c != 0 ? c : a.compareTo(b);
      });
      for (var i = 0; i < col.length; i++) {
        row[col[i]] = i.toDouble();
      }
    }
  }

  for (var s = 0; s < sweeps; s++) {
    sweep(s.isEven);
  }

  final tallest = columns.fold<int>(0, (m, c) => math.max(m, c.length));
  final stepY = nodeHeight + gapY;
  final spots = <String, LayoutSpot>{};
  for (var ci = 0; ci < columnCount; ci++) {
    final col = columns[ci];
    final offset = (tallest - col.length) * stepY / 2;
    for (var i = 0; i < col.length; i++) {
      spots[col[i]] = LayoutSpot(ci * (nodeWidth + gapX), offset + i * stepY);
    }
  }
  return GraphLayoutResult(
    spots: spots,
    width: columnCount * nodeWidth + (columnCount - 1) * gapX,
    height: tallest * nodeHeight + (tallest - 1) * gapY,
    layerOf: layerOf,
    leftOut: [
      for (final a in g.arcs)
        if (a.from == a.to || back.contains(a)) a,
    ],
  );
}

Set<GraphArc> _backArcs(GraphIndex g) {
  final state = <String, int>{}; // 1 = on the walk, 2 = done
  final back = <GraphArc>{};
  for (final root in g.nodes) {
    if (state.containsKey(root)) continue;
    state[root] = 1;
    final frames = <(String, int)>[(root, 0)];
    while (frames.isNotEmpty) {
      final (node, i) = frames.removeLast();
      final succ = g.successors[node]!;
      if (i < succ.length) {
        frames.add((node, i + 1));
        final next = succ[i];
        final s = state[next];
        if (s == null) {
          state[next] = 1;
          frames.add((next, 0));
        } else if (s == 1) {
          back.add(GraphArc(node, next));
        }
      } else {
        state[node] = 2;
      }
    }
  }
  return back;
}

/// A tree for the mind map, left to right: a node's column is its depth, the
/// leaves take consecutive rows and a parent sits level with the middle of its
/// children.
///
/// [children] maps a node to its ordered children. A node reached a second
/// time (a bad input with a cycle or a shared child) is drawn once, under the
/// first parent that reaches it. Nodes of [roots] not in the map are leaves.
GraphLayoutResult treeLayout(
  List<String> roots,
  Map<String, List<String>> children, {
  double nodeWidth = 168,
  double nodeHeight = 44,
  double gapX = 56,
  double gapY = 16,
}) {
  if (roots.isEmpty) return GraphLayoutResult.empty;
  final spots = <String, LayoutSpot>{};
  final depth = <String, int>{};
  final seen = <String>{};
  final yOf = <String, double>{};
  var nextRow = 0;
  final stepY = nodeHeight + gapY;
  var maxDepth = 0;

  for (final root in roots) {
    if (!seen.add(root)) continue;
    depth[root] = 0;
    // Post-order with an explicit stack: (node, index of next child).
    final kids = <String, List<String>>{};
    final frames = <(String, int)>[(root, 0)];
    while (frames.isNotEmpty) {
      final (node, i) = frames.removeLast();
      final list = kids.putIfAbsent(node, () {
        final own = <String>[];
        for (final c in children[node] ?? const <String>[]) {
          if (seen.add(c)) {
            own.add(c);
            depth[c] = depth[node]! + 1;
          }
        }
        return own;
      });
      if (i < list.length) {
        frames.add((node, i + 1));
        frames.add((list[i], 0));
      } else {
        if (list.isEmpty) {
          yOf[node] = nextRow * stepY;
          nextRow++;
        } else {
          yOf[node] = (yOf[list.first]! + yOf[list.last]!) / 2;
        }
        final d = depth[node]!;
        if (d > maxDepth) maxDepth = d;
      }
    }
  }
  for (final e in yOf.entries) {
    spots[e.key] = LayoutSpot(depth[e.key]! * (nodeWidth + gapX), e.value);
  }
  return GraphLayoutResult(
    spots: spots,
    width: (maxDepth + 1) * nodeWidth + maxDepth * gapX,
    height: nextRow * nodeHeight + (nextRow - 1) * gapY,
    layerOf: depth,
  );
}

/// A force layout (Fruchterman-Reingold) from a fixed [seed]: the same graph
/// and seed always give the same picture. [clusterOf] pulls nodes of one
/// cluster together a little so tags or folders read as groups.
///
/// The cost is quadratic in the number of nodes per round, so the number of
/// rounds drops as the graph grows; callers keep the graph under a few
/// thousand nodes (above that they draw a local sub-graph).
GraphLayoutResult forceLayout(
  Iterable<String> nodes,
  Iterable<GraphArc> arcs, {
  int seed = 1,
  double spacing = 120,
  Map<String, String> clusterOf = const {},
  int? iterations,
}) {
  final g = GraphIndex(nodes, arcs);
  final n = g.nodes.length;
  if (n == 0) return GraphLayoutResult.empty;
  final rounds = iterations ?? (n <= 150 ? 120 : (n <= 600 ? 60 : 24));
  final rnd = math.Random(seed);
  final index = {for (var i = 0; i < n; i++) g.nodes[i]: i};
  final px = List<double>.filled(n, 0);
  final py = List<double>.filled(n, 0);
  final radius = spacing * math.sqrt(n) / 2 + spacing;
  for (var i = 0; i < n; i++) {
    final angle = 2 * math.pi * i / n + rnd.nextDouble() * 0.5;
    final r = radius * (0.4 + 0.6 * rnd.nextDouble());
    px[i] = math.cos(angle) * r;
    py[i] = math.sin(angle) * r;
  }
  final edges = [
    for (final a in g.arcs)
      if (a.from != a.to) (index[a.from]!, index[a.to]!),
  ];
  final clusters = <String, List<int>>{};
  for (final id in g.nodes) {
    final c = clusterOf[id];
    if (c != null) (clusters[c] ??= []).add(index[id]!);
  }
  final clusterKeys = clusters.keys.toList()..sort();

  final k = spacing;
  var temperature = radius / 4;
  final cool = temperature / (rounds + 1);
  final dx = List<double>.filled(n, 0);
  final dy = List<double>.filled(n, 0);
  for (var round = 0; round < rounds; round++) {
    dx.fillRange(0, n, 0);
    dy.fillRange(0, n, 0);
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        var ex = px[i] - px[j];
        var ey = py[i] - py[j];
        var d2 = ex * ex + ey * ey;
        if (d2 < 0.01) {
          // Two nodes on one spot: push them apart along a fixed direction.
          ex = (i - j) * 0.1;
          ey = 0.1;
          d2 = ex * ex + ey * ey;
        }
        final f = k * k / d2; // repulsion k^2 / d, as a share of the vector
        dx[i] += ex * f;
        dy[i] += ey * f;
        dx[j] -= ex * f;
        dy[j] -= ey * f;
      }
    }
    for (final (a, b) in edges) {
      final ex = px[a] - px[b];
      final ey = py[a] - py[b];
      final d = math.sqrt(ex * ex + ey * ey);
      if (d == 0) continue;
      final f = d / k; // attraction d^2 / k, as a share of the vector
      dx[a] -= ex * f;
      dy[a] -= ey * f;
      dx[b] += ex * f;
      dy[b] += ey * f;
    }
    for (final key in clusterKeys) {
      final members = clusters[key]!;
      if (members.length < 2) continue;
      var cx = 0.0;
      var cy = 0.0;
      for (final m in members) {
        cx += px[m];
        cy += py[m];
      }
      cx /= members.length;
      cy /= members.length;
      for (final m in members) {
        dx[m] += (cx - px[m]) * 0.08;
        dy[m] += (cy - py[m]) * 0.08;
      }
    }
    for (var i = 0; i < n; i++) {
      final len = math.sqrt(dx[i] * dx[i] + dy[i] * dy[i]);
      if (len == 0) continue;
      final step = math.min(len, temperature);
      px[i] += dx[i] / len * step;
      py[i] += dy[i] / len * step;
    }
    temperature -= cool;
  }

  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = -double.infinity;
  var maxY = -double.infinity;
  for (var i = 0; i < n; i++) {
    minX = math.min(minX, px[i]);
    minY = math.min(minY, py[i]);
    maxX = math.max(maxX, px[i]);
    maxY = math.max(maxY, py[i]);
  }
  return GraphLayoutResult(
    spots: {
      for (var i = 0; i < n; i++)
        g.nodes[i]: LayoutSpot(
          _round(px[i] - minX),
          _round(py[i] - minY),
        ),
    },
    width: _round(maxX - minX),
    height: _round(maxY - minY),
  );
}

/// Rounded to a hundredth so a tiny floating point difference between
/// platforms cannot move a node by a visible amount.
double _round(double v) => (v * 100).roundToDouble() / 100;
