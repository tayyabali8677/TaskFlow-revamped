/// Directed-graph basics shared by the dependency graph, the Gantt roadmap,
/// the mind map and the knowledge graph (P7-T09, T10, T11, T16).
///
/// Everything here is pure and deterministic: nodes are string ids, ties are
/// broken by id, nothing depends on hash order, and no function recurses, so a
/// graph of thousands of nodes cannot overflow the stack. An arc that names a
/// node that is not in the node list is ignored, and a repeated arc counts
/// once, because the callers feed live rows in which either can happen after
/// a sync.
library;

/// A directed arc: [from] comes before [to].
final class GraphArc implements Comparable<GraphArc> {
  const GraphArc(this.from, this.to);

  final String from;
  final String to;

  @override
  int compareTo(GraphArc other) {
    final c = from.compareTo(other.from);
    return c != 0 ? c : to.compareTo(other.to);
  }

  @override
  bool operator ==(Object other) =>
      other is GraphArc && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => '$from->$to';
}

/// Successor and predecessor lists over the known nodes, each sorted by id,
/// with duplicates and unknown ends removed.
final class GraphIndex {
  GraphIndex._(this.nodes, this.successors, this.predecessors, this.arcs);

  factory GraphIndex(Iterable<String> nodes, Iterable<GraphArc> arcs) {
    final ids = nodes.toSet().toList()..sort();
    final known = ids.toSet();
    final succ = <String, Set<String>>{for (final id in ids) id: <String>{}};
    final pred = <String, Set<String>>{for (final id in ids) id: <String>{}};
    for (final a in arcs) {
      if (known.contains(a.from) && known.contains(a.to)) {
        succ[a.from]!.add(a.to);
        pred[a.to]!.add(a.from);
      }
    }
    List<String> sorted(Set<String> s) => s.toList()..sort();
    final arcList = <GraphArc>[
      for (final id in ids)
        for (final t in sorted(succ[id]!)) GraphArc(id, t),
    ];
    return GraphIndex._(
      ids,
      {for (final id in ids) id: sorted(succ[id]!)},
      {for (final id in ids) id: sorted(pred[id]!)},
      arcList,
    );
  }

  /// Every node id, sorted.
  final List<String> nodes;
  final Map<String, List<String>> successors;
  final Map<String, List<String>> predecessors;

  /// Every distinct arc between known nodes, sorted.
  final List<GraphArc> arcs;
}

/// The outcome of [orderTopologically].
final class GraphOrdering {
  const GraphOrdering({required this.order, required this.cycles});

  /// The nodes that could be ordered, every node after all its predecessors.
  /// Among nodes that are ready at the same time the smaller id comes first,
  /// so the order is the same on every device. A node on a cycle, or only
  /// reachable through one, is not in the list.
  final List<String> order;

  /// Each cycle as a group of node ids (sorted): a strongly connected group
  /// of two or more nodes, or one node with an arc to itself. Sorted by first
  /// id.
  final List<List<String>> cycles;

  bool get hasCycle => cycles.isNotEmpty;

  /// The nodes that are on a cycle.
  Set<String> get cycleNodes => {for (final c in cycles) ...c};
}

/// Orders [nodes] so that every arc points forward, and reports cycles instead
/// of failing: the caller shows them as a warning.
GraphOrdering orderTopologically(
  Iterable<String> nodes,
  Iterable<GraphArc> arcs,
) {
  final g = GraphIndex(nodes, arcs);
  return _orderIndexed(g);
}

GraphOrdering _orderIndexed(GraphIndex g) {
  final indegree = <String, int>{
    for (final id in g.nodes) id: g.predecessors[id]!.length,
  };
  // A sorted ready list, kept sorted by insertion: small graphs per project
  // make a binary-search insert cheap, and it keeps the order stable.
  final ready = <String>[
    for (final id in g.nodes)
      if (indegree[id] == 0) id,
  ];
  final order = <String>[];
  var head = 0;
  while (head < ready.length) {
    final id = ready[head++];
    order.add(id);
    for (final next in g.successors[id]!) {
      final left = indegree[next]! - 1;
      indegree[next] = left;
      if (left == 0) _insertSorted(ready, head, next);
    }
  }
  return GraphOrdering(order: order, cycles: _cyclesOf(g));
}

