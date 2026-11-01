/// Plan row 1 of section 2.C: `tasks`.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../legacy/v2/legacy_models.dart';
import '../mapping_core.dart';
import 'areas_projects_mapper.dart' show compareByCreated;
import 'legacy_time.dart';
import 'mapper_support.dart';

const String tasksTable = 'tasks';

/// A task that was mapped, with what later mappers (tags, subtasks) need.
final class MappedTask {
  MappedTask(this.legacy, this.id);
  final LegacyTask legacy;
  final String id;
}

final class TasksPlan {
  TasksPlan({required this.rows, required this.tasks, required this.taskIds});

  /// In task-number allocation order: the runner must call the writer in this
  /// order, and the writer allocates `<prefix>-<n>` as it goes.
  final List<PlannedRow> rows;

  /// The mapped tasks, same order as [rows].
  final List<MappedTask> tasks;

  /// legacy task id -> new id.
  final Map<String, String> taskIds;
}

/// Combines `description` and `notes` (decision D10): the destination has one
/// notes field. Whitespace-only counts as empty; the text itself is not
/// altered.
String? combineNotes(String? description, String? notes) {
  final d = nonBlank(description);
  final n = nonBlank(notes);
  if (d != null && n != null) return '$description\n\n$notes';
  return d != null
      ? description
      : n != null
          ? notes
          : null;
}

TasksPlan mapTasks(
  MapperContext ctx,
  List<LegacyTask> tasks,
  Map<String, String> projectIds,
) {
  final book = IdBook('tasks', ctx);
  final candidates = <_Task>[];

  for (final t in tasks) {
    reportFieldIssues(ctx, 'tasks', t.id, t.issues);
    final id = book.admit(t.id);
    if (id == null) continue;

    if (nonBlank(t.name) == null) {
      book.skipInvalid(t.id, 'blank_name', 'The task has no name.');
      continue;
    }

    final status = parseStatus(t.status);
    if (status == null) {
      book.skipInvalid(
        t.id,
        'unknown_status',
        'Status "${t.status ?? ''}" is not one of completed, in_progress, '
            'pending, on_hold, cancelled or not_started; the task is not '
            'imported.',
      );
      continue;
    }

    candidates.add(_Task(t, id, status, parseLegacyInstantMillis(t.createdAt)));
  }

  // Number allocation order: legacy number (unnumbered last), then creation
  // time, then id. Independent of the order rows happen to sit in the file.
  candidates.sort((a, b) {
    final an = a.src.taskNumber ?? 1 << 62;
    final bn = b.src.taskNumber ?? 1 << 62;
    final byNumber = an.compareTo(bn);
    if (byNumber != 0) return byNumber;
    return compareByCreated(a.created, a.src.id, b.created, b.src.id);
  });

  // Position: rank by creation time within the destination project.
  final positions = <String, int>{};
  final byProject = <String?, List<_Task>>{};
  for (final c in candidates) {
    final legacyProject = nonBlank(c.src.linkedProjectId);
    c.projectId = legacyProject == null ? null : projectIds[legacyProject];
    (byProject[c.projectId] ??= []).add(c);
  }
  for (final group in byProject.values) {
    final ranked = [...group]..sort(
        (a, b) => compareByCreated(a.created, a.src.id, b.created, b.src.id),
      );
    for (var i = 0; i < ranked.length; i++) {
      positions[ranked[i].id] = i;
    }
  }

  final rows = <PlannedRow>[];
  final mapped = <MappedTask>[];
  for (final c in candidates) {
    final t = c.src;
    book.ok();

    final legacyProject = nonBlank(t.linkedProjectId);
    if (legacyProject != null && c.projectId == null) {
      ctx.warn(
        'tasks',
        t.id,
        'orphan_project',
        'The task points at project "$legacyProject", which is not in this '
            'import; it is imported without a project.',
      );
    }

    var priority = parsePriority(t.priority);
    if (priority == null) {
      ctx.warn(
        'tasks',
        t.id,
        'priority_defaulted',
        'Priority "${t.priority ?? ''}" is not one of very_high, high, '
            'medium, low or very_low; medium is used.',
      );
      priority = Priority.medium;
    }

    final due = _date(ctx, t.id, 'dueDate', 'due_date', t.dueDate);
    final start = _date(ctx, t.id, 'startDate', 'start_date', t.startDate);
    final scheduled = _scheduled(ctx, t);
    final estimate = _estimate(ctx, t);

    final updated = updatedMillis(ctx, 'tasks', t.id, t.updatedAt);
    final completedAt = _completedAt(ctx, t, c.status, updated);

    _countGaps(ctx, t);

    rows.add(
      PlannedRow(
        table: tasksTable,
        id: c.id,
        legacyCollection: 'tasks',
        legacyId: t.id,
        contentHash: contentHashOf(t.raw),
        dependsOn: [
          if (c.projectId != null) RowRef('projects', c.projectId!),
        ],
        meta: {if (t.taskNumber != null) 'legacyTaskNumber': t.taskNumber},
        values: {
          'projectId': c.projectId,
          'title': t.name!.trim(),
          'notes': combineNotes(t.description, t.notes),
          'status': c.status,
          'priority': priority,
          'dueDate': due,
          'scheduledDate': scheduled,
          'completedAt': completedAt,
          'position': positions[c.id],
          'startDate': start,
          'estimateMinutes': estimate,
          'isPinned': t.isPinned ?? false,
          'isTemplate': false,
          'category': nonBlank(t.category),
          'legacyJson': legacyJsonOf(
            t.raw,
            _mappedTaskKeys,
            // A pointer to a project that is not in this import has no column
            // to live in; keep it so the export does not silently drop it.
            extra: {
              if (legacyProject != null && c.projectId == null)
                'linkedProjectId': legacyProject,
            },
          ),
          'legacyUpdatedAtMillis': updated,
        },
      ),
    );
    mapped.add(MappedTask(t, c.id));
  }

  return TasksPlan(
    rows: rows,
    tasks: mapped,
    taskIds: Map.of(book.byLegacy),
  );
}

