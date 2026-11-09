/// What the knowledge graph screen shows, worked out from the snapshot: the
/// graph by the four rules, the filters, the search, the local sub-graph for a
/// very large graph, and the layout. No widgets.
library;

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// Above this many nodes the screen draws only the neighbourhood of one node.
const int knowledgeNodeCap = 2000;

/// The seed of the layout: the same data always draws the same picture.
const int knowledgeSeed = 7;

@immutable
final class KnowledgeView {
  const KnowledgeView({
    required this.graph,
    required this.shown,
    required this.layout,
    required this.total,
    required this.local,
    required this.center,
  });

  static const KnowledgeView empty = KnowledgeView(
    graph: KnowledgeGraph.empty,
    shown: KnowledgeGraph.empty,
    layout: GraphLayoutResult.empty,
    total: 0,
    local: false,
    center: null,
  );

  /// The whole graph, before filters.
  final KnowledgeGraph graph;

  /// What is drawn.
  final KnowledgeGraph shown;
  final GraphLayoutResult layout;

  /// Nodes in the whole graph.
  final int total;

  /// Whether only a neighbourhood is drawn (by choice or because of the cap).
  final bool local;

  /// The node a local view is around.
  final String? center;
}

/// Builds the graph from [snapshot].
KnowledgeGraph graphOfSnapshot(
  NoteGraphSnapshot snapshot, {
  KnowledgeCluster cluster = KnowledgeCluster.none,
}) =>
    buildKnowledgeGraph(
      notes: [
        for (final n in snapshot.notes)
          KnowledgeNoteInput(
            id: n.id,
            title: n.title,
            folderId: n.folderId,
            tagIds: n.tagIds,
            taskIds: n.taskIds,
          ),
      ],
      tasks: [
        for (final t in snapshot.tasks)
          KnowledgeTaskInput(id: t.id, title: t.title),
      ],
      noteLinks: [
        for (final l in snapshot.noteLinks) GraphArc(l.from, l.to),
      ],
      cluster: cluster,
    );

/// The node with the most links (ties: lowest id), where a too-large graph
/// starts. Null for an empty graph.
String? busiestNode(KnowledgeGraph g) {
  final degree = <String, int>{};
  for (final e in g.edges) {
    degree[e.from] = (degree[e.from] ?? 0) + 1;
    degree[e.to] = (degree[e.to] ?? 0) + 1;
  }
  String? best;
  var bestDegree = -1;
  for (final n in g.nodes) {
    final d = degree[n.id] ?? 0;
    if (d > bestDegree) {
      best = n.id;
      bestDegree = d;
    }
  }
  return best;
}

/// Nodes whose title contains [query] (case-insensitive), in id order.
List<String> searchNodes(KnowledgeGraph g, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  return [
    for (final n in g.nodes)
      if (n.title.toLowerCase().contains(q)) n.id,
  ];
}

/// The view: filters applied, then a neighbourhood if [center] is set or the
/// graph is over the cap, then the layout.
KnowledgeView buildKnowledgeView(
  KnowledgeGraph graph, {
  bool showNotes = true,
  bool showTasks = true,
  String? center,
  int depth = 1,
}) {
  final total = graph.nodes.length;
  var shown = subgraphOf(graph, {
    for (final n in graph.nodes)
      if (n.kind == KnowledgeNodeKind.note ? showNotes : showTasks) n.id,
  });
  var local = false;
  var around = center;
  if (around != null && shown.node(around) == null) around = null;
  if (around == null && shown.nodes.length > knowledgeNodeCap) {
    around = busiestNode(shown);
  }
  if (around != null) {
    local = true;
    shown = subgraphOf(
      shown,
      neighbourhood(shown.arcs, around, depth: depth).toSet(),
    );
  }
  final clusters = {
    for (final n in shown.nodes)
      if (n.cluster != null) n.id: n.cluster!,
  };
  final layout = forceLayout(
    [for (final n in shown.nodes) n.id],
    shown.arcs,
    seed: knowledgeSeed,
    spacing: 140,
    clusterOf: clusters,
  );
  return KnowledgeView(
    graph: graph,
    shown: shown,
    layout: layout,
    total: total,
    local: local,
    center: around,
  );
}
