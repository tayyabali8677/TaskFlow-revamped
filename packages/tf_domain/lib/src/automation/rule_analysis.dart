/// Static analysis of automation rules: validation, loop detection, the
/// plain-language summary and the preview-match counter (S-80).
///
/// All of it is pure and runs without any data store, so the builder can call
/// it on every keystroke.
library;

import '../enums/priority.dart';
import '../enums/task_status.dart';
import '../value_objects/local_date.dart';
import 'automation_engine.dart';
import 'automation_model.dart';

enum IssueSeverity {
  /// The rule cannot be saved.
  error,

  /// The rule can be saved, but the builder must show the reason (a loop is
  /// shown as a blocking reason until acknowledged).
  warning,
}

enum IssueCode {
  nameEmpty,
  nameTooLong,
  noActions,
  tooManyActions,
  tooManyConditions,
  invalidDays,
  invalidTime,
  invalidWeekday,
  sameStatus,
  timeTriggerNeedsTask,
  timeTriggerHasConditions,
  conditionOpNotAllowed,
  conditionValueMissing,
  conditionValueInvalid,
  actionParamMissing,
  duplicateAction,
  conflictingActions,
  loopSelf,
  loopCycle,
}

/// One problem with a rule.
final class RuleIssue {
  const RuleIssue(this.code, this.severity, this.message);

  final IssueCode code;
  final IssueSeverity severity;

  /// A reason in plain words, shown beside the field.
  final String message;

  bool get isError => severity == IssueSeverity.error;

  @override
  String toString() => 'RuleIssue(${code.name}: $message)';
}

/// A rule cycle: rule A's action can set off rule B, and so on back to A.
final class LoopWarning {
  const LoopWarning(this.ruleIds, this.message);

  /// The rules in the cycle, sorted. One id means a rule that can set itself
  /// off.
  final List<String> ruleIds;
  final String message;

  bool get isSelf => ruleIds.length == 1;
}

/// How many existing tasks a rule would act on.
final class PreviewResult {
  const PreviewResult({
    required this.matching,
    required this.considered,
    required this.sampleTaskIds,
    required this.appliesToTasks,
  });

  final int matching;

  /// Tasks that were candidates before conditions.
  final int considered;

  /// Up to five matching task ids, in id order.
  final List<String> sampleTaskIds;

  /// False for a time-of-day trigger, which has no task.
  final bool appliesToTasks;
}

const int maxRuleActions = 10;
const int maxRuleConditions = 10;
const int maxRuleNameLength = 80;

/// English labels for the summary. The summary is a convenience for the
/// builder and list; the app localises it at the UI layer.
String priorityLabel(Priority p) => switch (p) {
      Priority.veryHigh => 'Very High',
      Priority.high => 'High',
      Priority.medium => 'Medium',
      Priority.low => 'Low',
      Priority.veryLow => 'Very Low',
    };

String automationStatusLabel(TaskStatus s) => switch (s) {
      TaskStatus.completed => 'Completed',
      TaskStatus.inProgress => 'In progress',
      TaskStatus.pending => 'Pending',
      TaskStatus.notStarted => 'Not started',
      TaskStatus.onHold => 'On hold',
      TaskStatus.cancelled => 'Cancelled',
    };

