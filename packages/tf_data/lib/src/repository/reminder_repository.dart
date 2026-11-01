/// The reminder repository: what the user asked to be reminded of.
///
/// Intent only (Class 1, syncs). Whether the OS was told is
/// `ReminderRegistrationStore`. Rows map to and from tf_domain's
/// `ReminderSpec`, which the `ReminderPlanner` consumes.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'recurrence_override_repository.dart';
import 'recurrence_rule_repository.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// The inputs of `ReminderPlanner.plan`, ready to spread into the call.
final class ReminderPlanInput {
  const ReminderPlanInput({
    required this.reminders,
    required this.tasks,
    required this.rules,
    required this.overrides,
  });

  const ReminderPlanInput._empty()
      : reminders = const [],
        tasks = const [],
        rules = const [],
        overrides = const {};

  final List<ReminderSpec> reminders;
  final List<TaskSnapshot> tasks;
  final List<RecurrenceBinding> rules;
  final Map<String, List<OccurrenceOverride>> overrides;

  /// Plans with the repository's data; other arguments as for
  /// `ReminderPlanner.plan`.
  List<PlannedNotification> plan({
    required DateTime now,
    Duration horizon = const Duration(days: 14),
    int cap = 100,
    QuietHours? quietHours,
  }) =>
      ReminderPlanner.plan(
        reminders: reminders,
        tasks: tasks,
        rules: rules,
        overrides: overrides,
        now: now,
        horizon: horizon,
        cap: cap,
        quietHours: quietHours,
      );
}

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

  /// Emits whenever anything the reminder planner reads may have changed: a
  /// task, reminder, recurrence rule or override was written (or tombstoned).
  /// The reconciler (P1-T20) debounces it and re-plans. Emits nothing on
  /// subscribe.
  Stream<void> changes() => _db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          _db.tasks,
          _db.reminders,
          _db.recurrenceRules,
          _db.recurrenceOverrides,
        ]),
      )
      .map((_) {});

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

  /// Everything `ReminderPlanner.plan` needs, for every task that can still
  /// produce a notification. The planner does the windowing (horizon, offsets,
  /// occurrences, quiet hours); this only selects and maps.
  ///
  /// Included: live, undismissed reminders of live tasks that are not
  /// archived, someday or on hold, and that either have a live un-paused
  /// recurrence rule (any status of the template host, since occurrences carry
  /// their own) or are open non-template tasks. Excluded: closed or template
  /// tasks without a rule, and everything belonging to a paused rule.
  ///
  /// Dismissal is per reminder, not per occurrence (see DECISIONS T04-5).
  Future<ReminderPlanInput> loadPlanInput() async {
    final reminderRows = await (_db.select(_db.reminders)
          ..where((r) => r.deletedAt.isNull() & r.dismissedAt.isNull()))
        .get();
    if (reminderRows.isEmpty) return const ReminderPlanInput._empty();

    final taskIds = {for (final r in reminderRows) r.taskId};
    final taskRows = await (_db.select(_db.tasks)
          ..where((t) => t.deletedAt.isNull() & t.id.isIn(taskIds)))
        .get();
    final ruleRows = await (_db.select(_db.recurrenceRules)
          ..where((r) => r.deletedAt.isNull() & r.taskId.isIn(taskIds)))
        .get();
    final ruleByTask = {for (final r in ruleRows) r.taskId: r};

    final tasks = <TaskSnapshot>[];
    final bindings = <RecurrenceBinding>[];
    final kept = <String>{};
    for (final t in taskRows) {
      if (t.isArchived || t.isSomeday || t.status == TaskStatus.onHold) {
        continue;
      }
      final ruleRow = ruleByTask[t.id];
      if (ruleRow != null) {
        if (ruleRow.pausedAt != null) continue;
        bindings.add(RecurrenceBinding(
          taskId: t.id,
          rule: RecurrenceRuleRepository.entryFromRow(ruleRow).rule,
          defaultPriority: t.priority,
        ));
      } else if (t.isTemplate || t.status.isClosed) {
        continue;
      }
      kept.add(t.id);
      tasks.add(TaskSnapshot(
        id: t.id,
        title: t.title,
        status: t.status,
        // The table has no creation column; the planner does not read it.
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          t.updatedAt,
          isUtc: true,
        ),
        dueDate: t.dueDate,
        scheduledDate: t.scheduledDate,
        dueTimeMinute: t.dueTimeMinute,
        estimateMinutes: t.estimateMinutes,
        projectId: t.projectId,
        category: t.category,
        isSomeday: t.isSomeday,
        isTemplate: t.isTemplate,
        isArchived: t.isArchived,
      ));
    }

    final overrides = <String, List<OccurrenceOverride>>{};
    if (bindings.isNotEmpty) {
      final ruleIdToTask = {
        for (final b in bindings) ruleByTask[b.taskId]!.id: b.taskId,
      };
      final overrideRows = await (_db.select(_db.recurrenceOverrides)
            ..where(
                (o) => o.deletedAt.isNull() & o.ruleId.isIn(ruleIdToTask.keys)))
          .get();
      for (final o in overrideRows) {
        overrides
            .putIfAbsent(ruleIdToTask[o.ruleId]!, () => [])
            .add(RecurrenceOverrideRepository.toDomain(o));
      }
    }

    return ReminderPlanInput(
      reminders: [
        for (final r in reminderRows)
          if (kept.contains(r.taskId)) specFromRow(r),
      ],
      tasks: tasks,
      rules: bindings,
      overrides: overrides,
    );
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
