/// The automation runtime (P7-T27): tf_domain's `AutomationEngine` wired to the
/// repositories.
///
/// **Task events** reach [AutomationRunner] as a `TaskWriteListener`, inside the
/// transaction of the write that raised them: a created task and a status
/// change. Like the award pipeline it hears LOCAL writes only; a change that
/// arrived by sync is applied without a repository and runs nothing, so two
/// devices never run the same rule for the same change.
///
/// **Loops.** The engine bounds a chain (depth 3, a rule at most once per chain,
/// a rate cap per window). The runner applies each planned action through the
/// repositories and then feeds the engine the follow-up events the pure
/// `apply` predicts; while it applies, its own writes are not heard again
/// (`_applying`), so the chain is the engine's, not an accident of re-entry.
///
/// **Time-based triggers** (time of day, due date reached, days before due)
/// mutate data, so only the **automation primary device** runs them
/// ([isPrimaryDevice]: the stored `automation.primary_device` preference, else
/// this device when it is a Windows PC), so a phone and a PC do not both create
/// the follow-up task. The ids of created tasks are deterministic
/// (`createdTaskId`: rule, source, event, action), which is the second line of
/// defence: if both do run, the two rows are one row after the merge.
///
/// **Honesty.** An action that cannot run here (moving to a section: this
/// version has no sections) is logged as FAILED with the reason, so the
/// rule's health shows it; it is never reported as done.
library;

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../backup/preference_store.dart';
import '../database.dart';
import 'automation_repository.dart';
import 'sync_context.dart';
import 'tag_name_folding.dart';
import 'tag_repository.dart';
import 'task_repository.dart';
import 'task_tag_repository.dart';
import 'write_events.dart';

/// The run-log message of a "send notification" action that the system would
/// not show because notifications are turned off for the app. The app throws
/// an [UnsupportedError] with this text; the log screen recognises it.
const String automationNotificationsOffMessage =
    'Notifications are turned off for TaskFlow.';

/// Preference key of the device that runs time-based rules.
const String automationPrimaryDeviceKey = 'automation.primary_device';

/// What one run did (for tests and the S-81 "run now").
final class AutomationRunReport {
  const AutomationRunReport({
    required this.logged,
    required this.skipped,
    required this.notifications,
  });

  final List<AutomationLogEntry> logged;
  final List<SkippedRule> skipped;
  final List<String> notifications;

  int get failures => logged.where((e) => e.status == RunStatus.failed).length;

  static const AutomationRunReport none = AutomationRunReport(
    logged: [],
    skipped: [],
    notifications: [],
  );
}

/// Runs automation rules against local events.
final class AutomationRunner implements TaskWriteListener {
  AutomationRunner(
    this._db,
    this._sync, {
    required AutomationRuleRepository rules,
    required AutomationLogRepository logs,
    required TaskRepository tasks,
    required TagRepository tags,
    required TaskTagRepository taskTags,
    required PreferenceStore preferences,
    DateTime Function()? now,
    this.onNotification,
    this.limits = const AutomationLimits(),
  })  : _rules = rules,
        _logs = logs,
        _tasks = tasks,
        _tags = tags,
        _taskTags = taskTags,
        _prefs = preferences,
        _now = now ?? DateTime.now;

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final AutomationRuleRepository _rules;
  final AutomationLogRepository _logs;
  final TaskRepository _tasks;
  final TagRepository _tags;
  final TaskTagRepository _taskTags;
  final PreferenceStore _prefs;
  final DateTime Function() _now;

  /// Called for a "send notification" action (rule name, message). The app
  /// posts the OS notification; this layer only says so.
  ///
  /// It is awaited, and a failure is the action's failure: the run log then
  /// shows the action as FAILED with the error's message when it is an
  /// [UnsupportedError] (for example [automationNotificationsOffMessage]), so a
  /// notification the system refused is never logged as sent.
  final FutureOr<void> Function(String ruleName, String message)?
      onNotification;

  final AutomationLimits limits;

  /// Marks the zone of this runner's own writes. A flag on the object would
  /// also drop a person's write that happens to land while a time tick is
  /// waiting (on a notification, say): its rules would silently not run.
  static const Symbol _zoneKey = #tfAutomationRunnerApplying;

  bool get _applying => Zone.current[_zoneKey] == this;

  // ── the primary device ──────────────────────────────────────────────────

  /// Whether this device runs the time-based rules that mutate data.
  Future<bool> isPrimaryDevice() async {
    final stored = await _prefs.get(automationPrimaryDeviceKey);
    if (stored != null) return stored == 'true';
    final row = await _db
        .customSelect('SELECT platform FROM device LIMIT 1')
        .getSingleOrNull();
    return row?.read<String>('platform') == 'windows';
  }

  Future<void> setPrimaryDevice({required bool primary}) =>
      _prefs.set(automationPrimaryDeviceKey, primary ? 'true' : 'false');

  // ── task events ─────────────────────────────────────────────────────────

  LocalDate _today(DateTime at) => LocalDate(at.year, at.month, at.day);