/// Rule validation.
abstract final class RuleValidator {
  /// Every problem with [rule]. An empty list means it can be saved. Pass
  /// [otherRules] (the saved rules, excluding this one) to include loop
  /// warnings that involve other rules.
  static List<RuleIssue> validate(
    AutomationRule rule, {
    Iterable<AutomationRule> otherRules = const [],
  }) {
    final out = <RuleIssue>[];
    void error(IssueCode c, String m) =>
        out.add(RuleIssue(c, IssueSeverity.error, m));
    void warn(IssueCode c, String m) =>
        out.add(RuleIssue(c, IssueSeverity.warning, m));

    final name = rule.name.trim();
    if (name.isEmpty) error(IssueCode.nameEmpty, 'Give the rule a name.');
    if (name.length > maxRuleNameLength) {
      error(
        IssueCode.nameTooLong,
        'Keep the name to $maxRuleNameLength characters.',
      );
    }

    _trigger(rule.trigger, error);

    if (rule.conditions.length > maxRuleConditions) {
      error(
        IssueCode.tooManyConditions,
        'A rule can have at most $maxRuleConditions conditions.',
      );
    }
    if (rule.trigger.kind == TriggerKind.timeOfDay &&
        rule.conditions.isNotEmpty) {
      error(
        IssueCode.timeTriggerHasConditions,
        'A time of day has no task to check, so it cannot have conditions.',
      );
    }
    for (final c in rule.conditions) {
      _condition(c, error);
    }

    if (rule.actions.isEmpty) {
      error(IssueCode.noActions, 'Add at least one action.');
    }
    if (rule.actions.length > maxRuleActions) {
      error(
        IssueCode.tooManyActions,
        'A rule can have at most $maxRuleActions actions.',
      );
    }
    for (final a in rule.actions) {
      _action(a, error);
      if (rule.trigger.kind == TriggerKind.timeOfDay && a.kind.targetsTask) {
        error(
          IssueCode.timeTriggerNeedsTask,
          'A time of day has no task, so it cannot ${_verb(a.kind)}. '
          'Use "Create task" or "Send notification".',
        );
      }
    }

    // Duplicates and conflicts.
    final seen = <String>{};
    for (final a in rule.actions) {
      final key = a.toJson().toString();
      if (!seen.add(key)) {
        warn(IssueCode.duplicateAction, 'The same action appears twice.');
        break;
      }
    }
    final statuses = rule.actions
        .whereType<ChangeStatusAction>()
        .map((a) => a.status)
        .toSet();
    final priorities = rule.actions
        .whereType<ChangePriorityAction>()
        .map((a) => a.priority)
        .toSet();
    if (statuses.length > 1 || priorities.length > 1) {
      warn(
        IssueCode.conflictingActions,
        'Two actions set the same field to different values. The last one wins.',
      );
    }

    // Loops involving this rule.
    for (final w in LoopAnalysis.forRule(rule, otherRules)) {
      out.add(
        RuleIssue(
          w.isSelf ? IssueCode.loopSelf : IssueCode.loopCycle,
          IssueSeverity.warning,
          w.message,
        ),
      );
    }
    return out;
  }

  /// Whether [rule] has no errors (warnings do not block saving).
  static bool isSavable(
    AutomationRule rule, {
    Iterable<AutomationRule> otherRules = const [],
  }) =>
      !validate(rule, otherRules: otherRules).any((i) => i.isError);

  static String _verb(ActionKind k) => switch (k) {
        ActionKind.changePriority => 'change a priority',
        ActionKind.changeStatus => 'change a status',
        ActionKind.addTag => 'add a tag',
        ActionKind.moveToSection => 'move a task',
        ActionKind.archiveTask => 'archive a task',
        _ => 'act on a task',
      };

  static void _trigger(
    AutomationTrigger t,
    void Function(IssueCode, String) error,
  ) {
    switch (t) {
      case StatusChangedTrigger(:final from, :final to):
        if (from != null && from == to) {
          error(
            IssueCode.sameStatus,
            'From and to are the same status, so this would never change.',
          );
        }
      case DaysBeforeDueTrigger(:final days):
        if (days < 1 || days > 365) {
          error(IssueCode.invalidDays, 'Choose between 1 and 365 days.');
        }
      case TimeOfDayTrigger(:final minuteOfDay, :final weekdays):
        if (minuteOfDay < 0 || minuteOfDay > 1439) {
          error(
              IssueCode.invalidTime, 'Choose a time between 00:00 and 23:59.');
        }
        if (weekdays.any((w) => w < 1 || w > 7)) {
          error(IssueCode.invalidWeekday, 'Weekdays are Monday to Sunday.');
        }
      case DueDateReachedTrigger():
      case TaskCompletedTrigger():
      case TaskCreatedTrigger():
        break;
    }
  }

  static void _condition(
    AutomationCondition c,
    void Function(IssueCode, String) error,
  ) {
    if (!allowedOps[c.field]!.contains(c.op)) {
      error(
        IssueCode.conditionOpNotAllowed,
        '"${c.op.wire.replaceAll('_', ' ')}" does not apply to '
        '${c.field.wire.replaceAll('_', ' ')}.',
      );
      return;
    }
    if (!c.op.needsValue) return;
    final v = c.value.trim();
    if (v.isEmpty) {
      error(
        IssueCode.conditionValueMissing,
        'Enter a value for ${c.field.wire.replaceAll('_', ' ')}.',
      );
      return;
    }
    final bad = switch (c.field) {
      ConditionField.priority => !Priority.values.any((p) => p.dbValue == v),
      ConditionField.status => !TaskStatus.values.any((s) => s.dbValue == v),
      ConditionField.dueDate =>
        AutomationEngine.resolveDateValue(v, LocalDate(2000, 1, 1)) == null,
      _ => false,
    };
    if (bad) {
      error(
        IssueCode.conditionValueInvalid,
        '"$v" is not a valid ${c.field.wire.replaceAll('_', ' ')}.',
      );
    }
  }

