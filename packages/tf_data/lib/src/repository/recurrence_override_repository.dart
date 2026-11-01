/// The recurrence override repository.
///
/// One row per touched occurrence, identified by the deterministic id
/// `uuidv5(rule_id|occurrence_date)` (sync spec section 7), where the date is
/// the **scheduled** date, never the rescheduled one.
///
/// **Revive on collision.** Because the id is derived, clearing an override and
/// setting it again (undo/redo, or clear then reschedule) targets the same
/// primary key as the tombstone. [upsert] therefore updates the row if it
/// exists, tombstoned or not, and clears `deleted_at`, instead of inserting.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// The editable fields of one override.
///
/// [copyWith] takes drift `Value`s so "leave alone" (absent) and "set to null"
/// (`Value(null)`) are distinct.
final class OverrideState {
  const OverrideState({
    this.status,
    this.rescheduledTo,
    this.priority,
    this.notes,
  });

  final TaskStatus? status;
  final LocalDate? rescheduledTo;
  final Priority? priority;
  final String? notes;

  /// Nothing set: equivalent to having no override at all.
  bool get isEmpty =>
      status == null &&
      rescheduledTo == null &&
      priority == null &&
      notes == null;

  OverrideState copyWith({
    Value<TaskStatus?> status = const Value.absent(),
    Value<LocalDate?> rescheduledTo = const Value.absent(),
    Value<Priority?> priority = const Value.absent(),
    Value<String?> notes = const Value.absent(),
  }) =>
      OverrideState(
        status: status.present ? status.value : this.status,
        rescheduledTo:
            rescheduledTo.present ? rescheduledTo.value : this.rescheduledTo,
        priority: priority.present ? priority.value : this.priority,
        notes: notes.present ? notes.value : this.notes,
      );

  @override
  bool operator ==(Object other) =>
      other is OverrideState &&
      other.status == status &&
      other.rescheduledTo == rescheduledTo &&
      other.priority == priority &&
      other.notes == notes;

  @override
  int get hashCode => Object.hash(status, rescheduledTo, priority, notes);
}

/// Reads and writes for the `recurrence_overrides` table.
final class RecurrenceOverrideRepository {
  RecurrenceOverrideRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// The row id for an override; exposed for tests and the importer.
  static String idFor(String ruleId, LocalDate occurrenceDate) =>
      recurrenceOverrideId(ruleId, occurrenceDate).toString();

  /// Row to domain. A null stored status means "not touched by status", which
  /// the domain spells pending.
  static OccurrenceOverride toDomain(RecurrenceOverrideRow row) =>
      OccurrenceOverride(
        scheduledDate: row.occurrenceDate,
        status: row.status ?? TaskStatus.pending,
        rescheduledTo: row.rescheduledTo,
        priority: row.priority,
        notes: row.notes,
      );

