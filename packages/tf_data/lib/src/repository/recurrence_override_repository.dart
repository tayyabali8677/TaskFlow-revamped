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

/// Thrown when an occurrence action targets a rule that was deleted (on this
/// or another device) while the action was being made.
final class RecurrenceRuleGone extends StateError {
  RecurrenceRuleGone(this.ruleId)
      : super('Recurrence rule $ruleId does not exist or is deleted.');

  final String ruleId;
}

/// Thrown by `RecurrenceOverrideRepository.apply` when the rule is paused: a
/// paused rule shows no occurrences, so there is nothing to change.
final class RecurrenceRulePaused extends StateError {
  RecurrenceRulePaused(this.ruleId)
      : super('Recurrence rule $ruleId is paused.');

  final String ruleId;
}

/// Thrown by `undo` when the override is no longer as the action left it, so
/// reversing the action could clobber a newer edit.
final class OverrideChangedSince extends StateError {
  OverrideChangedSince(this.ruleId, this.occurrenceDate)
      : super('Override of $ruleId on $occurrenceDate changed since.');

  final String ruleId;
  final LocalDate occurrenceDate;
}

/// What one [RecurrenceOverrideRepository.apply] did, and what an undo needs.
final class OverrideChange {
  const OverrideChange({
    required this.ruleId,
    required this.occurrenceDate,
    required this.before,
    required this.after,
    required this.hlc,
    required this.changed,
  });

  final String ruleId;

  /// The scheduled date (the identity of the occurrence).
  final LocalDate occurrenceDate;

  /// The state read inside the write's transaction.
  final OverrideState before;
  final OverrideState after;

  /// The `hlc` the write left on the row (the tombstone's when it cleared the
  /// override). An undo only runs while the row still carries it.
  final String hlc;

  /// False when the edit changed nothing, so there was no write.
  final bool changed;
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
      if (rule == null) throw RecurrenceRuleGone(ruleId);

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
      await apply(ruleId, occurrenceDate, edit);
      return find(ruleId, occurrenceDate);
    });
  }

  static OverrideState _stateOf(RecurrenceOverrideRow? row) => row == null
      ? const OverrideState()
      : OverrideState(
          status: row.status,
          rescheduledTo: row.rescheduledTo,
          priority: row.priority,
          notes: row.notes,
        );

  Future<RecurrenceOverrideRow?> _findAny(
    String ruleId,
    LocalDate date,
  ) =>
      (_db.select(_db.recurrenceOverrides)
            ..where((o) => o.id.equals(idFor(ruleId, date))))
          .getSingleOrNull();

  Future<void> _requireLiveRule(String ruleId) async {
    final rule = await (_db.select(_db.recurrenceRules)
          ..where((r) => r.id.equals(ruleId) & r.deletedAt.isNull()))
        .getSingleOrNull();
    if (rule == null) throw RecurrenceRuleGone(ruleId);
    if (rule.pausedAt != null) throw RecurrenceRulePaused(ruleId);
  }

  /// [modify] that reports what it did: the state before (read inside the
  /// transaction), the state after and the `hlc` left on the row, which is
  /// what [undo] checks. An edit that changes nothing writes nothing
  /// (`changed` false). Throws [RecurrenceRuleGone] when the rule was deleted
  /// and [RecurrenceRulePaused] when it is paused.
  Future<OverrideChange> apply(
    String ruleId,
    LocalDate occurrenceDate,
    OverrideState Function(OverrideState current) edit,
  ) {
    return _db.transaction(() async {
      await _requireLiveRule(ruleId);
      return _apply(ruleId, occurrenceDate, edit);
    });
  }

  Future<OverrideChange> _apply(
    String ruleId,
    LocalDate occurrenceDate,
    OverrideState Function(OverrideState current) edit,
  ) async {
    final live = await find(ruleId, occurrenceDate);
    final before = _stateOf(live);
    final next = edit(before);
    if (next == before) {
      return OverrideChange(
        ruleId: ruleId,
        occurrenceDate: occurrenceDate,
        before: before,
        after: next,
        hlc: live?.hlc ?? '',
        changed: false,
      );
    }
    if (next.isEmpty) {
      await clear(ruleId, occurrenceDate);
    } else {
      await upsert(
        ruleId,
        occurrenceDate,
        status: next.status,
        rescheduledTo: next.rescheduledTo,
        priority: next.priority,
        notes: next.notes,
      );
    }
    final written = (await _findAny(ruleId, occurrenceDate))!;
    return OverrideChange(
      ruleId: ruleId,
      occurrenceDate: occurrenceDate,
      before: before,
      after: next,
      hlc: written.hlc,
      changed: true,
    );
  }

  /// [apply] to several occurrences of one rule in a single transaction: all
  /// or nothing.
  Future<List<OverrideChange>> applyAll(
    String ruleId,
    Iterable<LocalDate> dates,
    OverrideState Function(LocalDate date, OverrideState current) edit,
  ) {
    return _db.transaction(() async {
      await _requireLiveRule(ruleId);
      return [
        for (final d in dates) await _apply(ruleId, d, (c) => edit(d, c)),
      ];
    });
  }

  /// Reverses [change], but only while the row still carries the `hlc` the
  /// change left (nothing edited, cleared or re-set it since). Otherwise
  /// throws [OverrideChangedSince] and writes nothing.
  Future<void> undo(OverrideChange change) => undoAll([change]);

  /// [undo] for several changes: every one must still be as left, else none is
  /// reversed.
  Future<void> undoAll(List<OverrideChange> changes) {
    return _db.transaction(() async {
      for (final c in changes.where((c) => c.changed)) {
        final row = await _findAny(c.ruleId, c.occurrenceDate);
        if (row == null || row.hlc != c.hlc) {
          throw OverrideChangedSince(c.ruleId, c.occurrenceDate);
        }
        // A rule deleted since: its overrides are tombstoned with it, and
        // reviving one under a dead rule would orphan it.
        final rule = await (_db.select(_db.recurrenceRules)
              ..where((r) => r.id.equals(c.ruleId) & r.deletedAt.isNull()))
            .getSingleOrNull();
        if (rule == null)
          throw OverrideChangedSince(c.ruleId, c.occurrenceDate);
      }
      for (final c in changes.reversed.where((c) => c.changed)) {
        final b = c.before;
        if (b.isEmpty) {
          await clear(c.ruleId, c.occurrenceDate);
        } else {
          await upsert(
            c.ruleId,
            c.occurrenceDate,
            status: b.status,
            rescheduledTo: b.rescheduledTo,
            priority: b.priority,
            notes: b.notes,
          );
        }
      }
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