  static void _action(
    AutomationAction a,
    void Function(IssueCode, String) error,
  ) {
    switch (a) {
      case AddTagAction(:final tag):
        if (tag.trim().isEmpty) {
          error(IssueCode.actionParamMissing, 'Enter the tag to add.');
        }
      case CreateTaskAction(:final title, :final dueInDays):
        if (title.trim().isEmpty) {
          error(
              IssueCode.actionParamMissing, 'Enter a title for the new task.');
        }
        if (dueInDays != null && (dueInDays < 0 || dueInDays > 3650)) {
          error(IssueCode.invalidDays,
              'The due date must be 0 to 3650 days ahead.');
        }
      case MoveToSectionAction(:final sectionId):
        if (sectionId.trim().isEmpty) {
          error(IssueCode.actionParamMissing, 'Choose the section to move to.');
        }
      case ChangePriorityAction():
      case ChangeStatusAction():
      case SendNotificationAction():
      case ArchiveTaskAction():
        break;
    }
  }
}

/// Finds rules that can set themselves, or each other, off.
abstract final class LoopAnalysis {
  /// What a rule's actions can emit, as `(kind, newStatus, oldStatus)`.
  static List<({EventKind kind, TaskStatus? status, TaskStatus? oldStatus})>
      _emitted(AutomationRule r) {
    // While the rule runs, the task is in the status its trigger names, if the
    // trigger names one.
    final TaskStatus? known = switch (r.trigger) {
      StatusChangedTrigger(:final to) => to,
      TaskCompletedTrigger() => TaskStatus.completed,
      _ => null,
    };
    final out =
        <({EventKind kind, TaskStatus? status, TaskStatus? oldStatus})>[];
    for (final a in r.actions) {
      switch (a) {
        case ChangeStatusAction(:final status):
          if (known != null && known == status) continue; // a no-op
          out.add((
            kind: EventKind.statusChanged,
            status: status,
            oldStatus: known
          ));
        case CreateTaskAction():
          out.add((
            kind: EventKind.taskCreated,
            status: TaskStatus.notStarted,
            oldStatus: null
          ));
        default:
          break;
      }
    }
    return out;
  }

  /// Whether [e], an event emitted by [from], can match [to]'s trigger and
  /// conditions.
  static bool _canTrigger(
    AutomationRule from,
    ({EventKind kind, TaskStatus? status, TaskStatus? oldStatus}) e,
    AutomationRule to,
  ) {
    final t = to.trigger;
    final bool triggerOk = switch (t) {
      StatusChangedTrigger(:final from, :final to) =>
        e.kind == EventKind.statusChanged &&
            (to == null || to == e.status) &&
            (from == null || e.oldStatus == null || from == e.oldStatus),
      TaskCompletedTrigger() => e.kind == EventKind.statusChanged &&
          e.status == TaskStatus.completed &&
          e.oldStatus != TaskStatus.completed,
      TaskCreatedTrigger() => e.kind == EventKind.taskCreated,
      _ => false,
    };
    if (!triggerOk) return false;

    // The task after the action, as far as it is known, against the target's
    // conditions on status, priority and tags.
    final after = e.kind == EventKind.taskCreated
        ? RuleTask(
            id: '_',
            status: TaskStatus.notStarted,
            priority: from.actions
                    .whereType<CreateTaskAction>()
                    .map((a) => a.priority)
                    .firstWhere((p) => p != null, orElse: () => null) ??
                Priority.medium,
          )
        : RuleTask(id: '_', status: e.status ?? TaskStatus.pending);
    final checkable = [
      for (final c in to.conditions)
        if (c.field == ConditionField.status ||
            (c.field == ConditionField.priority &&
                e.kind == EventKind.taskCreated) ||
            (c.field == ConditionField.tags && e.kind == EventKind.taskCreated))
          c,
    ];
    return AutomationEngine.conditionsHold(
        checkable, after, LocalDate(2000, 1, 1));
  }

