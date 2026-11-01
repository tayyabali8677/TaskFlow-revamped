/// Pure helpers for the Tasks list: grouping, reorder targets and the
/// "put it back" patch used by Undo. No widgets, no providers.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// Which bucket a due-date group is.
enum DueBucket { overdue, today, tomorrow, thisWeek, later, noDate }

/// One group of a grouped list. [key] is stable and unique per list, [kind]
/// and [id] tell the UI how to name it.
final class TaskSection {
  const TaskSection({
    required this.key,
    required this.by,
    required this.tasks,
    this.id,
    this.bucket,
    this.name,
  });

  final String key;
  final TaskGroupBy by;
  final List<TaskRow> tasks;

  /// Project id, tag id or priority rank; null for the "none" group.
  final String? id;
  final DueBucket? bucket;

  /// Project or tag name when known.
  final String? name;
}

DueBucket dueBucketOf(LocalDate? due, LocalDate today) {
  if (due == null) return DueBucket.noDate;
  final days = today.daysUntil(due);
  if (days < 0) return DueBucket.overdue;
  if (days == 0) return DueBucket.today;
  if (days == 1) return DueBucket.tomorrow;
  if (days <= 7) return DueBucket.thisWeek;
  return DueBucket.later;
}

/// Splits [rows] (already sorted) into sections, keeping their order inside
/// each. With [TaskGroupBy.none] there is one unnamed section. A task with
/// several tags appears under each when grouping by tag.
List<TaskSection> groupTasks(
  List<TaskRow> rows,
  TaskGroupBy by, {
  required LocalDate today,
  Map<String, String> projectNames = const {},
  Map<String, List<TagRow>> tagsByTask = const {},
}) {
  switch (by) {
    case TaskGroupBy.none:
      return [TaskSection(key: 'all', by: by, tasks: rows)];
    case TaskGroupBy.dueBucket:
      final map = {for (final b in DueBucket.values) b: <TaskRow>[]};
      for (final r in rows) {
        map[dueBucketOf(r.dueDate, today)]!.add(r);
      }
      return [
        for (final b in DueBucket.values)
          if (map[b]!.isNotEmpty)
            TaskSection(
              key: 'due:${b.name}',
              by: by,
              bucket: b,
              tasks: map[b]!,
            ),
      ];
    case TaskGroupBy.priority:
      final map = <int, List<TaskRow>>{};
      for (final r in rows) {
        map.putIfAbsent(r.priority.rank, () => []).add(r);
      }
      return [
        for (final k in map.keys.toList()..sort())
          TaskSection(
            key: 'prio:$k',
            by: by,
            id: '$k',
            tasks: map[k]!,
          ),
      ];
    case TaskGroupBy.project:
      final map = <String?, List<TaskRow>>{};
      for (final r in rows) {
        map.putIfAbsent(r.projectId, () => []).add(r);
      }
      final ids = map.keys.toList()
        ..sort((a, b) {
          if (a == null) return 1;
          if (b == null) return -1;
          final c = (projectNames[a] ?? '')
              .toLowerCase()
              .compareTo((projectNames[b] ?? '').toLowerCase());
          return c != 0 ? c : a.compareTo(b);
        });
      return [
        for (final id in ids)
          TaskSection(
            key: 'proj:${id ?? ''}',
            by: by,
            id: id,
            name: id == null ? null : projectNames[id],
            tasks: map[id]!,
          ),
      ];
    case TaskGroupBy.tag:
      final map = <String?, List<TaskRow>>{};
      final names = <String, String>{};
      for (final r in rows) {
        final tags = tagsByTask[r.id] ?? const [];
        if (tags.isEmpty) {
          map.putIfAbsent(null, () => []).add(r);
        }
        for (final t in tags) {
          names[t.id] = t.name;
          map.putIfAbsent(t.id, () => []).add(r);
        }
      }
      final ids = map.keys.toList()
        ..sort((a, b) {
          if (a == null) return 1;
          if (b == null) return -1;
          final c = names[a]!.toLowerCase().compareTo(names[b]!.toLowerCase());
          return c != 0 ? c : a.compareTo(b);
        });
      return [
        for (final id in ids)
          TaskSection(
            key: 'tag:${id ?? ''}',
            by: by,
            id: id,
            name: id == null ? null : names[id],
            tasks: map[id]!,
          ),
      ];
  }
}

/// Where a manual move lands: after [afterId] or before [beforeId], both in
/// the same project as the moved task (the repository refuses neighbours from
/// another list).
typedef ReorderTarget = ({String? afterId, String? beforeId});

/// The repository call for moving the task at [from] to index [to] of
/// [visible] (after removal, as `ReorderableList` reports it). Null when the
/// move changes nothing or no same-project neighbour exists.
ReorderTarget? reorderTarget(List<TaskRow> visible, int from, int to) {
  if (from < 0 || from >= visible.length) return null;
  final moving = visible[from];
  final list = [...visible]..removeAt(from);
  final at = to.clamp(0, list.length);
  if (at == from) return null;
  for (var i = at - 1; i >= 0; i--) {
    if (list[i].projectId == moving.projectId) {
      return (afterId: list[i].id, beforeId: null);
    }
  }
  for (var i = at; i < list.length; i++) {
    if (list[i].projectId == moving.projectId) {
      return (afterId: null, beforeId: list[i].id);
    }
  }
  return null;
}

/// The target for "move up" ([delta] -1) or "move down" (+1) of the task at
/// [index], skipping neighbours of other projects.
ReorderTarget? stepTarget(List<TaskRow> visible, int index, int delta) {
  if (index < 0 || index >= visible.length) return null;
  final project = visible[index].projectId;
  var j = index + delta;
  while (j >= 0 && j < visible.length && visible[j].projectId != project) {
    j += delta;
  }
  if (j < 0 || j >= visible.length) return null;
  return delta < 0
      ? (afterId: null, beforeId: visible[j].id)
      : (afterId: visible[j].id, beforeId: null);
}

/// A patch that puts back, on [before], exactly the fields [applied] changed.
TaskPatch restorePatch(TaskRow before, TaskPatch applied) => TaskPatch(
      projectId: applied.projectId.present
          ? PatchValue(before.projectId)
          : const PatchValue.absent(),
      status: applied.status.present
          ? PatchValue(before.status)
          : const PatchValue.absent(),
      priority: applied.priority.present
          ? PatchValue(before.priority)
          : const PatchValue.absent(),
      dueDate: applied.dueDate.present
          ? PatchValue(before.dueDate)
          : const PatchValue.absent(),
      isSomeday: applied.isSomeday.present
          ? PatchValue(before.isSomeday)
          : const PatchValue.absent(),
      isPinned: applied.isPinned.present
          ? PatchValue(before.isPinned)
          : const PatchValue.absent(),
    );