  /// Sets the override for [ruleId] on [occurrenceDate] to exactly the given
  /// values (an absent argument is stored as null, so a second call replaces
  /// the first rather than merging with it). Creates, updates or revives; there
  /// is always exactly one row per (rule, date).
  ///
  /// Throws [StateError] if the rule is missing or deleted.
  Future<RecurrenceOverrideRow> upsert(
    String ruleId,
    LocalDate occurrenceDate, {
    TaskStatus? status,
    LocalDate? rescheduledTo,
    Priority? priority,
    String? notes,
  }) {
    return _db.transaction(() async {
      final rule = await (_db.select(_db.recurrenceRules)
            ..where((r) => r.id.equals(ruleId) & r.deletedAt.isNull()))
          .getSingleOrNull();
      if (rule == null) {
        throw StateError(
          'Recurrence rule $ruleId does not exist or is deleted.',
        );
      }

      final id = idFor(ruleId, occurrenceDate);
      final stamp = _sync.stamp();
      final existing = await (_db.select(_db.recurrenceOverrides)
            ..where((o) => o.id.equals(id)))
          .getSingleOrNull();

      if (existing == null) {
        await _db.into(_db.recurrenceOverrides).insert(
              RecurrenceOverridesCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                ruleId: ruleId,
                occurrenceDate: occurrenceDate,
                rescheduledTo: Value(rescheduledTo),
                status: Value(status),
                priority: Value(priority),
                notes: Value(notes),
              ),
            );
      } else {
        await (_db.update(_db.recurrenceOverrides)
              ..where((o) => o.id.equals(id)))
            .write(
          RecurrenceOverridesCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            // Revive: a tombstoned row comes back live.
            deletedAt: const Value(null),
            rescheduledTo: Value(rescheduledTo),
            status: Value(status),
            priority: Value(priority),
            notes: Value(notes),
          ),
        );
      }
      return (await find(ruleId, occurrenceDate))!;
    });
  }

  /// Read-modify-write in one transaction: [edit] receives the current live
  /// state (empty when there is no live override, so a tombstoned row starts
  /// clean) and returns the new one, which is stored with [upsert]
  /// (create/update/revive). Use this for the S-19 flows ("complete, then
  /// reschedule" keeps status and notes); [upsert] stays the replace-all
  /// primitive.
  ///
  /// If the edit leaves nothing set the override is cleared and null returned.
  /// An exception from [edit] writes nothing.
  Future<RecurrenceOverrideRow?> modify(
    String ruleId,
    LocalDate occurrenceDate,
    OverrideState Function(OverrideState current) edit,
  ) {
    return _db.transaction(() async {
      final row = await find(ruleId, occurrenceDate);
      final current = row == null
          ? const OverrideState()
          : OverrideState(
              status: row.status,
              rescheduledTo: row.rescheduledTo,
              priority: row.priority,
              notes: row.notes,
            );
      final next = edit(current);
      if (next.isEmpty) {
        await clear(ruleId, occurrenceDate);
        return null;
      }
      return upsert(
        ruleId,
        occurrenceDate,
        status: next.status,
        rescheduledTo: next.rescheduledTo,
        priority: next.priority,
        notes: next.notes,
      );
    });
  }

  /// Removes the override (soft delete), returning the occurrence to what the
  /// rule says. Returns whether a live override existed.
  /// Sets only the status of one occurrence (complete, skip, reopen from a
  /// notification button), keeping its other override fields.
  Future<RecurrenceOverrideRow?> setStatus(
    String ruleId,
    LocalDate occurrenceDate,
    TaskStatus status,
  ) =>
      modify(
        ruleId,
        occurrenceDate,
        (cur) => cur.copyWith(status: Value(status)),
      );

  Future<bool> clear(String ruleId, LocalDate occurrenceDate) async {
    final counts = await _tombstones.softDelete(
      'recurrence_overrides',
      idFor(ruleId, occurrenceDate),
    );
    return !counts.isEmpty;
  }

  /// The live override for the occurrence, if any.
  Future<RecurrenceOverrideRow?> find(String ruleId, LocalDate date) =>
      (_db.select(_db.recurrenceOverrides)
            ..where(
              (o) => o.id.equals(idFor(ruleId, date)) & o.deletedAt.isNull(),
            ))
          .getSingleOrNull();

  /// Every live override of [ruleId], by scheduled date.
  Future<List<OccurrenceOverride>> forRule(String ruleId) =>
      _ruleQuery(ruleId).get().then((rows) => rows.map(toDomain).toList());

  /// Live stream of [forRule]; re-emits on clear.
  Stream<List<OccurrenceOverride>> watchForRule(String ruleId) =>
      _ruleQuery(ruleId).watch().map((rows) => rows.map(toDomain).toList());

  SimpleSelectStatement<$RecurrenceOverridesTable, RecurrenceOverrideRow>
      _ruleQuery(String ruleId) => _db.select(_db.recurrenceOverrides)
        ..where((o) => o.ruleId.equals(ruleId) & o.deletedAt.isNull())
        ..orderBy([(o) => OrderingTerm.asc(o.occurrenceDate)]);
}
