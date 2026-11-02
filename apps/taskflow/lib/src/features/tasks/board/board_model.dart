/// Pure helpers for the Tasks board (S-07 Board): which column a task is in,
/// how the columns are ordered, and what a drop means for the repository. No
/// widgets, no providers.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// The six statuses, in the order the columns appear (custom statuses are
/// S-86, later). Work flows left to right; the two closed ones come last.
const List<TaskStatus> boardStatuses = [
  TaskStatus.notStarted,
  TaskStatus.pending,
  TaskStatus.inProgress,
  TaskStatus.onHold,
  TaskStatus.completed,
  TaskStatus.cancelled,
];

/// How many days of closed tasks the Done and Cancelled columns show.
const int boardClosedDays = 14;

/// Column ids are the status's stable db value.
String columnIdOf(TaskStatus s) => s.dbValue;

TaskStatus statusOfColumn(String columnId) => TaskStatus.fromDb(columnId);

/// One column's tasks, in display order.
final class BoardColumnData {
  const BoardColumnData(this.status, this.tasks);

  final TaskStatus status;
  final List<TaskRow> tasks;

  bool get isClosed => status.isClosed;
}

/// Splits [open] (the Tasks list's rows) and [closed] (recently closed rows)
/// into the six columns. Open columns follow manual order (position, then id);
/// closed columns keep the order given (newest first).
List<BoardColumnData> boardColumns(
  Iterable<TaskRow> open,
  Iterable<TaskRow> closed,
) {
  final by = {for (final s in boardStatuses) s: <TaskRow>[]};
  for (final t in open) {
    by[t.status]?.add(t);
  }
  for (final t in closed) {
    by[t.status]?.add(t);
  }
  int manual(TaskRow a, TaskRow b) {
    final c = a.position.compareTo(b.position);
    return c != 0 ? c : a.id.compareTo(b.id);
  }

  return [
    for (final s in boardStatuses)
      BoardColumnData(s, s.isClosed ? by[s]! : (by[s]!..sort(manual))),
  ];
}

/// What a drop asks of the repository.
typedef BoardPlacement = ({
  TaskStatus status,
  String? afterId,
  String? beforeId
});

/// The repository call for dropping [movingId] into [toColumn] at [index].
///
/// [index] is the insertion position among the target column's cards as they
/// are now, before the dragged card is removed (the board's own contract). A
/// closed column has no manual order, so a drop there only sets the status. A
/// place is expressed against the nearest card of the same project (the
/// repository orders within a project's list); with none, only the status
/// changes. Returns null when the drop changes nothing.
BoardPlacement? placementFor(
  List<BoardColumnData> columns,
  String movingId,
  String toColumn,
  int index,
) {
  final to = columns.firstWhere((c) => columnIdOf(c.status) == toColumn);
  TaskRow? moving;
  BoardColumnData? from;
  for (final c in columns) {
    for (final t in c.tasks) {
      if (t.id == movingId) {
        moving = t;
        from = c;
      }
    }
  }
  if (moving == null || from == null) return null;
  final sameColumn = from.status == to.status;
  if (to.isClosed) {
    return sameColumn
        ? null
        : (status: to.status, afterId: null, beforeId: null);
  }
  final list = [...to.tasks];
  var at = index.clamp(0, list.length);
  if (sameColumn) {
    final was = list.indexWhere((t) => t.id == movingId);
    list.removeAt(was);
    if (at > was) at--;
    if (at == was) return null;
  }
  at = at.clamp(0, list.length);
  String? after;
  String? before;
  for (var i = at - 1; i >= 0; i--) {
    if (list[i].projectId == moving.projectId) {
      after = list[i].id;
      break;
    }
  }
  if (after == null) {
    for (var i = at; i < list.length; i++) {
      if (list[i].projectId == moving.projectId) {
        before = list[i].id;
        break;
      }
    }
  }
  if (sameColumn && after == null && before == null) return null;
  return (status: to.status, afterId: after, beforeId: before);
}
