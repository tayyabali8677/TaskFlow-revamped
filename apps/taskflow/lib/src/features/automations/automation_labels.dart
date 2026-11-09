/// Words for automation, in the person's language (S-79 to S-82).
///
/// tf_domain describes rules, problems and run results in English (a summary
/// sentence, an issue message, a log line). That text is a convenience for
/// tests and logs; the screens never show it. This file turns the structure
/// (kinds, codes, wire values) into ARB strings, and recognises the known log
/// lines the runner writes so they read in the app's language too. An unknown
/// log line is shown as it was written.
library;

import 'package:intl/intl.dart' show DateFormat;
import 'package:tf_data/tf_data.dart' show automationNotificationsOffMessage;
import 'package:tf_domain/tf_domain.dart';

import '../../l10n/l10n.dart';
import '../tasks/task_pickers.dart' show priorityName, statusName;

// ── kinds ───────────────────────────────────────────────────────────────────

String triggerKindLabel(AppLocalizations l10n, TriggerKind k) => switch (k) {
      TriggerKind.statusChanged => l10n.autoTrigStatus,
      TriggerKind.dueDateReached => l10n.autoTrigDue,
      TriggerKind.daysBeforeDue => l10n.autoTrigDaysBefore,
      TriggerKind.timeOfDay => l10n.autoTrigTime,
      TriggerKind.taskCompleted => l10n.autoTrigCompleted,
      TriggerKind.taskCreated => l10n.autoTrigCreated,
    };

String actionKindLabel(AppLocalizations l10n, ActionKind k) => switch (k) {
      ActionKind.changePriority => l10n.autoActKindPriority,
      ActionKind.changeStatus => l10n.autoActKindStatus,
      ActionKind.addTag => l10n.autoActKindTag,
      ActionKind.sendNotification => l10n.autoActKindNotify,
      ActionKind.createTask => l10n.autoActKindCreate,
      ActionKind.moveToSection => l10n.autoActKindSection,
      ActionKind.archiveTask => l10n.autoActKindArchive,
    };

String conditionFieldLabel(AppLocalizations l10n, ConditionField f) =>
    switch (f) {
      ConditionField.priority => l10n.autoFieldPriority,
      ConditionField.status => l10n.autoFieldStatus,
      ConditionField.category => l10n.autoFieldCategory,
      ConditionField.tags => l10n.autoFieldTags,
      ConditionField.dueDate => l10n.autoFieldDue,
      ConditionField.project => l10n.autoFieldProject,
      ConditionField.section => l10n.autoFieldSection,
      ConditionField.assignee => l10n.autoFieldAssignee,
    };

String conditionOpLabel(AppLocalizations l10n, ConditionOp op) => switch (op) {
      ConditionOp.isOp => l10n.autoOpIs,
      ConditionOp.isNot => l10n.autoOpIsNot,
      ConditionOp.contains => l10n.autoOpContains,
      ConditionOp.before => l10n.autoOpBefore,
      ConditionOp.after => l10n.autoOpAfter,
      ConditionOp.isEmpty => l10n.autoOpEmpty,
      ConditionOp.notEmpty => l10n.autoOpNotEmpty,
    };

/// "Every day", "Every weekday", "Every weekend" or "Every Mon, Wed".
String weekdaysText(AppLocalizations l10n, Set<int> weekdays) {
  if (weekdays.isEmpty || weekdays.length == 7) return l10n.autoDaysEvery;
  final sorted = weekdays.where((w) => w >= 1 && w <= 7).toList()..sort();
  final key = sorted.join(',');
  if (key == '1,2,3,4,5') return l10n.autoDaysWeekdays;
  if (key == '6,7') return l10n.autoDaysWeekend;
  return l10n.autoDaysList(
    [for (final w in sorted) weekdayName(l10n, w)].join(', '),
  );
}

/// "Mon", "Tue" ... for an ISO weekday (1 Monday to 7 Sunday), in the app's
/// language.
String weekdayName(AppLocalizations l10n, int isoWeekday) =>
    DateFormat.E(l10n.localeName).format(DateTime(2026, 11, 1 + isoWeekday));

/// "09:30".
String hhmm(int minute) => '${(minute ~/ 60).toString().padLeft(2, '0')}:'
    '${(minute % 60).toString().padLeft(2, '0')}';

// ── summary ─────────────────────────────────────────────────────────────────

