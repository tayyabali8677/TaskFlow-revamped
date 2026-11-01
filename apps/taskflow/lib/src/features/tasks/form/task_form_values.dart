/// What the task form edits, and the rules it validates against.
///
/// Pure Dart: no widgets, no repositories. The controller holds one
/// [TaskFormValues] for the saved state and one for the current edit; the form
/// is dirty exactly when they differ, and valid exactly when [validate]
/// returns no errors.
library;

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// Longest title the form accepts.
const int taskTitleMaxLength = TaskDraft.titleMaxLength;

/// Longest subtask title.
const int subtaskTitleMaxLength = TaskDraft.titleMaxLength;

/// Longest estimate: seven days. The duration field itself allows 30; a
/// task estimated beyond a week is a project.
const int taskEstimateMaxMinutes = TaskDraft.estimateMaxMinutes;

/// What a new task starts with. [TaskFormInitial] fields override these.
@immutable
final class TaskFormInitial {
  const TaskFormInitial({
    this.title = '',
    this.projectId,
    this.priority,
    this.status,
    this.dueDate,
    this.dueTimeMinute,
    this.startDate,
    this.isSomeday = false,
    this.tagIds = const {},
    this.pendingTags = const {},
    this.carried = false,
  });

  final String title;
  final String? projectId;
  final Priority? priority;
  final TaskStatus? status;
  final LocalDate? dueDate;
  final int? dueTimeMinute;
  final LocalDate? startDate;
  final bool isSomeday;
  final Set<String> tagIds;

  /// Tags the user made in capture and has not saved: temporary id to name.
  /// [tagIds] refers to them; the form creates them with the task.
  final Map<String, String> pendingTags;

  /// The values came from something the user already typed (quick capture's
  /// "More options"), so closing the form without saving would lose it and
  /// must ask, even though nothing changed inside the form yet.
  final bool carried;
}

int _pendingCounter = 0;

/// A temporary id for a project or tag that exists only in a form so far.
/// Never collides with a stored id (those are UUIDs).
String newPendingId(String kind) => 'pending-$kind-${_pendingCounter++}';

/// One subtask row. [key] identifies it across reorders and renames; [id] is
/// the stored subtask, or null for one not saved yet.
@immutable
final class SubtaskItem {
  const SubtaskItem({
    required this.key,
    this.id,
    required this.title,
    this.done = false,
  });

  final int key;
  final String? id;
  final String title;
  final bool done;

  SubtaskItem copyWith({String? title, bool? done}) => SubtaskItem(
        key: key,
        id: id,
        title: title ?? this.title,
        done: done ?? this.done,
      );

  bool sameAs(SubtaskItem other) =>
      other.id == id && other.title == title && other.done == done;
}

/// One reminder row.
@immutable
final class ReminderItem {
  const ReminderItem({
    required this.key,
    this.id,
    required this.mode,
    this.offsetMinutes,
    this.date,
    this.minute,
  });

  final int key;
  final String? id;
  final ReminderMode mode;

  /// Minutes before due, for [ReminderMode.beforeDue].
  final int? offsetMinutes;

  /// The fixed moment, for [ReminderMode.absolute].
  final LocalDate? date;
  final int? minute;

  /// A copy in [mode], with the parameters that mode uses defaulted and the
  /// ones it does not use dropped.
  ReminderItem withMode(ReminderMode mode) => ReminderItem(
        key: key,
        id: id,
        mode: mode,
        offsetMinutes: mode == ReminderMode.beforeDue
            ? (offsetMinutes ?? reminderOffsets.first)
            : null,
        date: mode == ReminderMode.absolute ? date : null,
        minute: mode == ReminderMode.absolute ? minute : null,
      );

  ReminderItem copyWith({
    int? offsetMinutes,
    Object? date = _keep,
    Object? minute = _keep,
  }) =>
      ReminderItem(
        key: key,
        id: id,
        mode: mode,
        offsetMinutes: offsetMinutes ?? this.offsetMinutes,
        date: identical(date, _keep) ? this.date : date as LocalDate?,
        minute: identical(minute, _keep) ? this.minute : minute as int?,
      );

  bool sameAs(ReminderItem other) =>
      other.id == id &&
      other.mode == mode &&
      other.offsetMinutes == offsetMinutes &&
      other.date == date &&
      other.minute == minute;
}

const Object _keep = Object();

/// The "before due" choices, in minutes.
const List<int> reminderOffsets = [5, 15, 30, 60, 120, 1440, 2880];

