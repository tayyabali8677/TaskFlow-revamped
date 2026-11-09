/// Automation data (S-79..S-82), the run log and scheduled triggers (P7-T27),
/// and the activity log (S-78, P7-T25).
///
/// **Rules** are the tf_domain `AutomationRule`: the repository stores the
/// trigger, the conditions and the actions as the model's JSON, one column
/// each, and refuses (before writing) a rule `RuleValidator` calls unsavable.
/// A rule's run count, last run and health are NOT stored: they are folded from
/// the run log (`RuleRunStats.fromLog`).
///
/// **The run log** is append-only (Class 2) with the domain entry id (uuidv5 of
/// rule, event key and action index): two devices that run the same rule for
/// the same event write one row. A plain INSERT that skips an id already
/// stored (the `tf_append_*` guards refuse a replace). Clearing old entries is
/// a tombstone.
///
/// **Scheduled triggers** are Class 1; the day a trigger last fired is a
/// per-device preference (`PreferenceStore`), never a column, so two devices
/// cannot race on it.
///
/// **The activity log** is append-only with random ids, written centrally by
/// [ActivityRecorder] (a `TaskWriteListener`, so feature code never writes it)
/// and, because only repository writes reach it, never for a change that
/// arrived by sync.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../backup/preference_store.dart';
import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';
import 'write_events.dart';

/// A rule that cannot be saved, with the reasons.
final class RuleRejected implements Exception {
  const RuleRejected(this.issues);

  final List<RuleIssue> issues;

  @override
  String toString() =>
      'RuleRejected(${[for (final i in issues) i.message].join('; ')})';
}

/// Reads and writes `automation_rules`.
final class AutomationRuleRepository {
  AutomationRuleRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  AutomationRule toRule(AutomationRuleRow r) => AutomationRule(
        id: r.id,
        name: r.name,
        enabled: r.enabled,
        priority: r.priority,
        trigger: AutomationTrigger.fromJson(
          (jsonDecode(r.triggerJson) as Map).cast<String, Object?>(),
        ),
        conditions: [
          for (final c in jsonDecode(r.conditionsJson) as List<Object?>)
            AutomationCondition.fromJson((c! as Map).cast<String, Object?>()),
        ],
        actions: [
          for (final a in jsonDecode(r.actionsJson) as List<Object?>)
            AutomationAction.fromJson((a! as Map).cast<String, Object?>()),
        ],
      );

  Future<void> _check(AutomationRule rule, {String? exceptId}) async {
    final others = [
      for (final r in await listRules())
        if (r.id != exceptId) r,
    ];
    final issues = RuleValidator.validate(rule, otherRules: others);
    if (issues.any((i) => i.isError)) throw RuleRejected(issues);
  }

