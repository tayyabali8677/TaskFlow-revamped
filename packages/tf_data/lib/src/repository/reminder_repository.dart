/// The reminder repository: what the user asked to be reminded of.
///
/// Intent only (Class 1, syncs). Whether the OS was told is
/// `ReminderRegistrationStore`. Rows map to and from tf_domain's
/// `ReminderSpec`, which the `ReminderPlanner` consumes.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes for the `reminders` table.
final class ReminderRepository {
  ReminderRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  // ─── Mapping ────────────────────────────────────────────────────────────

  static ReminderSpec specFromRow(ReminderRow row) => ReminderSpec(
        id: row.id,
        taskId: row.taskId,
        mode: ReminderMode.fromDb(row.mode),
        offsetMinutes: row.offsetMinutes,
        remindDate: row.remindDate,
        remindMinute: row.remindMinute,
        dismissedAt: row.dismissedAt,
      );

  /// The fields that make two reminders "the same one" (mirrors the
  /// `uq_reminders_identity` index), with the columns a mode does not use
  /// normalised away so equivalent specs compare equal.
  static String _identity(ReminderSpec s) => switch (s.mode) {
        ReminderMode.atDue => 'at_due',
        ReminderMode.beforeDue => 'before_due|${s.offsetMinutes}',
        ReminderMode.absolute => 'absolute|${s.remindDate}|${s.remindMinute}',
      };

  static void _validate(ReminderSpec s) {
    final minute = s.remindMinute;
    if (minute != null && (minute < 0 || minute > 1439)) {
      throw ArgumentError.value(minute, 'remindMinute', 'must be 0..1439');
    }
  }

  // ─── Writes ─────────────────────────────────────────────────────────────

  /// Makes [desired] the complete set of live reminders of [taskId], in one
  /// transaction, writing only the difference.
  ///
  /// * A desired reminder with the same identity as a live one (same mode and
  ///   parameters) is left alone, including its dismissed state.
  /// * A live reminder with no counterpart is soft-deleted.
  /// * A desired reminder whose `id` matches a live reminder that is being
  ///   changed updates that row in place (the id, and so its OS registrations,
  ///   stays stable across an edit).
  /// * Anything else is inserted; a tombstoned row with the same id on the same
  ///   task is revived (undo), otherwise a fresh id is used if the id is taken.
  ///
  /// Duplicate identities in [desired] collapse to the first. Throws
  /// [StateError] if the task is missing or deleted, [ArgumentError] on a spec
  /// belonging to another task or with an out-of-range minute.
  Future<List<ReminderSpec>> setForTask(
    String taskId,
    List<ReminderSpec> desired,
  ) {
    for (final spec in desired) {
      if (spec.taskId != taskId) {
        throw ArgumentError.value(
          spec.taskId,
          'desired',
          'reminder ${spec.id} belongs to a different task',
        );
      }
      _validate(spec);
    }

    return _db.transaction(() async {
      final task = await (_db.select(_db.tasks)
            ..where((t) => t.id.equals(taskId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (task == null) {
        throw StateError('Task $taskId does not exist or is deleted.');
      }

      final live = await _liveRows(taskId);

      final wanted = <String, ReminderSpec>{};
      for (final spec in desired) {
        wanted.putIfAbsent(_identity(spec), () => spec);
      }
      final liveByIdentity = {
        for (final row in live) _identity(specFromRow(row)): row,
      };

      final toRemove = [
        for (final row in live)
          if (!wanted.containsKey(_identity(specFromRow(row)))) row,
      ];
      final toAdd = [
        for (final e in wanted.entries)
          if (!liveByIdentity.containsKey(e.key)) e.value,
      ];

      // Pair an edit (same id, new parameters) so the row keeps its id. No
      // collision is possible: every added identity is absent from the live
      // set, and removed identities are absent from the desired set.
      final removeById = {for (final row in toRemove) row.id: row};
      final inserts = <ReminderSpec>[];
      for (final spec in toAdd) {
        final paired = removeById.remove(spec.id);
        if (paired != null) {
          await _rewrite(spec);
        } else {
          inserts.add(spec);
        }
      }

      for (final row in removeById.values) {
        await _tombstones.softDelete('reminders', row.id);
      }

      for (final spec in inserts) {
        await _insertOrRevive(spec);
      }

      return _liveRows(taskId).then((rows) => rows.map(specFromRow).toList());
    });
  }

  /// Marks the reminder dismissed now. Already-dismissed and missing
  /// reminders are left as they are; returns whether anything changed.
  Future<bool> markDismissed(String reminderId) {
    return _db.transaction(() async {
      final row = await (_db.select(_db.reminders)
            ..where((r) => r.id.equals(reminderId) & r.deletedAt.isNull()))
          .getSingleOrNull();
      if (row == null || row.dismissedAt != null) return false;
      final stamp = _sync.stamp();
      await (_db.update(_db.reminders)..where((r) => r.id.equals(reminderId)))
          .write(
        RemindersCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          dismissedAt: Value(_sync.nowMillis),
        ),
      );
      return true;
    });
  }

  Future<void> _rewrite(ReminderSpec spec) async {
    final stamp = _sync.stamp();
    await (_db.update(_db.reminders)..where((r) => r.id.equals(spec.id))).write(
      RemindersCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        mode: Value(spec.mode.dbValue),
        offsetMinutes: Value(_offsetOf(spec)),
        remindDate: Value(_dateOf(spec)),
        remindMinute: Value(_minuteOf(spec)),
        dismissedAt: Value(spec.dismissedAt),
      ),
    );
  }

  Future<void> _insertOrRevive(ReminderSpec spec) async {
    final existing = await (_db.select(_db.reminders)
          ..where((r) => r.id.equals(spec.id)))
        .getSingleOrNull();
    final stamp = _sync.stamp();
    if (existing == null) {
      await _db.into(_db.reminders).insert(
            _insertCompanion(spec.id, spec, stamp),
          );
    } else if (existing.taskId == spec.taskId && existing.deletedAt != null) {
      await (_db.update(_db.reminders)..where((r) => r.id.equals(spec.id)))
          .write(
        RemindersCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          deletedAt: const Value(null),
          mode: Value(spec.mode.dbValue),
          offsetMinutes: Value(_offsetOf(spec)),
          remindDate: Value(_dateOf(spec)),
          remindMinute: Value(_minuteOf(spec)),
          dismissedAt: Value(spec.dismissedAt),
        ),
      );
    } else {
      // The id belongs to something else (or is live elsewhere): fresh id.
      await _db.into(_db.reminders).insert(
            _insertCompanion(Uuid.v7().toString(), spec, stamp),
          );
    }
  }

