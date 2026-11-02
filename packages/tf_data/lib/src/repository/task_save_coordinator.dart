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
/// tombstoning and validation stay where they were. Projects and tags the user
/// typed into a picker while filling the form are *pending*: they ride along in
/// the draft under a temporary id and are created inside the same transaction,
/// so a cancelled or failed save leaves no orphan rows. Fields the form does not
/// edit (category, scheduled date, archived flag, recurrence) are never
/// touched.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'project_repository.dart';
import 'reminder_repository.dart';
import 'subtask_repository.dart';
import 'tag_repository.dart';
import 'task_repository.dart';
import 'task_tag_repository.dart';

const Object _keep = Object();

/// A project the user created from a picker but has not saved yet. The draft
/// refers to it by [tempId] in [TaskDraft.projectId].
final class PendingProject {
  const PendingProject({required this.tempId, required this.name});

  final String tempId;
  final String name;
}

/// A tag the user created from a picker but has not saved yet. The draft
/// refers to it by [tempId] in [TaskDraft.tagIds].
final class PendingTag {
  const PendingTag({required this.tempId, required this.name});

  final String tempId;
  final String name;
}

/// The task changed after the form read it (another window, a sync, a bulk
/// action), so saving would silently overwrite that change. [current] is the
/// task as it is now; the caller offers "reload" or "overwrite".
final class TaskConflict implements Exception {
  const TaskConflict(this.current);

  final TaskBundle current;

  @override
  String toString() => 'TaskConflict(${current.task.id})';
}

/// The project the draft points at no longer exists (deleted elsewhere while
/// the form was open). Nothing was written; the caller asks for another.
final class ProjectUnavailable implements Exception {
  const ProjectUnavailable(this.projectId);

  final String projectId;

  @override
  String toString() => 'ProjectUnavailable($projectId)';
}

/// A tag the draft uses no longer exists. Nothing was written.
final class TagUnavailable implements Exception {
  const TagUnavailable(this.tagId);

  final String tagId;

  @override
  String toString() => 'TagUnavailable($tagId)';
}