/// The whole form.
@immutable
final class TaskFormValues {
  const TaskFormValues({
    this.title = '',
    this.notes = '',
    this.projectId,
    this.status = TaskStatus.notStarted,
    this.priority = Priority.medium,
    this.dueDate,
    this.dueTimeMinute,
    this.startDate,
    this.estimateMinutes,
    this.isSomeday = false,
    this.isPinned = false,
    this.tagIds = const {},
    this.subtasks = const [],
    this.reminders = const [],
  });

  /// The defaults for a new task, with [initial] applied.
  factory TaskFormValues.forNew(TaskFormInitial initial) => TaskFormValues(
        title: initial.title,
        projectId: initial.projectId,
        priority: initial.priority ?? Priority.medium,
        status: initial.status ?? TaskStatus.notStarted,
        dueDate: initial.dueDate,
        dueTimeMinute: initial.dueDate == null ? null : initial.dueTimeMinute,
        startDate: initial.startDate,
        isSomeday: initial.isSomeday,
        tagIds: initial.tagIds,
      );

  /// The values of a stored task.
  factory TaskFormValues.fromBundle(TaskBundle bundle) {
    var key = 0;
    final task = bundle.task;
    return TaskFormValues(
      title: task.title,
      notes: task.notes ?? '',
      projectId: task.projectId,
      status: task.status,
      priority: task.priority,
      dueDate: task.dueDate,
      dueTimeMinute: task.dueTimeMinute,
      startDate: task.startDate,
      estimateMinutes: task.estimateMinutes,
      isSomeday: task.isSomeday,
      isPinned: task.isPinned,
      tagIds: bundle.tagIds,
      subtasks: [
        for (final s in bundle.subtasks)
          SubtaskItem(key: key++, id: s.id, title: s.title, done: s.done),
      ],
      reminders: [
        for (final r in bundle.reminders)
          ReminderItem(
            key: key++,
            id: r.id,
            mode: r.mode,
            offsetMinutes: r.offsetMinutes,
            date: r.remindDate,
            minute: r.remindMinute,
          ),
      ],
    );
  }

  final String title;
  final String notes;
  final String? projectId;
  final TaskStatus status;
  final Priority priority;
  final LocalDate? dueDate;
  final int? dueTimeMinute;
  final LocalDate? startDate;
  final int? estimateMinutes;
  final bool isSomeday;
  final bool isPinned;
  final Set<String> tagIds;
  final List<SubtaskItem> subtasks;
  final List<ReminderItem> reminders;

  TaskFormValues copyWith({
    String? title,
    String? notes,
    Object? projectId = _keep,
    TaskStatus? status,
    Priority? priority,
    Object? dueDate = _keep,
    Object? dueTimeMinute = _keep,
    Object? startDate = _keep,
    Object? estimateMinutes = _keep,
    bool? isSomeday,
    bool? isPinned,
    Set<String>? tagIds,
    List<SubtaskItem>? subtasks,
    List<ReminderItem>? reminders,
  }) {
    final newDue =
        identical(dueDate, _keep) ? this.dueDate : dueDate as LocalDate?;
    return TaskFormValues(
      title: title ?? this.title,
      notes: notes ?? this.notes,
      projectId:
          identical(projectId, _keep) ? this.projectId : projectId as String?,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      dueDate: newDue,
      // A time of day belongs to a date: clearing the date clears the time.
      dueTimeMinute: newDue == null
          ? null
          : identical(dueTimeMinute, _keep)
              ? this.dueTimeMinute
              : dueTimeMinute as int?,
      startDate: identical(startDate, _keep)
          ? this.startDate
          : startDate as LocalDate?,
      estimateMinutes: identical(estimateMinutes, _keep)
          ? this.estimateMinutes
          : estimateMinutes as int?,
      isSomeday: isSomeday ?? this.isSomeday,
      isPinned: isPinned ?? this.isPinned,
      tagIds: tagIds ?? this.tagIds,
      subtasks: subtasks ?? this.subtasks,
      reminders: reminders ?? this.reminders,
    );
  }

  /// Whether any "More options" field holds a value, so an edit of such a
  /// task opens with them visible.
  bool get hasAdvancedValues =>
      startDate != null ||
      estimateMinutes != null ||
      isSomeday ||
      isPinned ||
      reminders.isNotEmpty;

