/// What the Gantt draws, worked out from rows: no widgets, no providers.
///
/// One model feeds the Timeline mode of the Tasks screen (a flat list of
/// dated tasks) and the roadmap (S-33: grouped by project or area, with
/// collapsible groups).
library;

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// How the roadmap groups its rows.
enum GanttGrouping {
  none,
  project,
  area;

  static GanttGrouping? fromName(String? name) {
    for (final g in values) {
      if (g.name == name) return g;
    }
    return null;
  }
}

/// A bar.
@immutable
final class GanttBar {
  const GanttBar({
    required this.id,
    required this.title,
    required this.span,
    required this.status,
    required this.progress,
    required this.hlc,
    this.projectId,
  });

  final String id;
  final String title;
  final TimelineSpan span;
  final TaskStatus status;

  /// 0..1: the fill of the bar. A completed task is full.
  final double progress;

  /// The task's `hlc` as drawn: a write that moves the bar passes it back so a
  /// task edited elsewhere in the meantime is never overwritten.
  final String hlc;
  final String? projectId;

  /// The same bar with the `hlc` it was drawn with when a gesture began.
  GanttBar withHlc(String value) => GanttBar(
        id: id,
        title: title,
        span: span,
        status: status,
        progress: progress,
        hlc: value,
        projectId: projectId,
      );
}

/// A line of the chart: a group heading or a task.
@immutable
sealed class GanttRow {
  const GanttRow();
}

final class GanttGroupRow extends GanttRow {
  const GanttGroupRow({
    required this.key,
    required this.label,
    required this.count,
    required this.collapsed,
    this.isUnassigned = false,
  });

  /// Stable id used for the collapse state (`p:<id>`, `a:<id>`, `none`).
  final String key;
  final String label;

  /// Bars in the group, shown or not.
  final int count;
  final bool collapsed;

  /// The group of tasks that have no project (or no area): its label is
  /// supplied by the caller, flagged so the view can say so.
  final bool isUnassigned;
}

final class GanttTaskRow extends GanttRow {
  const GanttTaskRow(this.bar);

  final GanttBar bar;
}

@immutable
final class GanttModel {
  const GanttModel({
    required this.rows,
    required this.bars,
    required this.arcs,
    required this.critical,
    required this.cyclic,
    required this.dates,
  });

  static const GanttModel empty = GanttModel(
    rows: [],
    bars: {},
    arcs: [],
    critical: {},
    cyclic: {},
    dates: [],
  );

  /// Lines top to bottom.
  final List<GanttRow> rows;

  /// Every bar by task id (also those inside a collapsed group).
  final Map<String, GanttBar> bars;

  /// Dependency arcs blocker -> blocked between tasks that both have a bar.
  final List<GraphArc> arcs;

  /// Tasks on the longest chain (empty until asked for).
  final Set<String> critical;

  /// Tasks on a dependency cycle.
  final Set<String> cyclic;

  /// Every date a bar touches, to size the axis.
  final List<LocalDate> dates;

  int get barCount => bars.length;

  /// Row index of the task [id], or null when it is hidden in a group.
  int? rowOf(String id) {
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      if (r is GanttTaskRow && r.bar.id == id) return i;
    }
    return null;
  }
}

/// The bar of [task], or null when it has no date.
GanttBar? barOfTask(TaskRow task, {double progress = 0}) {
  final span = spanOfDates(
    startDate: task.startDate,
    dueDate: task.dueDate,
    scheduledDate: task.scheduledDate,
  );
  if (span == null) return null;
  return GanttBar(
    id: task.id,
    title: task.title,
    span: span,
    status: task.status,
    progress: task.status == TaskStatus.completed
        ? 1
        : progress.clamp(0, 1).toDouble(),
    hlc: task.hlc,
    projectId: task.projectId,
  );
}

