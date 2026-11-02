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

/// Drift's "leave unchanged" marker under a name features may use without
/// importing Drift: `PatchValue(x)` sets, `PatchValue.absent()` leaves alone.
typedef PatchValue<T> = Value<T>;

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

/// Thrown by `TaskRepository.bulkUpdate` (with `expectedHlcs`) when a task's
/// row moved since the caller last saw it. Nothing was written.
final class TaskChangedElsewhere implements Exception {
  const TaskChangedElsewhere(this.id, this.expectedHlc, this.actualHlc);

  final String id;
  final String expectedHlc;
  final String actualHlc;

  @override
  String toString() => 'TaskChangedElsewhere($id: expected $expectedHlc, '
      'found $actualHlc)';
}

/// Outcome of `TaskRepository.moveTo`: the task as it was and as the move left
/// it. Pass it to `undoMove` to put the move back safely.
final class TaskMoveResult {
  const TaskMoveResult({required this.previous, required this.current});

  final TaskRow previous;
  final TaskRow current;

  /// False when the move changed nothing (same status, no new place).
  bool get changed => previous.hlc != current.hlc;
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
  const BulkResult({
    required this.updated,
    required this.failed,
    this.deleteHlcs = const {},
    this.previous = const {},
    this.hlcs = const {},
    this.skipped = const [],
  });

  final List<String> updated;

  /// For [TaskRepository.bulkDelete]: what each delete stamped, by task id.
  /// Pass it to [TaskRepository.restoreDeleted] to undo safely.
  final Map<String, String> deleteHlcs;

  /// For [TaskRepository.bulkUpdate]: each updated task as it was INSIDE the
  /// write's transaction (what an undo must put back), by task id.
  final Map<String, TaskRow> previous;

  /// For [TaskRepository.bulkUpdate]: the hlc each write stamped, by task id.
  /// Pass it as `expectedHlcs` to [TaskRepository.bulkRestore].
  final Map<String, String> hlcs;

  /// For the guarded restores: ids deliberately left alone because the row
  /// changed since (not failures; the rest was still restored).
  final List<String> skipped;
  final List<BulkFailure> failed;

  bool get isComplete => failed.isEmpty;
}

/// Maps a stored task to the pure-domain [TaskSnapshot] the smart-view rules
/// evaluate. [now] is the instant used to discard future creation times.
///
/// See [taskCreatedAt] for how `createdAt` is derived.
///
/// [withCreatedAt] false skips the derivation (JSON decode, id parse) and
/// reports the epoch; only the Inbox rule reads `createdAt`, so list code
/// turns it off for every other view.
TaskSnapshot snapshotOf(
  TaskRow row, {
  DateTime? now,
  bool withCreatedAt = true,
}) =>
    TaskSnapshot(
      id: row.id,
      title: row.title,
      status: row.status,
      createdAt: withCreatedAt
          ? taskCreatedAt(row, now: now)
          : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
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

/// When a task was created. There is no sync `created_at` column, so it is
/// derived, best source first:
///  1. `legacy_json.createdAt` (ISO text or epoch millis from the old app), so
///     an imported task keeps its real age and does not flood the Inbox;
///  2. the millisecond embedded in a well-formed UUIDv7 id (native tasks);
///  3. `updated_at`.
/// A candidate in the future of [now] is ignored (a skewed clock must not keep
/// a dated task in the Inbox forever), and the result never exceeds
/// `updated_at` (a task cannot be created after its last edit).
DateTime taskCreatedAt(TaskRow row, {DateTime? now}) => createdAtFrom(
      id: row.id,
      legacyJson: row.legacyJson,
      updatedAtMillis: row.updatedAt,
      now: now,
    );

/// [taskCreatedAt] from just the columns it reads, for queries that select
/// only those.
DateTime createdAtFrom({
  required String id,
  required String? legacyJson,
  required int updatedAtMillis,
  DateTime? now,
}) {
  final limit = (now ?? DateTime.now()).toUtc();
  final updated = DateTime.fromMillisecondsSinceEpoch(
    updatedAtMillis,
    isUtc: true,
  );
  for (final candidate in [_legacyCreatedAt(legacyJson), _uuidV7Time(id)]) {
    if (candidate != null && !candidate.isAfter(limit)) {
      return candidate.isAfter(updated) ? updated : candidate;
    }
  }
  return updated;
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

final RegExp _v7 = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-7[0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-'
  r'[0-9a-fA-F]{12}$',
);

DateTime? _uuidV7Time(String id) {
  if (id.length != 36 || id[14] != '7' || !_v7.hasMatch(id)) return null;
  final millis = int.parse(
    id.substring(0, 8) + id.substring(9, 13),
    radix: 16,
  );
  return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
}

/// Whitespace as Dart's `String.trim` sees it, for the SQL `TRIM` that must
/// agree with `TaskSnapshot.hasCategory`.
const String dartWhitespace = '\u0009\u000A\u000B\u000C\u000D \u0085'
    '          '
    '       　﻿';

/// True when [s] has any non-ASCII code unit.
bool hasNonAscii(String s) => s.codeUnits.any((c) => c > 0x7F);

const Map<String, String> _latinFold = {
  'àáâãäåāăą': 'a',
  'çćĉċč': 'c',
  'ďđ': 'd',
  'èéêëēĕėęě': 'e',
  'ĝğġģ': 'g',
  'ìíîïĩīĭį': 'i',
  'ñńņň': 'n',
  'òóôõöøōŏő': 'o',
  'ŕŗř': 'r',
  'śŝşš': 's',
  'ţťŧ': 't',
  'ùúûüũūŭůűų': 'u',
  'ýÿŷ': 'y',
  'źżž': 'z',
};

/// Case- and variant-insensitive form for matching and sorting text.
///
/// Lowercases (Unicode-aware, so Cyrillic works), strips Latin diacritics, and
/// folds Arabic/Urdu variants: diacritics and tatweel removed, alef forms to
/// bare alef, yeh/alef-maksura/Farsi-yeh to one yeh, Arabic/Persian kaf to
/// one kaf, teh-marbuta and the heh forms to heh.
String foldText(String input) {
  final lower = input.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    if ((rune >= 0x064B && rune <= 0x065F) ||
        rune == 0x0670 ||
        rune == 0x0640) {
      continue;
    }
    switch (rune) {
      case 0x0622 || 0x0623 || 0x0625 || 0x0671:
        out.writeCharCode(0x0627);
      case 0x0649 || 0x064A || 0x06CC || 0x06D2:
        out.writeCharCode(0x06CC);
      case 0x0643 || 0x06A9:
        out.writeCharCode(0x06A9);
      case 0x0629 || 0x06C1 || 0x06BE || 0x06D5:
        out.writeCharCode(0x0647);
      default:
        var mapped = String.fromCharCode(rune);
        if (rune > 0x7F) {
          for (final e in _latinFold.entries) {
            if (e.key.contains(mapped)) {
              mapped = e.value;
              break;
            }
          }
        }
        out.write(mapped);
    }
  }
  return out.toString();
}
