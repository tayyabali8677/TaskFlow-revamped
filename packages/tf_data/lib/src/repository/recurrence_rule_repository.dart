/// The recurrence rule repository. Same pattern as `TaskRepository`.
///
/// A rule is a formula owned by a (template) task; occurrences are computed by
/// `RecurrenceRule` in tf_domain and only exceptions are stored (see
/// `RecurrenceOverrideRepository`). This repository maps between the stored
/// row and the domain rule and enforces **exactly one live rule per task**,
/// which the schema cannot express as a plain UNIQUE constraint (a tombstoned
/// rule must not block a new one).
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// A stored rule: the domain formula plus the persistence facts around it.
final class RecurrenceRuleEntry {
  const RecurrenceRuleEntry({
    required this.id,
    required this.taskId,
    required this.rule,
    this.pausedAt,
  });

  final String id;
  final String taskId;
  final RecurrenceRule rule;

  /// Wall-clock millis when the rule was paused; null while active (D8).
  final int? pausedAt;

  bool get isPaused => pausedAt != null;

  @override
  bool operator ==(Object other) =>
      other is RecurrenceRuleEntry &&
      other.id == id &&
      other.taskId == taskId &&
      other.rule == rule &&
      other.pausedAt == pausedAt;

  @override
  int get hashCode => Object.hash(id, taskId, rule, pausedAt);

  @override
  String toString() => 'RecurrenceRuleEntry($id, task $taskId, '
      '${rule.describe()}${isPaused ? ', paused' : ''})';
}

/// Reads and writes for the `recurrence_rules` table.
final class RecurrenceRuleRepository {
  RecurrenceRuleRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  // ─── Mapping ────────────────────────────────────────────────────────────

  /// Row to entry. Reads both the importer's `date`/`count` end kinds and the
  /// `onDate`/`afterOccurrences` spelling the column documentation uses.
  static RecurrenceRuleEntry entryFromRow(RecurrenceRuleRow row) {
    final RecurrenceEnd end = switch (row.endKind) {
      'never' => const RecurrenceEnd.never(),
      'date' || 'onDate' => RecurrenceEnd.onDate(
          row.endDate ??
              (throw StateError('Rule ${row.id}: date end without a date')),
        ),
      'count' || 'afterOccurrences' => RecurrenceEnd.afterOccurrences(
          row.endAfterOccurrences ??
              (throw StateError('Rule ${row.id}: count end without a count')),
        ),
      final other =>
        throw StateError('Rule ${row.id}: unknown end kind "$other"'),
    };
    return RecurrenceRuleEntry(
      id: row.id,
      taskId: row.taskId,
      rule: RecurrenceRule(
        frequency: Frequency.fromDb(row.frequency),
        startDate: row.startDate,
        interval: row.interval,
        end: end,
      ),
      pausedAt: row.pausedAt,
    );
  }

  /// The column values for [rule] (without tracking columns). Writes the same
  /// `never`/`date`/`count` end kinds the legacy importer writes.
  static ({
    String frequency,
    int interval,
    LocalDate startDate,
    String endKind,
    LocalDate? endDate,
    int? endAfter,
  }) columnsFor(RecurrenceRule rule) {
    final endDate = rule.endDate;
    final count = rule.totalOccurrences;
    return (
      frequency: rule.frequency.dbValue,
      interval: rule.interval,
      startDate: rule.startDate,
      endKind: endDate != null
          ? 'date'
          : count != null
              ? 'count'
              : 'never',
      endDate: endDate,
      endAfter: count,
    );
  }

  // ─── Writes ─────────────────────────────────────────────────────────────

  /// Creates the rule for [taskId]. Throws [StateError] if the task is missing
  /// or deleted, or already has a live rule.
  Future<RecurrenceRuleEntry> create({
    required String taskId,
    required RecurrenceRule rule,
  }) {
    return _db.transaction(() async {
      await _requireLiveTask(taskId);
      if (await _liveRow(taskId: taskId) != null) {
        throw StateError('Task $taskId already has a recurrence rule.');
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      final c = columnsFor(rule);
      await _db.into(_db.recurrenceRules).insert(
            RecurrenceRulesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              taskId: taskId,
              frequency: c.frequency,
              interval: Value(c.interval),
              startDate: c.startDate,
              endKind: Value(c.endKind),
              endDate: Value(c.endDate),
              endAfterOccurrences: Value(c.endAfter),
            ),
          );
      return (await find(id))!;
    });
  }

