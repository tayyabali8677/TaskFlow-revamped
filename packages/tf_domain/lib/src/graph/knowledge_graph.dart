/// The derived graph behind the knowledge graph screen (P7-T16).
///
/// Nodes are notes and the tasks they are linked to. Edges come from four
/// rules, the first two from the data and the last two from the old app's
/// graph (`notes/KnowledgeGraph.tsx`):
///
/// * a note links to another note (`[[wiki link]]`),
/// * a note is linked to a task,
/// * two notes share a tag,
/// * two notes are linked to the same task.
///
/// Nothing is stored: the graph is rebuilt from the rows each time. The
/// builder is pure and deterministic (ids are sorted, nothing depends on hash
/// order) and never fails on odd data: a link to a note that is not in the
/// input, a duplicate link or a self link is ignored.
library;

import 'graph_core.dart';

enum KnowledgeNodeKind { note, task }

enum KnowledgeEdgeKind {
  /// Note to note, from the body of the first.
  link,

  /// Note to task, made on purpose.
  taskLink,

  /// Two notes with a tag in common.
  sharedTag,

  /// Two notes about the same task.
  sharedTask,
}

/// How the nodes are grouped for colour and for pulling together.
enum KnowledgeCluster { none, tag, folder }

final class KnowledgeNoteInput {
  const KnowledgeNoteInput({
    required this.id,
    required this.title,
    this.folderId,
    this.tagIds = const {},
    this.taskIds = const {},
  });

  final String id;
  final String title;
  final String? folderId;
  final Set<String> tagIds;

  /// Tasks this note is linked to.
  final Set<String> taskIds;
}

final class KnowledgeTaskInput {
  const KnowledgeTaskInput({required this.id, required this.title});

  final String id;
  final String title;
}

final class KnowledgeNode {
  const KnowledgeNode({
    required this.id,
    required this.refId,
    required this.kind,
    required this.title,
    this.cluster,
  });

  /// `n:<note id>` or `t:<task id>`: a note and a task can never collide.
  final String id;

  /// The id of the note or task.
  final String refId;
  final KnowledgeNodeKind kind;
  final String title;

  /// The group this node belongs to, per [KnowledgeCluster]; null for none.
  final String? cluster;
}

final class KnowledgeEdge implements Comparable<KnowledgeEdge> {
  const KnowledgeEdge(this.from, this.to, this.kind);

  final String from;
  final String to;
  final KnowledgeEdgeKind kind;

  GraphArc get arc => GraphArc(from, to);

  @override
  int compareTo(KnowledgeEdge other) {
    final c = from.compareTo(other.from);
    if (c != 0) return c;
    final d = to.compareTo(other.to);
    return d != 0 ? d : kind.index.compareTo(other.kind.index);
  }

  @override
  bool operator ==(Object other) =>
      other is KnowledgeEdge &&
      other.from == from &&
      other.to == to &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(from, to, kind);
}

final class KnowledgeGraph {
  const KnowledgeGraph({required this.nodes, required this.edges});

  static const KnowledgeGraph empty = KnowledgeGraph(nodes: [], edges: []);

  /// Sorted by id.
  final List<KnowledgeNode> nodes;

  /// Sorted, without duplicates.
  final List<KnowledgeEdge> edges;

  List<GraphArc> get arcs => [for (final e in edges) e.arc];

