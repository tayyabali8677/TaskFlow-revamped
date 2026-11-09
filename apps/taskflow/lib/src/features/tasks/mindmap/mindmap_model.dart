/// The tree behind the mind map (S-07 mode 4), built from rows: no widgets.
///
/// ```
/// all tasks ─┬─ project ─┬─ task ─┬─ child task (parent_of)
///            │           │        └─ checklist item
///            └─ no project
/// ```
///
/// A task is a child of another when a `parent_of` relation says so and the
/// parent is in the list. A task whose parent is not shown (filtered out,
/// closed) is a top-level task, never lost. A task reached twice keeps its
/// first parent; a cycle in the relations (which the repository refuses, but
/// two devices can make) breaks at its lowest id so every task still shows
/// once.
library;

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

enum MindKind { root, project, task, checklist }

@immutable
final class MindNode {
  const MindNode({
    required this.id,
    required this.kind,
    required this.title,
    required this.depth,
    this.refId,
    this.status,
    this.done = false,
    this.childCount = 0,
    this.collapsed = false,
  });

  /// `root`, `p:<id>`, `p:none`, `t:<id>` or `c:<id>`.
  final String id;
  final MindKind kind;
  final String title;
  final int depth;

  /// The task, project or checklist item id.
  final String? refId;
  final TaskStatus? status;

  /// For a checklist item: ticked.
  final bool done;

  /// Children this node has, shown or not.
  final int childCount;
  final bool collapsed;

  bool get isTask => kind == MindKind.task;
}

@immutable
final class MindMapModel {
  const MindMapModel({
    required this.nodes,
    required this.children,
    required this.parentOf,
    required this.layout,
  });

  static const MindMapModel empty = MindMapModel(
    nodes: {},
    children: {},
    parentOf: {},
    layout: GraphLayoutResult.empty,
  );

  /// Every shown node by id.
  final Map<String, MindNode> nodes;

  /// Shown children of a node, in order.
  final Map<String, List<String>> children;

  /// The shown parent of a node (the root has none).
  final Map<String, String> parentOf;
  final GraphLayoutResult layout;

  int get nodeCount => nodes.length;

  /// The task ids below [taskNodeId] (any depth), for refusing a move into the
  /// task's own subtree.
  Set<String> descendantsOf(String nodeId) {
    final out = <String>{};
    final stack = [...?children[nodeId]];
    while (stack.isNotEmpty) {
      final n = stack.removeLast();
      if (out.add(n)) stack.addAll(children[n] ?? const []);
    }
    return out;
  }
}

String taskMindId(String taskId) => 't:$taskId';
String projectMindId(String? projectId) => 'p:${projectId ?? 'none'}';
String checklistMindId(String itemId) => 'c:$itemId';

