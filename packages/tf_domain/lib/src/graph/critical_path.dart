/// Critical path method over task dependencies (P7-T11, P7-T09).
///
/// Durations are whole days. An arc says "predecessor -> successor": the
/// successor cannot start before the predecessor finishes. A `blocked_by`
/// relation (task, blocker) is the arc `blocker -> task`.
///
/// The schedule is computed in days from day zero of the chain, not from
/// calendar dates; the caller maps day numbers onto dates if it wants to.
library;

import 'graph_core.dart';

/// One piece of work with a length in days.
final class CpmActivity {
  const CpmActivity(this.id, this.durationDays)
      : assert(durationDays >= 0, 'a duration cannot be negative');

  final String id;
  final int durationDays;
}

/// The result of [computeCriticalPath].
final class CpmSchedule {
  const CpmSchedule({
    required this.earliestStart,
    required this.earliestFinish,
    required this.latestStart,
    required this.latestFinish,
    required this.slack,
    required this.critical,
    required this.chain,
    required this.lengthDays,
    required this.unscheduled,
  });

  static const CpmSchedule empty = CpmSchedule(
    earliestStart: {},
    earliestFinish: {},
    latestStart: {},
    latestFinish: {},
    slack: {},
    critical: {},
    chain: [],
    lengthDays: 0,
    unscheduled: {},
  );

  final Map<String, int> earliestStart;
  final Map<String, int> earliestFinish;
  final Map<String, int> latestStart;
  final Map<String, int> latestFinish;

  /// Days an activity can slip without moving the end of the work.
  final Map<String, int> slack;

  /// Every activity with no slack, on the longest chain or one that ties it.
  final Set<String> critical;

  /// One longest chain, first to last (the lowest ids win ties).
  final List<String> chain;

  /// The length of the longest chain in days.
  final int lengthDays;

  /// Activities left out because they sit on a cycle or depend on one.
  final Set<String> unscheduled;

  bool isCritical(String id) => critical.contains(id);
}

/// Computes the schedule of [activities] under [arcs] (predecessor to
/// successor). Cycles do not throw: the activities on them, and everything
/// after them, are reported in [CpmSchedule.unscheduled] and the rest is
/// scheduled normally.
CpmSchedule computeCriticalPath(
  Iterable<CpmActivity> activities,
  Iterable<GraphArc> arcs,
) {
  final duration = <String, int>{};
  for (final a in activities) {
    duration[a.id] = a.durationDays < 0 ? 0 : a.durationDays;
  }
  if (duration.isEmpty) return CpmSchedule.empty;
  final g = GraphIndex(duration.keys, arcs);
  final ordering = orderTopologically(g.nodes, g.arcs);
  final order = ordering.order;
  final scheduled = order.toSet();

  final es = <String, int>{};
  final ef = <String, int>{};
  var length = 0;
  for (final id in order) {
    var start = 0;
    for (final p in g.predecessors[id]!) {
      if (!scheduled.contains(p)) continue;
      final f = ef[p]!;
      if (f > start) start = f;
    }
    es[id] = start;
    ef[id] = start + duration[id]!;
    if (ef[id]! > length) length = ef[id]!;
  }

  final ls = <String, int>{};
  final lf = <String, int>{};
  for (final id in order.reversed) {
    var finish = length;
    for (final s in g.successors[id]!) {
      if (!scheduled.contains(s)) continue;
      final v = ls[s]!;
      if (v < finish) finish = v;
    }
    lf[id] = finish;
    ls[id] = finish - duration[id]!;
  }

  final slack = <String, int>{
    for (final id in order) id: ls[id]! - es[id]!,
  };
  final critical = <String>{
    for (final id in order)
      if (slack[id] == 0) id,
  };

  // One chain: start at a critical activity that begins at day zero, and
  // follow critical successors that start exactly when it finishes.
  final chain = <String>[];
  String? current;
  for (final id in order) {
    if (critical.contains(id) && es[id] == 0) {
      current = id;
      break;
    }
  }
  while (current != null) {
    chain.add(current);
    String? next;
    for (final s in g.successors[current]!) {
      if (critical.contains(s) && es[s] == ef[current]) {
        next = s;
        break;
      }
    }
    current = next;
  }

  return CpmSchedule(
    earliestStart: es,
    earliestFinish: ef,
    latestStart: ls,
    latestFinish: lf,
    slack: slack,
    critical: critical,
    chain: chain,
    lengthDays: length,
    unscheduled: {
      for (final id in g.nodes)
        if (!scheduled.contains(id)) id,
    },
  );
}

/// How many whole days a task takes for the schedule: from its start to its
/// due date inclusive when both are known, else the estimate in working days
/// (480 minutes each, at least one), else one day.
int taskDurationDays({
  int? startEpochDay,
  int? dueEpochDay,
  int? estimateMinutes,
}) {
  if (startEpochDay != null && dueEpochDay != null) {
    final d = dueEpochDay - startEpochDay + 1;
    return d < 1 ? 1 : d;
  }
  if (estimateMinutes != null && estimateMinutes > 0) {
    final d = (estimateMinutes + 479) ~/ 480;
    return d < 1 ? 1 : d;
  }
  return 1;
}