/// Builds the model.
///
/// [blockedBy] holds (blocked, blocker) pairs. [areaOfProject] maps a project
/// id to its area id. [labelOf] names a group: it is given the group key
/// (`p:<id>`, `a:<id>`) and returns the text, or null for the unassigned group
/// (the view words that one).
GanttModel buildGanttModel({
  required Iterable<TaskRow> tasks,
  Iterable<({String from, String to})> blockedBy = const [],
  Map<String, double> progress = const {},
  GanttGrouping grouping = GanttGrouping.none,
  Set<String> collapsed = const {},
  Map<String, String?> areaOfProject = const {},
  String Function(String key)? labelOf,
  String unassignedLabel = '',
  bool withCriticalPath = false,
}) {
  final bars = <String, GanttBar>{};
  for (final t in tasks) {
    final bar = barOfTask(t, progress: progress[t.id] ?? 0);
    if (bar != null) bars[t.id] = bar;
  }
  if (bars.isEmpty) return GanttModel.empty;

  int byStart(GanttBar a, GanttBar b) {
    final c = a.span.start.compareTo(b.span.start);
    if (c != 0) return c;
    final d = a.span.end.compareTo(b.span.end);
    if (d != 0) return d;
    final t = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return t != 0 ? t : a.id.compareTo(b.id);
  }

  final ordered = bars.values.toList()..sort(byStart);
  final rows = <GanttRow>[];
  if (grouping == GanttGrouping.none) {
    rows.addAll([for (final b in ordered) GanttTaskRow(b)]);
  } else {
    String? keyOf(GanttBar b) {
      final p = b.projectId;
      if (grouping == GanttGrouping.project) {
        return p == null ? null : 'p:$p';
      }
      final a = p == null ? null : areaOfProject[p];
      return a == null ? null : 'a:$a';
    }

    final groups = <String?, List<GanttBar>>{};
    for (final b in ordered) {
      (groups[keyOf(b)] ??= []).add(b);
    }
    final named = [
      for (final e in groups.entries)
        if (e.key != null) e.key!,
    ]..sort((a, b) {
        final c = (labelOf?.call(a) ?? a)
            .toLowerCase()
            .compareTo((labelOf?.call(b) ?? b).toLowerCase());
        return c != 0 ? c : a.compareTo(b);
      });
    for (final key in [...named, if (groups.containsKey(null)) null]) {
      final list = groups[key]!;
      final isCollapsed = collapsed.contains(key ?? 'none');
      rows.add(GanttGroupRow(
        key: key ?? 'none',
        label: key == null ? unassignedLabel : (labelOf?.call(key) ?? key),
        count: list.length,
        collapsed: isCollapsed,
        isUnassigned: key == null,
      ));
      if (!isCollapsed) rows.addAll([for (final b in list) GanttTaskRow(b)]);
    }
  }

  final arcs = <GraphArc>[
    for (final e in blockedBy)
      if (bars.containsKey(e.from) && bars.containsKey(e.to))
        GraphArc(e.to, e.from),
  ]..sort();

  var critical = <String>{};
  final cycles = detectCycles(bars.keys, arcs);
  if (withCriticalPath) {
    final schedule = computeCriticalPath(
      [
        for (final b in bars.values)
          CpmActivity(
            b.id,
            taskDurationDays(
              startEpochDay: b.span.start.epochDay,
              dueEpochDay: b.span.end.epochDay,
            ),
          ),
      ],
      arcs,
    );
    // A task with no dependency is not "on the path": without any arc the
    // longest task would light up alone and say nothing.
    final linked = {
      for (final a in arcs) ...[a.from, a.to]
    };
    critical = {
      for (final id in schedule.critical)
        if (linked.contains(id)) id,
    };
  }

  return GanttModel(
    rows: rows,
    bars: bars,
    arcs: arcs.toSet().toList(),
    critical: critical,
    cyclic: {for (final c in cycles) ...c},
    dates: [
      for (final b in bars.values) ...[b.span.start, b.span.end],
    ],
  );
}
