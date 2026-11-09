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
import 'recurrence_override_repository.dart';
import 'sync_context.dart';
import 'task_queries.dart';
import 'task_repository.dart';
import 'tombstones.dart';

/// Thrown by [RecurrenceRuleRepository.create] when the task already has a
/// live rule. A `StateError` subtype so older callers keep working; the rule
/// form catches this one and says so beside the field.
final class RuleAlreadyExists extends StateError {
  RuleAlreadyExists(this.taskId)
      : super('Task $taskId already has a recurrence rule.');

  final String taskId;
}

/// What deleting a rule did, and what undoing it needs. Returned by
/// [RecurrenceRuleRepository.delete] and taken by its `restore`.
final class RuleRemoval {
  const RuleRemoval({
    required this.ruleId,
    required this.taskId,
    required this.counts,
    required this.hostCleared,
  });

  final String ruleId;

  /// The task that hosted the rule.
  final String taskId;

  /// The rule and its overrides that were tombstoned (with `deleteHlc`).
  final SubtreeCounts counts;

  /// Whether the host was a hidden template and was made a normal task again.
  /// An undo hides it again only in that case.
  final bool hostCleared;

  /// The stamp the delete left on the rule (what `restore` is pinned to).
  String? get deleteHlc => counts.deleteHlc;
}

/// A rule with its template host task and its live overrides: everything the
/// lists need to project occurrences, read in one go.
final class RecurrenceSeries {
  const RecurrenceSeries({
    required this.entry,
    required this.template,
    required this.overrides,
  });

  final RecurrenceRuleEntry entry;

  /// The host task (title, priority, due time, estimate, project).
  final TaskRow template;
  final List<OccurrenceOverride> overrides;

  /// The domain binding. A paused rule projects nothing; the template's
  /// priority is the default for occurrences without their own.
  RecurrenceBinding get binding => RecurrenceBinding(
        taskId: entry.taskId,
        rule: entry.rule,
        paused: entry.isPaused,
        defaultPriority: template.priority,
      );