  RemindersCompanion _insertCompanion(
    String id,
    ReminderSpec spec,
    Stamp stamp,
  ) =>
      RemindersCompanion.insert(
        id: id,
        hlc: stamp.hlcSql,
        updatedAt: stamp.updatedAt,
        lastDeviceId: stamp.deviceSql,
        taskId: spec.taskId,
        mode: spec.mode.dbValue,
        offsetMinutes: Value(_offsetOf(spec)),
        remindDate: Value(_dateOf(spec)),
        remindMinute: Value(_minuteOf(spec)),
        dismissedAt: Value(spec.dismissedAt),
      );

  // Columns a mode does not use are stored null, so the identity index treats
  // equivalent reminders as equal.
  static int? _offsetOf(ReminderSpec s) =>
      s.mode == ReminderMode.beforeDue ? s.offsetMinutes : null;
  static LocalDate? _dateOf(ReminderSpec s) =>
      s.mode == ReminderMode.absolute ? s.remindDate : null;
  static int? _minuteOf(ReminderSpec s) =>
      s.mode == ReminderMode.absolute ? s.remindMinute : null;

  // ─── Reads ──────────────────────────────────────────────────────────────

  /// The live reminders of [taskId], oldest first.
  Future<List<ReminderSpec>> listForTask(String taskId) =>
      _liveRows(taskId).then((rows) => rows.map(specFromRow).toList());

  /// Live stream of [listForTask]; re-emits on soft delete.
  Stream<List<ReminderSpec>> watchForTask(String taskId) =>
      _taskQuery(taskId).watch().map((rows) => rows.map(specFromRow).toList());

  /// Undismissed reminders of live tasks whose **anchor date** lies in
  /// [from]..[to] inclusive: the task's due date for `at_due` and `before_due`
  /// (before applying the offset), the reminder's own date for `absolute`.
  ///
  /// This is a coarse candidate query, not a fire-time query: the exact moment
  /// depends on due time, default time, quiet hours and recurrence, which is
  /// the `ReminderPlanner`'s job. Callers widen the window by the largest
  /// offset they care about.
  Future<List<ReminderSpec>> listPendingBetween(
    LocalDate from,
    LocalDate to,
  ) async {
    final query = _db.select(_db.reminders).join([
      innerJoin(_db.tasks, _db.tasks.id.equalsExp(_db.reminders.taskId)),
    ])
      ..where(
        _db.reminders.deletedAt.isNull() &
            _db.reminders.dismissedAt.isNull() &
            _db.tasks.deletedAt.isNull(),
      )
      ..orderBy([OrderingTerm.asc(_db.reminders.id)]);

    final result = <ReminderSpec>[];
    for (final row in await query.get()) {
      final reminder = row.readTable(_db.reminders);
      final spec = specFromRow(reminder);
      final anchor = spec.mode == ReminderMode.absolute
          ? spec.remindDate
          : row.readTable(_db.tasks).dueDate;
      if (anchor != null && anchor >= from && anchor <= to) result.add(spec);
    }
    return result;
  }

  SimpleSelectStatement<$RemindersTable, ReminderRow> _taskQuery(
    String taskId,
  ) =>
      _db.select(_db.reminders)
        ..where((r) => r.taskId.equals(taskId) & r.deletedAt.isNull())
        ..orderBy([(r) => OrderingTerm.asc(r.id)]);

  Future<List<ReminderRow>> _liveRows(String taskId) =>
      _taskQuery(taskId).get();
}
