/// The automation evaluator: an event and the rules in, the actions to run out.
///
/// ### Properties
///
/// - **Deterministic.** The same rules, event and history always produce the
///   same actions in the same order (rules sort by priority then id).
/// - **Pure.** No I/O and no clock: `now` is an argument. The engine does not
///   run anything. It returns [PlannedAutomationAction]s; the runner in the data layer
///   executes them, writes the log, and feeds back the events they cause.
/// - **Safe against loops and runaways.** Three independent guards: a depth cap
///   (a rule chain is cut at [AutomationLimits.maxDepth]), a per-chain rule set
///   (a rule never runs twice in one chain), and a rate cap per rule and in
///   total over a sliding window.
/// - **Idempotent across devices.** Every planned action carries a stable
///   `stepKey`, and the task a rule creates gets a deterministic id derived
///   from `rule | source | event | action`, so two devices that both run the
///   rule for the same event create one task.
library;

import '../enums/priority.dart';
import '../enums/task_status.dart';
import '../sync/namespace_root.dart';
import '../sync/uuid.dart';
import '../value_objects/local_date.dart';
import 'automation_log.dart';
import 'automation_model.dart';

/// The safety limits. The defaults are the plan's: depth 3.
final class AutomationLimits {
  const AutomationLimits({
    this.maxDepth = 3,
    this.maxRunsPerRulePerWindow = 10,
    this.maxRunsPerWindow = 50,
    this.window = const Duration(minutes: 1),
    this.maxSimulatedSteps = 200,
  });

  /// Events at this depth or deeper run no rules. A person's own change is
  /// depth 0, the event caused by a rule's action is 1, and so on.
  final int maxDepth;

  /// Most runs of one rule inside [window].
  final int maxRunsPerRulePerWindow;

  /// Most runs of all rules together inside [window].
  final int maxRunsPerWindow;
  final Duration window;

  /// A dry run stops after this many steps.
  final int maxSimulatedSteps;
}

/// Why a matching rule did not run.
enum SkipReason {
  disabled,
  conditionsFailed,
  depthExceeded,
  alreadyRanInChain,
  alreadyRanForEvent,
  ruleRateLimited,
  rateLimited,
  noTaskContext,
}

final class SkippedRule {
  const SkippedRule(this.ruleId, this.reason);

  final String ruleId;
  final SkipReason reason;

  @override
  String toString() => 'SkippedRule($ruleId, ${reason.name})';
}

/// One action to run.
final class PlannedAutomationAction {
  const PlannedAutomationAction({
    required this.ruleId,
    required this.ruleName,
    required this.actionIndex,
    required this.action,
    required this.eventKey,
    required this.depth,
    required this.chain,
    required this.today,
    this.taskId,
    this.createdEntityId,
  });

  final String ruleId;
  final String ruleName;
  final int actionIndex;
  final AutomationAction action;
  final String eventKey;

  /// The depth of the event that triggered it.
  final int depth;

  /// The rules run on the way here, this one included.
  final Set<String> chain;
  final LocalDate today;

  /// The task acted on, or the source task for a created one. Null for a time
  /// trigger.
  final String? taskId;

  /// The id the created task must get, for a create-task action.
  final Uuid? createdEntityId;

  /// Identity of this step: `rule|event|index`.
  String get stepKey => '$ruleId|$eventKey|$actionIndex';
}

/// What [AutomationEngine.evaluate] decided.
final class EvaluationResult {
  const EvaluationResult({
    required this.actions,
    required this.skipped,
    required this.matchedRuleIds,
    required this.runawayRuleIds,
  });

  /// The actions to run, in order.
  final List<PlannedAutomationAction> actions;

  /// Rules whose trigger matched but that did not run, and why.
  final List<SkippedRule> skipped;

  /// Every rule whose trigger matched (run or skipped).
  final List<String> matchedRuleIds;

