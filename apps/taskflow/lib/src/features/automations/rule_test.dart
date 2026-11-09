/// "Test against current data" (S-79, S-80): what a rule WOULD do, without
/// doing it.
///
/// A sample event for the rule's trigger is built from a real task when one
/// matches (else from any task, else a made-up one) and run through the same
/// engine the runner uses, with every other rule in play, so a chain of rules
/// and a rule cut off by the loop guard show up in the result. Nothing is
/// written.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'automation_labels.dart';

/// The result of a test: the event used and what the engine decided.
final class RuleTestResult {
  const RuleTestResult({
    required this.rule,
    required this.event,
    required this.sample,
    required this.dry,
    required this.isSynthetic,
    required this.timeDay,
  });

  final AutomationRule rule;
  final AutomationEvent event;
  final RuleTask sample;
  final DryRunResult dry;

  /// The sample task was made up because there were no tasks.
  final bool isSynthetic;

  /// For a time-of-day rule, the day the test used.
  final LocalDate? timeDay;

  /// The steps of the rule under test itself.
  List<DryRunStep> get ownSteps => [
        for (final s in dry.steps)
          if (s.action.ruleId == rule.id) s
      ];

  /// Why the rule under test did not run, or null when it did.
  SkipReason? get skippedBecause {
    if (ownSteps.isNotEmpty) return null;
    for (final s in dry.skipped) {
      if (s.ruleId == rule.id) return s.reason;
    }
    return null;
  }
}

/// Builds the sample event for [rule]'s trigger and simulates it against
/// [tasks] with [others] in play. [sampleTitle] names a made-up task.
RuleTestResult testRule({
  required AutomationRule rule,
  required Iterable<AutomationRule> others,
  required List<RuleTask> tasks,
  required LocalDate today,
  required DateTime now,
  required String sampleTitle,
}) {
  final draft = rule.copyWith(enabled: true);
  final preview = RulePreview.count(draft, tasks, today: today);
  final byId = {for (final t in tasks) t.id: t};
  var synthetic = false;
  RuleTask base;
  if (preview.sampleTaskIds.isNotEmpty) {
    base = byId[preview.sampleTaskIds.first]!;
  } else if (tasks.isNotEmpty) {
    base = tasks.first;
  } else {
    synthetic = true;
    base = RuleTask(
      id: 'sample-task',
      title: sampleTitle,
      status: TaskStatus.notStarted,
      dueDate: today,
    );
  }

  late final AutomationEvent event;
  LocalDate? timeDay;
  var sample = base;
  final trigger = rule.trigger;
  switch (trigger) {
    case StatusChangedTrigger(:final from, :final to):
      final next = to ??
          (from == TaskStatus.completed
              ? TaskStatus.inProgress
              : TaskStatus.completed);
      final old = from ??
          (next == TaskStatus.notStarted
              ? TaskStatus.pending
              : TaskStatus.notStarted);
      sample = base.copyWith(status: next);
      event = AutomationEvent.statusChanged(
        sample,
        oldStatus: old,
        eventKey: 'test:${base.id}',
        today: today,
      );
    case TaskCompletedTrigger():
      sample = base.copyWith(status: TaskStatus.completed);
      event = AutomationEvent.statusChanged(
        sample,
        oldStatus: TaskStatus.inProgress,
        eventKey: 'test:${base.id}',
        today: today,
      );
    case TaskCreatedTrigger():
      event = AutomationEvent.taskCreated(
        base,
        eventKey: 'test:${base.id}',
        today: today,
      );
    case DueDateReachedTrigger():
      event = AutomationEvent.dueReached(base, today: today);
    case DaysBeforeDueTrigger(:final days):
      event = AutomationEvent.dueSoon(base, days: days, today: today);
    case TimeOfDayTrigger(:final minuteOfDay, :final weekdays):
      var day = today;
      for (var i = 0; i < 7 && weekdays.isNotEmpty; i++) {
        if (weekdays.contains(day.weekday)) break;
        day = day.addDays(1);
      }
      timeDay = day;
      event = AutomationEvent.timeTick(
        today: day,
        fromMinute: minuteOfDay - 1,
        toMinute: minuteOfDay,
      );
  }

  final all = [
    for (final o in others)
      if (o.id != draft.id) o,
    draft,
  ];
  final dry = AutomationEngine.dryRun(
    rules: all,
    event: event,
    tasks: [
      for (final t in tasks)
        if (t.id != sample.id) t,
      sample,
    ],
    now: now,
  );
  return RuleTestResult(
    rule: draft,
    event: event,
    sample: sample,
    dry: dry,
    isSynthetic: synthetic,
    timeDay: timeDay,
  );
}