  /// Replaces the formula of rule [id]. Pause state is untouched.
  Future<RecurrenceRuleEntry> update(String id, RecurrenceRule rule) {
    return _db.transaction(() async {
      await _requireLive(id);
      final stamp = _sync.stamp();
      final c = columnsFor(rule);
      await (_db.update(_db.recurrenceRules)..where((r) => r.id.equals(id)))
          .write(
        RecurrenceRulesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          frequency: Value(c.frequency),
          interval: Value(c.interval),
          startDate: Value(c.startDate),
          endKind: Value(c.endKind),
          endDate: Value(c.endDate),
          endAfterOccurrences: Value(c.endAfter),
        ),
      );
      return (await find(id))!;
    });
  }

  /// Pauses the rule (sets `paused_at`). Pausing a paused rule is a no-op, so
  /// the original pause time is kept.
  Future<RecurrenceRuleEntry> pause(String id) {
    return _db.transaction(() async {
      final row = await _requireLive(id);
      if (row.pausedAt != null) return entryFromRow(row);
      await _setPausedAt(id, _sync.nowMillis);
      return (await find(id))!;
    });
  }

  /// Resumes the rule (clears `paused_at`). No-op when already active.
  Future<RecurrenceRuleEntry> resume(String id) {
    return _db.transaction(() async {
      final row = await _requireLive(id);
      if (row.pausedAt == null) return entryFromRow(row);
      await _setPausedAt(id, null);
      return (await find(id))!;
    });
  }

  /// Soft-deletes the rule and, per the dependency graph, its overrides.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('recurrence_rules', id);

  Future<void> _setPausedAt(String id, int? pausedAt) async {
    final stamp = _sync.stamp();
    await (_db.update(_db.recurrenceRules)..where((r) => r.id.equals(id)))
        .write(
      RecurrenceRulesCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        pausedAt: Value(pausedAt),
      ),
    );
  }

  // ─── Reads ──────────────────────────────────────────────────────────────

  Future<RecurrenceRuleEntry?> find(String id) async {
    final row = await _liveRow(id: id);
    return row == null ? null : entryFromRow(row);
  }

  /// The live rule of [taskId], if any.
  Future<RecurrenceRuleEntry?> forTask(String taskId) async {
    final row = await _liveRow(taskId: taskId);
    return row == null ? null : entryFromRow(row);
  }

  Stream<RecurrenceRuleEntry?> watchForTask(String taskId) {
    final query = _db.select(_db.recurrenceRules)
      ..where((r) => r.taskId.equals(taskId) & r.deletedAt.isNull())
      ..limit(1);
    return query
        .watch()
        .map((rows) => rows.isEmpty ? null : entryFromRow(rows.first));
  }

  /// Every live rule, in id (creation) order.
  Future<List<RecurrenceRuleEntry>> listAll() =>
      _allQuery().get().then((rows) => rows.map(entryFromRow).toList());

  /// Live stream of every live rule (S-18). Re-emits on any write, including
  /// soft deletes.
  Stream<List<RecurrenceRuleEntry>> watchAll() =>
      _allQuery().watch().map((rows) => rows.map(entryFromRow).toList());

  SimpleSelectStatement<$RecurrenceRulesTable, RecurrenceRuleRow> _allQuery() =>
      _db.select(_db.recurrenceRules)
        ..where((r) => r.deletedAt.isNull())
        ..orderBy([(r) => OrderingTerm.asc(r.id)]);

  // ─── Helpers ────────────────────────────────────────────────────────────

  Future<RecurrenceRuleRow?> _liveRow({String? id, String? taskId}) =>
      (_db.select(_db.recurrenceRules)
            ..where(
              (r) =>
                  r.deletedAt.isNull() &
                  (id != null ? r.id.equals(id) : r.taskId.equals(taskId!)),
            )
            ..limit(1))
          .getSingleOrNull();

  Future<RecurrenceRuleRow> _requireLive(String id) async {
    final row = await _liveRow(id: id);
    if (row == null) {
      throw StateError('Recurrence rule $id does not exist or is deleted.');
    }
    return row;
  }

  Future<void> _requireLiveTask(String taskId) async {
    final row = await (_db.select(_db.tasks)
          ..where((t) => t.id.equals(taskId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (row == null) {
      throw StateError('Task $taskId does not exist or is deleted.');
    }
  }
}