  /// Saves a new rule. Throws [RuleRejected] when it has errors (warnings, such
  /// as a possible loop, do not block).
  Future<AutomationRule> create({
    required String name,
    required AutomationTrigger trigger,
    required List<AutomationAction> actions,
    List<AutomationCondition> conditions = const [],
    bool enabled = true,
    int? priority,
  }) {
    return _db.transaction(() async {
      final id = Uuid.v7().toString();
      final rule = AutomationRule(
        id: id,
        name: name.trim(),
        enabled: enabled,
        priority: priority ?? await _nextPriority(),
        trigger: trigger,
        conditions: conditions,
        actions: actions,
      );
      await _check(rule);
      final stamp = _sync.stamp();
      await _db.into(_db.automationRules).insert(
            AutomationRulesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: rule.name,
              enabled: Value(rule.enabled),
              priority: Value(rule.priority),
              triggerJson: jsonEncode(rule.trigger.toJson()),
              conditionsJson:
                  Value(jsonEncode([for (final c in conditions) c.toJson()])),
              actionsJson:
                  Value(jsonEncode([for (final a in actions) a.toJson()])),
            ),
          );
      return (await find(id))!;
    });
  }

  Future<int> _nextPriority() async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(priority), -1) + 1 AS p FROM automation_rules '
      'WHERE deleted_at IS NULL',
      readsFrom: {_db.automationRules},
    ).getSingle();
    return row.read<int>('p');
  }

  Future<AutomationRule?> find(String id) async {
    final row = await findRow(id);
    return row == null ? null : toRule(row);
  }

  Future<AutomationRuleRow?> findRow(String id) =>
      (_db.select(_db.automationRules)
            ..where((r) => r.id.equals(id) & r.deletedAt.isNull()))
          .getSingleOrNull();

  /// Every live rule in running order (priority, then id).
  Future<List<AutomationRule>> listRules() async => [
        for (final r in await (_db.select(_db.automationRules)
              ..where((r) => r.deletedAt.isNull())
              ..orderBy([
                (r) => OrderingTerm.asc(r.priority),
                (r) => OrderingTerm.asc(r.id),
              ]))
            .get())
          toRule(r),
      ];

  /// Edits a rule. Only the named parts are written (and only if they differ),
  /// so renaming does not clash with a concurrent change to the actions. The
  /// result is validated as a whole before anything is written.
  Future<AutomationRule> update(
    String id, {
    String? name,
    bool? enabled,
    int? priority,
    AutomationTrigger? trigger,
    List<AutomationCondition>? conditions,
    List<AutomationAction>? actions,
  }) {
    return _db.transaction(() async {
      final existing = await findRow(id);
      if (existing == null) {
        throw StateError('Rule $id does not exist or is deleted.');
      }
      final current = toRule(existing);
      final next = current.copyWith(
        name: name?.trim(),
        enabled: enabled,
        priority: priority,
        trigger: trigger,
        conditions: conditions,
        actions: actions,
      );
      await _check(next, exceptId: id);
      final triggerJson = jsonEncode(next.trigger.toJson());
      final conditionsJson =
          jsonEncode([for (final c in next.conditions) c.toJson()]);
      final actionsJson =
          jsonEncode([for (final a in next.actions) a.toJson()]);
      final companion = AutomationRulesCompanion(
        name: next.name == existing.name
            ? const Value.absent()
            : Value(next.name),
        enabled: next.enabled == existing.enabled
            ? const Value.absent()
            : Value(next.enabled),
        priority: next.priority == existing.priority
            ? const Value.absent()
            : Value(next.priority),
        triggerJson: triggerJson == existing.triggerJson
            ? const Value.absent()
            : Value(triggerJson),
        conditionsJson: conditionsJson == existing.conditionsJson
            ? const Value.absent()
            : Value(conditionsJson),
        actionsJson: actionsJson == existing.actionsJson
            ? const Value.absent()
            : Value(actionsJson),
      );
      if (companion.toColumns(false).isEmpty) return current;
      final stamp = _sync.stamp();
      await (_db.update(_db.automationRules)..where((r) => r.id.equals(id)))
          .write(
        companion.copyWith(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
        ),
      );
      return (await find(id))!;
    });
  }

  /// A copy named "<name> (copy)", disabled until the person turns it on.
  Future<AutomationRule> duplicate(String id) async {
    final rule = await find(id);
    if (rule == null) {
      throw StateError('Rule $id does not exist or is deleted.');
    }
    return create(
      name: '${rule.name} (copy)',
      trigger: rule.trigger,
      conditions: rule.conditions,
      actions: rule.actions,
      enabled: false,
    );
  }

  /// Every live, non-template task as the rules see it (tags by name), for the
  /// preview count and the test against current data. One query for the tasks
  /// and one for the tags.
  Future<List<RuleTask>> ruleTasks() async {
    final tags = <String, Set<String>>{};
    for (final r in await _db.customSelect(
      'SELECT m.task_id AS task_id, g.name AS name FROM task_tags m '
      'JOIN tags g ON g.id = m.tag_id '
      'WHERE m.deleted_at IS NULL AND g.deleted_at IS NULL',
      readsFrom: {_db.taskTags, _db.tags},
    ).get()) {
      (tags[r.read<String>('task_id')] ??= {}).add(r.read<String>('name'));
    }
    final rows = await (_db.select(_db.tasks)
          ..where((t) => t.deletedAt.isNull() & t.isTemplate.equals(false)))
        .get();
    return [
      for (final t in rows)
        RuleTask(
          id: t.id,
          title: t.title,
          status: t.status,
          priority: t.priority,
          tags: tags[t.id] ?? const {},
          category: t.category,
          dueDate: t.dueDate,
          projectId: t.projectId,
          assignee: t.assigneeId,
          isArchived: t.isArchived,
        ),
    ];
  }

  /// Current titles of the live tasks among [ids] (a deleted task is absent).
  Future<Map<String, String>> liveTaskTitles(Iterable<String> ids) async {
    final list = ids.toSet().toList();
    final out = <String, String>{};
    for (var i = 0; i < list.length; i += 500) {
      final chunk =
          list.sublist(i, i + 500 > list.length ? list.length : i + 500);
      final rows = await _db.customSelect(
        'SELECT id, title FROM tasks WHERE deleted_at IS NULL AND id IN '
        '(${List.filled(chunk.length, '?').join(',')})',
        variables: [for (final id in chunk) Variable<String>(id)],
        readsFrom: {_db.tasks},
      ).get();
      for (final r in rows) {
        out[r.read<String>('id')] = r.read<String>('title');
      }
    }
    return out;
  }

  /// Puts the rules in the order of [orderedIds] (priority 0, 1, ...), writing
  /// only those whose priority changes.
  Future<void> reorder(List<String> orderedIds) => _db.transaction(() async {
        for (var i = 0; i < orderedIds.length; i++) {
          final row = await findRow(orderedIds[i]);
          if (row == null || row.priority == i) continue;
          await update(row.id, priority: i);
        }
      });

  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('automation_rules', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('automation_rules', id, expectedHlc: expectedHlc);
}