  /// Rules that hit their rate cap. A runner should pause these and surface
  /// them: a rule firing this often is almost certainly a loop.
  final List<String> runawayRuleIds;

  static const EvaluationResult empty = EvaluationResult(
    actions: [],
    skipped: [],
    matchedRuleIds: [],
    runawayRuleIds: [],
  );
}

/// The result of applying one planned action to an in-memory task store.
final class AppliedStep {
  const AppliedStep({
    required this.tasks,
    required this.changed,
    required this.followUps,
    this.before,
    this.after,
    this.created,
    this.notification,
  });

  final Map<String, RuleTask> tasks;

  /// False when the action changed nothing (already in that state).
  final bool changed;
  final RuleTask? before;
  final RuleTask? after;
  final RuleTask? created;
  final String? notification;

  /// The events this action causes, for the next round of evaluation.
  final List<AutomationEvent> followUps;
}

/// One line of a dry run.
final class DryRunStep {
  const DryRunStep({
    required this.action,
    required this.applied,
  });

  final PlannedAutomationAction action;
  final AppliedStep applied;
}

/// The full consequence of an event, without touching any data.
final class DryRunResult {
  const DryRunResult({
    required this.steps,
    required this.skipped,
    required this.finalTasks,
    required this.truncated,
  });

  final List<DryRunStep> steps;
  final List<SkippedRule> skipped;
  final Map<String, RuleTask> finalTasks;

  /// The simulation was cut at the step cap.
  final bool truncated;

  /// Whether any rule was cut off by the depth cap or the chain guard, which
  /// is what a loop looks like in practice.
  bool get hitLoopGuard => skipped.any(
        (s) =>
            s.reason == SkipReason.depthExceeded ||
            s.reason == SkipReason.alreadyRanInChain,
      );
}

/// The namespace deterministic created-entity ids descend from.
final Uuid automationEntityNamespace =
    Uuid.v5(taskflowRootNamespace, 'automation_created_entities');

/// The id of the task a rule creates: `uuidv5(rule | source | event | action)`.
///
/// The plan names three parts (`rule_id|source_id|trigger_event_key`); the
/// action index is added so one rule with two create-task actions creates two
/// tasks, not one.
Uuid createdTaskId({
  required String ruleId,
  required String? sourceId,
  required String eventKey,
  required int actionIndex,
}) =>
    Uuid.v5(
      automationEntityNamespace,
      '$ruleId|${sourceId ?? 'none'}|$eventKey|$actionIndex',
    );

/// The evaluator.
abstract final class AutomationEngine {
  // -- trigger and condition matching ------------------------------------------

  /// Whether [trigger] fires for [event].
  static bool triggerMatches(AutomationTrigger trigger, AutomationEvent event) {
    switch (trigger) {
      case StatusChangedTrigger(:final from, :final to):
        return event.kind == EventKind.statusChanged &&
            (from == null || event.oldStatus == from) &&
            (to == null || event.task!.status == to);
      case TaskCompletedTrigger():
        return event.kind == EventKind.statusChanged &&
            event.task!.status == TaskStatus.completed &&
            event.oldStatus != TaskStatus.completed;
      case TaskCreatedTrigger():
        return event.kind == EventKind.taskCreated;
      case DueDateReachedTrigger():
        return event.kind == EventKind.dueReached;
      case DaysBeforeDueTrigger(:final days):
        return event.kind == EventKind.dueSoon && event.daysBefore == days;
      case TimeOfDayTrigger(:final minuteOfDay, :final weekdays):
        if (event.kind != EventKind.timeTick) return false;
        if (weekdays.isNotEmpty && !weekdays.contains(event.today.weekday)) {
          return false;
        }
        return minuteOfDay > event.fromMinute! &&
            minuteOfDay <= event.toMinute!;
    }
  }