  TaskSnapshot get snapshot => snapshotOf(template, withCreatedAt: false);
}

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
  ///
  /// With [hostTask] the task becomes a template host (`is_template`), so it
  /// stops appearing as a task of its own and its occurrences take its place
  /// in the lists. Done in the same transaction as the rule.
  Future<RecurrenceRuleEntry> create({
    required String taskId,
    required RecurrenceRule rule,
    bool hostTask = false,
  }) {
    return _db.transaction(() async {
      await _requireLiveTask(taskId);
      if (await _liveRow(taskId: taskId) != null) {
        throw RuleAlreadyExists(taskId);
      }
      if (hostTask) await _flagTemplate(taskId);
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

  /// A new series from scratch: the template task and its rule in one
  /// transaction (S-18 "New rule"). A failure on either leaves nothing.
  Future<RecurrenceRuleEntry> createWithTemplate({
    required String title,
    required RecurrenceRule rule,
    Priority priority = Priority.medium,
    String? projectId,
    int? dueTimeMinute,
    int? estimateMinutes,
  }) {
    return _db.transaction(() async {
      final task = await TaskRepository(_db, _sync, _tombstones).create(
        title: title.trim(),
        priority: priority,
        projectId: projectId,
        dueTimeMinute: dueTimeMinute,
        estimateMinutes: estimateMinutes,
      );
      return create(taskId: task.id, rule: rule, hostTask: true);
    });
  }

  Future<void> _flagTemplate(String taskId) async {
    final stamp = _sync.stamp();
    await (_db.update(_db.tasks)..where((t) => t.id.equals(taskId))).write(
      TasksCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        isTemplate: const Value(true),
      ),
    );
  }

  /// Replaces the formula of rule [id]. The pause state is left alone unless
  /// [paused] is given: true pauses (keeping the original pause time when
  /// already paused), false resumes. One write, so a form that edits both never
  /// half-saves.
  Future<RecurrenceRuleEntry> update(
    String id,
    RecurrenceRule rule, {
    bool? paused,
  }) {
    return _db.transaction(() async {
      final current = await _requireLive(id);
      final stamp = _sync.stamp();
      final c = columnsFor(rule);
      final pausedAt = paused == null
          ? const Value<int?>.absent()
          : Value<int?>(
              paused ? (current.pausedAt ?? _sync.nowMillis) : null,
            );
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
          pausedAt: pausedAt,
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

  /// What [delete] of rule [id] would remove (the rule and its live overrides).
  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('recurrence_rules', id);

  /// Soft-deletes the rule and, per the dependency graph, its overrides. The
  /// host task, if it was a hidden template, becomes a normal task again in the
  /// same transaction (a stamped write), so it is never left hidden with its
  /// notes, subtasks and tags orphaned. This is the "stop repeating, keep the
  /// task" operation; deleting the task itself is `TaskRepository.delete`.
  ///
  /// Pausing is different: [pause] leaves the host untouched.
  Future<RuleRemoval> delete(String id) {
    return _db.transaction(() async {
      final row = await _requireLive(id);
      final counts = await _tombstones.softDelete('recurrence_rules', id);
      final cleared = await _clearTemplate(row.taskId);
      return RuleRemoval(
        ruleId: id,
        taskId: row.taskId,
        counts: counts,
        hostCleared: cleared,
      );
    });
  }

  /// Undoes [delete]: revives the rule and the overrides that went with it
  /// (only while the rule still carries the delete's stamp), and hides the host
  /// again if the delete had un-hidden it. One transaction. Throws
  /// [RestoreRefused] when the rule changed since or the task has a new rule,
  /// and [RestoreBlocked] when the task is deleted.
  Future<SubtreeCounts> restore(RuleRemoval removal) {
    final hlc = removal.deleteHlc;
    if (hlc == null) throw RestoreRefused('recurrence_rules', removal.ruleId);
    return _tombstones.restore(
      'recurrence_rules',
      removal.ruleId,
      expectedHlc: hlc,
      inTransaction: () async {
        final live = await (_db.select(_db.recurrenceRules)
              ..where(
                (r) => r.taskId.equals(removal.taskId) & r.deletedAt.isNull(),
              ))
            .get();
        if (live.length > 1) {
          throw RestoreRefused('recurrence_rules', removal.ruleId);
        }
        if (removal.hostCleared) await _flagTemplate(removal.taskId);
      },
    );
  }

  /// Clears `is_template` on a live host with a stamped write. Returns whether
  /// anything changed.
  Future<bool> _clearTemplate(String taskId) async {
    final stamp = _sync.stamp();
    final n = await (_db.update(_db.tasks)
          ..where(
            (t) =>
                t.id.equals(taskId) &
                t.deletedAt.isNull() &
                t.isTemplate.equals(true),
          ))
        .write(
      TasksCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        isTemplate: const Value(false),
      ),
    );
    return n > 0;
  }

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

  /// Every live rule with its live template task and live overrides, in rule
  /// (creation) order. A rule whose template is gone is left out.
  Future<List<RecurrenceSeries>> listSeries() async {
    final joined = await (_db.select(_db.recurrenceRules).join([
      innerJoin(
        _db.tasks,
        _db.tasks.id.equalsExp(_db.recurrenceRules.taskId),
      ),
    ])
          ..where(
            _db.recurrenceRules.deletedAt.isNull() &
                _db.tasks.deletedAt.isNull(),
          )
          ..orderBy([OrderingTerm.asc(_db.recurrenceRules.id)]))
        .get();
    if (joined.isEmpty) return const [];
    final ids = {for (final r in joined) r.readTable(_db.recurrenceRules).id};
    final overrideRows = await (_db.select(_db.recurrenceOverrides)
          ..where((o) => o.deletedAt.isNull() & o.ruleId.isIn(ids))
          ..orderBy([(o) => OrderingTerm.asc(o.occurrenceDate)]))
        .get();
    final byRule = <String, List<OccurrenceOverride>>{};
    for (final o in overrideRows) {
      byRule
          .putIfAbsent(o.ruleId, () => [])
          .add(RecurrenceOverrideRepository.toDomain(o));
    }
    return [
      for (final r in joined)
        RecurrenceSeries(
          entry: entryFromRow(r.readTable(_db.recurrenceRules)),
          template: r.readTable(_db.tasks),
          overrides: byRule[r.readTable(_db.recurrenceRules).id] ?? const [],
        ),
    ];
  }

  /// Live [listSeries]: re-emits on any write to rules, overrides or tasks.
  ///
  /// Drift shares one stream per SQL text and ignores `readsFrom` for the
  /// later of two matching streams, so every constant-SQL watch needs its own
  /// text (the alias): two sharing `SELECT 1` made one follow the other's
  /// tables.
  Stream<List<RecurrenceSeries>> watchSeries() => _db
      .customSelect(
        'SELECT 1 AS watch_recurrence_series',
        readsFrom: {_db.recurrenceRules, _db.recurrenceOverrides, _db.tasks},
      )
      .watch()
      .asyncMap((_) => listSeries());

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
    if (row == null) throw RecurrenceRuleGone(id);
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