/// Reads and writes `automation_logs`.
final class AutomationLogRepository {
  AutomationLogRepository(this._db, this._sync);

  final TaskFlowDatabase _db;
  final SyncContext _sync;

  /// Appends [entries] with a plain INSERT, skipping an id already stored (the
  /// same rule for the same event is one row). Returns how many were new.
  Future<int> append(Iterable<AutomationLogEntry> entries) {
    return _db.transaction(() async {
      var written = 0;
      for (final e in entries) {
        final id = e.id.toString();
        final exists = await _db.customSelect(
          'SELECT 1 FROM automation_logs WHERE id = ?',
          variables: [Variable<String>(id)],
        ).get();
        if (exists.isNotEmpty) continue;
        final stamp = _sync.stamp();
        await _db.into(_db.automationLogs).insert(
              AutomationLogsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                ruleId: e.ruleId,
                ruleName: e.ruleName,
                eventKey: e.eventKey,
                actionIndex: e.actionIndex,
                status: e.status.wire,
                message: Value(e.message),
                atMs: e.atMs,
                occurredOn: e.occurredOn,
                taskId: Value(e.taskId),
                depth: Value(e.depth),
              ),
            );
        written++;
      }
      return written;
    });
  }

  AutomationLogEntry _entry(AutomationLogRow r) => AutomationLogEntry(
        ruleId: r.ruleId,
        ruleName: r.ruleName,
        eventKey: r.eventKey,
        actionIndex: r.actionIndex,
        status: RunStatus.fromWire(r.status),
        message: r.message,
        atMs: r.atMs,
        occurredOn: r.occurredOn,
        taskId: r.taskId,
        depth: r.depth,
      );

  /// The live entries, newest first. [since] bounds the rate-limit window the
  /// engine reads.
  Future<List<AutomationLogEntry>> entries({
    String? ruleId,
    RunStatus? status,
    int? sinceMs,
    int? limit,
  }) async {
    final q = _db.select(_db.automationLogs)
      ..where((l) =>
          l.deletedAt.isNull() &
          (ruleId == null ? const Constant(true) : l.ruleId.equals(ruleId)) &
          (status == null
              ? const Constant(true)
              : l.status.equals(status.wire)) &
          (sinceMs == null
              ? const Constant(true)
              : l.atMs.isBiggerOrEqualValue(sinceMs)))
      ..orderBy([
        (l) => OrderingTerm.desc(l.atMs),
        (l) => OrderingTerm.asc(l.id),
      ]);
    if (limit != null) q.limit(limit);
    return [for (final r in await q.get()) _entry(r)];
  }

  /// Run count, last run and health per rule, folded from the log (derived,
  /// never stored).
  Future<Map<String, RuleRunStats>> statsByRule() async =>
      RuleRunStats.byRule(await entries());

  /// The stats of one rule.
  Future<RuleRunStats> statsOf(String ruleId) async =>
      RuleRunStats.fromLog(await entries(ruleId: ruleId));

  /// Clears entries older than [beforeMs] (a tombstone each, one clock). The
  /// engine's rate-limit and "already ran" checks read only recent entries, so
  /// this never lets an event run twice inside a day.
  Future<int> clearBefore(int beforeMs) async {
    final stamp = _sync.stamp();
    return _db.customUpdate(
      'UPDATE automation_logs SET deleted_at = ?, hlc = ?, updated_at = ?, '
      'last_device_id = ? WHERE at_ms < ? AND deleted_at IS NULL',
      variables: [
        Variable<int>(stamp.updatedAt),
        Variable<String>(stamp.hlcSql),
        Variable<int>(stamp.updatedAt),
        Variable<String>(stamp.deviceSql),
        Variable<int>(beforeMs),
      ],
      updates: {_db.automationLogs},
      updateKind: UpdateKind.update,
    );
  }
}