/// The task being saved was deleted elsewhere. A [StateError] so older
/// callers keep working; nothing was written.
final class TaskGone extends StateError {
  TaskGone(String id) : super('Task $id does not exist or is deleted.');
}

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
    this.pendingProjects = const [],
    this.pendingTags = const [],
    this.category,
  });

  /// Longest title or subtask title, after trimming.
  static const int titleMaxLength = 200;

  /// Longest estimate: seven days.
  static const int estimateMaxMinutes = 7 * 24 * 60;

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

  /// Projects and tags to create with the save; used by [projectId] and
  /// [tagIds] under their temporary ids. Ones nothing refers to are skipped.
  final List<PendingProject> pendingProjects;
  final List<PendingTag> pendingTags;

  /// The `#category` quick capture parsed. Written when the task is created;
  /// an update leaves the stored category alone (the form does not edit it).
  final String? category;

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
    List<PendingProject>? pendingProjects,
    List<PendingTag>? pendingTags,
    Object? category = _keep,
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
        pendingProjects: pendingProjects ?? this.pendingProjects,
        pendingTags: pendingTags ?? this.pendingTags,
        category:
            identical(category, _keep) ? this.category : category as String?,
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

  /// What the form compares at save to know the task is still as it was
  /// opened: the task row's clock, every subtask's clock, the tag set and the
  /// reminders. A change to any of them elsewhere changes this string.
  String get version {
    final subs = [for (final s in subtasks) '${s.id}@${s.hlc}'];
    final tags = tagIds.toList()..sort();
    final rems = [
      for (final r in reminders)
        '${r.id}/${r.mode.name}/${r.offsetMinutes}/${r.remindDate}/${r.remindMinute}/${r.dismissedAt}',
    ]..sort();
    return [task.hlc, subs.join(','), tags.join(','), rems.join(',')].join('|');
  }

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
    this._reminders, {
    required TagRepository tags,
    required ProjectRepository projects,
  })  : _tags = tags,
        _projects = projects;

  final TaskFlowDatabase _db;
  final TaskRepository _tasks;
  final SubtaskRepository _subtasks;
  final TaskTagRepository _taskTags;
  final ReminderRepository _reminders;
  final TagRepository _tags;
  final ProjectRepository _projects;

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
        final title = _check(draft);
        final resolved = await _resolvePending(draft);
        final row = await _tasks.create(
          projectId: resolved.projectId,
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
          category: _category(draft),
        );
        await _writeChildren(row.id, resolved);
        return (await load(row.id))!;
      });

  /// Makes the live task [id] match [draft], children included, or changes
  /// nothing. Throws [StateError] when the task is gone.
  ///
  /// With [expectedVersion] (the [TaskBundle.version] the form opened with),
  /// throws [TaskConflict] when the task has changed since, writing nothing.
  /// Passing the conflict's own `current.version` is how the caller overwrites.
  Future<TaskBundle> update(
    String id,
    TaskDraft draft, {
    String? expectedVersion,
  }) =>
      _db.transaction(() async {
        final title = _check(draft);
        if (await _tasks.find(id) == null) throw TaskGone(id);
        if (expectedVersion != null) {
          final current = await load(id);
          if (current != null && current.version != expectedVersion) {
            throw TaskConflict(current);
          }
        }
        final resolved = await _resolvePending(draft);
        await _tasks.update(
          id,
          projectId: Value(resolved.projectId),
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
        await _writeChildren(id, resolved);
        return (await load(id))!;
      });

  /// Line breaks and tabs in a title (a pasted paragraph) become one space.
  static final RegExp _lineBreaks =
      RegExp(r'\s*[\r\n\u0085\u2028\u2029\t]+\s*');

  static String _clean(String text) => text.replaceAll(_lineBreaks, ' ').trim();

  /// Checks the rules the form also checks, so no other caller can write what
  /// the form would refuse. Returns the cleaned title.
  static String _check(TaskDraft draft) {
    final title = _clean(draft.title);
    if (title.isEmpty) {
      throw ArgumentError.value(draft.title, 'title', 'cannot be blank');
    }
    if (title.length > TaskDraft.titleMaxLength) {
      throw ArgumentError.value(
          title.length, 'title', 'longer than ${TaskDraft.titleMaxLength}');
    }
    final time = draft.dueTimeMinute;
    if (time != null) {
      if (draft.dueDate == null) {
        throw ArgumentError.value(time, 'dueTimeMinute', 'needs a due date');
      }
      if (time < 0 || time > 1439) {
        throw ArgumentError.value(time, 'dueTimeMinute', 'outside the day');
      }
    }
    final estimate = draft.estimateMinutes;
    if (estimate != null &&
        (estimate < 1 || estimate > TaskDraft.estimateMaxMinutes)) {
      throw ArgumentError.value(estimate, 'estimateMinutes', 'out of range');
    }
    final start = draft.startDate;
    final due = draft.dueDate;
    if (start != null && due != null && due.isBefore(start)) {
      throw ArgumentError.value(due, 'dueDate', 'before the start date');
    }
    for (final r in draft.reminders) {
      final offset = r.offsetMinutes;
      if (offset != null && offset < 0) {
        throw ArgumentError.value(offset, 'offsetMinutes', 'negative');
      }
      if ((r.mode == ReminderMode.atDue || r.mode == ReminderMode.beforeDue) &&
          draft.dueDate == null) {
        throw ArgumentError.value(
            r.mode, 'reminders', 'a due-relative reminder needs a due date');
      }
    }
    for (final s in draft.subtasks) {
      if (_clean(s.title).length > TaskDraft.titleMaxLength) {
        throw ArgumentError.value(s.title.length, 'subtask', 'too long');
      }
    }
    return title;
  }

  /// Creates the pending projects and tags the draft actually uses and
  /// returns the draft with their real ids in place of the temporary ones.
  /// Runs inside the save's transaction, so it is undone with it.
  Future<TaskDraft> _resolvePending(TaskDraft draft) async {
    var projectId = draft.projectId;
    var created = false;
    for (final pending in draft.pendingProjects) {
      if (pending.tempId != projectId) continue;
      projectId = (await _projects.create(name: pending.name.trim())).id;
      created = true;
    }
    if (!created &&
        projectId != null &&
        await _projects.find(projectId) == null) {
      throw ProjectUnavailable(projectId);
    }
    final pendingTags = {for (final t in draft.pendingTags) t.tempId: t};
    final tagIds = <String>{};
    for (final id in draft.tagIds) {
      final pending = pendingTags[id];
      if (pending == null) {
        if (await _tags.find(id) == null) throw TagUnavailable(id);
        tagIds.add(id);
        continue;
      }
      try {
        tagIds.add((await _tags.create(name: pending.name)).id);
      } on TagNameTaken catch (taken) {
        // Created elsewhere while the form was open: use that one.
        tagIds.add(taken.existingTagId);
      }
    }
    return draft.copyWith(projectId: projectId, tagIds: tagIds);
  }

  static String? _category(TaskDraft draft) {
    final category = draft.category?.trim();
    return category == null || category.isEmpty ? null : category;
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
      final title = _clean(draft.title);
      if (title.isEmpty) continue;
      final existing = draft.id == null ? null : live[draft.id];
      if (existing == null) {
        final created = await _subtasks.create(
          taskId: taskId,
          title: title,
          position: order.length,
        );
        if (draft.done) {
          await _subtasks.update(created.id, done: const Value(true));
        }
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