String triggerSummary(AppLocalizations l10n, AutomationTrigger t) =>
    switch (t) {
      StatusChangedTrigger(:final from, :final to) => from != null && to != null
          ? l10n.autoSumStatusFromTo(
              statusName(l10n, from), statusName(l10n, to))
          : from != null
              ? l10n.autoSumStatusFrom(statusName(l10n, from))
              : to != null
                  ? l10n.autoSumStatusTo(statusName(l10n, to))
                  : l10n.autoSumStatusAny,
      DueDateReachedTrigger() => l10n.autoSumDue,
      DaysBeforeDueTrigger(:final days) => l10n.autoSumDaysBefore(days),
      TimeOfDayTrigger(:final minuteOfDay, :final weekdays) =>
        l10n.autoSumTime(weekdaysText(l10n, weekdays), hhmm(minuteOfDay)),
      TaskCompletedTrigger() => l10n.autoSumCompleted,
      TaskCreatedTrigger() => l10n.autoSumCreated,
    };

/// The value of a condition as words.
String conditionValueText(
  AppLocalizations l10n,
  ConditionField field,
  String value, {
  String Function(String projectId)? projectName,
}) {
  final v = value.trim();
  switch (field) {
    case ConditionField.priority:
      final p = Priority.values.where((p) => p.dbValue == v);
      return p.isEmpty ? v : priorityName(l10n, p.first);
    case ConditionField.status:
      final s = TaskStatus.values.where((s) => s.dbValue == v);
      return s.isEmpty ? v : statusName(l10n, s.first);
    case ConditionField.project:
      return projectName?.call(v) ?? v;
    case ConditionField.dueDate:
      final lower = v.toLowerCase();
      if (lower == 'today') return l10n.autoValToday;
      final m = RegExp(r'^([+-])(\d{1,4})$').firstMatch(lower);
      if (m != null) {
        final n = int.parse(m.group(2)!);
        return m.group(1) == '+'
            ? l10n.autoValInDays(n)
            : l10n.autoValDaysAgo(n);
      }
      return v;
    case ConditionField.tags:
    case ConditionField.category:
    case ConditionField.assignee:
    case ConditionField.section:
      return '"$v"';
  }
}

String conditionSummary(
  AppLocalizations l10n,
  AutomationCondition c, {
  String Function(String projectId)? projectName,
}) {
  final field = conditionFieldLabel(l10n, c.field);
  final value =
      conditionValueText(l10n, c.field, c.value, projectName: projectName);
  final tags = c.field == ConditionField.tags;
  return switch (c.op) {
    ConditionOp.isOp => l10n.autoCondIs(field, value),
    ConditionOp.isNot => l10n.autoCondIsNot(field, value),
    ConditionOp.contains => tags
        ? l10n.autoCondTagsInclude(value)
        : l10n.autoCondContains(field, value),
    ConditionOp.before => l10n.autoCondBefore(field, value),
    ConditionOp.after => l10n.autoCondAfter(field, value),
    ConditionOp.isEmpty =>
      tags ? l10n.autoCondNoTags : l10n.autoCondEmpty(field),
    ConditionOp.notEmpty =>
      tags ? l10n.autoCondHasTags : l10n.autoCondSet(field),
  };
}

String actionSummary(AppLocalizations l10n, AutomationAction a) => switch (a) {
      ChangePriorityAction(:final priority) =>
        l10n.autoActPriority(priorityName(l10n, priority)),
      ChangeStatusAction(:final status) =>
        l10n.autoActStatus(statusName(l10n, status)),
      AddTagAction(:final tag) => l10n.autoActTag(tag),
      SendNotificationAction(:final message) => message.trim().isEmpty
          ? l10n.autoActNotify
          : l10n.autoActNotifyMessage(message),
      CreateTaskAction(:final title, :final dueInDays) => dueInDays == null
          ? l10n.autoActCreate(title)
          : l10n.autoActCreateDue(title, dueInDays),
      MoveToSectionAction() => l10n.autoActSection,
      ArchiveTaskAction() => l10n.autoActArchive,
    };

/// One sentence for the whole rule.
String ruleSummary(
  AppLocalizations l10n,
  AutomationRule rule, {
  String Function(String projectId)? projectName,
}) {
  final trigger = triggerSummary(l10n, rule.trigger);
  final actions = rule.actions.isEmpty
      ? l10n.autoNoActionYet
      : _join(l10n, [for (final a in rule.actions) actionSummary(l10n, a)]);
  if (rule.conditions.isEmpty) return l10n.autoSumRule(trigger, actions);
  final conditions = rule.conditions
      .map((c) => conditionSummary(l10n, c, projectName: projectName))
      .join(l10n.autoAndJoin);
  return l10n.autoSumRuleIf(trigger, conditions, actions);
}

String _join(AppLocalizations l10n, List<String> parts) {
  if (parts.length == 1) return parts.single;
  return l10n.autoJoinLast(
    parts.sublist(0, parts.length - 1).join(', '),
    parts.last,
  );
}

// ── problems ────────────────────────────────────────────────────────────────

