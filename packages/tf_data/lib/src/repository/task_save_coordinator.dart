/// The task form's single write: a task together with its subtasks, tags and
/// reminders, in one transaction.
///
/// The form edits all four at once. Calling four repositories one after the
/// other would leave a task with half its subtasks when the third call fails.
/// The coordinator opens one `db.transaction` around them (Drift joins the
/// repositories' own transactions to it), so a failure anywhere rolls every
/// table back and the caller sees one exception.
///
/// The coordinator only sequences calls to the repositories, so stamping,
/// tombstoning and validation stay where they were. Fields the form does not
/// edit (category, scheduled date, archived flag, recurrence) are never
/// touched.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'reminder_repository.dart';
import 'subtask_repository.dart';
import 'task_repository.dart';
import 'task_tag_repository.dart';

const Object _keep = Object();

/// One subtask in a draft. A null [id] is a new subtask.
final class SubtaskDraft {
  const SubtaskDraft({this.id, required this.title, this.done = false});

  final String? id;
  final String title;
  final bool done;
}

/// One reminder in a draft. A null [id] is a new reminder; a kept id keeps its
/// OS registrations stable across an edit.
final class ReminderDraft {
  const ReminderDraft({
    this.id,
    required this.mode,
    this.offsetMinutes,
    this.remindDate,
    this.remindMinute,
  });

  final String? id;
  final ReminderMode mode;
  final int? offsetMinutes;
  final LocalDate? remindDate;
  final int? remindMinute;
}

/// Everything the form edits about one task.
final class TaskDraft {
  const TaskDraft({
    required this.title,
    this.notes,
    this.projectId,
    this.status = TaskStatus.notStarted,
    this.priority = Priority.medium,
    this.dueDate,
    this.startDate,
    this.dueTimeMinute,
    this.estimateMinutes,
    this.isSomeday = false,
    this.isPinned = false,
    this.tagIds = const {},
    this.subtasks = const [],
    this.reminders = const [],
  });

  final String title;
  final String? notes;
  final String? projectId;
  final TaskStatus status;
  final Priority priority;
  final LocalDate? dueDate;
  final LocalDate? startDate;
  final int? dueTimeMinute;
  final int? estimateMinutes;
  final bool isSomeday;
  final bool isPinned;
  final Set<String> tagIds;
  final List<SubtaskDraft> subtasks;
  final List<ReminderDraft> reminders;

