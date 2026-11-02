/// The morning and evening rituals and the weekly review (P4-T14).
///
/// Both are one document each, persisted once (decision D-9): a ritual per
/// (kind, date), a review per week, with ids derived from those keys so a
/// ritual started on two devices the same day is one row. A document is a
/// DRAFT until `completed_at` is set; `step` is the wizard cursor, so a draft
/// resumes where it stopped. Prose columns are Class 6 (a concurrent edit keeps
/// the loser in `sync_conflict`).
///
/// The task lists and the goals snapshot are JSON SNAPSHOTS on purpose: a
/// ritual or review is a historical document and must not change when tasks
/// later do.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'life_ids.dart';
import 'sync_context.dart';
import 'task_repository.dart';
import 'tombstones.dart';

List<String> _stringList(String? json) {
  if (json == null || json.isEmpty) return const [];
  final v = jsonDecode(json);
  return v is List ? [for (final e in v) e.toString()] : const [];
}

/// The decoded snapshots of a ritual.
extension RitualLogRowSnapshots on RitualLogRow {
  /// The task ids shown in the ritual (Top 3, unfinished), as they were.
  List<String> get taskIds => _stringList(taskIdsJson);

  bool get isComplete => completedAt != null;
}

/// The decoded snapshots of a weekly review.
extension WeeklyReviewRowSnapshots on WeeklyReviewRow {
  List<String> get nextPriorities => _stringList(nextPrioritiesJson);

  /// Task ids carried into the next week.
  List<String> get carriedOver => _stringList(carriedOverJson);

  /// The goals as they stood when the review was written.
  Object? get goalsSnapshot =>
      goalsSnapshotJson == null ? null : jsonDecode(goalsSnapshotJson!);

  bool get isComplete => completedAt != null;
}

/// Reads and writes `ritual_logs`.
final class RitualRepository {
  RitualRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  static const kinds = {'morning', 'evening'};

  /// The draft of ([kind], [date]): the stored one if there is, else a new one
  /// at step 0 (a discarded one is revived empty). A completed ritual comes
  /// back as it is.
  Future<RitualLogRow> start(String kind, LocalDate date) {
    _checkKind(kind);
    return _db.transaction(() async {
      final id = ritualLogId(kind, date);
      final existing = await _any(id);
      if (existing != null && existing.deletedAt == null) return existing;
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.ritualLogs).insert(
              RitualLogsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                kind: kind,
                date: date,
              ),
            );
      } else {
        await (_db.update(_db.ritualLogs)..where((r) => r.id.equals(id))).write(
          RitualLogsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
            intention: const Value(null),
            reflection: const Value(null),
            wins: const Value(null),
            taskIdsJson: const Value(null),
            step: const Value(0),
            completedAt: const Value(null),
          ),
        );
      }
      return (await _any(id))!;
    });
  }

  Future<RitualLogRow?> _any(String id) =>
      (_db.select(_db.ritualLogs)..where((r) => r.id.equals(id)))
          .getSingleOrNull();

  /// The live ritual, draft or complete.
  Future<RitualLogRow?> find(String kind, LocalDate date) {
    _checkKind(kind);
    return (_db.select(_db.ritualLogs)
          ..where((r) =>
              r.id.equals(ritualLogId(kind, date)) & r.deletedAt.isNull()))
        .getSingleOrNull();
  }

  /// Saves what the person has written so far. Only the given fields are
  /// written, a save that changes nothing is not stamped, and the ritual must
  /// have been started.
  Future<RitualLogRow> saveDraft(
    String kind,
    LocalDate date, {
    Value<String?> intention = const Value.absent(),
    Value<String?> reflection = const Value.absent(),
    Value<String?> wins = const Value.absent(),
    Value<List<String>> taskIds = const Value.absent(),
    Value<int> step = const Value.absent(),
  }) {
    if (step.present && step.value < 0) {
      throw ArgumentError.value(step.value, 'step', '< 0');
    }
    return _db.transaction(() async {
      final existing = await find(kind, date);
      if (existing == null) {
        throw StateError('No $kind ritual for $date; start it first.');
      }
      final ids = taskIds.present ? jsonEncode(taskIds.value) : null;
      final changed =
          (intention.present && intention.value != existing.intention) ||
              (reflection.present && reflection.value != existing.reflection) ||
              (wins.present && wins.value != existing.wins) ||
              (ids != null && ids != existing.taskIdsJson) ||
              (step.present && step.value != existing.step);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.ritualLogs)..where((r) => r.id.equals(existing.id)))
          .write(
        RitualLogsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          intention: intention,
          reflection: reflection,
          wins: wins,
          taskIdsJson: ids == null ? const Value.absent() : Value(ids),
          step: step,
        ),
      );
      return (await find(kind, date))!;
    });
  }

  /// Moves the wizard cursor.
  Future<RitualLogRow> setStep(String kind, LocalDate date, int step) =>
      saveDraft(kind, date, step: Value(step));

  /// Marks the ritual done. Completing a completed ritual changes nothing.
  Future<RitualLogRow> complete(String kind, LocalDate date) {
    return _db.transaction(() async {
      final existing = await find(kind, date);
      if (existing == null) {
        throw StateError('No $kind ritual for $date; start it first.');
      }
      if (existing.completedAt != null) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.ritualLogs)..where((r) => r.id.equals(existing.id)))
          .write(
        RitualLogsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          completedAt: Value(_sync.nowMillis),
        ),
      );
      return (await find(kind, date))!;
    });
  }

  /// Throws a DRAFT away (a tombstone). Returns whether there was one; a
  /// completed ritual is history and is refused with [StateError].
  Future<bool> discard(String kind, LocalDate date) {
    return _db.transaction(() async {
      final existing = await find(kind, date);
      if (existing == null) return false;
      if (existing.completedAt != null) {
        throw StateError('The $kind ritual of $date is complete.');
      }
      await _tombstones.softDelete('ritual_logs', existing.id);
      return true;
    });
  }

  /// The kinds completed on [date] (the "done today" indicators).
  Future<Set<String>> doneOn(LocalDate date) async {
    final rows = await (_db.select(_db.ritualLogs)
          ..where((r) =>
              r.date.equalsValue(date) &
              r.deletedAt.isNull() &
              r.completedAt.isNotNull()))
        .get();
    return {for (final r in rows) r.kind};
  }

  /// Completed rituals, newest first.
  Future<List<RitualLogRow>> history({int limit = 30}) =>
      (_db.select(_db.ritualLogs)
            ..where((r) => r.deletedAt.isNull() & r.completedAt.isNotNull())
            ..orderBy([
              (r) => OrderingTerm.desc(r.date),
              (r) => OrderingTerm.asc(r.kind),
            ])
            ..limit(limit))
          .get();

  Stream<RitualLogRow?> watch(String kind, LocalDate date) {
    _checkKind(kind);
    return (_db.select(_db.ritualLogs)
          ..where((r) =>
              r.id.equals(ritualLogId(kind, date)) & r.deletedAt.isNull()))
        .watchSingleOrNull();
  }

  static void _checkKind(String kind) {
    if (!kinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'must be morning or evening');
    }
  }
}

