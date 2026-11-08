/// The focus session history (P3-T03).
///
/// A row is one finished phase (work, short break or long break). Class 2
/// append-only: written once, never edited, merged by union. The only change a
/// row ever sees afterwards is its tombstone (the user deleting it from the
/// history), through `TombstoneService`.
///
/// Sessions point at a task by id with **no foreign key** and keep a title
/// snapshot, so a completed or deleted task neither blocks nor erases its own
/// history. "Time logged" on a task is therefore derived here by summing its
/// sessions, never stored on the task.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'listener_guard.dart';
import 'sync_context.dart';
import 'time_ids.dart';
import 'tombstones.dart';

/// One day of focus, derived.
final class FocusDayTotals {
  const FocusDayTotals({
    required this.workSeconds,
    required this.completedWorkSessions,
    required this.breakSeconds,
  });

  /// Actual seconds of every work phase, finished or cut short.
  final int workSeconds;

  /// Work phases that ran to their end.
  final int completedWorkSessions;

  /// Actual seconds of breaks.
  final int breakSeconds;

  @override
  bool operator ==(Object other) =>
      other is FocusDayTotals &&
      other.workSeconds == workSeconds &&
      other.completedWorkSessions == completedWorkSessions &&
      other.breakSeconds == breakSeconds;

  @override
  int get hashCode =>
      Object.hash(workSeconds, completedWorkSessions, breakSeconds);

  @override
  String toString() => 'FocusDayTotals(work ${workSeconds}s, '
      '$completedWorkSessions done, break ${breakSeconds}s)';
}

/// Reads and writes `focus_sessions`.
final class FocusSessionRepository {
  FocusSessionRepository(
    this._db,
    this._sync,
    this._tombstones, {
    this.progress,
    ListenerGuard? guard,
  }) : _guard = guard ?? ListenerGuard(_db);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Told about every new finished work phase, a deleted session and a
  /// restored one, inside the write, through [_guard].
  final ProgressListener? progress;
  final ListenerGuard _guard;

  /// The id this install gives [recordId] (a `FocusRecord.id`).
  static String idFor(DeviceId device, String recordId) =>
      focusSessionId(device, recordId);

  // ── writes ──────────────────────────────────────────────────────────────