/// What a step did, in words.
String stepOutcome(AppLocalizations l10n, DryRunStep step) {
  final a = step.action.action;
  final applied = step.applied;
  switch (a) {
    case SendNotificationAction():
      final text = applied.notification ?? '';
      return text.trim().isEmpty
          ? l10n.autoTestNotifyDefault
          : l10n.autoTestNotify(text);
    case CreateTaskAction():
      final created = applied.created;
      return created == null
          ? l10n.autoTestAlreadyCreated
          : l10n.autoTestCreated(created.title);
    case MoveToSectionAction():
      return l10n.autoActNoSections;
    default:
      return applied.changed ? l10n.autoTestChanged : l10n.autoTestNoChange;
  }
}

Future<void> showRuleTestDialog(
  BuildContext context, {
  required RuleTestResult result,
  required String Function(String ruleId) ruleName,
}) =>
    showTfDialog<void>(
      context,
      barrierLabel: context.l10n.autoTestClose,
      builder: (_) => TfDismissOnEscape(
        child: _TestDialog(result: result, ruleName: ruleName),
      ),
    );

class _TestDialog extends StatelessWidget {
  const _TestDialog({required this.result, required this.ruleName});

  final RuleTestResult result;
  final String Function(String ruleId) ruleName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final r = result;
    final own = r.ownSteps;
    final reason = r.skippedBecause;
    final event = r.rule.trigger is TimeOfDayTrigger
        ? l10n.autoTestEventTime(
            triggerSummary(l10n, r.rule.trigger),
            r.timeDay == null
                ? ''
                : l10n.autoTestOnDay(
                    DateTime(r.timeDay!.year, r.timeDay!.month, r.timeDay!.day),
                  ),
          )
        : l10n.autoTestEvent(
            triggerSummary(l10n, r.rule.trigger),
            r.sample.title,
          );
    return TfDialog(
      title: l10n.autoTestTitle,
      maxWidth: 560,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(event, key: const ValueKey('test-event')),
          if (r.isSynthetic) ...[
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.autoTestSynthetic,
              style:
                  theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
          const SizedBox(height: TfSpacing.s4),
          Text(
            own.isEmpty
                ? l10n.autoTestWouldNotRun
                : l10n.autoTestWouldRun(own.length),
            key: const ValueKey('test-headline'),
            style: theme.textTheme.titleSmall,
          ),
          if (reason != null) ...[
            const SizedBox(height: TfSpacing.s2),
            Text(
              skipReasonText(l10n, reason),
              key: const ValueKey('test-reason'),
            ),
          ],
          if (r.dry.steps.isNotEmpty) ...[
            const SizedBox(height: TfSpacing.s4),
            for (final step in r.dry.steps)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.action.ruleId == r.rule.id
                          ? l10n.autoTestThisRule
                          : ruleName(step.action.ruleId),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    Text(
                      '${actionSummary(l10n, step.action.action)}: ${stepOutcome(l10n, step)}',
                    ),
                  ],
                ),
              ),
          ],
          if (r.dry.hitLoopGuard) ...[
            const SizedBox(height: TfSpacing.s3),
            Text(
              l10n.autoTestLoopGuard,
              key: const ValueKey('test-loop'),
              style: theme.textTheme.bodySmall?.copyWith(color: c.warningText),
            ),
          ],
          if (r.dry.truncated) ...[
            const SizedBox(height: TfSpacing.s3),
            Text(l10n.autoTestTruncated, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.autoTestNothingWritten,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
      actions: [
        TfButton.primary(
          key: const ValueKey('test-close'),
          label: l10n.autoTestClose,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
