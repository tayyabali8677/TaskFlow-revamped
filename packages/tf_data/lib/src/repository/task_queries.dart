/// Value types for task queries and bulk edits (P1-T02).
///
/// Plain data, no Drift: feature code builds these and hands them to
/// `TaskRepository`, which owns every line of SQL. They have value equality so
/// they can key a provider family without the caller thinking about it.
library;

import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';

/// Narrowing applied on top of a smart view or a project listing.
///
/// Every field is optional and they combine with AND. A smart view's own rule
/// decides open vs closed, so [includeClosed] only matters to
/// `watchForProject` (a project screen can show its done tasks).
final class TaskFilter {
  const TaskFilter({
    this.statuses,
    this.priorities,
    this.projectId,
    this.tagId,
    this.text,
    this.pinnedOnly = false,
    this.includeClosed = false,
  });

  /// No narrowing at all.
  static const TaskFilter none = TaskFilter();

  /// Only these statuses (null means any).
  final Set<TaskStatus>? statuses;

  /// Only these priorities (null means any).
  final Set<Priority>? priorities;

  /// Only tasks in this project.
  final String? projectId;

  /// Only tasks carrying this tag (a live membership).
  final String? tagId;

  /// Substring match on title or notes, case-insensitive for ASCII. LIKE
  /// wildcards in the text are literal.
  final String? text;

  final bool pinnedOnly;

  /// Whether completed and cancelled tasks are listed by `watchForProject`.
  final bool includeClosed;

  bool get isEmpty => this == none;

  @override
  bool operator ==(Object other) =>
      other is TaskFilter &&
      _setEq(statuses, other.statuses) &&
      _setEq(priorities, other.priorities) &&
      projectId == other.projectId &&
      tagId == other.tagId &&
      text == other.text &&
      pinnedOnly == other.pinnedOnly &&
      includeClosed == other.includeClosed;

  @override
  int get hashCode => Object.hash(
        statuses == null ? null : Object.hashAllUnordered(statuses!),
        priorities == null ? null : Object.hashAllUnordered(priorities!),
        projectId,
        tagId,
        text,
        pinnedOnly,
        includeClosed,
      );

  static bool _setEq<T>(Set<T>? a, Set<T>? b) => a == null || b == null
      ? a == b
      : a.length == b.length && a.containsAll(b);
}

/// What a list is ordered by.
enum TaskSortField {
  /// The user's manual order (`position`).
  manual,

  /// Due date, undated tasks last whichever the direction.
  dueDate,

  /// Priority rank. Ascending means most urgent first.
  priority,

  /// Title, case-insensitive for ASCII.
  title,

  /// Last edit time.
  updatedAt,
}

/// A sort: a [field] and a direction. Ties always fall back to the remaining
/// urgency fields and finally the id, so ordering is total and stable.
final class TaskSort {
  const TaskSort(this.field, {this.descending = false});

  /// Due date, then priority, then manual position.
  static const TaskSort byDue = TaskSort(TaskSortField.dueDate);
  static const TaskSort manual = TaskSort(TaskSortField.manual);

  final TaskSortField field;
  final bool descending;

  @override
  bool operator ==(Object other) =>
      other is TaskSort &&
      other.field == field &&
      other.descending == descending;

  @override
  int get hashCode => Object.hash(field, descending);
}

/// How the UI buckets a list. Grouping is presentation; the repository does
/// not group, but the type lives here so the sort/group state is one concept.
enum TaskGroupBy { none, dueBucket, project, priority, tag }

/// A partial edit applied to many tasks by `bulkUpdate`.
///
/// Same convention as `TaskRepository.update`: [Value.absent] leaves a field
/// alone, `Value(null)` clears it.
final class TaskPatch {
  const TaskPatch({
    this.projectId = const Value.absent(),
    this.title = const Value.absent(),
    this.notes = const Value.absent(),
    this.status = const Value.absent(),
    this.priority = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.startDate = const Value.absent(),
    this.dueTimeMinute = const Value.absent(),
    this.estimateMinutes = const Value.absent(),
    this.isSomeday = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.category = const Value.absent(),
  });

  final Value<String?> projectId;
  final Value<String> title;
  final Value<String?> notes;
  final Value<TaskStatus> status;
  final Value<Priority> priority;
  final Value<LocalDate?> dueDate;
  final Value<LocalDate?> scheduledDate;
  final Value<LocalDate?> startDate;
  final Value<int?> dueTimeMinute;
  final Value<int?> estimateMinutes;
  final Value<bool> isSomeday;
  final Value<bool> isPinned;
  final Value<bool> isArchived;
  final Value<String?> category;