  KnowledgeNode? node(String id) {
    for (final n in nodes) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// The ids joined to [id] by an edge, either way, sorted.
  List<String> neighboursOf(String id) {
    final out = <String>{};
    for (final e in edges) {
      if (e.from == id) out.add(e.to);
      if (e.to == id) out.add(e.from);
    }
    return out.toList()..sort();
  }

  /// Nodes with no edge at all.
  List<String> get orphans {
    final linked = <String>{
      for (final e in edges) ...[e.from, e.to]
    };
    return [
      for (final n in nodes)
        if (!linked.contains(n.id)) n.id,
    ];
  }
}

String noteNodeId(String noteId) => 'n:$noteId';
String taskNodeId(String taskId) => 't:$taskId';

/// Above this many members, a tag (or a task) joins its notes in a chain
/// rather than every pair, so one popular tag cannot make a thousand edges.
const int knowledgeCliqueLimit = 8;

/// Builds the graph. [noteLinks] runs note id to note id. Tasks appear only
/// when a note is linked to them, unless [includeUnlinkedTasks].
KnowledgeGraph buildKnowledgeGraph({
  required Iterable<KnowledgeNoteInput> notes,
  Iterable<KnowledgeTaskInput> tasks = const [],
  Iterable<GraphArc> noteLinks = const [],
  KnowledgeCluster cluster = KnowledgeCluster.none,
  bool includeUnlinkedTasks = false,
}) {
  final noteById = <String, KnowledgeNoteInput>{};
  for (final n in notes) {
    noteById.putIfAbsent(n.id, () => n);
  }
  final taskById = <String, KnowledgeTaskInput>{};
  for (final t in tasks) {
    taskById.putIfAbsent(t.id, () => t);
  }
  final noteIds = noteById.keys.toList()..sort();

  final edges = <KnowledgeEdge>{};
  final usedTasks = <String>{};

  for (final l in noteLinks) {
    if (l.from == l.to) continue;
    if (noteById.containsKey(l.from) && noteById.containsKey(l.to)) {
      edges.add(KnowledgeEdge(
          noteNodeId(l.from), noteNodeId(l.to), KnowledgeEdgeKind.link));
    }
  }

  final byTask = <String, List<String>>{};
  final byTag = <String, List<String>>{};
  for (final id in noteIds) {
    final note = noteById[id]!;
    for (final t in note.taskIds) {
      if (!taskById.containsKey(t)) continue;
      usedTasks.add(t);
      edges.add(KnowledgeEdge(
          noteNodeId(id), taskNodeId(t), KnowledgeEdgeKind.taskLink));
      (byTask[t] ??= []).add(id);
    }
    for (final tag in note.tagIds) {
      (byTag[tag] ??= []).add(id);
    }
  }

  void group(Map<String, List<String>> groups, KnowledgeEdgeKind kind) {
    for (final key in (groups.keys.toList()..sort())) {
      final members = groups[key]!; // already sorted: noteIds is sorted
      if (members.length < 2) continue;
      if (members.length <= knowledgeCliqueLimit) {
        for (var i = 0; i < members.length; i++) {
          for (var j = i + 1; j < members.length; j++) {
            edges.add(KnowledgeEdge(
                noteNodeId(members[i]), noteNodeId(members[j]), kind));
          }
        }
      } else {
        for (var i = 0; i + 1 < members.length; i++) {
          edges.add(KnowledgeEdge(
              noteNodeId(members[i]), noteNodeId(members[i + 1]), kind));
        }
      }
    }
  }

  group(byTag, KnowledgeEdgeKind.sharedTag);
  group(byTask, KnowledgeEdgeKind.sharedTask);

  String? clusterOfNote(KnowledgeNoteInput n) => switch (cluster) {
        KnowledgeCluster.none => null,
        KnowledgeCluster.tag =>
          n.tagIds.isEmpty ? null : (n.tagIds.toList()..sort()).first,
        KnowledgeCluster.folder => n.folderId,
      };

  final nodes = <KnowledgeNode>[
    for (final id in noteIds)
      KnowledgeNode(
        id: noteNodeId(id),
        refId: id,
        kind: KnowledgeNodeKind.note,
        title: noteById[id]!.title,
        cluster: clusterOfNote(noteById[id]!),
      ),
    for (final id in (taskById.keys.toList()..sort()))
      if (includeUnlinkedTasks || usedTasks.contains(id))
        KnowledgeNode(
          id: taskNodeId(id),
          refId: id,
          kind: KnowledgeNodeKind.task,
          title: taskById[id]!.title,
        ),
  ]..sort((a, b) => a.id.compareTo(b.id));

  return KnowledgeGraph(nodes: nodes, edges: edges.toList()..sort());
}

/// The graph restricted to [keep] and the edges between them.
KnowledgeGraph subgraphOf(KnowledgeGraph graph, Set<String> keep) =>
    KnowledgeGraph(
      nodes: [
        for (final n in graph.nodes)
          if (keep.contains(n.id)) n,
      ],
      edges: [
        for (final e in graph.edges)
          if (keep.contains(e.from) && keep.contains(e.to)) e,
      ],
    );
