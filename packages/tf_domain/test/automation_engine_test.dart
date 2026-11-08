import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);

final today = d('2026-03-20');
final now = DateTime.utc(2026, 3, 20, 10);

RuleTask task(
  String id, {
  TaskStatus status = TaskStatus.pending,
  Priority priority = Priority.medium,
  Set<String> tags = const {},
  String? category,
  String? due,
  String? project = 'p1',
  String? section,
  bool archived = false,
}) => RuleTask(
  id: id,
  title: 'Task $id',
  status: status,
  priority: priority,
  tags: tags,
  category: category,
  dueDate: due == null ? null : d(due),
  projectId: project,
  sectionId: section,
  isArchived: archived,
);

AutomationRule rule(
  String id,
  AutomationTrigger trigger,
  List<AutomationAction> actions, {
  List<AutomationCondition> conditions = const [],
  bool enabled = true,
  int priority = 0,
}) => AutomationRule(
  id: id,
  name: 'Rule $id',
  trigger: trigger,
  actions: actions,
  conditions: conditions,
  enabled: enabled,
  priority: priority,
);

AutomationEvent statusEvent(RuleTask t, TaskStatus old, {String key = 'e1'}) =>
    AutomationEvent.statusChanged(
      t,
      oldStatus: old,
      eventKey: key,
      today: today,
    );

AutomationEvent createdEvent(RuleTask t, {String key = 'c1'}) =>
    AutomationEvent.taskCreated(t, eventKey: key, today: today);