  /// Every cycle among the enabled rules in [rules], one warning per strongly
  /// connected group.
  static List<LoopWarning> analyse(Iterable<AutomationRule> rules) {
    final list = rules.where((r) => r.enabled).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    final edges = <String, Set<String>>{for (final r in list) r.id: {}};
    for (final a in list) {
      for (final e in _emitted(a)) {
        for (final b in list) {
          if (_canTrigger(a, e, b)) edges[a.id]!.add(b.id);
        }
      }
    }
    final names = {for (final r in list) r.id: r.name};
    final warnings = <LoopWarning>[];
    for (final scc in _components(edges)) {
      final ids = scc.toList()..sort();
      final selfLoop =
          ids.length == 1 && edges[ids.single]!.contains(ids.single);
      if (ids.length == 1 && !selfLoop) continue;
      if (ids.length == 1) {
        warnings.add(
          LoopWarning(
            ids,
            '"${names[ids.single]}" can set itself off: its action causes the '
            'event that starts it. It will run once and be stopped the second '
            'time, but the rule probably does not do what you intend.',
          ),
        );
      } else {
        warnings.add(
          LoopWarning(
            ids,
            'These rules can set each other off in a circle: '
            '${ids.map((i) => '"${names[i]}"').join(', ')}. Each runs once and '
            'the chain is stopped, but the result depends on which runs first.',
          ),
        );
      }
    }
    return warnings;
  }

  /// The loops that involve [rule], considering it alongside [others]. The
  /// rule is analysed even if it is switched off, so the builder can warn
  /// before it is enabled.
  static List<LoopWarning> forRule(
    AutomationRule rule,
    Iterable<AutomationRule> others,
  ) {
    final all = [
      for (final o in others)
        if (o.id != rule.id) o,
      rule.copyWith(enabled: true),
    ];
    return [
      for (final w in analyse(all))
        if (w.ruleIds.contains(rule.id)) w,
    ];
  }

  /// Strongly connected components (Tarjan), deterministic by id order.
  static List<Set<String>> _components(Map<String, Set<String>> edges) {
    final index = <String, int>{};
    final low = <String, int>{};
    final onStack = <String>{};
    final stack = <String>[];
    final out = <Set<String>>[];
    var counter = 0;

    void visit(String v) {
      index[v] = low[v] = counter++;
      stack.add(v);
      onStack.add(v);
      for (final w in (edges[v]!.toList()..sort())) {
        if (!index.containsKey(w)) {
          visit(w);
          low[v] = low[v]! < low[w]! ? low[v]! : low[w]!;
        } else if (onStack.contains(w)) {
          low[v] = low[v]! < index[w]! ? low[v]! : index[w]!;
        }
      }
      if (low[v] == index[v]) {
        final comp = <String>{};
        String w;
        do {
          w = stack.removeLast();
          onStack.remove(w);
          comp.add(w);
        } while (w != v);
        out.add(comp);
      }
    }

    for (final v in edges.keys.toList()..sort()) {
      if (!index.containsKey(v)) visit(v);
    }
    return out;
  }
}

/// The plain-language summary of a rule (S-79, S-80).
abstract final class RuleSummary {
  /// One sentence for the whole rule. [nameOf] turns a project or section id
  /// into a name; without it the id is shown.
  static String describe(
    AutomationRule rule, {
    String Function(ConditionField field, String id)? nameOf,
  }) {
    final b = StringBuffer(_trigger(rule.trigger));
    if (rule.conditions.isNotEmpty) {
      b
        ..write(', if ')
        ..write(
          rule.conditions.map((c) => _condition(c, nameOf)).join(' and '),
        );
    }
    b.write(', then ');
    b.write(
      rule.actions.isEmpty
          ? '(no action yet)'
          : _join(rule.actions.map((a) => _action(a, nameOf)).toList()),
    );
    b.write('.');
    return b.toString();
  }

  static String _trigger(AutomationTrigger t) => switch (t) {
        StatusChangedTrigger(:final from, :final to) =>
          "When a task's status changes"
              '${from == null ? '' : ' from ${automationStatusLabel(from)}'}'
              '${to == null ? '' : ' to ${automationStatusLabel(to)}'}',
        DueDateReachedTrigger() => "When a task's due date arrives",
        DaysBeforeDueTrigger(:final days) =>
          'When a task is due in $days ${days == 1 ? 'day' : 'days'}',
        TimeOfDayTrigger(:final minuteOfDay, :final weekdays) =>
          '${_days(weekdays)} at ${_hhmm(minuteOfDay)}',
        TaskCompletedTrigger() => 'When a task is completed',
        TaskCreatedTrigger() => 'When a task is created',
      };

  static String _days(Set<int> weekdays) {
    if (weekdays.isEmpty || weekdays.length == 7) return 'Every day';
    final sorted = weekdays.toList()..sort();
    if (sorted.join(',') == '1,2,3,4,5') return 'Every weekday';
    if (sorted.join(',') == '6,7') return 'Every weekend';
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return 'Every ${sorted.where((w) => w >= 1 && w <= 7).map((w) => names[w - 1]).join(', ')}';
  }