/// Old keys with a first-class destination column, kept current there and so
/// not repeated in `legacy_json`. Everything else (including `description` and
/// `notes` as they were SPLIT, `scheduledFor` with its time of day, the
/// original `tags` order, `createdAt`, `updatedAt` as written, `category`,
/// `reminderAt` and any key this version does not know) is carried verbatim.
const Set<String> _mappedTaskKeys = {
  'id',
  'name',
  'status',
  'priority',
  'dueDate',
  'timeEstimate',
  'isPinned',
  'linkedProjectId',
  'startDate',
};

/// `timeEstimate` (minutes, 0 = none) -> `estimate_minutes` (null = none).
int? _estimate(MapperContext ctx, LegacyTask t) {
  final e = t.timeEstimate;
  if (e == null || e <= 0) return null;
  final rounded = e.round();
  if (rounded != e) ctx.count('quirk.tasks.estimateRounded');
  return rounded < 1 ? null : rounded;
}

/// `dueDate` and similar: blank means "none"; anything else must be a date,
/// and a datetime keeps its date part as written.
LocalDate? _date(
  MapperContext ctx,
  String id,
  String field,
  String code,
  String? text,
) {
  if (nonBlank(text) == null) return null;
  final date = legacyDatePart(text);
  if (date == null) {
    ctx.warn(
      'tasks',
      id,
      'invalid_$code',
      '$field "$text" is not a YYYY-MM-DD date; it is imported as empty.',
    );
    return null;
  }
  if (legacyHasTimePart(text)) {
    ctx.warn(
      'tasks',
      id,
      '${code}_had_time',
      '$field "$text" carries a time; only its date is kept.',
    );
  }
  return date;
}

/// `scheduledFor` -> `scheduledDate`: the date in the legacy zone (see
/// `legacy_time.dart`). The time of day has no column.
LocalDate? _scheduled(MapperContext ctx, LegacyTask t) {
  final text = t.scheduledFor;
  if (nonBlank(text) == null) return null;
  final date = legacyDateInZone(text, legacyLocation(ctx.legacyZone));
  if (date == null) {
    ctx.warn(
      'tasks',
      t.id,
      'invalid_scheduled_for',
      'scheduledFor "$text" is not a date or datetime; it is imported as '
          'empty.',
    );
    return null;
  }
  gap(ctx, 'tasks.scheduledFor.timeOfDay', legacyHasTimePart(text));
  return date;
}

/// The old app never stored when a task was completed (no `completedAt` on
/// `Task`). For a completed task the best available instant is `updatedAt`,
/// which changes on every edit; it is therefore a guess, counted in
/// `quirk.tasks.completedAtFromUpdatedAt` and never applied to other statuses.
int? _completedAt(
  MapperContext ctx,
  LegacyTask t,
  TaskStatus status,
  int? updatedMillis,
) {
  if (status != TaskStatus.completed) return null;
  final fallback = updatedMillis ?? parseLegacyInstantMillis(t.createdAt);
  if (fallback == null) {
    ctx.warn(
      'tasks',
      t.id,
      'completed_at_unknown',
      'The task is completed but has no usable updatedAt or createdAt; no '
          'completion time is recorded.',
    );
    return null;
  }
  ctx.count('quirk.tasks.completedAtFromUpdatedAt');
  return fallback;
}

void _countGaps(MapperContext ctx, LegacyTask t) {
  // Carried in legacy_json (round-tripped by the export, invisible in the UI):
  gap(ctx, 'tasks.assignee', nonBlank(t.assignee) != null);
  gap(ctx, 'tasks.timeLogged', (t.timeLogged ?? 0) > 0);
  gap(ctx, 'tasks.blockedBy', t.blockedBy.isNotEmpty);
  gap(ctx, 'tasks.sectionId', nonBlank(t.sectionId) != null);
  gap(ctx, 'tasks.color', nonBlank(t.color) != null);
  gap(ctx, 'tasks.coverEmoji', nonBlank(t.coverEmoji) != null);
  gap(ctx, 'tasks.rating', t.rating != null);
  gap(ctx, 'tasks.storyPoints', t.storyPoints != null);
  gap(ctx, 'tasks.linkedGoalId', nonBlank(t.linkedGoalId) != null);
  gap(ctx, 'tasks.worldClockTz', nonBlank(t.worldClockTz) != null);
  gap(ctx, 'tasks.voteCount', (t.voteCount ?? 0) > 0);
}

final class _Task {
  _Task(this.src, this.id, this.status, this.created);
  final LegacyTask src;
  final String id;
  final TaskStatus status;
  final int? created;
  String? projectId;
}