  /// Resolves a due-date condition value: an ISO date, `today`, or a signed
  /// day offset. Null when it is none of those.
  static LocalDate? resolveDateValue(String value, LocalDate today) {
    final v = value.trim().toLowerCase();
    if (v == 'today') return today;
    final offset = RegExp(r'^([+-])(\d{1,4})$').firstMatch(v);
    if (offset != null) {
      final n = int.parse(offset.group(2)!);
      return today.addDays(offset.group(1) == '-' ? -n : n);
    }
    return LocalDate.tryParse(v);
  }

  /// Whether every condition holds for [task] on [today].
  static bool conditionsHold(
    List<AutomationCondition> conditions,
    RuleTask task,
    LocalDate today,
  ) {
    for (final c in conditions) {
      if (!_holds(c, task, today)) return false;
    }
    return true;
  }

  static bool _holds(AutomationCondition c, RuleTask t, LocalDate today) {
    final v = c.value.trim().toLowerCase();
    bool blank(String? s) => s == null || s.trim().isEmpty;
    bool eq(String? s) => (s ?? '').trim().toLowerCase() == v;
    bool pick(bool isMatch) => switch (c.op) {
          ConditionOp.isNot => !isMatch,
          _ => isMatch,
        };
    switch (c.field) {
      case ConditionField.priority:
        return pick(t.priority.dbValue == v);
      case ConditionField.status:
        return pick(t.status.dbValue == v);
      case ConditionField.category:
        switch (c.op) {
          case ConditionOp.isEmpty:
            return blank(t.category);
          case ConditionOp.notEmpty:
            return !blank(t.category);
          case ConditionOp.contains:
            return (t.category ?? '').toLowerCase().contains(v);
          default:
            return pick(eq(t.category));
        }
      case ConditionField.tags:
        switch (c.op) {
          case ConditionOp.isEmpty:
            return t.tags.isEmpty;
          case ConditionOp.notEmpty:
            return t.tags.isNotEmpty;
          default:
            return t.tags.any((tag) => tag.trim().toLowerCase() == v);
        }
      case ConditionField.dueDate:
        final due = t.dueDate;
        switch (c.op) {
          case ConditionOp.isEmpty:
            return due == null;
          case ConditionOp.notEmpty:
            return due != null;
          default:
            final target = resolveDateValue(c.value, today);
            if (due == null || target == null) return false;
            return switch (c.op) {
              ConditionOp.before => due.isBefore(target),
              ConditionOp.after => due.isAfter(target),
              _ => due == target,
            };
        }
      case ConditionField.project:
        return _idField(c, t.projectId, v, blank);
      case ConditionField.section:
        return _idField(c, t.sectionId, v, blank);
      case ConditionField.assignee:
        return _idField(c, t.assignee, v, blank);
    }
  }

  static bool _idField(
    AutomationCondition c,
    String? actual,
    String v,
    bool Function(String?) blank,
  ) {
    switch (c.op) {
      case ConditionOp.isEmpty:
        return blank(actual);
      case ConditionOp.notEmpty:
        return !blank(actual);
      case ConditionOp.isNot:
        return (actual ?? '').trim().toLowerCase() != v;
      default:
        return (actual ?? '').trim().toLowerCase() == v;
    }
  }

  // -- evaluation ---------------------------------------------------------------

