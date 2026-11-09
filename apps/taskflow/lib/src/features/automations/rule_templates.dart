/// Starting points for a new rule (S-80 "start from a template"). Each is a
/// plain draft the builder fills in; nothing is saved until the person saves.
/// Names, tags, messages and titles come from the ARB so a template reads in
/// the app's language.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../l10n/l10n.dart';

/// A rule before it has an id.
final class RuleDraft {
  const RuleDraft({
    required this.name,
    required this.trigger,
    this.conditions = const [],
    required this.actions,
  });

  final String name;
  final AutomationTrigger trigger;
  final List<AutomationCondition> conditions;
  final List<AutomationAction> actions;
}

/// A template: a key (for the route), its words and how to build the draft.
final class RuleTemplate {
  const RuleTemplate({
    required this.key,
    required this.title,
    required this.description,
    required this.build,
  });

  final String key;
  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations) description;
  final RuleDraft Function(AppLocalizations) build;
}

final List<RuleTemplate> ruleTemplates = [
  RuleTemplate(
    key: 'tag-done',
    title: (l10n) => l10n.autoTplTagDoneTitle,
    description: (l10n) => l10n.autoTplTagDoneBody,
    build: (l10n) => RuleDraft(
      name: l10n.autoTplTagDoneTitle,
      trigger: const TaskCompletedTrigger(),
      actions: [AddTagAction(l10n.autoTplTagDoneTag)],
    ),
  ),
  RuleTemplate(
    key: 'due-urgent',
    title: (l10n) => l10n.autoTplDueTitle,
    description: (l10n) => l10n.autoTplDueBody,
    build: (l10n) => RuleDraft(
      name: l10n.autoTplDueTitle,
      trigger: const DaysBeforeDueTrigger(days: 1),
      actions: const [ChangePriorityAction(Priority.veryHigh)],
    ),
  ),
  RuleTemplate(
    key: 'daily-review',
    title: (l10n) => l10n.autoTplReviewTitle,
    description: (l10n) => l10n.autoTplReviewBody,
    build: (l10n) => RuleDraft(
      name: l10n.autoTplReviewTitle,
      trigger: const TimeOfDayTrigger(
        minuteOfDay: 17 * 60,
        weekdays: {1, 2, 3, 4, 5},
      ),
      actions: [SendNotificationAction(l10n.autoTplReviewMessage)],
    ),
  ),
  RuleTemplate(
    key: 'follow-up',
    title: (l10n) => l10n.autoTplFollowTitle,
    description: (l10n) => l10n.autoTplFollowBody,
    build: (l10n) => RuleDraft(
      name: l10n.autoTplFollowTitle,
      trigger: const TaskCompletedTrigger(),
      actions: [
        CreateTaskAction(title: l10n.autoTplFollowTask, dueInDays: 7),
      ],
    ),
  ),
];

RuleTemplate? ruleTemplateByKey(String? key) {
  for (final t in ruleTemplates) {
    if (t.key == key) return t;
  }
  return null;
}