/// Builds the tree and its layout.
///
/// [parentEdges] are (parent, child) task pairs. [checklists] holds the
/// checklist items of the tasks that were asked for (a collapsed task's items
/// are not needed). [collapsed] holds node ids.
MindMapModel buildMindMap({
  required Iterable<TaskRow> tasks,
  required Iterable<({String from, String to})> parentEdges,
  required String rootLabel,
  required String noProjectLabel,
  Map<String, String> projectNames = const {},
  Map<String, List<SubtaskRow>> checklists = const {},
  Set<String> collapsed = const {},
  bool groupByProject = true,
}) {
  final byId = {for (final t in tasks) t.id: t};
  if (byId.isEmpty) return MindMapModel.empty;

  // Parent of each task among the shown ones: the lowest parent id wins.
  final parent = <String, String>{};
  for (final e in parentEdges) {
    if (e.from == e.to) continue;
    if (!byId.containsKey(e.from) || !byId.containsKey(e.to)) continue;
    final old = parent[e.to];
    if (old == null || e.from.compareTo(old) < 0) parent[e.to] = e.from;
  }
  // Break cycles: walk up from each task; on a loop the lowest id on it loses
  // its parent and becomes a top-level task.
  for (final id in byId.keys.toList()..sort()) {
    final seen = <String>[];
    var cur = id;
    while (parent.containsKey(cur) && !seen.contains(cur)) {
      seen.add(cur);
      cur = parent[cur]!;
    }
    if (seen.contains(cur) && parent.containsKey(cur)) {
      final loop = seen.sublist(seen.indexOf(cur))..sort();
      parent.remove(loop.first);
    }
  }

  int byOrder(TaskRow a, TaskRow b) {
    final p = a.position.compareTo(b.position);
    if (p != 0) return p;
    final t = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return t != 0 ? t : a.id.compareTo(b.id);
  }

  final kids = <String, List<TaskRow>>{};
  final tops = <TaskRow>[];
  for (final t in byId.values) {
    final p = parent[t.id];
    if (p == null) {
      tops.add(t);
    } else {
      (kids[p] ??= []).add(t);
    }
  }
  tops.sort(byOrder);
  for (final l in kids.values) {
    l.sort(byOrder);
  }

  final nodes = <String, MindNode>{};
  final children = <String, List<String>>{};
  final parentOf = <String, String>{};

  void link(String from, String to) {
    (children[from] ??= []).add(to);
    parentOf[to] = from;
  }

  void addTask(TaskRow t, String under, int depth) {
    // Iterative: a long chain of parents must not overflow the stack.
    final stack = <(TaskRow, String, int)>[(t, under, depth)];
    while (stack.isNotEmpty) {
      final (task, up, d) = stack.removeLast();
      final id = taskMindId(task.id);
      final items = checklists[task.id] ?? const <SubtaskRow>[];
      final sub = kids[task.id] ?? const <TaskRow>[];
      final isCollapsed = collapsed.contains(id);
      nodes[id] = MindNode(
        id: id,
        kind: MindKind.task,
        title: task.title,
        depth: d,
        refId: task.id,
        status: task.status,
        childCount: sub.length + items.length,
        collapsed: isCollapsed && (sub.isNotEmpty || items.isNotEmpty),
      );
      link(up, id);
      if (isCollapsed) continue;
      for (final item in items) {
        final cid = checklistMindId(item.id);
        nodes[cid] = MindNode(
          id: cid,
          kind: MindKind.checklist,
          title: item.title,
          depth: d + 1,
          refId: item.id,
          done: item.done,
        );
        link(id, cid);
      }
      for (final child in sub.reversed) {
        stack.add((child, id, d + 1));
      }
    }
  }

  const rootId = 'root';
  nodes[rootId] = MindNode(
    id: rootId,
    kind: MindKind.root,
    title: rootLabel,
    depth: 0,
    childCount: tops.length,
    collapsed: collapsed.contains(rootId),
  );

  if (!collapsed.contains(rootId)) {
    if (groupByProject) {
      final groups = <String?, List<TaskRow>>{};
      for (final t in tops) {
        (groups[t.projectId] ??= []).add(t);
      }
      final keys = groups.keys.toList()
        ..sort((a, b) {
          if (a == null) return 1;
          if (b == null) return -1;
          final c = (projectNames[a] ?? a)
              .toLowerCase()
              .compareTo((projectNames[b] ?? b).toLowerCase());
          return c != 0 ? c : a.compareTo(b);
        });
      for (final key in keys) {
        final pid = projectMindId(key);
        final isCollapsed = collapsed.contains(pid);
        nodes[pid] = MindNode(
          id: pid,
          kind: MindKind.project,
          title: key == null ? noProjectLabel : (projectNames[key] ?? key),
          depth: 1,
          refId: key,
          childCount: groups[key]!.length,
          collapsed: isCollapsed,
        );
        link(rootId, pid);
        if (isCollapsed) continue;
        for (final t in groups[key]!) {
          addTask(t, pid, 2);
        }
      }
    } else {
      for (final t in tops) {
        addTask(t, rootId, 1);
      }
    }
  }

  final layout = treeLayout(
    const [rootId],
    children,
    nodeWidth: 176,
    nodeHeight: 44,
    gapX: 48,
    gapY: 12,
  );
  return MindMapModel(
    nodes: nodes,
    children: children,
    parentOf: parentOf,
    layout: layout,
  );
}