  @override
  Future<void> onTaskCreated(TaskRow task) async {
    if (_applying) return;
    final now = _now();
    final rt = await _ruleTask(task);
    await _guard(() => _dispatch(
          AutomationEvent.taskCreated(
            rt,
            eventKey: 'created:${task.id}',
            today: _today(now),
          ),
          {rt.id: rt},
          now,
        ));
  }

  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) async {
    if (_applying || before.status == after.status) return;
    final now = _now();
    final rt = await _ruleTask(after);
    await _guard(() => _dispatch(
          AutomationEvent.statusChanged(
            rt,
            oldStatus: before.status,
            eventKey: 'status:${after.id}:${after.hlc}',
            today: _today(now),
          ),
          {rt.id: rt},
          now,
        ));
  }

  @override
  Future<void> onTaskDeleted(TaskRow task) async {}

  @override
  Future<void> onTaskRestored(TaskRow task) async {}

  // ── time-based triggers ─────────────────────────────────────────────────

  /// The daily sweep: events for every open task due today and for each "days
  /// before due" some enabled rule uses. Does nothing on a device that is not
  /// the primary one. Re-running it the same day is harmless (the event keys
  /// carry the day, and an event a rule already ran for is skipped).
  Future<AutomationRunReport> runSweep({LocalDate? today}) async {
    if (!await isPrimaryDevice()) return AutomationRunReport.none;
    final now = _now();
    final day = today ?? _today(now);
    return _guard(() async {
      final rules = await _rules.listRules();
      if (rules.every((r) => !r.enabled)) return AutomationRunReport.none;
      final rows = await (_db.select(_db.tasks)
            ..where((t) => t.deletedAt.isNull() & t.dueDate.isNotNull()))
          .get();
      final tasks = [for (final r in rows) await _ruleTask(r)];
      final store = {for (final t in tasks) t.id: t};
      final plan = AutomationEngine.evaluateSweep(
        rules: rules,
        tasks: tasks,
        today: day,
        now: now,
        history: await _history(now),
        limits: limits,
      );
      return _drain(plan, store, rules, now, day);
    });
  }

  /// The time-of-day tick for `(fromMinute, toMinute]` of [today]. Primary
  /// device only.
  Future<AutomationRunReport> tick({
    required LocalDate today,
    required int fromMinute,
    required int toMinute,
  }) async {
    if (!await isPrimaryDevice()) return AutomationRunReport.none;
    final now = _now();
    return _guard(() async {
      final rules = await _rules.listRules();
      final event = AutomationEvent.timeTick(
        today: today,
        fromMinute: fromMinute,
        toMinute: toMinute,
      );
      final plan = AutomationEngine.evaluate(
        rules: rules,
        event: event,
        now: now,
        history: await _history(now),
        limits: limits,
      );
      return _drain(plan, <String, RuleTask>{}, rules, now, today);
    });
  }

  /// "Run now" for one rule (S-79): an event for every open task it would act
  /// on is NOT synthesised; this runs a task event the caller built.
  Future<AutomationRunReport> runEvent(
    AutomationEvent event,
    Map<String, RuleTask> tasks,
  ) async {
    final now = _now();
    return _guard(() => _dispatch(event, tasks, now));
  }

  /// The scheduled triggers (S-81) due in `(fromMinute, toMinute]`: marks each
  /// fired on this device and returns it for the app to notify. Any device may
  /// fire these (they only notify), once a day each.
  Future<List<ScheduledTriggerRow>> fireScheduledTriggers(
    ScheduledTriggerRepository triggers, {
    required LocalDate today,
    required int fromMinute,
    required int toMinute,
  }) async {
    final due = await triggers.due(
      today: today,
      fromMinute: fromMinute,
      toMinute: toMinute,
    );
    for (final t in due) {
      await triggers.markFired(t.id, today, minuteOfDay: t.minuteOfDay);
    }
    return due;
  }

  // ── the loop ────────────────────────────────────────────────────────────

  Future<AutomationRunReport> _guard(
    Future<AutomationRunReport> Function() body,
  ) async {
    if (_applying) return AutomationRunReport.none;
    return runZoned(body, zoneValues: {_zoneKey: this});
  }

  Future<List<AutomationLogEntry>> _history(DateTime now) => _logs.entries(
        sinceMs: now.subtract(const Duration(hours: 36)).millisecondsSinceEpoch,
      );

  /// Evaluates [event] and runs what it plans (and what that sets off).
  Future<AutomationRunReport> _dispatch(
    AutomationEvent event,
    Map<String, RuleTask> store,
    DateTime now,
  ) async {
    final rules = await _rules.listRules();
    if (rules.every((r) => !r.enabled)) return AutomationRunReport.none;
    final plan = AutomationEngine.evaluate(
      rules: rules,
      event: event,
      now: now,
      history: await _history(now),
      limits: limits,
    );
    return _drain(plan, store, rules, now, event.today);
  }

  /// Applies [plan], then every follow-up event, writing a log entry per
  /// action. A failing action is a FAILED entry; the rest still run.
  Future<AutomationRunReport> _drain(
    EvaluationResult plan,
    Map<String, RuleTask> startStore,
    List<AutomationRule> rules,
    DateTime now,
    LocalDate today,
  ) async {
    var store = {...startStore};
    final logged = <AutomationLogEntry>[];
    final skipped = [...plan.skipped];
    final notes = <String>[];
    var carried = await _history(now);
    final pending = <PlannedAutomationAction>[...plan.actions];
    var steps = 0;
    while (pending.isNotEmpty) {
      final a = pending.removeAt(0);
      if (++steps > limits.maxSimulatedSteps) break;
      final applied = AutomationEngine.apply(a, store);
      store = applied.tasks;
      final entry = await _perform(a, applied, now, notes);
      logged.add(entry);
      carried = [...carried, entry];
      await _logs.append([entry]);
      for (final e in applied.followUps) {
        final next = AutomationEngine.evaluate(
          rules: rules,
          event: e,
          now: now,
          history: carried,
          limits: limits,
        );
        skipped.addAll(next.skipped);
        pending.addAll(next.actions);
      }
    }
    return AutomationRunReport(
      logged: logged,
      skipped: skipped,
      notifications: notes,
    );
  }

  /// Performs one planned action, never throwing: the outcome is the entry.
  Future<AutomationLogEntry> _perform(
    PlannedAutomationAction a,
    AppliedStep applied,
    DateTime now,
    List<String> notes,
  ) async {
    var status = RunStatus.success;
    var message = '';
    try {
      message = await _write(a, applied, notes);
    } on Object catch (e) {
      status = RunStatus.failed;
      message = e is UnsupportedError
          ? '${e.message}'
          : 'The action could not run (${e.runtimeType}).';
    }
    return AutomationLogEntry(
      ruleId: a.ruleId,
      ruleName: a.ruleName,
      eventKey: a.eventKey,
      actionIndex: a.actionIndex,
      status: status,
      message: message,
      atMs: now.millisecondsSinceEpoch,
      occurredOn: a.today,
      taskId: a.taskId,
      depth: a.depth,
    );
  }

  Future<String> _write(
    PlannedAutomationAction a,
    AppliedStep applied,
    List<String> notes,
  ) async {
    final action = a.action;
    switch (action) {
      case SendNotificationAction():
        final text = applied.notification ?? '';
        await onNotification?.call(a.ruleName, text);
        notes.add(text);
        return 'Notified: $text';
      case CreateTaskAction():
        final created = applied.created;
        if (created == null) return 'Already created.';
        final seen = await _db.customSelect(
          'SELECT 1 FROM tasks WHERE id = ?',
          variables: [Variable<String>(created.id)],
        ).get();
        if (seen.isNotEmpty) return 'Already created.';
        await _tasks.create(
          id: created.id,
          title: created.title,
          priority: created.priority,
          dueDate: created.dueDate,
          projectId: created.projectId,
        );
        return 'Created "${created.title}".';
      case ChangePriorityAction(:final priority):
        if (!applied.changed) return 'Nothing to change.';
        await _tasks.update(a.taskId!, priority: Value(priority));
        return 'Priority set to ${priority.dbValue}.';
      case ChangeStatusAction(:final status):
        if (!applied.changed) return 'Nothing to change.';
        await _tasks.setStatus(a.taskId!, status);
        return 'Status set to ${status.dbValue}.';
      case AddTagAction(:final tag):
        if (!applied.changed) return 'Nothing to change.';
        await _addTag(a.taskId!, tag.trim());
        return 'Tagged "${tag.trim()}".';
      case ArchiveTaskAction():
        if (!applied.changed) return 'Nothing to change.';
        await _tasks.update(a.taskId!, isArchived: const Value(true));
        return 'Archived.';
      case MoveToSectionAction():
        throw UnsupportedError(
          'Moving to a section is not available in this version.',
        );
    }
  }

  Future<void> _addTag(String taskId, String name) async {
    final wanted = foldTagName(name);
    TagRow? tag;
    for (final t in await _tags.list()) {
      if (foldTagName(t.name) == wanted) tag = t;
    }
    tag ??= await _tags.create(name: name);
    await _taskTags.add(taskId: taskId, tagId: tag.id);
  }

  /// The rule view of a stored task: tags by name, the assignee id.
  Future<RuleTask> _ruleTask(TaskRow t) async {
    final tagRows = await _db.customSelect(
      'SELECT g.name AS name FROM task_tags m JOIN tags g ON g.id = m.tag_id '
      'WHERE m.task_id = ? AND m.deleted_at IS NULL AND g.deleted_at IS NULL',
      variables: [Variable<String>(t.id)],
      readsFrom: {_db.taskTags, _db.tags},
    ).get();
    return RuleTask(
      id: t.id,
      title: t.title,
      status: t.status,
      priority: t.priority,
      tags: {for (final r in tagRows) r.read<String>('name')},
      category: t.category,
      dueDate: t.dueDate,
      projectId: t.projectId,
      assignee: t.assigneeId,
      isArchived: t.isArchived,
    );
  }

  /// The sync clock, for callers that stamp their own log lines.
  SyncContext get sync => _sync;
}