/// Reads and writes `scheduled_triggers`.
final class ScheduledTriggerRepository {
  ScheduledTriggerRepository(
      this._db, this._sync, this._tombstones, this._prefs);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;
  final PreferenceStore _prefs;

  static String _firedKey(String id) => 'automation.scheduled.fired.$id';

  Future<ScheduledTriggerRow> create({
    required String name,
    required int minuteOfDay,
    int weekdaysMask = 127,
    String message = '',
    bool enabled = true,
  }) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
    _checkTime(minuteOfDay, weekdaysMask);
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.scheduledTriggers).insert(
            ScheduledTriggersCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: name.trim(),
              minuteOfDay: minuteOfDay,
              weekdaysMask: Value(weekdaysMask),
              message: Value(message),
              enabled: Value(enabled),
            ),
          );
      return (await find(id))!;
    });
  }

  static void _checkTime(int minute, int mask) {
    if (minute < 0 || minute > 1439) {
      throw ArgumentError.value(minute, 'minuteOfDay', 'must be 0..1439');
    }
    if (mask < 1 || mask > 127) {
      throw ArgumentError.value(mask, 'weekdaysMask', 'must be 1..127');
    }
  }

  Future<ScheduledTriggerRow?> find(String id) =>
      (_db.select(_db.scheduledTriggers)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
          .getSingleOrNull();

  Future<List<ScheduledTriggerRow>> list() => (_db.select(_db.scheduledTriggers)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([
          (t) => OrderingTerm.asc(t.minuteOfDay),
          (t) => OrderingTerm.asc(t.id),
        ]))
      .get();

  Future<ScheduledTriggerRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<int> minuteOfDay = const Value.absent(),
    Value<int> weekdaysMask = const Value.absent(),
    Value<String> message = const Value.absent(),
    Value<bool> enabled = const Value.absent(),
  }) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Trigger $id does not exist or is deleted.');
      }
      if (name.present && name.value.trim().isEmpty) {
        throw ArgumentError.value(name.value, 'name', 'cannot be blank');
      }
      _checkTime(
        minuteOfDay.present ? minuteOfDay.value : existing.minuteOfDay,
        weekdaysMask.present ? weekdaysMask.value : existing.weekdaysMask,
      );
      final stamp = _sync.stamp();
      await (_db.update(_db.scheduledTriggers)..where((t) => t.id.equals(id)))
          .write(
        ScheduledTriggersCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name.present ? Value(name.value.trim()) : const Value.absent(),
          minuteOfDay: minuteOfDay,
          weekdaysMask: weekdaysMask,
          message: message,
          enabled: enabled,
        ),
      );
      return (await find(id))!;
    });
  }

  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('scheduled_triggers', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('scheduled_triggers', id, expectedHlc: expectedHlc);

  /// The enabled triggers whose time is in `(fromMinute, toMinute]` on
  /// [weekday] (ISO, 1 Monday) and that have not fired on [today] on THIS
  /// device.
  Future<List<ScheduledTriggerRow>> due({
    required LocalDate today,
    required int fromMinute,
    required int toMinute,
  }) async {
    final out = <ScheduledTriggerRow>[];
    for (final t in await list()) {
      if (!t.enabled) continue;
      if (t.weekdaysMask & (1 << (today.weekday - 1)) == 0) continue;
      if (t.minuteOfDay <= fromMinute || t.minuteOfDay > toMinute) continue;
      final fired = await _prefs.get(_firedKey(t.id));
      // A mark written for a time is void once the trigger is moved: it has
      // not yet been reached at its new time. (A plain date is a mark from an
      // older build and counts for any time.)
      if (fired == today.toString() || fired == '$today@${t.minuteOfDay}') {
        continue;
      }
      out.add(t);
    }
    return out;
  }

  /// Records on THIS device that [id] fired on [today] at [minuteOfDay]
  /// (without it the mark holds for any time that day).
  Future<void> markFired(String id, LocalDate today, {int? minuteOfDay}) =>
      _prefs.set(
        _firedKey(id),
        minuteOfDay == null ? today.toString() : '$today@$minuteOfDay',
      );

  /// The day [id] last fired on THIS device, or null.
  Future<LocalDate?> lastFired(String id) async {
    final raw = await _prefs.get(_firedKey(id));
    return raw == null ? null : LocalDate.tryParse(raw.split('@').first);
  }
}