  static String _hhmm(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:'
      '${(minute % 60).toString().padLeft(2, '0')}';

  static String _condition(
    AutomationCondition c,
    String Function(ConditionField, String)? nameOf,
  ) {
    final field = switch (c.field) {
      ConditionField.dueDate => 'due date',
      final f => f.wire,
    };
    String value() {
      final v = c.value.trim();
      switch (c.field) {
        case ConditionField.priority:
          final p = Priority.values.where((p) => p.dbValue == v);
          return p.isEmpty ? v : priorityLabel(p.first);
        case ConditionField.status:
          final s = TaskStatus.values.where((s) => s.dbValue == v);
          return s.isEmpty ? v : automationStatusLabel(s.first);
        case ConditionField.project:
        case ConditionField.section:
          return nameOf == null ? v : nameOf(c.field, v);
        case ConditionField.tags:
        case ConditionField.category:
        case ConditionField.assignee:
          return '"$v"';
        case ConditionField.dueDate:
          return switch (v.toLowerCase()) {
            'today' => 'today',
            final o when o.startsWith('+') => 'in ${o.substring(1)} days',
            final o when o.startsWith('-') => '${o.substring(1)} days ago',
            _ => v,
          };
      }
    }

    final plural = c.field == ConditionField.tags;
    return switch (c.op) {
      ConditionOp.isOp => '$field is ${value()}',
      ConditionOp.isNot => '$field is not ${value()}',
      ConditionOp.contains =>
        plural ? 'tags include ${value()}' : '$field contains ${value()}',
      ConditionOp.before => '$field is before ${value()}',
      ConditionOp.after => '$field is after ${value()}',
      ConditionOp.isEmpty => plural ? 'there are no tags' : '$field is empty',
      ConditionOp.notEmpty => plural ? 'there are tags' : '$field is set',
    };
  }

  static String _action(
    AutomationAction a,
    String Function(ConditionField, String)? nameOf,
  ) =>
      switch (a) {
        ChangePriorityAction(:final priority) =>
          'set the priority to ${priorityLabel(priority)}',
        ChangeStatusAction(:final status) =>
          'set the status to ${automationStatusLabel(status)}',
        AddTagAction(:final tag) => 'add the tag "$tag"',
        SendNotificationAction(:final message) => message.trim().isEmpty
            ? 'send a notification'
            : 'send a notification saying "$message"',
        CreateTaskAction(:final title, :final dueInDays) =>
          'create the task "$title"'
              '${dueInDays == null ? '' : ' due in $dueInDays ${dueInDays == 1 ? 'day' : 'days'}'}',
        MoveToSectionAction(:final sectionId) =>
          'move it to ${nameOf == null ? sectionId : nameOf(ConditionField.section, sectionId)}',
        ArchiveTaskAction() => 'archive it',
      };

  static String _join(List<String> parts) {
    if (parts.length == 1) return parts.single;
    return '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
  }
}

/// The preview-match counter: how many tasks the rule would act on right now.
abstract final class RulePreview {
  /// Counts the tasks in [tasks] that match the rule's trigger state and
  /// conditions on [today].
  ///
  /// "Trigger state" means the state the trigger waits for: for a status
  /// trigger, tasks already in the `to` status (or every task with no `to`);
  /// for completed, completed tasks; for created, every task; for due date
  /// reached, open tasks due today; for N days before, open tasks due in N
  /// days. Archived tasks are never counted.
  static PreviewResult count(
    AutomationRule rule,
    Iterable<RuleTask> tasks, {
    required LocalDate today,
  }) {
    if (rule.trigger.kind == TriggerKind.timeOfDay) {
      return const PreviewResult(
        matching: 0,
        considered: 0,
        sampleTaskIds: [],
        appliesToTasks: false,
      );
    }
    final candidates = tasks.where((t) {
      if (t.isArchived) return false;
      return switch (rule.trigger) {
        StatusChangedTrigger(:final to) => to == null || t.status == to,
        TaskCompletedTrigger() => t.status == TaskStatus.completed,
        TaskCreatedTrigger() => true,
        DueDateReachedTrigger() => t.isOpen && t.dueDate == today,
        DaysBeforeDueTrigger(:final days) =>
          t.isOpen && t.dueDate == today.addDays(days),
        TimeOfDayTrigger() => false,
      };
    }).toList();
    final matching = candidates
        .where(
            (t) => AutomationEngine.conditionsHold(rule.conditions, t, today))
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return PreviewResult(
      matching: matching.length,
      considered: candidates.length,
      sampleTaskIds: [for (final t in matching.take(5)) t.id],
      appliesToTasks: true,
    );
  }
}