  /// Same content, ignoring row keys. The form is dirty when this is false
  /// against the saved values.
  bool sameAs(TaskFormValues o) =>
      o.title == title &&
      o.notes == notes &&
      o.projectId == projectId &&
      o.status == status &&
      o.priority == priority &&
      o.dueDate == dueDate &&
      o.dueTimeMinute == dueTimeMinute &&
      o.startDate == startDate &&
      o.estimateMinutes == estimateMinutes &&
      o.isSomeday == isSomeday &&
      o.isPinned == isPinned &&
      setEquals(o.tagIds, tagIds) &&
      _listSame(o.subtasks, subtasks, (a, b) => a.sameAs(b)) &&
      _listSame(o.reminders, reminders, (a, b) => a.sameAs(b));

  /// The write. Trims the title, drops blank subtasks, and treats a zero
  /// estimate as none.
  TaskDraft toDraft() => TaskDraft(
        title: title.trim(),
        notes: notes.trim().isEmpty ? null : notes,
        projectId: projectId,
        status: status,
        priority: priority,
        dueDate: dueDate,
        startDate: startDate,
        dueTimeMinute: dueDate == null ? null : dueTimeMinute,
        estimateMinutes: (estimateMinutes ?? 0) <= 0 ? null : estimateMinutes,
        isSomeday: isSomeday,
        isPinned: isPinned,
        tagIds: tagIds,
        subtasks: [
          for (final s in subtasks)
            if (s.title.trim().isNotEmpty)
              SubtaskDraft(id: s.id, title: s.title.trim(), done: s.done),
        ],
        reminders: [
          for (final r in reminders)
            ReminderDraft(
              id: r.id,
              mode: r.mode,
              offsetMinutes: r.offsetMinutes,
              remindDate: r.date,
              remindMinute: r.minute,
            ),
        ],
      );
}

bool _listSame<T>(List<T> a, List<T> b, bool Function(T, T) same) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!same(a[i], b[i])) return false;
  }
  return true;
}

/// Why a field is not acceptable. The widget turns each into a localised
/// message next to the field.
enum TaskFormIssue {
  titleBlank,
  titleTooLong,
  dueBeforeStart,
  estimateTooLong,
  subtaskTooLong,
  reminderNeedsDueDate,
  reminderIncomplete,
}

/// Every problem of one [TaskFormValues].
@immutable
final class TaskFormErrors {
  const TaskFormErrors({
    this.title,
    this.dueDate,
    this.estimate,
    this.subtasks = const {},
    this.reminders = const {},
  });

  final TaskFormIssue? title;
  final TaskFormIssue? dueDate;
  final TaskFormIssue? estimate;

  /// By [SubtaskItem.key].
  final Map<int, TaskFormIssue> subtasks;

  /// By [ReminderItem.key].
  final Map<int, TaskFormIssue> reminders;

  bool get isEmpty =>
      title == null &&
      dueDate == null &&
      estimate == null &&
      subtasks.isEmpty &&
      reminders.isEmpty;

  /// Whether a problem sits in a "More options" field.
  bool get hasAdvanced =>
      estimate != null || subtasks.isNotEmpty || reminders.isNotEmpty;

  /// The most important problem, used as Save's disabled reason.
  TaskFormIssue? get first =>
      title ??
      dueDate ??
      estimate ??
      (subtasks.values.isEmpty ? null : subtasks.values.first) ??
      (reminders.values.isEmpty ? null : reminders.values.first);
}

/// Validates [v]. Pure.
TaskFormErrors validate(TaskFormValues v) {
  final trimmed = v.title.trim();
  final subtaskIssues = <int, TaskFormIssue>{
    for (final s in v.subtasks)
      if (s.title.trim().length > subtaskTitleMaxLength)
        s.key: TaskFormIssue.subtaskTooLong,
  };
  final reminderIssues = <int, TaskFormIssue>{};
  for (final r in v.reminders) {
    switch (r.mode) {
      case ReminderMode.atDue || ReminderMode.beforeDue:
        if (v.dueDate == null) {
          reminderIssues[r.key] = TaskFormIssue.reminderNeedsDueDate;
        }
      case ReminderMode.absolute:
        if (r.date == null || r.minute == null) {
          reminderIssues[r.key] = TaskFormIssue.reminderIncomplete;
        }
    }
  }
  final due = v.dueDate;
  final start = v.startDate;
  return TaskFormErrors(
    title: trimmed.isEmpty
        ? TaskFormIssue.titleBlank
        : trimmed.length > taskTitleMaxLength
            ? TaskFormIssue.titleTooLong
            : null,
    dueDate: due != null && start != null && due.isBefore(start)
        ? TaskFormIssue.dueBeforeStart
        : null,
    estimate: (v.estimateMinutes ?? 0) > taskEstimateMaxMinutes
        ? TaskFormIssue.estimateTooLong
        : null,
    subtasks: subtaskIssues,
    reminders: reminderIssues,
  );
}