/// Reads and writes `activity_log`.
final class ActivityRepository {
  ActivityRepository(this._db, this._sync);

  final TaskFlowDatabase _db;
  final SyncContext _sync;

  /// Appends one entry (a plain INSERT with a random id).
  Future<void> record({
    required ActivityAction action,
    required String entityType,
    required String entityId,
    required String entityName,
    Map<String, Object?> meta = const {},
  }) async {
    final stamp = _sync.stamp();
    final at = DateTime.fromMillisecondsSinceEpoch(stamp.updatedAt);
    await _db.into(_db.activityLog).insert(
          ActivityLogCompanion.insert(
            id: Uuid.v7().toString(),
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            actionKind: action.wire,
            entityType: entityType,
            entityId: entityId,
            entityLabel: Value(entityName),
            atMs: stamp.updatedAt,
            occurredOn: LocalDate(at.year, at.month, at.day),
            metaJson: Value(jsonEncode(meta)),
          ),
        );
  }

  ActivityLogEntry _entry(ActivityLogRow r) => ActivityLogEntry(
        id: r.id,
        action: ActivityAction.values.firstWhere((a) => a.wire == r.actionKind),
        entityType: r.entityType,
        entityId: r.entityId,
        entityName: r.entityLabel,
        atMs: r.atMs,
        occurredOn: r.occurredOn,
        meta: (jsonDecode(r.metaJson) as Map).cast<String, Object?>(),
      );

  /// Live entries, newest first.
  Future<List<ActivityLogEntry>> entries({int? limit}) async {
    final q = _db.select(_db.activityLog)
      ..where((a) => a.deletedAt.isNull())
      ..orderBy([
        (a) => OrderingTerm.desc(a.atMs),
        (a) => OrderingTerm.asc(a.id),
      ]);
    if (limit != null) q.limit(limit);
    return [for (final r in await q.get()) _entry(r)];
  }

  /// Live entries on local days [from]..[to] (either end open when null),
  /// newest first, at most [limit]. The screen reads a range, not the whole
  /// log, which only grows.
  Future<List<ActivityLogEntry>> entriesBetween({
    LocalDate? from,
    LocalDate? to,
    int limit = 2000,
  }) async {
    final q = _db.select(_db.activityLog)
      ..where(
        (a) =>
            a.deletedAt.isNull() &
            (from == null
                ? const Constant(true)
                : a.occurredOn.isBiggerOrEqualValue(from.toString())) &
            (to == null
                ? const Constant(true)
                : a.occurredOn.isSmallerOrEqualValue(to.toString())),
      )
      ..orderBy([
        (a) => OrderingTerm.desc(a.atMs),
        (a) => OrderingTerm.asc(a.id),
      ])
      ..limit(limit);
    return [for (final r in await q.get()) _entry(r)];
  }

  /// How many live entries are from before [before] (what "clear old" would
  /// remove).
  Future<int> countBefore(LocalDate before) async => (await _db.customSelect(
        'SELECT COUNT(*) AS n FROM activity_log WHERE deleted_at IS NULL '
        'AND occurred_on < ?',
        variables: [Variable<String>(before.toString())],
        readsFrom: {_db.activityLog},
      ).getSingle())
          .read<int>('n');