String issueText(AppLocalizations l10n, IssueCode code) => switch (code) {
      IssueCode.nameEmpty => l10n.autoIssueNameEmpty,
      IssueCode.nameTooLong => l10n.autoIssueNameLong(maxRuleNameLength),
      IssueCode.noActions => l10n.autoIssueNoActions,
      IssueCode.tooManyActions => l10n.autoIssueTooManyActions(maxRuleActions),
      IssueCode.tooManyConditions =>
        l10n.autoIssueTooManyConditions(maxRuleConditions),
      IssueCode.invalidDays => l10n.autoIssueDays,
      IssueCode.invalidTime => l10n.autoIssueTime,
      IssueCode.invalidWeekday => l10n.autoIssueWeekday,
      IssueCode.sameStatus => l10n.autoIssueSameStatus,
      IssueCode.timeTriggerNeedsTask => l10n.autoIssueTimeNeedsTask,
      IssueCode.timeTriggerHasConditions => l10n.autoIssueTimeConditions,
      IssueCode.conditionOpNotAllowed => l10n.autoIssueOpNotAllowed,
      IssueCode.conditionValueMissing => l10n.autoIssueValueMissing,
      IssueCode.conditionValueInvalid => l10n.autoIssueValueInvalid,
      IssueCode.actionParamMissing => l10n.autoIssueActionParam,
      IssueCode.duplicateAction => l10n.autoIssueDuplicate,
      IssueCode.conflictingActions => l10n.autoIssueConflict,
      IssueCode.loopSelf => l10n.autoLoopSelfShort,
      IssueCode.loopCycle => l10n.autoLoopCycleShort,
    };

String loopText(
  AppLocalizations l10n,
  LoopWarning w,
  String Function(String ruleId) nameOf,
) =>
    w.isSelf
        ? l10n.autoLoopSelf(nameOf(w.ruleIds.single))
        : l10n.autoLoopCycle(
            [for (final id in w.ruleIds) '"${nameOf(id)}"'].join(', '));

String skipReasonText(AppLocalizations l10n, SkipReason r) => switch (r) {
      SkipReason.disabled => l10n.autoSkipDisabled,
      SkipReason.conditionsFailed => l10n.autoSkipConditions,
      SkipReason.depthExceeded => l10n.autoSkipDepth,
      SkipReason.alreadyRanInChain => l10n.autoSkipChain,
      SkipReason.alreadyRanForEvent => l10n.autoSkipEvent,
      SkipReason.ruleRateLimited => l10n.autoSkipRuleRate,
      SkipReason.rateLimited => l10n.autoSkipRate,
      SkipReason.noTaskContext => l10n.autoSkipNoTask,
    };

String healthText(AppLocalizations l10n, RuleHealth h) => switch (h) {
      RuleHealth.unknown => l10n.autoHealthUnknown,
      RuleHealth.healthy => l10n.autoHealthHealthy,
      RuleHealth.degraded => l10n.autoHealthDegraded,
      RuleHealth.failing => l10n.autoHealthFailing,
    };

// ── run log lines ───────────────────────────────────────────────────────────

/// The message of a run-log entry in the app's language when it is one the
/// runner writes, else as written.
String logMessageText(AppLocalizations l10n, AutomationLogEntry e) {
  final m = e.message;
  String? after(String prefix) =>
      m.startsWith(prefix) ? m.substring(prefix.length) : null;
  if (m == 'dry run') return l10n.autoLogDryRun;
  if (m == 'Nothing to change.') return l10n.autoLogNothing;
  if (m == 'Already created.') return l10n.autoLogAlready;
  if (m == 'Archived.') return l10n.autoLogArchived;
  if (m == automationNotificationsOffMessage) return l10n.autoLogNotifyOff;
  if (m == 'Moving to a section is not available in this version.') {
    return l10n.autoLogNoSections;
  }
  if (after('Notified: ') case final text?) return l10n.autoLogNotified(text);
  if (after('Tagged "') case final rest? when rest.endsWith('".')) {
    return l10n.autoLogTagged(rest.substring(0, rest.length - 2));
  }
  if (after('Created "') case final rest? when rest.endsWith('".')) {
    return l10n.autoLogCreated(rest.substring(0, rest.length - 2));
  }
  if (after('Priority set to ') case final rest? when rest.endsWith('.')) {
    final p = Priority.values
        .where((p) => p.dbValue == rest.substring(0, rest.length - 1));
    if (p.isNotEmpty) return l10n.autoLogPriority(priorityName(l10n, p.first));
  }
  if (after('Status set to ') case final rest? when rest.endsWith('.')) {
    final s = TaskStatus.values
        .where((s) => s.dbValue == rest.substring(0, rest.length - 1));
    if (s.isNotEmpty) return l10n.autoLogStatus(statusName(l10n, s.first));
  }
  if (m.startsWith('The action could not run')) return l10n.autoLogFailed;
  return m;
}