void _insertSorted(List<String> list, int from, String value) {
  var lo = from;
  var hi = list.length;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    if (list[mid].compareTo(value) < 0) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  list.insert(lo, value);
}

/// The cycles of the graph (see [GraphOrdering.cycles]).
List<List<String>> detectCycles(
  Iterable<String> nodes,
  Iterable<GraphArc> arcs,
) =>
    _cyclesOf(GraphIndex(nodes, arcs));

/// Tarjan's strongly connected components, iterative.
List<List<String>> _cyclesOf(GraphIndex g) {
  final index = <String, int>{};
  final low = <String, int>{};
  final onStack = <String>{};
  final stack = <String>[];
  final out = <List<String>>[];
  var counter = 0;

  for (final root in g.nodes) {
    if (index.containsKey(root)) continue;
    // Frames of the explicit call stack: node and the next successor to try.
    final frames = <(String, int)>[(root, 0)];
    index[root] = low[root] = counter++;
    stack.add(root);
    onStack.add(root);
    while (frames.isNotEmpty) {
      final (node, i) = frames.removeLast();
      final succ = g.successors[node]!;
      if (i < succ.length) {
        frames.add((node, i + 1));
        final next = succ[i];
        if (!index.containsKey(next)) {
          index[next] = low[next] = counter++;
          stack.add(next);
          onStack.add(next);
          frames.add((next, 0));
        } else if (onStack.contains(next)) {
          low[node] = _min(low[node]!, index[next]!);
        }
      } else {
        if (low[node] == index[node]) {
          final group = <String>[];
          String top;
          do {
            top = stack.removeLast();
            onStack.remove(top);
            group.add(top);
          } while (top != node);
          final selfLoop =
              group.length == 1 && g.successors[node]!.contains(node);
          if (group.length > 1 || selfLoop) out.add(group..sort());
        }
        if (frames.isNotEmpty) {
          final parent = frames.last.$1;
          low[parent] = _min(low[parent]!, low[node]!);
        }
      }
    }
  }
  out.sort((a, b) => a.first.compareTo(b.first));
  return out;
}

int _min(int a, int b) => a < b ? a : b;

/// Whether adding [from] -> [to] to [arcs] would make a cycle: true when
/// [to] already reaches [from], or the two are the same node.
bool arcClosesCycle(
  Iterable<GraphArc> arcs,
  String from,
  String to,
) {
  if (from == to) return true;
  final succ = <String, List<String>>{};
  for (final a in arcs) {
    (succ[a.from] ??= []).add(a.to);
  }
  final seen = <String>{to};
  final queue = <String>[to];
  while (queue.isNotEmpty) {
    final node = queue.removeLast();
    if (node == from) return true;
    for (final next in succ[node] ?? const <String>[]) {
      if (seen.add(next)) queue.add(next);
    }
  }
  return false;
}

/// Every node reachable from [start] by following arcs (not [start] itself,
/// unless a cycle leads back to it).
Set<String> reachableFrom(
  Iterable<GraphArc> arcs,
  String start,
) {
  final succ = <String, List<String>>{};
  for (final a in arcs) {
    (succ[a.from] ??= []).add(a.to);
  }
  final seen = <String>{};
  final queue = <String>[start];
  while (queue.isNotEmpty) {
    final node = queue.removeLast();
    for (final next in succ[node] ?? const <String>[]) {
      if (seen.add(next)) queue.add(next);
    }
  }
  return seen;
}

/// The connected pieces of the graph around [center] up to [depth] steps,
/// following arcs in both directions: the "local sub-graph" a very large graph
/// falls back to. Includes [center]. Sorted by id.
List<String> neighbourhood(
  Iterable<GraphArc> arcs,
  String center, {
  int depth = 1,
}) {
  final adj = <String, List<String>>{};
  for (final a in arcs) {
    (adj[a.from] ??= []).add(a.to);
    (adj[a.to] ??= []).add(a.from);
  }
  final seen = <String>{center};
  var frontier = <String>[center];
  for (var d = 0; d < depth && frontier.isNotEmpty; d++) {
    final next = <String>[];
    for (final node in frontier) {
      for (final n in adj[node] ?? const <String>[]) {
        if (seen.add(n)) next.add(n);
      }
    }
    frontier = next;
  }
  return seen.toList()..sort();
}