  /// Which of [ids] still name a live [entityType] row, or null when this
  /// version has no table for the type (it cannot tell, and the screen says
  /// nothing either way). An id that is not in the result names a row that was
  /// deleted, so the screen shows the entry as gone instead of linking to
  /// nothing.
  Future<Set<String>?> existing(String entityType, Iterable<String> ids) async {
    final table = switch (entityType) {
      'task' => 'tasks',
      'habit' => 'habits',
      'project' => 'projects',
      'sprint' => 'sprints',
      _ => null,
    };
    if (table == null) return null;
    final list = ids.toSet().toList();
    final found = <String>{};
    // Chunked: SQLite caps the number of variables in one statement.
    for (var i = 0; i < list.length; i += 500) {
      final chunk =
          list.sublist(i, i + 500 > list.length ? list.length : i + 500);
      final rows = await _db.customSelect(
        'SELECT id FROM $table WHERE deleted_at IS NULL AND id IN '
        '(${List.filled(chunk.length, '?').join(',')})',
        variables: [for (final id in chunk) Variable<String>(id)],
        readsFrom: {_db.tasks, _db.habits, _db.projects, _db.sprints},
      ).get();
      found.addAll(rows.map((r) => r.read<String>('id')));
    }
    return found;
  }

  /// The log grouped by local day with the screen's filters (the domain
  /// grouping).
  Future<List<ActivityDay>> grouped({
    Set<ActivityAction> actions = const {},
    Set<String> entityTypes = const {},
    String search = '',
    LocalDate? from,
    LocalDate? to,
  }) async =>
      groupActivityByDay(
        await entries(),
        actions: actions,
        entityTypes: entityTypes,
        search: search,
        from: from,
        to: to,
      );

  Future<int> count() async => (await _db.customSelect(
        'SELECT COUNT(*) AS n FROM activity_log WHERE deleted_at IS NULL',
        readsFrom: {_db.activityLog},
      ).getSingle())
          .read<int>('n');

  /// Clears entries from before [before] (a tombstone each, one clock). The
  /// screen confirms first.
  Future<int> clearBefore(LocalDate before) async {
    final stamp = _sync.stamp();
    return _db.customUpdate(
      'UPDATE activity_log SET deleted_at = ?, hlc = ?, updated_at = ?, '
      'last_device_id = ? WHERE occurred_on < ? AND deleted_at IS NULL',
      variables: [
        Variable<int>(stamp.updatedAt),
        Variable<String>(stamp.hlcSql),
        Variable<int>(stamp.updatedAt),
        Variable<String>(stamp.deviceSql),
        Variable<String>(before.toString()),
      ],
      updates: {_db.activityLog},
      updateKind: UpdateKind.update,
    );
  }
}

/// Writes one activity entry per local task write (S-78): the central place, so
/// feature code never records anything and a path cannot forget to.
///
/// A change that arrived by sync never reaches it (see `write_events.dart`).
/// Several field edits made by ONE `TaskRepository` call are one write and so
/// one entry; a completion is `completed`, any other edit `updated`.
final class ActivityRecorder implements TaskWriteListener {
  ActivityRecorder(this._activity);

  final ActivityRepository _activity;

  @override
  Future<void> onTaskCreated(TaskRow task) => _activity.record(
        action: ActivityAction.created,
        entityType: 'task',
        entityId: task.id,
        entityName: task.title,
      );

  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) {
    final completed = before.status != TaskStatus.completed &&
        after.status == TaskStatus.completed;
    return _activity.record(
      action: completed ? ActivityAction.completed : ActivityAction.updated,
      entityType: 'task',
      entityId: after.id,
      entityName: after.title,
    );
  }

  @override
  Future<void> onTaskDeleted(TaskRow task) => _activity.record(
        action: ActivityAction.deleted,
        entityType: 'task',
        entityId: task.id,
        entityName: task.title,
      );

  @override
  Future<void> onTaskRestored(TaskRow task) => _activity.record(
        action: ActivityAction.restored,
        entityType: 'task',
        entityId: task.id,
        entityName: task.title,
      );
}
