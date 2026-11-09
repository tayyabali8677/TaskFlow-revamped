/// The dependency graph (S-32) worked out from rows: nodes, arcs, layers,
/// cycles and the critical path. No widgets.
///
/// An arc runs blocker -> blocked (left to right on screen). A cycle is never
/// drawn as a broken graph: its tasks are listed in [DependencyModel.cycles]
/// (the warning panel) and marked on the nodes, and the layout leaves the
/// closing arcs out.
library;

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

@immutable
final class DependencyNode {
  const DependencyNode({
    required this.id,
    required this.title,
    required this.status,
    required this.critical,
    required this.cyclic,
    required this.blockedByCount,
    required this.blocksCount,
    required this.slackDays,
  });

  final String id;
  final String title;
  final TaskStatus status;
  final bool critical;
  final bool cyclic;
  final int blockedByCount;
  final int blocksCount;

  /// Days it can slip without moving the end, or null on a cycle.
  final int? slackDays;
}

@immutable
final class DependencyModel {
  const DependencyModel({
    required this.nodes,
    required this.arcs,
    required this.layout,
    required this.cycles,
    required this.criticalChain,
    required this.lengthDays,
  });

  static const DependencyModel empty = DependencyModel(
    nodes: {},
    arcs: [],
    layout: GraphLayoutResult.empty,
    cycles: [],
    criticalChain: [],
    lengthDays: 0,
  );

  final Map<String, DependencyNode> nodes;

  /// blocker -> blocked.
  final List<GraphArc> arcs;
  final GraphLayoutResult layout;

  /// Each cycle as task ids, sorted.
  final List<List<String>> cycles;

  /// One longest chain, first to last.
  final List<String> criticalChain;
  final int lengthDays;

  bool get hasArcs => arcs.isNotEmpty;

  List<String> blockersOf(String id) => [
        for (final a in arcs)
          if (a.to == id) a.from
      ]..sort();

  List<String> blockedBy(String id) => [
        for (final a in arcs)
          if (a.from == id) a.to
      ]..sort();
}

/// Builds the model from the project's [tasks] and the (blocked, blocker)
/// pairs in [edges]. Only tasks that take part in a dependency are nodes
/// unless [includeAll].
DependencyModel buildDependencyModel({
  required Iterable<TaskRow> tasks,
  required Iterable<({String from, String to})> edges,
  bool includeAll = false,
}) {
  final byId = {for (final t in tasks) t.id: t};
  final arcs = <GraphArc>{
    for (final e in edges)
      if (byId.containsKey(e.from) && byId.containsKey(e.to) && e.from != e.to)
        GraphArc(e.to, e.from),
  }.toList()
    ..sort();
  final linked = {
    for (final a in arcs) ...[a.from, a.to]
  };
  final ids = [
    for (final t in byId.values)
      if (includeAll || linked.contains(t.id)) t.id,
  ]..sort();
  if (ids.isEmpty) return DependencyModel.empty;

  final ordering = orderTopologically(ids, arcs);
  final schedule = computeCriticalPath(
    [
      for (final id in ids)
        CpmActivity(
          id,
          taskDurationDays(
            startEpochDay: byId[id]!.startDate?.epochDay,
            dueEpochDay: byId[id]!.dueDate?.epochDay,
            estimateMinutes: byId[id]!.estimateMinutes,
          ),
        ),
    ],
    arcs,
  );
  final cyclic = ordering.cycleNodes;
  final nodes = <String, DependencyNode>{
    for (final id in ids)
      id: DependencyNode(
        id: id,
        title: byId[id]!.title,
        status: byId[id]!.status,
        critical: linked.contains(id) && schedule.critical.contains(id),
        cyclic: cyclic.contains(id),
        blockedByCount: arcs.where((a) => a.to == id).length,
        blocksCount: arcs.where((a) => a.from == id).length,
        slackDays: schedule.slack[id],
      ),
  };
  return DependencyModel(
    nodes: nodes,
    arcs: arcs,
    layout: layeredLayout(
      ids,
      arcs,
      nodeWidth: 184,
      nodeHeight: 60,
      gapX: 80,
      gapY: 24,
    ),
    cycles: ordering.cycles,
    criticalChain: schedule.chain,
    lengthDays: schedule.lengthDays,
  );
}