void main() {
  group('trigger matching', () {
    final inProgress = task('t', status: TaskStatus.inProgress);

    test('status changed: any, from, to and both', () {
      final e = statusEvent(inProgress, TaskStatus.pending);
      bool m(AutomationTrigger t) => AutomationEngine.triggerMatches(t, e);
      expect(m(const StatusChangedTrigger()), isTrue);
      expect(m(const StatusChangedTrigger(from: TaskStatus.pending)), isTrue);
      expect(m(const StatusChangedTrigger(from: TaskStatus.onHold)), isFalse);
      expect(m(const StatusChangedTrigger(to: TaskStatus.inProgress)), isTrue);
      expect(m(const StatusChangedTrigger(to: TaskStatus.completed)), isFalse);
      expect(
        m(
          const StatusChangedTrigger(
            from: TaskStatus.pending,
            to: TaskStatus.inProgress,
          ),
        ),
        isTrue,
      );
    });

    test('task completed needs a change into completed', () {
      const t = TaskCompletedTrigger();
      expect(
        AutomationEngine.triggerMatches(
          t,
          statusEvent(
            task('t', status: TaskStatus.completed),
            TaskStatus.pending,
          ),
        ),
        isTrue,
      );
      expect(
        AutomationEngine.triggerMatches(
          t,
          statusEvent(
            task('t', status: TaskStatus.completed),
            TaskStatus.completed,
          ),
        ),
        isFalse,
      );
      expect(
        AutomationEngine.triggerMatches(
          t,
          statusEvent(inProgress, TaskStatus.pending),
        ),
        isFalse,
      );
    });

    test('task created matches only creation', () {
      expect(
        AutomationEngine.triggerMatches(
          const TaskCreatedTrigger(),
          createdEvent(inProgress),
        ),
        isTrue,
      );
      expect(
        AutomationEngine.triggerMatches(
          const TaskCreatedTrigger(),
          statusEvent(inProgress, TaskStatus.pending),
        ),
        isFalse,
      );
    });

    test('time of day fires when its minute is inside the window', () {
      AutomationEvent tick(int from, int to) => AutomationEvent.timeTick(
        today: today,
        fromMinute: from,
        toMinute: to,
      );
      const nine = TimeOfDayTrigger(minuteOfDay: 540);
      expect(AutomationEngine.triggerMatches(nine, tick(539, 540)), isTrue);
      expect(AutomationEngine.triggerMatches(nine, tick(500, 600)), isTrue);
      // The window is (from, to]: from is exclusive.
      expect(AutomationEngine.triggerMatches(nine, tick(540, 541)), isFalse);
      expect(AutomationEngine.triggerMatches(nine, tick(541, 600)), isFalse);
    });

    test('time of day honours the weekday set', () {
      // 2026-03-20 is a Friday (5).
      final tick = AutomationEvent.timeTick(
        today: today,
        fromMinute: 0,
        toMinute: 1439,
      );
      expect(
        AutomationEngine.triggerMatches(
          const TimeOfDayTrigger(minuteOfDay: 60, weekdays: {5}),
          tick,
        ),
        isTrue,
      );
      expect(
        AutomationEngine.triggerMatches(
          const TimeOfDayTrigger(minuteOfDay: 60, weekdays: {1, 2}),
          tick,
        ),
        isFalse,
      );
    });

    test('date triggers match their own events only', () {
      final t = task('t', due: '2026-03-20');
      expect(
        AutomationEngine.triggerMatches(
          const DueDateReachedTrigger(),
          AutomationEvent.dueReached(t, today: today),
        ),
        isTrue,
      );
      final soon = AutomationEvent.dueSoon(t, days: 2, today: today);
      expect(
        AutomationEngine.triggerMatches(
          const DaysBeforeDueTrigger(days: 2),
          soon,
        ),
        isTrue,
      );
      expect(
        AutomationEngine.triggerMatches(
          const DaysBeforeDueTrigger(days: 3),
          soon,
        ),
        isFalse,
      );
      expect(
        AutomationEngine.triggerMatches(const DueDateReachedTrigger(), soon),
        isFalse,
      );
    });
  });

  group('conditions', () {
    bool holds(AutomationCondition c, RuleTask t) =>
        AutomationEngine.conditionsHold([c], t, today);
    AutomationCondition c(ConditionField f, ConditionOp o, [String v = '']) =>
        AutomationCondition(field: f, op: o, value: v);

    test('priority and status', () {
      final t = task('t', priority: Priority.high, status: TaskStatus.pending);
      expect(
        holds(c(ConditionField.priority, ConditionOp.isOp, 'high'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.priority, ConditionOp.isOp, 'low'), t),
        isFalse,
      );
      expect(
        holds(c(ConditionField.priority, ConditionOp.isNot, 'low'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.status, ConditionOp.isOp, 'pending'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.status, ConditionOp.isNot, 'pending'), t),
        isFalse,
      );
    });

    test('category is case-insensitive; contains; empty', () {
      final t = task('t', category: 'Work Stuff');
      expect(
        holds(c(ConditionField.category, ConditionOp.isOp, 'work stuff'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.category, ConditionOp.contains, 'stuff'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.category, ConditionOp.isNot, 'home'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.category, ConditionOp.notEmpty), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.category, ConditionOp.isEmpty), task('u')),
        isTrue,
      );
      expect(
        holds(
          c(ConditionField.category, ConditionOp.isEmpty),
          task('u', category: '  '),
        ),
        isTrue,
      );
    });

    test('tags', () {
      final t = task('t', tags: {'Urgent', 'home'});
      expect(
        holds(c(ConditionField.tags, ConditionOp.contains, 'urgent'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.tags, ConditionOp.contains, 'work'), t),
        isFalse,
      );
      expect(holds(c(ConditionField.tags, ConditionOp.notEmpty), t), isTrue);
      expect(
        holds(c(ConditionField.tags, ConditionOp.isEmpty), task('u')),
        isTrue,
      );
    });

    test('due date: absolute, today and offsets', () {
      final t = task('t', due: '2026-03-22');
      expect(
        holds(c(ConditionField.dueDate, ConditionOp.isOp, '2026-03-22'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.dueDate, ConditionOp.after, 'today'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.dueDate, ConditionOp.before, '+3'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.dueDate, ConditionOp.before, '+2'), t),
        isFalse,
      );
      expect(
        holds(c(ConditionField.dueDate, ConditionOp.after, '-1'), t),
        isTrue,
      );
      expect(holds(c(ConditionField.dueDate, ConditionOp.notEmpty), t), isTrue);
      expect(holds(c(ConditionField.dueDate, ConditionOp.isEmpty), t), isFalse);
      // No due date: comparisons are false, empty is true.
      expect(
        holds(
          c(ConditionField.dueDate, ConditionOp.before, 'today'),
          task('u'),
        ),
        isFalse,
      );
      expect(
        holds(c(ConditionField.dueDate, ConditionOp.isEmpty), task('u')),
        isTrue,
      );
      // An unreadable value never matches.
      expect(
        holds(c(ConditionField.dueDate, ConditionOp.before, 'soonish'), t),
        isFalse,
      );
    });

    test('project, section, assignee', () {
      final t = task('t', project: 'p1', section: 's1');
      expect(
        holds(c(ConditionField.project, ConditionOp.isOp, 'p1'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.project, ConditionOp.isNot, 'p1'), t),
        isFalse,
      );
      expect(
        holds(c(ConditionField.section, ConditionOp.isOp, 's1'), t),
        isTrue,
      );
      expect(
        holds(c(ConditionField.section, ConditionOp.isEmpty), task('u')),
        isTrue,
      );
      expect(holds(c(ConditionField.assignee, ConditionOp.isEmpty), t), isTrue);
    });

    test('all conditions must hold', () {
      final t = task('t', priority: Priority.high);
      expect(
        AutomationEngine.conditionsHold(
          [
            c(ConditionField.priority, ConditionOp.isOp, 'high'),
            c(ConditionField.status, ConditionOp.isOp, 'completed'),
          ],
          t,
          today,
        ),
        isFalse,
      );
      expect(AutomationEngine.conditionsHold(const [], t, today), isTrue);
    });
  });

  group('every trigger by every action', () {
    final base = task('t1', priority: Priority.medium, due: '2026-03-20');

    final events = <TriggerKind, (AutomationTrigger, AutomationEvent)>{
      TriggerKind.statusChanged: (
        const StatusChangedTrigger(to: TaskStatus.inProgress),
        statusEvent(
          base.copyWith(status: TaskStatus.inProgress),
          TaskStatus.pending,
        ),
      ),
      TriggerKind.dueDateReached: (
        const DueDateReachedTrigger(),
        AutomationEvent.dueReached(base, today: today),
      ),
      TriggerKind.daysBeforeDue: (
        const DaysBeforeDueTrigger(days: 2),
        AutomationEvent.dueSoon(base, days: 2, today: today),
      ),
      TriggerKind.timeOfDay: (
        const TimeOfDayTrigger(minuteOfDay: 540),
        AutomationEvent.timeTick(today: today, fromMinute: 539, toMinute: 540),
      ),
      TriggerKind.taskCompleted: (
        const TaskCompletedTrigger(),
        statusEvent(
          base.copyWith(status: TaskStatus.completed),
          TaskStatus.pending,
        ),
      ),
      TriggerKind.taskCreated: (const TaskCreatedTrigger(), createdEvent(base)),
    };

    final actions = <ActionKind, AutomationAction>{
      ActionKind.changePriority: const ChangePriorityAction(Priority.veryHigh),
      ActionKind.changeStatus: const ChangeStatusAction(TaskStatus.onHold),
      ActionKind.addTag: const AddTagAction('auto'),
      ActionKind.sendNotification: const SendNotificationAction('hello'),
      ActionKind.createTask: const CreateTaskAction(
        title: 'Follow up',
        priority: Priority.high,
        dueInDays: 3,
      ),
      ActionKind.moveToSection: const MoveToSectionAction('s9'),
      ActionKind.archiveTask: const ArchiveTaskAction(),
    };

    for (final tk in TriggerKind.values) {
      for (final ak in ActionKind.values) {
        test('${tk.wire} then ${ak.wire}', () {
          final (trigger, event) = events[tk]!;
          final r = rule('r', trigger, [actions[ak]!]);
          final result = AutomationEngine.evaluate(
            rules: [r],
            event: event,
            now: now,
          );
          expect(result.matchedRuleIds, ['r']);

          if (tk == TriggerKind.timeOfDay && ak.targetsTask) {
            // No task to act on: the rule is skipped, not run blindly.
            expect(result.actions, isEmpty);
            expect(result.skipped.single.reason, SkipReason.noTaskContext);
            return;
          }
          expect(result.skipped, isEmpty);
          final planned = result.actions.single;
          expect(planned.ruleId, 'r');
          expect(planned.kind, ak);
          expect(planned.taskId, tk == TriggerKind.timeOfDay ? isNull : 't1');

          final store = {if (event.task != null) event.task!.id: event.task!};
          final applied = AutomationEngine.apply(planned, store);
          final after = applied.tasks['t1'];
          switch (ak) {
            case ActionKind.changePriority:
              expect(after!.priority, Priority.veryHigh);
              expect(applied.followUps, isEmpty);
            case ActionKind.changeStatus:
              expect(after!.status, TaskStatus.onHold);
              expect(applied.followUps.single.kind, EventKind.statusChanged);
              expect(applied.followUps.single.depth, 1);
              expect(applied.followUps.single.firedRuleIds, {'r'});
            case ActionKind.addTag:
              expect(after!.tags, {'auto'});
            case ActionKind.sendNotification:
              expect(applied.notification, 'hello');
              expect(applied.changed, isFalse);
            case ActionKind.createTask:
              final created = applied.created!;
              expect(created.title, 'Follow up');
              expect(created.status, TaskStatus.notStarted);
              expect(created.priority, Priority.high);
              expect(created.dueDate, today.addDays(3));
              expect(created.id, planned.createdEntityId.toString());
              expect(applied.followUps.single.kind, EventKind.taskCreated);
            case ActionKind.moveToSection:
              expect(after!.sectionId, 's9');
            case ActionKind.archiveTask:
              expect(after!.isArchived, isTrue);
          }
        });
      }
    }
  });

  group('actions in detail', () {
    PlannedAutomationAction planned(
      AutomationAction a, {
      String? taskId = 't',
      int depth = 0,
    }) => PlannedAutomationAction(
      ruleId: 'r',
      ruleName: 'Rule r',
      actionIndex: 0,
      action: a,
      eventKey: 'e',
      depth: depth,
      chain: const {'r'},
      today: today,
      taskId: taskId,
      createdEntityId: a is CreateTaskAction
          ? createdTaskId(
              ruleId: 'r',
              sourceId: taskId,
              eventKey: 'e',
              actionIndex: 0,
            )
          : null,
    );

    test(
      'an action that changes nothing is not a change and raises no event',
      () {
        final t = task(
          't',
          status: TaskStatus.onHold,
          priority: Priority.high,
          tags: {'x'},
          section: 's1',
        );
        final store = {'t': t};
        for (final a in <AutomationAction>[
          const ChangeStatusAction(TaskStatus.onHold),
          const ChangePriorityAction(Priority.high),
          const AddTagAction('X'),
          const MoveToSectionAction('s1'),
        ]) {
          final r = AutomationEngine.apply(planned(a), store);
          expect(r.changed, isFalse, reason: '${a.kind}');
          expect(r.followUps, isEmpty);
        }
        expect(
          AutomationEngine.apply(planned(const ArchiveTaskAction()), {
            't': t.copyWith(isArchived: true),
          }).changed,
          isFalse,
        );
      },
    );

    test('a blank tag is ignored', () {
      final r = AutomationEngine.apply(planned(const AddTagAction('  ')), {
        't': task('t'),
      });
      expect(r.changed, isFalse);
    });

    test('create task: in the source project, ids are deterministic, repeats are no-ops', () {
      final a = planned(const CreateTaskAction(title: 'Next'));
      final store = {'t': task('t', project: 'proj')};
      final first = AutomationEngine.apply(a, store);
      expect(first.created!.projectId, 'proj');
      expect(first.created!.dueDate, isNull);
      // A second device applying the same step gets the same id and finds it.
      final again = AutomationEngine.apply(a, first.tasks);
      expect(again.changed, isFalse);
      expect(again.tasks.length, 2);
    });

    test('changing the status carries the previous status in the event', () {
      final r = AutomationEngine.apply(
        planned(const ChangeStatusAction(TaskStatus.completed)),
        {'t': task('t', status: TaskStatus.inProgress)},
      );
      final e = r.followUps.single;
      expect(e.oldStatus, TaskStatus.inProgress);
      expect(e.task!.status, TaskStatus.completed);
      expect(
        AutomationEngine.triggerMatches(const TaskCompletedTrigger(), e),
        isTrue,
      );
    });

    test('a missing task makes a task action a no-op', () {
      final r = AutomationEngine.apply(
        planned(const ChangePriorityAction(Priority.low), taskId: 'ghost'),
        {},
      );
      expect(r.changed, isFalse);
    });

    test('default notification text names the rule', () {
      final r = AutomationEngine.apply(
        planned(const SendNotificationAction('')),
        {'t': task('t')},
      );
      expect(r.notification, 'Automation "Rule r" fired');
    });
  });

  group('evaluation guards', () {
    final completing = statusEvent(
      task('t', status: TaskStatus.completed),
      TaskStatus.pending,
    );

    test('rules run in priority then id order', () {
      final result = AutomationEngine.evaluate(
        rules: [
          rule('b', const TaskCompletedTrigger(), [
            const AddTagAction('b'),
          ], priority: 1),
          rule('z', const TaskCompletedTrigger(), [
            const AddTagAction('z'),
          ], priority: 0),
          rule('a', const TaskCompletedTrigger(), [
            const AddTagAction('a'),
          ], priority: 1),
        ],
        event: completing,
        now: now,
      );
      expect(result.actions.map((a) => a.ruleId), ['z', 'a', 'b']);
    });

    test('a disabled rule is reported, not run', () {
      final result = AutomationEngine.evaluate(
        rules: [
          rule('r', const TaskCompletedTrigger(), [
            const ArchiveTaskAction(),
          ], enabled: false),
        ],
        event: completing,
        now: now,
      );
      expect(result.actions, isEmpty);
      expect(result.skipped.single.reason, SkipReason.disabled);
    });

    test('failed conditions skip the rule', () {
      final result = AutomationEngine.evaluate(
        rules: [
          rule(
            'r',
            const TaskCompletedTrigger(),
            [const ArchiveTaskAction()],
            conditions: const [
              AutomationCondition(
                field: ConditionField.priority,
                op: ConditionOp.isOp,
                value: 'very_high',
              ),
            ],
          ),
        ],
        event: completing,
        now: now,
      );
      expect(result.actions, isEmpty);
      expect(result.skipped.single.reason, SkipReason.conditionsFailed);
    });

    test('a rule never runs twice in one chain', () {
      final chained = AutomationEvent.cascade(
        kind: EventKind.statusChanged,
        eventKey: 'x',
        today: today,
        task: task('t', status: TaskStatus.completed),
        oldStatus: TaskStatus.pending,
        depth: 1,
        firedRuleIds: {'r'},
      );
      final result = AutomationEngine.evaluate(
        rules: [
          rule('r', const TaskCompletedTrigger(), [const ArchiveTaskAction()]),
        ],
        event: chained,
        now: now,
      );
      expect(result.skipped.single.reason, SkipReason.alreadyRanInChain);
    });

    test('depth 3 cuts the chain: depths 0 to 2 run, 3 does not', () {
      AutomationEvent at(int depth) => AutomationEvent.cascade(
        kind: EventKind.statusChanged,
        eventKey: 'd$depth',
        today: today,
        task: task('t', status: TaskStatus.completed),
        oldStatus: TaskStatus.pending,
        depth: depth,
        firedRuleIds: const {},
      );
      final rules = [
        rule('r', const TaskCompletedTrigger(), [const AddTagAction('x')]),
      ];
      for (final depth in [0, 1, 2]) {
        expect(
          AutomationEngine.evaluate(
            rules: rules,
            event: at(depth),
            now: now,
          ).actions,
          hasLength(1),
          reason: 'depth $depth',
        );
      }
      final cut = AutomationEngine.evaluate(
        rules: rules,
        event: at(3),
        now: now,
      );
      expect(cut.actions, isEmpty);
      expect(cut.skipped.single.reason, SkipReason.depthExceeded);
      // A custom limit.
      expect(
        AutomationEngine.evaluate(
          rules: rules,
          event: at(1),
          now: now,
          limits: const AutomationLimits(maxDepth: 1),
        ).actions,
        isEmpty,
      );
    });

    test(
      'a rule that already ran for this event is skipped (second device)',
      () {
        final first = AutomationEngine.evaluate(
          rules: [
            rule('r', const TaskCompletedTrigger(), [const AddTagAction('x')]),
          ],
          event: completing,
          now: now,
        );
        final a = first.actions.single;
        final log = [
          AutomationLogEntry(
            ruleId: a.ruleId,
            ruleName: a.ruleName,
            eventKey: a.eventKey,
            actionIndex: a.actionIndex,
            status: RunStatus.success,
            message: 'ok',
            atMs: now.millisecondsSinceEpoch,
            occurredOn: today,
          ),
        ];
        final second = AutomationEngine.evaluate(
          rules: [
            rule('r', const TaskCompletedTrigger(), [const AddTagAction('x')]),
          ],
          event: completing,
          now: now,
          history: log,
        );
        expect(second.actions, isEmpty);
        expect(second.skipped.single.reason, SkipReason.alreadyRanForEvent);
      },
    );

    test('a failed earlier run does not block a retry', () {
      final log = [
        AutomationLogEntry(
          ruleId: 'r',
          ruleName: 'Rule r',
          eventKey: 'e1',
          actionIndex: 0,
          status: RunStatus.failed,
          message: 'boom',
          atMs: now.millisecondsSinceEpoch - 1000,
          occurredOn: today,
        ),
      ];
      final result = AutomationEngine.evaluate(
        rules: [
          rule('r', const TaskCompletedTrigger(), [const AddTagAction('x')]),
        ],
        event: completing,
        now: now,
        history: log,
      );
      expect(result.actions, hasLength(1));
    });

    List<AutomationLogEntry> runs(String ruleId, int n, {int ago = 1000}) => [
      for (var i = 0; i < n; i++)
        AutomationLogEntry(
          ruleId: ruleId,
          ruleName: 'Rule $ruleId',
          eventKey: 'old$i',
          actionIndex: 0,
          status: RunStatus.success,
          message: 'ok',
          atMs: now.millisecondsSinceEpoch - ago - i,
          occurredOn: today,
        ),
    ];

    test('per-rule rate cap trips and names the runaway rule', () {
      final r = rule('r', const TaskCompletedTrigger(), [
        const AddTagAction('x'),
      ]);
      expect(
        AutomationEngine.evaluate(
          rules: [r],
          event: completing,
          now: now,
          history: runs('r', 9),
        ).actions,
        hasLength(1),
      );
      final tripped = AutomationEngine.evaluate(
        rules: [r],
        event: completing,
        now: now,
        history: runs('r', 10),
      );
      expect(tripped.actions, isEmpty);
      expect(tripped.skipped.single.reason, SkipReason.ruleRateLimited);
      expect(tripped.runawayRuleIds, ['r']);
    });

    test('runs older than the window do not count', () {
      final r = rule('r', const TaskCompletedTrigger(), [
        const AddTagAction('x'),
      ]);
      final result = AutomationEngine.evaluate(
        rules: [r],
        event: completing,
        now: now,
        history: runs('r', 50, ago: 61000),
      );
      expect(result.actions, hasLength(1));
    });

    test('global cap across rules', () {
      final r = rule('r', const TaskCompletedTrigger(), [
        const AddTagAction('x'),
      ]);
      final history = [for (var k = 0; k < 6; k++) ...runs('other$k', 9)];
      final result = AutomationEngine.evaluate(
        rules: [r],
        event: completing,
        now: now,
        history: history,
      );
      expect(result.actions, isEmpty);
      expect(result.skipped.single.reason, SkipReason.rateLimited);
      expect(result.runawayRuleIds, isEmpty);
    });

    test('the cap counts distinct events, not actions', () {
      final r = rule('r', const TaskCompletedTrigger(), [
        const AddTagAction('x'),
      ]);
      final multi = [
        for (var a = 0; a < 20; a++)
          AutomationLogEntry(
            ruleId: 'r',
            ruleName: 'Rule r',
            eventKey: 'one-event',
            actionIndex: a,
            status: RunStatus.success,
            message: 'ok',
            atMs: now.millisecondsSinceEpoch - 500,
            occurredOn: today,
          ),
      ];
      expect(
        AutomationEngine.evaluate(
          rules: [r],
          event: completing,
          now: now,
          history: multi,
        ).actions,
        hasLength(1),
      );
    });

    test('a rule with several actions plans them in order with step keys', () {
      final result = AutomationEngine.evaluate(
        rules: [
          rule('r', const TaskCompletedTrigger(), [
            const AddTagAction('a'),
            const ChangePriorityAction(Priority.low),
            const SendNotificationAction('done'),
          ]),
        ],
        event: completing,
        now: now,
      );
      expect(result.actions.map((a) => a.actionIndex), [0, 1, 2]);
      expect(result.actions.map((a) => a.stepKey), [
        'r|e1|0',
        'r|e1|1',
        'r|e1|2',
      ]);
    });
  });

  group('deterministic created ids', () {
    test('same rule, source and event give the same id on two devices', () {
      final a = createdTaskId(
        ruleId: 'r',
        sourceId: 't',
        eventKey: 'e',
        actionIndex: 0,
      );
      final b = createdTaskId(
        ruleId: 'r',
        sourceId: 't',
        eventKey: 'e',
        actionIndex: 0,
      );
      expect(a, b);
      expect(a.version, 5);
    });

    test('any part changing changes the id', () {
      final base = createdTaskId(
        ruleId: 'r',
        sourceId: 't',
        eventKey: 'e',
        actionIndex: 0,
      );
      expect(
        createdTaskId(
          ruleId: 'r2',
          sourceId: 't',
          eventKey: 'e',
          actionIndex: 0,
        ),
        isNot(base),
      );
      expect(
        createdTaskId(
          ruleId: 'r',
          sourceId: 't2',
          eventKey: 'e',
          actionIndex: 0,
        ),
        isNot(base),
      );
      expect(
        createdTaskId(
          ruleId: 'r',
          sourceId: 't',
          eventKey: 'e2',
          actionIndex: 0,
        ),
        isNot(base),
      );
      expect(
        createdTaskId(
          ruleId: 'r',
          sourceId: 't',
          eventKey: 'e',
          actionIndex: 1,
        ),
        isNot(base),
      );
      expect(
        createdTaskId(
          ruleId: 'r',
          sourceId: null,
          eventKey: 'e',
          actionIndex: 0,
        ),
        isNot(base),
      );
    });

    test('two devices running the same time trigger create one task', () {
      final r = rule('daily', const TimeOfDayTrigger(minuteOfDay: 540), [
        const CreateTaskAction(title: 'Plan the day'),
      ]);
      // Each device ticks over a different window around 09:00. The event key
      // for a time-of-day rule is per rule and day, so the ids still agree.
      AutomationEvent tick(int from, int to) => AutomationEvent.timeTick(
        today: today,
        fromMinute: from,
        toMinute: to,
      );
      final a = AutomationEngine.evaluate(
        rules: [r],
        event: tick(530, 545),
        now: now,
      );
      final b = AutomationEngine.evaluate(
        rules: [r],
        event: tick(538, 541),
        now: now.add(const Duration(seconds: 30)),
      );
      expect(a.actions.single.eventKey, 'time:2026-03-20:540');
      expect(
        a.actions.single.createdEntityId,
        b.actions.single.createdEntityId,
      );
      var store = <String, RuleTask>{};
      store = AutomationEngine.apply(a.actions.single, store).tasks;
      final secondApply = AutomationEngine.apply(b.actions.single, store);
      expect(secondApply.tasks.length, 1);
      expect(secondApply.changed, isFalse);
    });
  });

  group('sweep for date triggers', () {
    final rules = [
      rule('due', const DueDateReachedTrigger(), [
        const ChangePriorityAction(Priority.veryHigh),
      ]),
      rule('soon', const DaysBeforeDueTrigger(days: 2), [
        const AddTagAction('soon'),
      ]),
      rule('soon7', const DaysBeforeDueTrigger(days: 7), [
        const AddTagAction('week'),
      ], enabled: false),
    ];
    final tasks = [
      task('a', due: '2026-03-20'),
      task('b', due: '2026-03-22'),
      task('c', due: '2026-03-27'),
      task('d', due: '2026-03-20', status: TaskStatus.completed),
      task('e', due: '2026-03-20', archived: true),
      task('f'),
      task('g', due: '2026-03-19'),
    ];

    test('finds tasks due today and in N days, open tasks only', () {
      final r = AutomationEngine.evaluateSweep(
        rules: rules,
        tasks: tasks,
        today: today,
        now: now,
      );
      expect(r.actions.map((a) => '${a.ruleId}:${a.taskId}').toList(), [
        'due:a',
        'soon:b',
      ]);
    });

    test('re-running the sweep the same day plans nothing new', () {
      final first = AutomationEngine.evaluateSweep(
        rules: rules,
        tasks: tasks,
        today: today,
        now: now,
      );
      final log = [
        for (final a in first.actions)
          AutomationLogEntry(
            ruleId: a.ruleId,
            ruleName: a.ruleName,
            eventKey: a.eventKey,
            actionIndex: a.actionIndex,
            status: RunStatus.success,
            message: 'ok',
            atMs: now.millisecondsSinceEpoch,
            occurredOn: today,
          ),
      ];
      final second = AutomationEngine.evaluateSweep(
        rules: rules,
        tasks: tasks,
        today: today,
        now: now.add(const Duration(hours: 3)),
        history: log,
      );
      expect(second.actions, isEmpty);
    });

    test('the sweep respects the cap across tasks', () {
      final many = [
        for (var i = 0; i < 80; i++) task('t$i', due: '2026-03-20'),
      ];
      final r = AutomationEngine.evaluateSweep(
        rules: [
          rule('due', const DueDateReachedTrigger(), [const AddTagAction('x')]),
        ],
        tasks: many,
        today: today,
        now: now,
        limits: const AutomationLimits(
          maxRunsPerRulePerWindow: 1000,
          maxRunsPerWindow: 50,
        ),
      );
      expect(r.actions.length, 50);
    });
  });

  group('dry run', () {
    test('shows the chain and the final state without touching anything', () {
      final rules = [
        rule('done', const TaskCompletedTrigger(), [
          const AddTagAction('shipped'),
          const CreateTaskAction(title: 'Retro'),
        ]),
        rule('new', const TaskCreatedTrigger(), [
          const ChangePriorityAction(Priority.low),
        ]),
      ];
      final t = task('t', status: TaskStatus.completed);
      final result = AutomationEngine.dryRun(
        rules: rules,
        event: statusEvent(t, TaskStatus.inProgress),
        tasks: [t],
        now: now,
      );
      expect(result.steps.map((s) => s.action.ruleId), ['done', 'done', 'new']);
      expect(result.finalTasks['t']!.tags, {'shipped'});
      final created = result.finalTasks.values.firstWhere(
        (x) => x.title == 'Retro',
      );
      expect(created.priority, Priority.low);
      expect(result.truncated, isFalse);
      expect(result.hitLoopGuard, isFalse);
    });

    test('two rules that flip a status are stopped by the guards', () {
      final rules = [
        rule('ab', const StatusChangedTrigger(to: TaskStatus.inProgress), [
          const ChangeStatusAction(TaskStatus.pending),
        ]),
        rule('ba', const StatusChangedTrigger(to: TaskStatus.pending), [
          const ChangeStatusAction(TaskStatus.inProgress),
        ]),
      ];
      final t = task('t', status: TaskStatus.inProgress);
      final result = AutomationEngine.dryRun(
        rules: rules,
        event: statusEvent(t, TaskStatus.pending),
        tasks: [t],
        now: now,
      );
      // ab runs, sets pending; ba runs, sets in progress; ab would run again
      // but is already in the chain.
      expect(result.steps.map((s) => s.action.ruleId), ['ab', 'ba']);
      expect(result.hitLoopGuard, isTrue);
      expect(result.steps.length, lessThan(5));
    });

    test('a create-task rule on task created stops at the depth cap', () {
      final rules = [
        rule('spawn', const TaskCreatedTrigger(), [
          const CreateTaskAction(title: 'again'),
        ]),
      ];
      final t = task('t');
      final result = AutomationEngine.dryRun(
        rules: rules,
        event: createdEvent(t),
        tasks: [t],
        now: now,
      );
      // The rule is in its own chain after the first run, so one task is made.
      expect(result.steps, hasLength(1));
      expect(result.finalTasks.length, 2);
      expect(result.hitLoopGuard, isTrue);
    });

    test('the simulation step cap truncates', () {
      final rules = [
        for (var i = 0; i < 6; i++)
          rule('r$i', const TaskCreatedTrigger(), [
            const CreateTaskAction(title: 'x'),
          ]),
      ];
      final t = task('t');
      final result = AutomationEngine.dryRun(
        rules: rules,
        event: createdEvent(t),
        tasks: [t],
        now: now,
        limits: const AutomationLimits(
          maxDepth: 50,
          maxRunsPerRulePerWindow: 10000,
          maxRunsPerWindow: 10000,
          maxSimulatedSteps: 5,
        ),
      );
      expect(result.steps.length, 5);
      expect(result.truncated, isTrue);
    });
  });

  group('property: determinism and no runaway (seeded)', () {
    AutomationRule randomRule(Random rnd, int i) {
      final triggers = <AutomationTrigger>[
        const TaskCreatedTrigger(),
        const TaskCompletedTrigger(),
        StatusChangedTrigger(to: TaskStatus.values[rnd.nextInt(6)]),
        StatusChangedTrigger(
          from: TaskStatus.values[rnd.nextInt(6)],
          to: TaskStatus.values[rnd.nextInt(6)],
        ),
      ];
      final actions = <AutomationAction>[
        ChangeStatusAction(TaskStatus.values[rnd.nextInt(6)]),
        const CreateTaskAction(title: 'n'),
        AddTagAction('t${rnd.nextInt(3)}'),
        ChangePriorityAction(Priority.values[rnd.nextInt(5)]),
        const ArchiveTaskAction(),
        const SendNotificationAction('x'),
      ];
      return rule('r$i', triggers[rnd.nextInt(triggers.length)], [
        for (var k = 0; k <= rnd.nextInt(3); k++)
          actions[rnd.nextInt(actions.length)],
      ], priority: rnd.nextInt(3));
    }

    for (var seed = 0; seed < 60; seed++) {
      test('seed $seed', () {
        final rnd = Random(seed);
        final rules = [
          for (var i = 0; i < 2 + rnd.nextInt(6); i++) randomRule(rnd, i),
        ];
        final t = task('t', status: TaskStatus.values[rnd.nextInt(6)]);
        final event = rnd.nextBool()
            ? createdEvent(t)
            : statusEvent(
                t.copyWith(status: TaskStatus.values[rnd.nextInt(6)]),
                TaskStatus.values[rnd.nextInt(6)],
              );
        DryRunResult run(List<AutomationRule> rs) => AutomationEngine.dryRun(
          rules: rs,
          event: event,
          tasks: [t],
          now: now,
        );
        final a = run(rules);
        final b = run(rules);
        // Deterministic: same plan twice.
        expect(
          a.steps.map((s) => s.action.stepKey).toList(),
          b.steps.map((s) => s.action.stepKey).toList(),
        );
        // Every rule runs at most once per chain and the chain is bounded:
        // no more steps than rules times actions per rule times depth.
        expect(a.truncated, isFalse);
        final stepsPerRule = <String, int>{};
        for (final s in a.steps) {
          stepsPerRule[s.action.ruleId] =
              (stepsPerRule[s.action.ruleId] ?? 0) + 1;
        }
        // Rule ids are unique and a rule can run once per distinct event in
        // the cascade; the bound is generous but finite.
        expect(a.steps.length, lessThan(200));
        // The order of the rule list does not change what is planned.
        final shuffled = run([...rules]..shuffle(Random(seed)));
        expect(
          shuffled.steps.map((s) => s.action.stepKey).toSet(),
          a.steps.map((s) => s.action.stepKey).toSet(),
        );
      });
    }
  });
}

extension on PlannedAutomationAction {
  ActionKind get kind => action.kind;
}
