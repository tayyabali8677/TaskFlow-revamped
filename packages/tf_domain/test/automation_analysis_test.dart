import 'dart:convert';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
final today = d('2026-03-20');

AutomationRule rule(
  String id,
  AutomationTrigger trigger,
  List<AutomationAction> actions, {
  List<AutomationCondition> conditions = const [],
  String? name,
  bool enabled = true,
}) => AutomationRule(
  id: id,
  name: name ?? 'Rule $id',
  trigger: trigger,
  actions: actions,
  conditions: conditions,
  enabled: enabled,
);

Set<IssueCode> codes(List<RuleIssue> issues) => {
  for (final i in issues) i.code,
};

RuleTask task(
  String id, {
  TaskStatus status = TaskStatus.pending,
  Priority priority = Priority.medium,
  String? due,
  bool archived = false,
  Set<String> tags = const {},
}) => RuleTask(
  id: id,
  status: status,
  priority: priority,
  dueDate: due == null ? null : d(due),
  isArchived: archived,
  tags: tags,
);

void main() {
  group('validation', () {
    final ok = rule('r', const TaskCompletedTrigger(), [
      const AddTagAction('done'),
    ]);

    test('a sound rule has no issues and can be saved', () {
      expect(RuleValidator.validate(ok), isEmpty);
      expect(RuleValidator.isSavable(ok), isTrue);
    });

    test('name and action counts', () {
      expect(
        codes(
          RuleValidator.validate(
            rule('r', const TaskCompletedTrigger(), [], name: '  '),
          ),
        ),
        {IssueCode.nameEmpty, IssueCode.noActions},
      );
      expect(
        codes(
          RuleValidator.validate(
            rule('r', const TaskCompletedTrigger(), [
              const ArchiveTaskAction(),
            ], name: 'x' * 81),
          ),
        ),
        {IssueCode.nameTooLong},
      );
      expect(
        codes(
          RuleValidator.validate(
            rule('r', const TaskCompletedTrigger(), [
              for (var i = 0; i < 11; i++) AddTagAction('t$i'),
            ]),
          ),
        ),
        {IssueCode.tooManyActions},
      );
      expect(
        codes(
          RuleValidator.validate(
            rule(
              'r',
              const TaskCompletedTrigger(),
              [const ArchiveTaskAction()],
              conditions: [
                for (var i = 0; i < 11; i++)
                  AutomationCondition(
                    field: ConditionField.tags,
                    op: ConditionOp.contains,
                    value: 't$i',
                  ),
              ],
            ),
          ),
        ),
        {IssueCode.tooManyConditions},
      );
    });

    test('trigger parameter ranges', () {
      IssueCode? only(AutomationTrigger t) {
        final c = codes(
          RuleValidator.validate(
            rule('r', t, [const SendNotificationAction('x')]),
          ),
        );
        return c.isEmpty ? null : c.single;
      }

      expect(only(const DaysBeforeDueTrigger(days: 0)), IssueCode.invalidDays);
      expect(
        only(const DaysBeforeDueTrigger(days: 366)),
        IssueCode.invalidDays,
      );
      expect(only(const DaysBeforeDueTrigger(days: 365)), isNull);
      expect(
        only(const TimeOfDayTrigger(minuteOfDay: -1)),
        IssueCode.invalidTime,
      );
      expect(
        only(const TimeOfDayTrigger(minuteOfDay: 1440)),
        IssueCode.invalidTime,
      );
      expect(only(const TimeOfDayTrigger(minuteOfDay: 1439)), isNull);
      expect(
        only(const TimeOfDayTrigger(minuteOfDay: 60, weekdays: {0})),
        IssueCode.invalidWeekday,
      );
      expect(
        only(const TimeOfDayTrigger(minuteOfDay: 60, weekdays: {8})),
        IssueCode.invalidWeekday,
      );
      expect(
        only(
          const StatusChangedTrigger(
            from: TaskStatus.pending,
            to: TaskStatus.pending,
          ),
        ),
        IssueCode.sameStatus,
      );
    });

    test('a time of day cannot act on a task and cannot have conditions', () {
      for (final a in <AutomationAction>[
        const ChangePriorityAction(Priority.low),
        const ChangeStatusAction(TaskStatus.completed),
        const AddTagAction('x'),
        const MoveToSectionAction('s'),
        const ArchiveTaskAction(),
      ]) {
        final issues = RuleValidator.validate(
          rule('r', const TimeOfDayTrigger(minuteOfDay: 540), [a]),
        );
        expect(codes(issues), {
          IssueCode.timeTriggerNeedsTask,
        }, reason: '${a.kind}');
        expect(issues.single.isError, isTrue);
        expect(issues.single.message, contains('Create task'));
      }
      for (final a in <AutomationAction>[
        const CreateTaskAction(title: 'x'),
        const SendNotificationAction('x'),
      ]) {
        expect(
          RuleValidator.validate(
            rule('r', const TimeOfDayTrigger(minuteOfDay: 540), [a]),
          ),
          isEmpty,
        );
      }
      expect(
        codes(
          RuleValidator.validate(
            rule(
              'r',
              const TimeOfDayTrigger(minuteOfDay: 540),
              [const SendNotificationAction('x')],
              conditions: const [
                AutomationCondition(
                  field: ConditionField.priority,
                  op: ConditionOp.isOp,
                  value: 'high',
                ),
              ],
            ),
          ),
        ),
        {IssueCode.timeTriggerHasConditions},
      );
    });

    test('condition operators are checked against the field', () {
      IssueCode? one(ConditionField f, ConditionOp o, [String v = 'x']) {
        final c = codes(
          RuleValidator.validate(
            rule(
              'r',
              const TaskCompletedTrigger(),
              [const ArchiveTaskAction()],
              conditions: [AutomationCondition(field: f, op: o, value: v)],
            ),
          ),
        );
        return c.isEmpty ? null : c.single;
      }

      expect(
        one(ConditionField.priority, ConditionOp.contains, 'high'),
        IssueCode.conditionOpNotAllowed,
      );
      expect(
        one(ConditionField.priority, ConditionOp.before, 'high'),
        IssueCode.conditionOpNotAllowed,
      );
      expect(
        one(ConditionField.status, ConditionOp.isEmpty),
        IssueCode.conditionOpNotAllowed,
      );
      expect(
        one(ConditionField.tags, ConditionOp.isOp, 'a'),
        IssueCode.conditionOpNotAllowed,
      );
      expect(
        one(ConditionField.dueDate, ConditionOp.contains, 'a'),
        IssueCode.conditionOpNotAllowed,
      );
      expect(one(ConditionField.priority, ConditionOp.isOp, 'high'), isNull);
      expect(one(ConditionField.tags, ConditionOp.contains, 'a'), isNull);
      expect(one(ConditionField.dueDate, ConditionOp.before, '+3'), isNull);
      expect(one(ConditionField.category, ConditionOp.isEmpty, ''), isNull);
    });

    test('condition values: required and well-formed', () {
      IssueCode? one(ConditionField f, ConditionOp o, String v) {
        final c = codes(
          RuleValidator.validate(
            rule(
              'r',
              const TaskCompletedTrigger(),
              [const ArchiveTaskAction()],
              conditions: [AutomationCondition(field: f, op: o, value: v)],
            ),
          ),
        );
        return c.isEmpty ? null : c.single;
      }

      expect(
        one(ConditionField.tags, ConditionOp.contains, '  '),
        IssueCode.conditionValueMissing,
      );
      expect(
        one(ConditionField.priority, ConditionOp.isOp, 'urgent'),
        IssueCode.conditionValueInvalid,
      );
      expect(
        one(ConditionField.status, ConditionOp.isOp, 'done'),
        IssueCode.conditionValueInvalid,
      );
      expect(
        one(ConditionField.dueDate, ConditionOp.before, 'tomorrowish'),
        IssueCode.conditionValueInvalid,
      );
      expect(
        one(ConditionField.dueDate, ConditionOp.before, '2026-13-01'),
        IssueCode.conditionValueInvalid,
      );
      expect(one(ConditionField.dueDate, ConditionOp.before, 'today'), isNull);
      expect(one(ConditionField.dueDate, ConditionOp.after, '-2'), isNull);
      expect(
        one(ConditionField.dueDate, ConditionOp.isOp, '2026-03-20'),
        isNull,
      );
    });

    test('action parameters', () {
      IssueCode? one(AutomationAction a) {
        final c = codes(
          RuleValidator.validate(rule('r', const TaskCompletedTrigger(), [a])),
        );
        return c.isEmpty ? null : c.single;
      }

      expect(one(const AddTagAction(' ')), IssueCode.actionParamMissing);
      expect(
        one(const CreateTaskAction(title: '')),
        IssueCode.actionParamMissing,
      );
      expect(
        one(const CreateTaskAction(title: 'x', dueInDays: -1)),
        IssueCode.invalidDays,
      );
      expect(
        one(const CreateTaskAction(title: 'x', dueInDays: 3651)),
        IssueCode.invalidDays,
      );
      expect(one(const MoveToSectionAction('')), IssueCode.actionParamMissing);
      expect(one(const SendNotificationAction('')), isNull);
    });

    test('duplicate and conflicting actions are warnings, not errors', () {
      final dup = RuleValidator.validate(
        rule('r', const TaskCompletedTrigger(), [
          const AddTagAction('x'),
          const AddTagAction('x'),
        ]),
      );
      expect(codes(dup), {IssueCode.duplicateAction});
      expect(dup.single.isError, isFalse);
      final conflict = RuleValidator.validate(
        rule('r', const TaskCompletedTrigger(), [
          const ChangePriorityAction(Priority.low),
          const ChangePriorityAction(Priority.high),
        ]),
      );
      expect(codes(conflict), {IssueCode.conflictingActions});
      expect(
        RuleValidator.isSavable(
          rule('r', const TaskCompletedTrigger(), [
            const ChangeStatusAction(TaskStatus.pending),
            const ChangeStatusAction(TaskStatus.onHold),
          ]),
        ),
        isTrue,
      );
    });
  });

  group('loop detection', () {
    test('a rule that creates a task on task created sets itself off', () {
      final r = rule('r', const TaskCreatedTrigger(), [
        const CreateTaskAction(title: 'x'),
      ]);
      final w = LoopAnalysis.analyse([r]);
      expect(w.single.isSelf, isTrue);
      expect(w.single.ruleIds, ['r']);
      expect(w.single.message, contains('set itself off'));
      final issues = RuleValidator.validate(r);
      expect(codes(issues), {IssueCode.loopSelf});
      expect(issues.single.isError, isFalse);
    });

    test('completed then set status to pending is not a loop; to completed is a no-op', () {
      expect(
        LoopAnalysis.analyse([
          rule('r', const TaskCompletedTrigger(), [
            const ChangeStatusAction(TaskStatus.pending),
          ]),
        ]),
        isEmpty,
      );
      expect(
        LoopAnalysis.analyse([
          rule('r', const TaskCompletedTrigger(), [
            const ChangeStatusAction(TaskStatus.completed),
          ]),
        ]),
        isEmpty,
      );
    });

    test('any status change then set a status can retrigger itself', () {
      final r = rule('r', const StatusChangedTrigger(), [
        const ChangeStatusAction(TaskStatus.onHold),
      ]);
      expect(LoopAnalysis.analyse([r]).single.isSelf, isTrue);
    });

    test('a status change to X that sets X again is not a loop', () {
      expect(
        LoopAnalysis.analyse([
          rule('r', const StatusChangedTrigger(to: TaskStatus.onHold), [
            const ChangeStatusAction(TaskStatus.onHold),
          ]),
        ]),
        isEmpty,
      );
    });

    test('a status guard that the action breaks removes the loop', () {
      // When status changes, if status is pending, set it to on hold: after the
      // action the status is on hold, so the condition fails the second time.
      final r = rule(
        'r',
        const StatusChangedTrigger(),
        [const ChangeStatusAction(TaskStatus.onHold)],
        conditions: const [
          AutomationCondition(
            field: ConditionField.status,
            op: ConditionOp.isOp,
            value: 'pending',
          ),
        ],
      );
      expect(LoopAnalysis.analyse([r]), isEmpty);
    });

    test('two rules that flip a status form a cycle', () {
      final a = rule(
        'a',
        const StatusChangedTrigger(to: TaskStatus.inProgress),
        [const ChangeStatusAction(TaskStatus.pending)],
      );
      final b = rule('b', const StatusChangedTrigger(to: TaskStatus.pending), [
        const ChangeStatusAction(TaskStatus.inProgress),
      ]);
      final w = LoopAnalysis.analyse([a, b]);
      expect(w.single.ruleIds, ['a', 'b']);
      expect(w.single.isSelf, isFalse);
      expect(w.single.message, contains('each other'));
      // The builder, editing "a" next to the saved "b", is warned.
      expect(codes(RuleValidator.validate(a, otherRules: [b])), {
        IssueCode.loopCycle,
      });
      // Alone, "a" is fine.
      expect(RuleValidator.validate(a), isEmpty);
    });

    test(
      'completing into creating a task that is then completed is a cycle',
      () {
        final a = rule('a', const TaskCompletedTrigger(), [
          const CreateTaskAction(title: 'next'),
        ]);
        final b = rule('b', const TaskCreatedTrigger(), [
          const ChangeStatusAction(TaskStatus.completed),
        ]);
        expect(LoopAnalysis.analyse([a, b]).single.ruleIds, ['a', 'b']);
      },
    );

    test('a created task that fails the other rule\'s condition does not cycle', () {
      final a = rule('a', const TaskCompletedTrigger(), [
        const CreateTaskAction(title: 'next'),
      ]);
      final b = rule(
        'b',
        const TaskCreatedTrigger(),
        [const ChangeStatusAction(TaskStatus.completed)],
        conditions: const [
          AutomationCondition(
            field: ConditionField.status,
            op: ConditionOp.isOp,
            value: 'completed',
          ),
        ],
      );
      // A new task starts not started, so b's condition can never hold for it.
      expect(LoopAnalysis.analyse([a, b]), isEmpty);
    });

    test('priority, tag, section and archive actions raise no events, so cannot loop', () {
      for (final act in <AutomationAction>[
        const ChangePriorityAction(Priority.high),
        const AddTagAction('x'),
        const MoveToSectionAction('s'),
        const ArchiveTaskAction(),
        const SendNotificationAction('hi'),
      ]) {
        expect(
          LoopAnalysis.analyse([
            rule('r', const StatusChangedTrigger(), [act]),
          ]),
          isEmpty,
          reason: '${act.kind}',
        );
      }
    });

    test('disabled rules are ignored, but the rule being edited is not', () {
      final a = rule('a', const TaskCreatedTrigger(), [
        const CreateTaskAction(title: 'x'),
      ], enabled: false);
      expect(LoopAnalysis.analyse([a]), isEmpty);
      expect(LoopAnalysis.forRule(a, const []).single.isSelf, isTrue);
    });

    test('forRule reports only loops that include the rule', () {
      final x = rule('x', const TaskCreatedTrigger(), [
        const CreateTaskAction(title: 'x'),
      ]);
      final fine = rule('fine', const TaskCompletedTrigger(), [
        const AddTagAction('t'),
      ]);
      expect(LoopAnalysis.forRule(fine, [x]), isEmpty);
      expect(LoopAnalysis.forRule(x, [fine]).single.ruleIds, ['x']);
    });
  });

  group('plain-language summary', () {
    String s(AutomationRule r) => RuleSummary.describe(r);

    test('triggers', () {
      String t(AutomationTrigger tr) =>
          s(rule('r', tr, [const ArchiveTaskAction()]));
      expect(
        t(const TaskCompletedTrigger()),
        'When a task is completed, then archive it.',
      );
      expect(
        t(const TaskCreatedTrigger()),
        'When a task is created, then archive it.',
      );
      expect(
        t(const DueDateReachedTrigger()),
        "When a task's due date arrives, then archive it.",
      );
      expect(
        t(const DaysBeforeDueTrigger(days: 1)),
        'When a task is due in 1 day, then archive it.',
      );
      expect(
        t(const DaysBeforeDueTrigger(days: 3)),
        'When a task is due in 3 days, then archive it.',
      );
      expect(
        t(const StatusChangedTrigger()),
        "When a task's status changes, then archive it.",
      );
      expect(
        t(
          const StatusChangedTrigger(
            from: TaskStatus.pending,
            to: TaskStatus.completed,
          ),
        ),
        "When a task's status changes from Pending to Completed, then archive it.",
      );
      expect(
        t(const StatusChangedTrigger(to: TaskStatus.onHold)),
        "When a task's status changes to On hold, then archive it.",
      );
      expect(
        t(const TimeOfDayTrigger(minuteOfDay: 540)),
        'Every day at 09:00, then archive it.',
      );
      expect(
        t(
          const TimeOfDayTrigger(
            minuteOfDay: 18 * 60 + 5,
            weekdays: {1, 2, 3, 4, 5},
          ),
        ),
        'Every weekday at 18:05, then archive it.',
      );
      expect(
        t(const TimeOfDayTrigger(minuteOfDay: 0, weekdays: {6, 7})),
        'Every weekend at 00:00, then archive it.',
      );
      expect(
        t(const TimeOfDayTrigger(minuteOfDay: 600, weekdays: {1, 3})),
        'Every Mon, Wed at 10:00, then archive it.',
      );
      expect(
        t(
          const TimeOfDayTrigger(
            minuteOfDay: 600,
            weekdays: {1, 2, 3, 4, 5, 6, 7},
          ),
        ),
        'Every day at 10:00, then archive it.',
      );
    });

    test('actions, joined with commas and "and"', () {
      expect(
        s(
          rule('r', const TaskCompletedTrigger(), [
            const ChangePriorityAction(Priority.veryHigh),
            const ChangeStatusAction(TaskStatus.inProgress),
            const AddTagAction('x'),
          ]),
        ),
        'When a task is completed, then set the priority to Very High, set the '
        'status to In progress and add the tag "x".',
      );
      expect(
        s(
          rule('r', const TaskCompletedTrigger(), [
            const SendNotificationAction(''),
            const SendNotificationAction('Well done'),
            const CreateTaskAction(title: 'Retro', dueInDays: 1),
            const CreateTaskAction(title: 'Plan', dueInDays: 5),
            const CreateTaskAction(title: 'Idle'),
            const MoveToSectionAction('s1'),
          ]),
        ),
        'When a task is completed, then send a notification, send a '
        'notification saying "Well done", create the task "Retro" due in 1 day, '
        'create the task "Plan" due in 5 days, create the task "Idle" and move it to s1.',
      );
    });

    test('conditions', () {
      expect(
        s(
          rule(
            'r',
            const TaskCreatedTrigger(),
            [const AddTagAction('x')],
            conditions: const [
              AutomationCondition(
                field: ConditionField.priority,
                op: ConditionOp.isOp,
                value: 'high',
              ),
              AutomationCondition(
                field: ConditionField.status,
                op: ConditionOp.isNot,
                value: 'completed',
              ),
              AutomationCondition(
                field: ConditionField.tags,
                op: ConditionOp.contains,
                value: 'urgent',
              ),
              AutomationCondition(
                field: ConditionField.dueDate,
                op: ConditionOp.before,
                value: '+3',
              ),
              AutomationCondition(
                field: ConditionField.category,
                op: ConditionOp.contains,
                value: 'wor',
              ),
            ],
          ),
        ),
        'When a task is created, if priority is High and status is not '
        'Completed and tags include "urgent" and due date is before in 3 days '
        'and category contains "wor", then add the tag "x".',
      );
    });

    test('empty and set operators, dates', () {
      String c(AutomationCondition cond) => s(
        rule(
          'r',
          const TaskCreatedTrigger(),
          [const ArchiveTaskAction()],
          conditions: [cond],
        ),
      );
      expect(
        c(
          const AutomationCondition(
            field: ConditionField.tags,
            op: ConditionOp.isEmpty,
          ),
        ),
        contains('if there are no tags'),
      );
      expect(
        c(
          const AutomationCondition(
            field: ConditionField.tags,
            op: ConditionOp.notEmpty,
          ),
        ),
        contains('if there are tags'),
      );
      expect(
        c(
          const AutomationCondition(
            field: ConditionField.category,
            op: ConditionOp.isEmpty,
          ),
        ),
        contains('if category is empty'),
      );
      expect(
        c(
          const AutomationCondition(
            field: ConditionField.dueDate,
            op: ConditionOp.notEmpty,
          ),
        ),
        contains('if due date is set'),
      );
      expect(
        c(
          const AutomationCondition(
            field: ConditionField.dueDate,
            op: ConditionOp.after,
            value: '-2',
          ),
        ),
        contains('due date is after 2 days ago'),
      );
      expect(
        c(
          const AutomationCondition(
            field: ConditionField.dueDate,
            op: ConditionOp.isOp,
            value: 'today',
          ),
        ),
        contains('due date is today'),
      );
    });

    test('names for projects and sections come from the resolver', () {
      final r = rule(
        'r',
        const TaskCreatedTrigger(),
        [const MoveToSectionAction('s1')],
        conditions: const [
          AutomationCondition(
            field: ConditionField.project,
            op: ConditionOp.isOp,
            value: 'p1',
          ),
        ],
      );
      expect(
        RuleSummary.describe(
          r,
          nameOf: (f, id) => f == ConditionField.project ? 'Website' : 'Doing',
        ),
        'When a task is created, if project is Website, then move it to Doing.',
      );
    });

    test('a rule with no action yet still reads', () {
      expect(
        s(rule('r', const TaskCompletedTrigger(), [])),
        'When a task is completed, then (no action yet).',
      );
    });
  });

  group('preview match counter', () {
    final tasks = [
      task('a', status: TaskStatus.completed, priority: Priority.high),
      task('b', status: TaskStatus.completed),
      task('c', status: TaskStatus.inProgress, due: '2026-03-20'),
      task('d', due: '2026-03-20', priority: Priority.high),
      task('e', due: '2026-03-23'),
      task('f', status: TaskStatus.completed, archived: true),
      task('g', due: '2026-03-20', status: TaskStatus.completed),
    ];

    test('completed trigger counts completed tasks, archived left out', () {
      final p = RulePreview.count(
        rule('r', const TaskCompletedTrigger(), [const ArchiveTaskAction()]),
        tasks,
        today: today,
      );
      expect((p.matching, p.considered), (3, 3));
      expect(p.sampleTaskIds, ['a', 'b', 'g']);
    });

    test('conditions narrow the count', () {
      final p = RulePreview.count(
        rule(
          'r',
          const TaskCompletedTrigger(),
          [const ArchiveTaskAction()],
          conditions: const [
            AutomationCondition(
              field: ConditionField.priority,
              op: ConditionOp.isOp,
              value: 'high',
            ),
          ],
        ),
        tasks,
        today: today,
      );
      expect((p.matching, p.considered), (1, 3));
    });

    test('due date triggers count open tasks only', () {
      expect(
        RulePreview.count(
          rule('r', const DueDateReachedTrigger(), [const ArchiveTaskAction()]),
          tasks,
          today: today,
        ).sampleTaskIds,
        ['c', 'd'],
      );
      expect(
        RulePreview.count(
          rule('r', const DaysBeforeDueTrigger(days: 3), [
            const ArchiveTaskAction(),
          ]),
          tasks,
          today: today,
        ).sampleTaskIds,
        ['e'],
      );
    });

    test('status trigger with and without a target status', () {
      expect(
        RulePreview.count(
          rule('r', const StatusChangedTrigger(to: TaskStatus.inProgress), [
            const ArchiveTaskAction(),
          ]),
          tasks,
          today: today,
        ).matching,
        1,
      );
      expect(
        RulePreview.count(
          rule('r', const StatusChangedTrigger(), [const ArchiveTaskAction()]),
          tasks,
          today: today,
        ).matching,
        6, // every task except the archived one
      );
    });

    test('created counts everything live; time of day applies to no task', () {
      expect(
        RulePreview.count(
          rule('r', const TaskCreatedTrigger(), [const ArchiveTaskAction()]),
          tasks,
          today: today,
        ).matching,
        6,
      );
      final t = RulePreview.count(
        rule('r', const TimeOfDayTrigger(minuteOfDay: 60), [
          const SendNotificationAction('x'),
        ]),
        tasks,
        today: today,
      );
      expect(t.appliesToTasks, isFalse);
      expect(t.matching, 0);
    });

    test('the sample is at most five ids', () {
      final many = [for (var i = 0; i < 9; i++) task('t$i')];
      final p = RulePreview.count(
        rule('r', const TaskCreatedTrigger(), [const ArchiveTaskAction()]),
        many,
        today: today,
      );
      expect(p.matching, 9);
      expect(p.sampleTaskIds.length, 5);
    });

    test('the preview agrees with the evaluator for each task', () {
      final r = rule(
        'r',
        const TaskCompletedTrigger(),
        [const ArchiveTaskAction()],
        conditions: const [
          AutomationCondition(
            field: ConditionField.priority,
            op: ConditionOp.isOp,
            value: 'high',
          ),
        ],
      );
      final now = DateTime.utc(2026, 3, 20, 10);
      var viaEngine = 0;
      for (final t in tasks.where(
        (t) => !t.isArchived && t.status == TaskStatus.completed,
      )) {
        // Treat each completed task as if it had just been completed.
        final e = AutomationEvent.statusChanged(
          t,
          oldStatus: TaskStatus.pending,
          eventKey: 'p-${t.id}',
          today: today,
        );
        viaEngine += AutomationEngine.evaluate(
          rules: [r],
          event: e,
          now: now,
        ).actions.length;
      }
      expect(viaEngine, RulePreview.count(r, tasks, today: today).matching);
    });
  });

  group('JSON round trip and legacy import', () {
    const full = AutomationRule(
      id: 'r1',
      name: 'Everything',
      enabled: false,
      priority: 4,
      trigger: const StatusChangedTrigger(
        from: TaskStatus.pending,
        to: TaskStatus.completed,
      ),
      conditions: const [
        AutomationCondition(
          field: ConditionField.dueDate,
          op: ConditionOp.before,
          value: 'today',
        ),
        AutomationCondition(
          field: ConditionField.tags,
          op: ConditionOp.isEmpty,
        ),
      ],
      actions: const [
        ChangePriorityAction(Priority.low),
        ChangeStatusAction(TaskStatus.onHold),
        AddTagAction('x'),
        SendNotificationAction('hi'),
        CreateTaskAction(title: 'n', priority: Priority.high, dueInDays: 2),
        MoveToSectionAction('s'),
        ArchiveTaskAction(),
      ],
    );

    test('every trigger and action survives a JSON round trip', () {
      final triggers = <AutomationTrigger>[
        const StatusChangedTrigger(),
        const StatusChangedTrigger(
          from: TaskStatus.pending,
          to: TaskStatus.completed,
        ),
        const DueDateReachedTrigger(),
        const DaysBeforeDueTrigger(days: 4),
        const TimeOfDayTrigger(minuteOfDay: 601, weekdays: {1, 3, 7}),
        const TimeOfDayTrigger(minuteOfDay: 0),
        const TaskCompletedTrigger(),
        const TaskCreatedTrigger(),
      ];
      for (final t in triggers) {
        final r = full.copyWith(trigger: t);
        final back = AutomationRule.fromJson(
          (jsonDecode(jsonEncode(r.toJson())) as Map).cast<String, Object?>(),
        );
        expect(
          jsonEncode(back.toJson()),
          jsonEncode(r.toJson()),
          reason: '${t.kind}',
        );
        expect(back.trigger.kind, t.kind);
      }
      final back = AutomationRule.fromJson(
        (jsonDecode(jsonEncode(full.toJson())) as Map).cast<String, Object?>(),
      );
      expect(back.actions.map((a) => a.kind), full.actions.map((a) => a.kind));
      expect(back.conditions, full.conditions);
      expect(back.enabled, isFalse);
      expect(back.priority, 4);
    });

    test('bad JSON is a FormatException, not a silent default', () {
      expect(
        () => AutomationTrigger.fromJson({'kind': 'nope'}),
        throwsFormatException,
      );
      expect(
        () => AutomationAction.fromJson({'kind': 'nope'}),
        throwsFormatException,
      );
      expect(
        () => AutomationAction.fromJson({'kind': 'add_tag'}),
        throwsFormatException,
      );
      expect(
        () => AutomationCondition.fromJson({
          'field': 'x',
          'op': 'is',
          'value': '',
        }),
        throwsFormatException,
      );
      expect(
        () => AutomationTrigger.fromJson({
          'kind': 'days_before_due',
          'days': 'x',
        }),
        throwsFormatException,
      );
    });

    test('old rules import as one trigger, no conditions, one action', () {
      final r = AutomationRule.fromLegacy(
        id: 'old1',
        name: 'Auto high',
        isActive: true,
        trigger: 'status_changed',
        triggerParams: {'fromStatus': 'pending', 'toStatus': 'completed'},
        action: 'add_tag',
        actionParams: {'tag': 'done'},
      );
      expect(r.trigger, isA<StatusChangedTrigger>());
      expect((r.trigger as StatusChangedTrigger).to, TaskStatus.completed);
      expect(r.conditions, isEmpty);
      expect((r.actions.single as AddTagAction).tag, 'done');
      expect(r.enabled, isTrue);
    });

    test('every old trigger and action maps', () {
      for (final t in [
        'status_changed',
        'due_date_reached',
        'days_before_due',
        'time_of_day',
        'task_completed',
        'task_created',
      ]) {
        for (final a in [
          'change_priority',
          'change_status',
          'add_tag',
          'send_notification',
          'archive_task',
        ]) {
          final r = AutomationRule.fromLegacy(
            id: 'x',
            name: 'x',
            isActive: false,
            trigger: t,
            triggerParams: {'days': 2, 'time': '07:30'},
            action: a,
            actionParams: {
              'priority': 'high',
              'status': 'pending',
              'tag': 't',
              'message': 'm',
            },
          );
          expect(r.actions, hasLength(1), reason: '$t/$a');
          expect(r.enabled, isFalse);
        }
      }
      final timed = AutomationRule.fromLegacy(
        id: 'x',
        name: 'x',
        isActive: true,
        trigger: 'time_of_day',
        triggerParams: {'time': '18:45'},
        action: 'send_notification',
        actionParams: {},
      );
      expect((timed.trigger as TimeOfDayTrigger).minuteOfDay, 18 * 60 + 45);
    });

    test('unknown old trigger or action is reported', () {
      expect(
        () => AutomationRule.fromLegacy(
          id: 'x',
          name: 'x',
          isActive: true,
          trigger: 'on_full_moon',
          triggerParams: {},
          action: 'archive_task',
          actionParams: {},
        ),
        throwsFormatException,
      );
      expect(
        () => AutomationRule.fromLegacy(
          id: 'x',
          name: 'x',
          isActive: true,
          trigger: 'task_created',
          triggerParams: {},
          action: 'launch',
          actionParams: {},
        ),
        throwsFormatException,
      );
    });
  });
}