  /// A copy with the given fields replaced. Nullable fields take `null` to
  /// clear them and are left alone when omitted.
  TaskDraft copyWith({
    String? title,
    Object? notes = _keep,
    Object? projectId = _keep,
    TaskStatus? status,
    Priority? priority,
    Object? dueDate = _keep,
    Object? startDate = _keep,
    Object? dueTimeMinute = _keep,
    Object? estimateMinutes = _keep,
    bool? isSomeday,
    bool? isPinned,
    Set<String>? tagIds,
    List<SubtaskDraft>? subtasks,
    List<ReminderDraft>? reminders,
  }) =>
      TaskDraft(
        title: title ?? this.title,
        notes: identical(notes, _keep) ? this.notes : notes as String?,
        projectId:
            identical(projectId, _keep) ? this.projectId : projectId as String?,
        status: status ?? this.status,
        priority: priority ?? this.priority,
        dueDate:
            identical(dueDate, _keep) ? this.dueDate : dueDate as LocalDate?,
        startDate: identical(startDate, _keep)
            ? this.startDate
            : startDate as LocalDate?,
        dueTimeMinute: identical(dueTimeMinute, _keep)
            ? this.dueTimeMinute
            : dueTimeMinute as int?,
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

/// A task as the form sees it: the row and its children.
final class TaskBundle {
  const TaskBundle({
    required this.task,
    required this.subtasks,
    required this.tagIds,
    required this.reminders,
  });

  final TaskRow task;
  final List<SubtaskRow> subtasks;
  final Set<String> tagIds;
  final List<ReminderSpec> reminders;

  /// The draft that reproduces this bundle (ids kept), the starting point of
  /// an edit and the state an undo writes back.
  TaskDraft toDraft() => TaskDraft(
        title: task.title,
        notes: task.notes,
        projectId: task.projectId,
        status: task.status,
        priority: task.priority,
        dueDate: task.dueDate,
        startDate: task.startDate,
        dueTimeMinute: task.dueTimeMinute,
        estimateMinutes: task.estimateMinutes,
        isSomeday: task.isSomeday,
        isPinned: task.isPinned,
        tagIds: tagIds,
        subtasks: [
          for (final s in subtasks)
            SubtaskDraft(id: s.id, title: s.title, done: s.done),
        ],
        reminders: [
          for (final r in reminders)
            ReminderDraft(
              id: r.id,
              mode: r.mode,
              offsetMinutes: r.offsetMinutes,
              remindDate: r.remindDate,
              remindMinute: r.remindMinute,
            ),
        ],
      );
}

/// Writes a [TaskDraft] atomically.
final class TaskSaveCoordinator {
  TaskSaveCoordinator(
    this._db,
    this._tasks,
    this._subtasks,
    this._taskTags,
    this._reminders,
  );

  final TaskFlowDatabase _db;
  final TaskRepository _tasks;
  final SubtaskRepository _subtasks;
  final TaskTagRepository _taskTags;
  final ReminderRepository _reminders;

  /// The live task [id] with its children, or null when it is gone.
  Future<TaskBundle?> load(String id) async {
    final task = await _tasks.find(id);
    if (task == null) return null;
    return TaskBundle(
      task: task,
      subtasks: await _subtasks.listForTask(id),
      tagIds: (await _taskTags.tagIdsForTask(id)).toSet(),
      reminders: await _reminders.listForTask(id),
    );
  }

  /// Creates the task and its children, or nothing at all.
  Future<TaskBundle> create(TaskDraft draft) => _db.transaction(() async {
        final title = _title(draft);
        final row = await _tasks.create(
          projectId: draft.projectId,
          title: title,
          notes: _notes(draft),
          status: draft.status,
          priority: draft.priority,
          dueDate: draft.dueDate,
          startDate: draft.startDate,
          dueTimeMinute: draft.dueTimeMinute,
          estimateMinutes: draft.estimateMinutes,
          isSomeday: draft.isSomeday,
          isPinned: draft.isPinned,
        );
        await _writeChildren(row.id, draft);
        return (await load(row.id))!;
      });

  /// Makes the live task [id] match [draft], children included, or changes
  /// nothing. Throws [StateError] when the task is gone.
  Future<TaskBundle> update(String id, TaskDraft draft) =>
      _db.transaction(() async {
        final title = _title(draft);
        await _tasks.update(
          id,
          projectId: Value(draft.projectId),
          title: Value(title),
          notes: Value(_notes(draft)),
          status: Value(draft.status),
          priority: Value(draft.priority),
          dueDate: Value(draft.dueDate),
          startDate: Value(draft.startDate),
          dueTimeMinute: Value(draft.dueTimeMinute),
          estimateMinutes: Value(draft.estimateMinutes),
          isSomeday: Value(draft.isSomeday),
          isPinned: Value(draft.isPinned),
        );
        await _writeChildren(id, draft);
        return (await load(id))!;
      });

  static String _title(TaskDraft draft) {
    final title = draft.title.trim();
    if (title.isEmpty) {
      throw ArgumentError.value(draft.title, 'title', 'cannot be blank');
    }
    return title;
  }

  static String? _notes(TaskDraft draft) {
    final notes = draft.notes;
    return notes == null || notes.trim().isEmpty ? null : notes;
  }

  Future<void> _writeChildren(String taskId, TaskDraft draft) async {
    await _writeSubtasks(taskId, draft.subtasks);
    await _taskTags.setTagsForTask(taskId, draft.tagIds);
    await _reminders.setForTask(taskId, [
      for (final r in draft.reminders)
        ReminderSpec(
          id: r.id ?? Uuid.v7().toString(),
          taskId: taskId,
          mode: r.mode,
          offsetMinutes: r.offsetMinutes,
          remindDate: r.remindDate,
          remindMinute: r.remindMinute,
        ),
    ]);
  }

  /// Diffs [wanted] against the live subtasks: updates changed ones, creates
  /// new ones, deletes the rest, then orders them as given.
  Future<void> _writeSubtasks(String taskId, List<SubtaskDraft> wanted) async {
    final live = {
      for (final s in await _subtasks.listForTask(taskId)) s.id: s,
    };
    final kept = <String>{};
    final order = <String>[];
    for (final draft in wanted) {
      final title = draft.title.trim();
      if (title.isEmpty) continue;
      final existing = draft.id == null ? null : live[draft.id];
      if (existing == null) {
        final created = await _subtasks.create(
          taskId: taskId,
          title: title,
          position: order.length,
        );
        if (draft.done)
          await _subtasks.update(created.id, done: const Value(true));
        order.add(created.id);
      } else {
        kept.add(existing.id);
        if (existing.title != title || existing.done != draft.done) {
          await _subtasks.update(
            existing.id,
            title: Value(title),
            done: Value(draft.done),
          );
        }
        order.add(existing.id);
      }
    }
    for (final id in live.keys) {
      if (!kept.contains(id)) await _subtasks.delete(id);
    }
    await _subtasks.reorder(taskId, order);
  }
}