  /// Records [record]. Idempotent: if this install already holds the session
  /// (live or deleted) nothing is written and the stored row comes back, so a
  /// restore that replays a phase twice, or a session the user already deleted,
  /// never produces a second row or a revival.
  ///
  /// Throws [ArgumentError], writing nothing, for a record that cannot be a
  /// real phase (negative length, ending before it began).
  Future<FocusSessionRow> append(FocusRecord record,
      {String? soundUsed}) async {
    _check(record);
    return _db.transaction(() async {
      final id = idFor(_sync.deviceId, record.id);
      final existing = await _any(id);
      if (existing != null) return existing;
      final stamp = _sync.stamp();
      await _db.into(_db.focusSessions).insert(
            FocusSessionsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              taskId: Value(record.taskId),
              taskTitleSnapshot: Value(record.taskTitle),
              kind: record.kind.dbValue,
              startedAt: record.startedAtMs,
              endedAt: record.endedAtMs,
              plannedSeconds: record.plannedSeconds,
              actualSeconds: record.actualSeconds,
              completed: record.completed,
              localDate: record.localDate,
              soundUsed: Value(soundUsed),
            ),
          );
      final row = (await _any(id))!;
      await _awardLogged(row);
      return row;
    });
  }

  /// [append] for several records in one transaction, in order.
  Future<List<FocusSessionRow>> appendAll(
    Iterable<FocusRecord> records, {
    String? soundUsed,
  }) async {
    final list = records.toList();
    for (final r in list) {
      _check(r);
    }
    return _db.transaction(() async => [
          for (final r in list) await append(r, soundUsed: soundUsed),
        ]);
  }

  void _check(FocusRecord r) {
    if (r.endedAtMs < r.startedAtMs) {
      throw ArgumentError.value(
          r.endedAtMs, 'endedAtMs', 'ends before it began');
    }
    if (r.plannedSeconds < 0 || r.actualSeconds < 0) {
      throw ArgumentError.value(r, 'record', 'has a negative length');
    }
  }

  /// Deletes a session from the history (a tombstone). The returned counts
  /// carry the delete's clock for [restore]. Deleting a deleted session
  /// changes nothing.
  Future<SubtreeCounts> delete(String id) => _db.transaction(() async {
        final counts = await _tombstones.softDelete('focus_sessions', id);
        final p = progress;
        if (p != null && counts.total > 0) {
          await _guard.run(
            'ProgressListener.onFocusRemoved',
            () => p.onFocusRemoved(id),
          );
        }
        return counts;
      });

  /// Undoes [delete]. Refused with [RestoreRefused] if the row changed since
  /// the delete [expectedHlc] came from (deleted again, say), and with a
  /// [StateError] if the session is not deleted.
  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _db.transaction(() async {
        final counts = await _tombstones.restore('focus_sessions', id,
            expectedHlc: expectedHlc);
        final row = await find(id);
        if (row != null) await _awardLogged(row);
        return counts;
      });

  /// Tells [progress] about a finished work phase (not a break, not one that
  /// was cut short).
  Future<void> _awardLogged(FocusSessionRow row) async {
    final p = progress;
    if (p == null || row.kind != FocusPhase.work.dbValue || !row.completed) {
      return;
    }
    final minutes = (row.actualSeconds / 60).round();
    await _guard.run(
      'ProgressListener.onFocusLogged',
      () => p.onFocusLogged(row.id, minutes),
    );
  }

  // ── reads ───────────────────────────────────────────────────────────────

  Future<FocusSessionRow?> find(String id) => (_db.select(_db.focusSessions)
        ..where((s) => s.id.equals(id) & s.deletedAt.isNull()))
      .getSingleOrNull();

  Future<FocusSessionRow?> _any(String id) =>
      (_db.select(_db.focusSessions)..where((s) => s.id.equals(id)))
          .getSingleOrNull();

  /// Live sessions whose start date is in [from]..[to] (inclusive), oldest
  /// start first.
  Stream<List<FocusSessionRow>> watchRange(LocalDate from, LocalDate to) {
    final query = _db.select(_db.focusSessions)
      ..where(
        (s) =>
            s.deletedAt.isNull() &
            s.localDate.isBiggerOrEqual(Variable<String>(from.toString())) &
            s.localDate.isSmallerOrEqual(Variable<String>(to.toString())),
      )
      ..orderBy([
        (s) => OrderingTerm.asc(s.startedAt),
        (s) => OrderingTerm.asc(s.id),
      ]);
    return query.watch();
  }

  static const _totalsSql = 'SELECT local_date, '
      "SUM(CASE WHEN kind = 'work' THEN actual_seconds ELSE 0 END) AS work, "
      "SUM(CASE WHEN kind = 'work' AND completed = 1 THEN 1 ELSE 0 END) AS done, "
      "SUM(CASE WHEN kind <> 'work' THEN actual_seconds ELSE 0 END) AS brk "
      'FROM focus_sessions WHERE deleted_at IS NULL '
      'AND local_date BETWEEN ? AND ? GROUP BY local_date';

  Map<LocalDate, FocusDayTotals> _totals(List<QueryRow> rows) => {
        for (final r in rows)
          LocalDate.parse(r.read<String>('local_date')): FocusDayTotals(
            workSeconds: r.read<int>('work'),
            completedWorkSessions: r.read<int>('done'),
            breakSeconds: r.read<int>('brk'),
          ),
      };

  List<Variable<String>> _range(LocalDate from, LocalDate to) =>
      [Variable<String>(from.toString()), Variable<String>(to.toString())];

  /// Per-day totals for [from]..[to]; days with no session are absent. A
  /// session counts for the day it started on.
  Future<Map<LocalDate, FocusDayTotals>> totalsByDay(
    LocalDate from,
    LocalDate to,
  ) async =>
      _totals(await _db.customSelect(_totalsSql,
          variables: _range(from, to), readsFrom: {_db.focusSessions}).get());

  /// [totalsByDay] as a live stream.
  Stream<Map<LocalDate, FocusDayTotals>> watchTotalsByDay(
    LocalDate from,
    LocalDate to,
  ) =>
      _db
          .customSelect(_totalsSql,
              variables: _range(from, to), readsFrom: {_db.focusSessions})
          .watch()
          .map(_totals);

  /// Seconds of work logged against [taskId]: derived, never stored on the
  /// task.
  Future<int> timeLoggedSeconds(String taskId) async {
    final row = await _db.customSelect(
      'SELECT COALESCE(SUM(actual_seconds), 0) AS s FROM focus_sessions '
      "WHERE deleted_at IS NULL AND kind = 'work' AND task_id = ?",
      variables: [Variable<String>(taskId)],
      readsFrom: {_db.focusSessions},
    ).getSingle();
    return row.read<int>('s');
  }

  /// The run of consecutive days with at least one completed work session,
  /// ending on [today] or, if today has none yet, on yesterday (the day is not
  /// over, so it does not break the streak). Derived on every call.
  Future<int> streak({required LocalDate today}) async {
    final rows = await _db.customSelect(
      'SELECT DISTINCT local_date FROM focus_sessions '
      "WHERE deleted_at IS NULL AND kind = 'work' AND completed = 1 "
      'AND local_date <= ? ORDER BY local_date DESC',
      variables: [Variable<String>(today.toString())],
      readsFrom: {_db.focusSessions},
    ).get();
    final days = {
      for (final r in rows) LocalDate.parse(r.read<String>('local_date')),
    };
    var day = days.contains(today) ? today : today.addDays(-1);
    var run = 0;
    while (days.contains(day)) {
      run++;
      day = day.addDays(-1);
    }
    return run;
  }
}