/// What [WeeklyReviewRepository.carryForward] did.
final class CarryForwardResult {
  const CarryForwardResult(this.moved, this.skipped);

  /// Tasks now scheduled on the target day.
  final List<String> moved;

  /// Tasks left alone: gone, deleted, or already closed.
  final List<String> skipped;
}

/// Reads and writes `weekly_reviews`.
final class WeeklyReviewRepository {
  WeeklyReviewRepository(this._db, this._sync, this._tombstones, this._tasks);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;
  final TaskRepository _tasks;

  /// The Monday of the week containing [date]: the key of its review.
  static LocalDate weekStartOf(LocalDate date) => startOfWeek(date);

  /// The draft review of the week starting [weekStart] (a Monday): the stored
  /// one, else a new one at step 0 (a discarded one is revived empty).
  Future<WeeklyReviewRow> start(LocalDate weekStart) {
    _checkMonday(weekStart);
    return _db.transaction(() async {
      final id = weeklyReviewId(weekStart);
      final existing = await _any(id);
      if (existing != null && existing.deletedAt == null) return existing;
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.weeklyReviews).insert(
              WeeklyReviewsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                weekStart: weekStart,
              ),
            );
      } else {
        await (_db.update(_db.weeklyReviews)..where((r) => r.id.equals(id)))
            .write(
          WeeklyReviewsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
            reflection: const Value(null),
            nextPrioritiesJson: const Value(null),
            carriedOverJson: const Value(null),
            goalsSnapshotJson: const Value(null),
            step: const Value(0),
            completedAt: const Value(null),
          ),
        );
      }
      return (await _any(id))!;
    });
  }

  Future<WeeklyReviewRow?> _any(String id) =>
      (_db.select(_db.weeklyReviews)..where((r) => r.id.equals(id)))
          .getSingleOrNull();

  Future<WeeklyReviewRow?> find(LocalDate weekStart) {
    _checkMonday(weekStart);
    return (_db.select(_db.weeklyReviews)
          ..where((r) =>
              r.id.equals(weeklyReviewId(weekStart)) & r.deletedAt.isNull()))
        .getSingleOrNull();
  }

  Stream<WeeklyReviewRow?> watch(LocalDate weekStart) {
    _checkMonday(weekStart);
    return (_db.select(_db.weeklyReviews)
          ..where((r) =>
              r.id.equals(weeklyReviewId(weekStart)) & r.deletedAt.isNull()))
        .watchSingleOrNull();
  }

  /// Saves what the person has written so far; only the given fields are
  /// written, and a save that changes nothing is not stamped.
  Future<WeeklyReviewRow> saveDraft(
    LocalDate weekStart, {
    Value<String?> reflection = const Value.absent(),
    Value<List<String>> nextPriorities = const Value.absent(),
    Value<List<String>> carriedOver = const Value.absent(),
    Value<Object?> goalsSnapshot = const Value.absent(),
    Value<int> step = const Value.absent(),
  }) {
    if (step.present && step.value < 0) {
      throw ArgumentError.value(step.value, 'step', '< 0');
    }
    return _db.transaction(() async {
      final existing = await find(weekStart);
      if (existing == null) {
        throw StateError('No review for the week of $weekStart; start it.');
      }
      final next =
          nextPriorities.present ? jsonEncode(nextPriorities.value) : null;
      final carried =
          carriedOver.present ? jsonEncode(carriedOver.value) : null;
      final goals =
          goalsSnapshot.present ? jsonEncode(goalsSnapshot.value) : null;
      final changed =
          (reflection.present && reflection.value != existing.reflection) ||
              (next != null && next != existing.nextPrioritiesJson) ||
              (carried != null && carried != existing.carriedOverJson) ||
              (goals != null && goals != existing.goalsSnapshotJson) ||
              (step.present && step.value != existing.step);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.weeklyReviews)
            ..where((r) => r.id.equals(existing.id)))
          .write(
        WeeklyReviewsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          reflection: reflection,
          nextPrioritiesJson: next == null ? const Value.absent() : Value(next),
          carriedOverJson:
              carried == null ? const Value.absent() : Value(carried),
          goalsSnapshotJson:
              goals == null ? const Value.absent() : Value(goals),
          step: step,
        ),
      );
      return (await find(weekStart))!;
    });
  }

  Future<WeeklyReviewRow> setStep(LocalDate weekStart, int step) =>
      saveDraft(weekStart, step: Value(step));

  /// Marks the review done. Completing a completed review changes nothing.
  Future<WeeklyReviewRow> complete(LocalDate weekStart) {
    return _db.transaction(() async {
      final existing = await find(weekStart);
      if (existing == null) {
        throw StateError('No review for the week of $weekStart; start it.');
      }
      if (existing.completedAt != null) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.weeklyReviews)
            ..where((r) => r.id.equals(existing.id)))
          .write(
        WeeklyReviewsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          completedAt: Value(_sync.nowMillis),
        ),
      );
      return (await find(weekStart))!;
    });
  }

  /// Throws a DRAFT away (a tombstone). Returns whether there was one; a
  /// completed review is history and is refused with [StateError].
  Future<bool> discard(LocalDate weekStart) {
    return _db.transaction(() async {
      final existing = await find(weekStart);
      if (existing == null) return false;
      if (existing.completedAt != null) {
        throw StateError('The review of $weekStart is complete.');
      }
      await _tombstones.softDelete('weekly_reviews', existing.id);
      return true;
    });
  }

  /// Completed reviews, newest week first.
  Future<List<WeeklyReviewRow>> pastReviews({int limit = 52}) =>
      (_db.select(_db.weeklyReviews)
            ..where((r) => r.deletedAt.isNull() & r.completedAt.isNotNull())
            ..orderBy([(r) => OrderingTerm.desc(r.weekStart)])
            ..limit(limit))
          .get();

  /// Schedules each open task of [taskIds] on [toDate] and records the ids in
  /// the review's `carried_over`, in ONE transaction: a failure part-way moves
  /// no task and records nothing. Tasks that are gone, deleted or already
  /// closed are skipped and reported, not an error.
  Future<CarryForwardResult> carryForward(
    LocalDate weekStart,
    List<String> taskIds,
    LocalDate toDate,
  ) {
    return _db.transaction(() async {
      final review = await find(weekStart);
      if (review == null) {
        throw StateError('No review for the week of $weekStart; start it.');
      }
      final moved = <String>[];
      final skipped = <String>[];
      for (final id in taskIds.toSet()) {
        final task = await _tasks.find(id);
        if (task == null ||
            task.status == TaskStatus.completed ||
            task.status == TaskStatus.cancelled) {
          skipped.add(id);
          continue;
        }
        if (task.scheduledDate != toDate) {
          await _tasks.update(id, scheduledDate: Value(toDate));
        }
        moved.add(id);
      }
      await saveDraft(
        weekStart,
        carriedOver: Value({...review.carriedOver, ...moved}.toList()),
      );
      return CarryForwardResult(moved, skipped);
    });
  }

  static void _checkMonday(LocalDate weekStart) {
    if (weekStart.weekday != 1) {
      throw ArgumentError.value(
          weekStart, 'weekStart', 'must be a Monday (ISO week start)');
    }
  }
}