  /// Decides which actions to run for [event].
  ///
  /// [history] is the existing log, used for the rate cap and to skip a rule
  /// that already ran for this exact event ([AutomationEvent.eventKey]).
  static EvaluationResult evaluate({
    required Iterable<AutomationRule> rules,
    required AutomationEvent event,
    required DateTime now,
    Iterable<AutomationLogEntry> history = const [],
    AutomationLimits limits = const AutomationLimits(),
  }) {
    final ordered = rules.toList()
      ..sort((a, b) {
        final c = a.priority.compareTo(b.priority);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    final nowMs = now.millisecondsSinceEpoch;
    final windowStart = nowMs - limits.window.inMilliseconds;

    // Runs inside the window, counted per rule and in total. A run is one
    // (rule, event) pair, however many actions it logged.
    final runsInWindow = <String, Set<String>>{};
    final done = <String>{};
    for (final h in history) {
      if (h.atMs > windowStart && h.atMs <= nowMs) {
        (runsInWindow[h.ruleId] ??= {}).add(h.eventKey);
      }
      if (h.status == RunStatus.success) done.add('${h.ruleId}|${h.eventKey}');
    }
    var totalRuns = runsInWindow.values.fold<int>(0, (s, e) => s + e.length);

    final actions = <PlannedAutomationAction>[];
    final skipped = <SkippedRule>[];
    final matched = <String>[];
    final runaway = <String>[];

    for (final rule in ordered) {
      if (!triggerMatches(rule.trigger, event)) continue;
      matched.add(rule.id);
      if (!rule.enabled) {
        skipped.add(SkippedRule(rule.id, SkipReason.disabled));
        continue;
      }
      if (event.depth >= limits.maxDepth) {
        skipped.add(SkippedRule(rule.id, SkipReason.depthExceeded));
        continue;
      }
      if (event.firedRuleIds.contains(rule.id)) {
        skipped.add(SkippedRule(rule.id, SkipReason.alreadyRanInChain));
        continue;
      }
      // A time-of-day rule is keyed by rule and day, not by the tick window, so
      // two devices that tick over different windows still agree on the event.
      final eventKey = rule.trigger is TimeOfDayTrigger
          ? 'time:${event.today}:${(rule.trigger as TimeOfDayTrigger).minuteOfDay}'
          : event.eventKey;
      if (done.contains('${rule.id}|$eventKey')) {
        skipped.add(SkippedRule(rule.id, SkipReason.alreadyRanForEvent));
        continue;
      }
      final ruleRuns = runsInWindow[rule.id]?.length ?? 0;
      if (ruleRuns >= limits.maxRunsPerRulePerWindow) {
        skipped.add(SkippedRule(rule.id, SkipReason.ruleRateLimited));
        runaway.add(rule.id);
        continue;
      }
      if (totalRuns >= limits.maxRunsPerWindow) {
        skipped.add(SkippedRule(rule.id, SkipReason.rateLimited));
        continue;
      }
      final task = event.task;
      if (task != null && !conditionsHold(rule.conditions, task, event.today)) {
        skipped.add(SkippedRule(rule.id, SkipReason.conditionsFailed));
        continue;
      }
      if (task == null && rule.conditions.isNotEmpty) {
        // Conditions are about a task and a time trigger has none.
        skipped.add(SkippedRule(rule.id, SkipReason.noTaskContext));
        continue;
      }

      var any = false;
      for (var i = 0; i < rule.actions.length; i++) {
        final a = rule.actions[i];
        if (a.kind.targetsTask && task == null) continue;
        any = true;
        actions.add(
          PlannedAutomationAction(
            ruleId: rule.id,
            ruleName: rule.name,
            actionIndex: i,
            action: a,
            eventKey: eventKey,
            depth: event.depth,
            chain: {...event.firedRuleIds, rule.id},
            today: event.today,
            taskId: task?.id,
            createdEntityId: a.kind == ActionKind.createTask
                ? createdTaskId(
                    ruleId: rule.id,
                    sourceId: task?.id,
                    eventKey: eventKey,
                    actionIndex: i,
                  )
                : null,
          ),
        );
      }
      if (any) {
        (runsInWindow[rule.id] ??= {}).add(eventKey);
        totalRuns++;
      } else {
        skipped.add(SkippedRule(rule.id, SkipReason.noTaskContext));
      }
    }
    return EvaluationResult(
      actions: actions,
      skipped: skipped,
      matchedRuleIds: matched,
      runawayRuleIds: runaway,
    );
  }

  /// The daily sweep for the date-based triggers: events for every open task
  /// due today (due date reached) or due in N days (for each N some enabled
  /// rule uses), evaluated in task id order.
  ///
  /// Re-running it the same day is harmless: each event key is
  /// `due:task:date` or `soon:task:N:date`, so a rule that already ran for it
  /// is skipped from [history].
  static EvaluationResult evaluateSweep({
    required Iterable<AutomationRule> rules,
    required Iterable<RuleTask> tasks,
    required LocalDate today,
    required DateTime now,
    Iterable<AutomationLogEntry> history = const [],
    AutomationLimits limits = const AutomationLimits(),
  }) {
    final enabled = rules.where((r) => r.enabled).toList();
    final daysUsed = {
      for (final r in enabled)
        if (r.trigger is DaysBeforeDueTrigger)
          (r.trigger as DaysBeforeDueTrigger).days,
    }.toList()
      ..sort();
    final sorted = tasks.where((t) => t.isOpen && t.dueDate != null).toList()
      ..sort((a, b) => a.id.compareTo(b.id));

    final actions = <PlannedAutomationAction>[];
    final skipped = <SkippedRule>[];
    final matched = <String>[];
    final runaway = <String>{};
    var carried = history.toList();
    void run(AutomationEvent e) {
      final r = evaluate(
        rules: enabled,
        event: e,
        now: now,
        history: carried,
        limits: limits,
      );
      actions.addAll(r.actions);
      skipped.addAll(r.skipped);
      matched.addAll(r.matchedRuleIds);
      runaway.addAll(r.runawayRuleIds);
      // Count what was just planned toward the caps of the next event.
      carried = [
        ...carried,
        for (final a in r.actions)
          AutomationLogEntry(
            ruleId: a.ruleId,
            ruleName: a.ruleName,
            eventKey: a.eventKey,
            actionIndex: a.actionIndex,
            status: RunStatus.success,
            message: 'planned',
            atMs: now.millisecondsSinceEpoch,
            occurredOn: today,
          ),
      ];
    }

    for (final t in sorted) {
      final daysLeft = today.daysUntil(t.dueDate!);
      if (daysLeft == 0) run(AutomationEvent.dueReached(t, today: today));
      if (daysLeft > 0 && daysUsed.contains(daysLeft)) {
        run(AutomationEvent.dueSoon(t, days: daysLeft, today: today));
      }
    }
    return EvaluationResult(
      actions: actions,
      skipped: skipped,
      matchedRuleIds: matched,
      runawayRuleIds: runaway.toList(),
    );
  }

  // -- applying (for dry runs and for the runner's own tests) ---------------------

  /// Applies [a] to an in-memory copy of [tasks] and returns the new state and
  /// the events the change causes.
  ///
  /// A change to a status raises a status-changed event, creating a task
  /// raises a task-created event; priority, tag, section and archive changes
  /// raise none (no trigger listens for them). An action that changes nothing
  /// (the task already has that status, tag or priority) raises nothing, which
  /// is what stops most self-triggering rules from looping.
  static AppliedStep apply(
      PlannedAutomationAction a, Map<String, RuleTask> tasks) {
    final store = {...tasks};
    final source = a.taskId == null ? null : store[a.taskId!];
    AppliedStep unchanged({String? notification}) => AppliedStep(
          tasks: store,
          changed: false,
          followUps: const [],
          before: source,
          after: source,
          notification: notification,
        );
    AppliedStep changedTo(RuleTask next, List<AutomationEvent> followUps) {
      store[next.id] = next;
      return AppliedStep(
        tasks: store,
        changed: true,
        followUps: followUps,
        before: source,
        after: next,
      );
    }

    AutomationEvent cascade(
      EventKind kind,
      RuleTask task, {
      TaskStatus? oldStatus,
      required String key,
    }) =>
        AutomationEvent.cascade(
          kind: kind,
          eventKey: key,
          today: a.today,
          task: task,
          oldStatus: oldStatus,
          depth: a.depth + 1,
          firedRuleIds: a.chain,
        );

    final action = a.action;
    if (action is SendNotificationAction) {
      return unchanged(
        notification: action.message.isEmpty
            ? 'Automation "${a.ruleName}" fired'
            : action.message,
      );
    }
    if (action is CreateTaskAction) {
      final id = a.createdEntityId!.toString();
      if (store.containsKey(id)) return unchanged(); // already created
      final created = RuleTask(
        id: id,
        title: action.title,
        status: TaskStatus.notStarted,
        priority: action.priority ?? Priority.medium,
        dueDate: action.dueInDays == null
            ? null
            : a.today.addDays(action.dueInDays!),
        projectId: source?.projectId,
      );
      store[id] = created;
      return AppliedStep(
        tasks: store,
        changed: true,
        created: created,
        followUps: [
          cascade(EventKind.taskCreated, created, key: 'created:$id'),
        ],
      );
    }
    if (source == null) return unchanged();
    switch (action) {
      case ChangePriorityAction(:final priority):
        if (source.priority == priority) return unchanged();
        return changedTo(source.copyWith(priority: priority), const []);
      case ChangeStatusAction(:final status):
        if (source.status == status) return unchanged();
        final next = source.copyWith(status: status);
        return changedTo(next, [
          cascade(
            EventKind.statusChanged,
            next,
            oldStatus: source.status,
            key: 'status:${a.stepKey}',
          ),
        ]);
      case AddTagAction(:final tag):
        final t = tag.trim();
        if (t.isEmpty ||
            source.tags.any((x) => x.toLowerCase() == t.toLowerCase())) {
          return unchanged();
        }
        return changedTo(source.copyWith(tags: {...source.tags, t}), const []);
      case MoveToSectionAction(:final sectionId):
        if (source.sectionId == sectionId) return unchanged();
        return changedTo(source.copyWith(sectionId: sectionId), const []);
      case ArchiveTaskAction():
        if (source.isArchived) return unchanged();
        return changedTo(source.copyWith(isArchived: true), const []);
      case SendNotificationAction():
      case CreateTaskAction():
        return unchanged(); // handled above
    }
  }

  /// Simulates [event] and everything it sets off, against [tasks], without
  /// writing anything: the "test against current data" of S-80.
  static DryRunResult dryRun({
    required Iterable<AutomationRule> rules,
    required AutomationEvent event,
    required Iterable<RuleTask> tasks,
    required DateTime now,
    Iterable<AutomationLogEntry> history = const [],
    AutomationLimits limits = const AutomationLimits(),
  }) {
    var store = {for (final t in tasks) t.id: t};
    final steps = <DryRunStep>[];
    final skipped = <SkippedRule>[];
    var carried = history.toList();
    final queue = <AutomationEvent>[event];
    var truncated = false;
    while (queue.isNotEmpty) {
      if (steps.length >= limits.maxSimulatedSteps) {
        truncated = true;
        break;
      }
      final e = queue.removeAt(0);
      final r = evaluate(
        rules: rules,
        event: e,
        now: now,
        history: carried,
        limits: limits,
      );
      skipped.addAll(r.skipped);
      for (final a in r.actions) {
        if (steps.length >= limits.maxSimulatedSteps) {
          truncated = true;
          break;
        }
        final applied = apply(a, store);
        store = applied.tasks;
        steps.add(DryRunStep(action: a, applied: applied));
        queue.addAll(applied.followUps);
        carried = [
          ...carried,
          AutomationLogEntry(
            ruleId: a.ruleId,
            ruleName: a.ruleName,
            eventKey: a.eventKey,
            actionIndex: a.actionIndex,
            status: RunStatus.success,
            message: 'dry run',
            atMs: now.millisecondsSinceEpoch,
            occurredOn: a.today,
          ),
        ];
      }
    }
    return DryRunResult(
      steps: steps,
      skipped: skipped,
      finalTasks: store,
      truncated: truncated,
    );
  }
}