  /// True when the patch changes nothing.
  bool get isEmpty =>
      !projectId.present &&
      !title.present &&
      !notes.present &&
      !status.present &&
      !priority.present &&
      !dueDate.present &&
      !scheduledDate.present &&
      !startDate.present &&
      !dueTimeMinute.present &&
      !estimateMinutes.present &&
      !isSomeday.present &&
      !isPinned.present &&
      !isArchived.present &&
      !category.present;

  /// Throws [ArgumentError] for a value no row may hold. Checked before any
  /// write so a bad patch never half-applies.
  void validate() {
    if (title.present && title.value.trim().isEmpty) {
      throw ArgumentError.value(title.value, 'title', 'cannot be blank');
    }
    if (dueTimeMinute.present) {
      final m = dueTimeMinute.value;
      if (m != null && (m < 0 || m > 1439)) {
        throw ArgumentError.value(m, 'dueTimeMinute', 'must be 0..1439');
      }
    }
    if (estimateMinutes.present) {
      final e = estimateMinutes.value;
      if (e != null && e < 0) {
        throw ArgumentError.value(e, 'estimateMinutes', 'cannot be negative');
      }
    }
  }
}

/// Why one task in a bulk edit was not changed.
enum BulkFailureReason {
  /// No live task has this id (never existed, or tombstoned).
  notFound,

  /// The patch names a project that does not exist or is deleted.
  projectNotFound,

  /// The write failed and the whole batch was rolled back, so nothing changed.
  rolledBack,
}

final class BulkFailure {
  const BulkFailure(this.id, this.reason, [this.detail]);

  final String id;
  final BulkFailureReason reason;
  final String? detail;

  @override
  String toString() =>
      '$id: ${reason.name}${detail == null ? '' : ' ($detail)'}';
}

/// Outcome of `bulkUpdate`: the ids changed and those that were not, with why.
///
/// Atomic: either every id in [updated] was written in one transaction, or a
/// write failed and [updated] is empty with every id in [failed] marked
/// [BulkFailureReason.rolledBack]. There is no state where some of a failed
/// batch stuck.
final class BulkResult {
  const BulkResult({required this.updated, required this.failed});

  final List<String> updated;
  final List<BulkFailure> failed;

  bool get isComplete => failed.isEmpty;
}

/// Maps a stored task to the pure-domain [TaskSnapshot] the smart-view rules
/// evaluate.
///
/// `createdAt` has no sync column, so it is derived, best source first:
///  1. `legacy_json.createdAt` (ISO text from the old app), so an imported
///     task keeps its real age and does not flood the Inbox for 24 hours;
///  2. the millisecond embedded in a UUIDv7 id (every natively created task);
///  3. `updated_at` (legacy ids are not v7; the importer stores the old
///     `updatedAt` there).
TaskSnapshot snapshotOf(TaskRow row) => TaskSnapshot(
      id: row.id,
      title: row.title,
      status: row.status,
      createdAt: taskCreatedAt(row),
      dueDate: row.dueDate,
      scheduledDate: row.scheduledDate,
      dueTimeMinute: row.dueTimeMinute,
      estimateMinutes: row.estimateMinutes,
      projectId: row.projectId,
      category: row.category,
      isSomeday: row.isSomeday,
      isTemplate: row.isTemplate,
      isArchived: row.isArchived,
    );

/// See [snapshotOf] for the precedence.
DateTime taskCreatedAt(TaskRow row) {
  final legacy = _legacyCreatedAt(row.legacyJson);
  if (legacy != null) return legacy;
  final fromId = _uuidV7Time(row.id);
  if (fromId != null) return fromId;
  return DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true);
}

DateTime? _legacyCreatedAt(String? json) {
  if (json == null || json.isEmpty) return null;
  try {
    final decoded = jsonDecode(json);
    if (decoded is! Map) return null;
    final value = decoded['createdAt'];
    if (value is String) return DateTime.tryParse(value)?.toUtc();
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
  } on FormatException {
    // Opaque carrier of unknown shape: ignore, fall through to other sources.
  }
  return null;
}

DateTime? _uuidV7Time(String id) {
  // 8-4-4-4-12 with the version nibble '7' at index 14.
  if (id.length != 36 || id[14] != '7') return null;
  final millis = int.tryParse(
    id.substring(0, 8) + id.substring(9, 13),
    radix: 16,
  );
  if (millis == null) return null;
  return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
}
