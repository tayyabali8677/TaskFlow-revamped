/// Schema step D (P7-T27, T25): automation rules, the run log, scheduled
/// triggers and the activity log, with the tf_domain automation engine wired
/// to real repositories.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late AutomationRuleRepository rules;
  late AutomationLogRepository logs;
  late ActivityRepository activity;
  late TagRepository tags;
  late TaskTagRepository taskTags;
  late MemoryPreferenceStore prefs;
  late TaskRepository tasks;
  late AutomationRunner runner;
  late DateTime now;
  late List<String> notified;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  Future<void> build({String? primary}) async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    now = DateTime(2026, 11, 3, 9, 30);
    fixture.clock.millis = now.millisecondsSinceEpoch;
    tombstones = TombstoneService(db, fixture.sync);
    rules = AutomationRuleRepository(db, fixture.sync, tombstones);
    logs = AutomationLogRepository(db, fixture.sync);
    activity = ActivityRepository(db, fixture.sync);
    tags = TagRepository(db, fixture.sync, tombstones);
    taskTags = TaskTagRepository(db, fixture.sync, tombstones);
    prefs = MemoryPreferenceStore();
    notified = [];
    // The runner needs a TaskRepository and the TaskRepository needs the
    // runner as its listener: build the repository first, then the runner,
    // then a repository that reports to both.
    final plain = TaskRepository(db, fixture.sync, tombstones);
    runner = AutomationRunner(
      db,
      fixture.sync,
      rules: rules,
      logs: logs,
      tasks: plain,
      tags: tags,
      taskTags: taskTags,
      preferences: prefs,
      now: () => now,
      onNotification: (rule, msg) => notified.add('$rule: $msg'),
    );
    tasks = TaskRepository(
      db,
      fixture.sync,
      tombstones,
      listener: CompositeTaskListener([runner, ActivityRecorder(activity)]),
    );
  }

  setUp(build);
  tearDown(() => db.close());

  Future<int> count(String sql) async =>
      (await db.customSelect(sql).getSingle()).read<int>('n');

  Future<AutomationRule> rule({
    String name = 'r',
    AutomationTrigger? trigger,
    List<AutomationAction>? actions,
    List<AutomationCondition> conditions = const [],
    bool enabled = true,
  }) =>
      rules.create(
        name: name,
        trigger: trigger ?? const TaskCompletedTrigger(),
        actions: actions ?? [const SendNotificationAction('done')],
        conditions: conditions,
        enabled: enabled,
      );

  group('rules', () {
    test('create round-trips the domain model and runs in priority order',
        () async {
      final a = await rule(
        name: 'High on create',
        trigger: const TaskCreatedTrigger(),
        actions: [const ChangePriorityAction(Priority.high)],
        conditions: [
          const AutomationCondition(
              field: ConditionField.priority,
              op: ConditionOp.isOp,
              value: 'medium'),
        ],
      );
      final b = await rule(name: 'second');
      expect((await rules.listRules()).map((r) => r.id), [a.id, b.id]);
      final found = (await rules.find(a.id))!;
      expect(found.toJson(), a.toJson());
      expect(found.priority, 0);
      expect(b.priority, 1);
    });

    test('an unsavable rule is refused with the reasons, nothing written',
        () async {
      await expectLater(
        () => rules.create(
            name: ' ', trigger: const TaskCreatedTrigger(), actions: []),
        throwsA(
            isA<RuleRejected>().having((e) => e.issues.length, 'issues', 2)),
      );
      await expectLater(
        () => rules.create(
          name: 'time with a task action',
          trigger: const TimeOfDayTrigger(minuteOfDay: 540),
          actions: [const ArchiveTaskAction()],
        ),
        throwsA(isA<RuleRejected>()),
      );
      expect(await count('SELECT COUNT(*) n FROM automation_rules'), 0);
    });

    test('an edit writes only the changed columns and re-validates the whole',
        () async {
      final r = await rule();
      final before = await db.customSelect(
          "SELECT column_name c, hlc h FROM sync_field_clock WHERE "
          "entity_table = 'automation_rules' AND row_id = ?",
          variables: [Variable<String>(r.id)]).get();
      final clocks = {
        for (final x in before) x.read<String>('c'): x.read<String>('h')
      };
      await rules.update(r.id, name: 'renamed');
      final after = await db.customSelect(
          "SELECT column_name c, hlc h FROM sync_field_clock WHERE "
          "entity_table = 'automation_rules' AND row_id = ?",
          variables: [Variable<String>(r.id)]).get();
      final next = {
        for (final x in after) x.read<String>('c'): x.read<String>('h')
      };
      expect(next['name']!.compareTo(clocks['name']!), greaterThan(0));
      expect(next['actions_json'], clocks['actions_json']);
      await expectLater(() => rules.update(r.id, actions: const []),
          throwsA(isA<RuleRejected>()));
      final same = await rules.update(r.id, name: 'renamed');
      expect(same.name, 'renamed');
    });

    test('duplicate is a disabled copy; reorder writes only what moves',
        () async {
      final a = await rule(name: 'a');
      final b = await rule(name: 'b');
      final copy = await rules.duplicate(a.id);
      expect(copy.name, 'a (copy)');
      expect(copy.enabled, isFalse);
      await rules.reorder([b.id, a.id, copy.id]);
      expect((await rules.listRules()).map((r) => r.id), [b.id, a.id, copy.id]);
    });

    test('delete and undo are guarded by the clock', () async {
      final r = await rule();
      final done = await rules.delete(r.id);
      expect(await rules.find(r.id), isNull);
      await rules.restore(r.id, expectedHlc: done.deleteHlc!);
      expect(await rules.find(r.id), isNotNull);
    });
  });

  group('the run log', () {
    AutomationLogEntry entry({
      String rule = 'r1',
      String event = 'e1',
      int index = 0,
      RunStatus status = RunStatus.success,
      int at = 1000,
    }) =>
        AutomationLogEntry(
          ruleId: rule,
          ruleName: 'R',
          eventKey: event,
          actionIndex: index,
          status: status,
          message: 'm',
          atMs: at,
          occurredOn: LocalDate(2026, 11, 3),
        );

    test('append is idempotent by the domain id', () async {
      expect(await logs.append([entry(), entry()]), 1);
      expect(await logs.append([entry()]), 0);
      expect(await count('SELECT COUNT(*) n FROM automation_logs'), 1);
      final row =
          await db.customSelect('SELECT id FROM automation_logs').getSingle();
      expect(row.read<String>('id'), entry().id.toString());
    });

    test('run count, last run and health are folded, never stored', () async {
      for (var i = 0; i < 4; i++) {
        await logs.append([
          entry(
              event: 'e$i',
              at: 1000 + i,
              status: i >= 1 ? RunStatus.failed : RunStatus.success)
        ]);
      }
      final stats = await logs.statsOf('r1');
      expect(stats.runCount, 4);
      expect(stats.lastRunAtMs, 1003);
      expect(stats.failingRepeatedly, isTrue);
      expect((await logs.statsByRule()).keys, ['r1']);
      final cols =
          await db.customSelect("PRAGMA table_info('automation_rules')").get();
      expect([for (final c in cols) c.read<String>('name')],
          isNot(anyOf(contains('run_count'), contains('last_run_at'))));
    });

    test('the log is append-only; old entries are cleared by tombstone',
        () async {
      await logs.append([entry(at: 10), entry(event: 'e2', at: 9000)]);
      await expectLater(
        () => db.customStatement("UPDATE automation_logs SET message = 'x'"),
        throwsA(predicate((e) => '$e'.contains('tf_append'))),
      );
      expect(await logs.clearBefore(5000), 1);
      expect(await logs.entries(), hasLength(1));
    });

    test('filters', () async {
      await logs.append([
        entry(rule: 'a'),
        entry(rule: 'b', event: 'x', status: RunStatus.failed),
      ]);
      expect(await logs.entries(ruleId: 'a'), hasLength(1));
      expect(await logs.entries(status: RunStatus.failed), hasLength(1));
      expect(await logs.entries(limit: 1), hasLength(1));
    });
  });

  group('the runner', () {
    test('a created task can trigger a rule that changes its priority',
        () async {
      await rule(
        trigger: const TaskCreatedTrigger(),
        actions: [const ChangePriorityAction(Priority.high)],
      );
      final t = await tasks.create(title: 'a');
      expect((await tasks.find(t.id))!.priority, Priority.high);
      final entries = await logs.entries();
      expect(entries, hasLength(1));
      expect(entries.single.status, RunStatus.success);
      expect(entries.single.taskId, t.id);
    });

    test('completing a task runs a completion rule: tag, notify, create',
        () async {
      await rule(
        trigger: const TaskCompletedTrigger(),
        actions: [
          const AddTagAction('done-it'),
          const SendNotificationAction('well done'),
          const CreateTaskAction(title: 'Follow up', dueInDays: 2),
        ],
      );
      final t = await tasks.create(title: 'a');
      await tasks.complete(t.id);
      final names = [
        for (final tag in await tags.list()) tag.name,
      ];
      expect(names, ['done-it']);
      expect(await taskTags.tagIdsForTask(t.id), hasLength(1));
      expect(notified, ['r: well done']);
      final follow = await db
          .customSelect(
              "SELECT id, due_date FROM tasks WHERE title = 'Follow up'")
          .getSingle();
      expect(follow.read<String>('due_date'), '2026-11-05');
      expect(
          follow.read<String>('id'),
          createdTaskId(
            ruleId: (await rules.listRules()).single.id,
            sourceId: t.id,
            eventKey: 'status:${t.id}:${(await tasks.find(t.id))!.hlc}',
            actionIndex: 2,
          ).toString(),
          reason: 'the created task has a deterministic id');
      expect((await logs.entries()).length, 3);
    });

    test('a failing action is a FAILED entry and the rest still run', () async {
      await rule(
        trigger: const TaskCreatedTrigger(),
        actions: [
          const MoveToSectionAction('s1'),
          const ChangePriorityAction(Priority.low),
        ],
      );
      final t = await tasks.create(title: 'a');
      expect((await tasks.find(t.id))!.priority, Priority.low);
      final e = await logs.entries();
      expect(e.where((x) => x.status == RunStatus.failed), hasLength(1));
      expect(e.firstWhere((x) => x.status == RunStatus.failed).message,
          contains('not available'));
    });

    test('a rule that triggers itself stops at the engine limits', () async {
      await rule(
        trigger: const StatusChangedTrigger(),
        actions: [const ChangeStatusAction(TaskStatus.inProgress)],
      );
      final t = await tasks.create(title: 'a');
      await tasks.setStatus(t.id, TaskStatus.onHold);
      // It ran once for the change and did not loop: the status it set does
      // not match "changed" again (nothing to change), and depth is bounded.
      expect((await tasks.find(t.id))!.status, TaskStatus.inProgress);
      expect(await count('SELECT COUNT(*) n FROM automation_logs'),
          lessThanOrEqualTo(3));
    });

    test('a disabled rule does not run; a condition that fails skips',
        () async {
      await rule(
        trigger: const TaskCreatedTrigger(),
        actions: [const ChangePriorityAction(Priority.high)],
        enabled: false,
      );
      await rule(
        name: 'cond',
        trigger: const TaskCreatedTrigger(),
        actions: [const ChangePriorityAction(Priority.low)],
        conditions: [
          const AutomationCondition(
              field: ConditionField.priority,
              op: ConditionOp.isOp,
              value: 'very_high'),
        ],
      );
      final t = await tasks.create(title: 'a');
      expect((await tasks.find(t.id))!.priority, Priority.medium);
      expect(await count('SELECT COUNT(*) n FROM automation_logs'), 0);
    });

    test('a change that arrives by sync runs nothing', () async {
      await rule(
        trigger: const TaskCompletedTrigger(),
        actions: [const AddTagAction('x')],
      );
      final t = await tasks.create(title: 'a');
      await db.withCaptureSuspended(() => db.customStatement(
          "UPDATE tasks SET status = 'completed', completed_at = 5, "
          "hlc = 'f' || substr(hlc, 2) WHERE id = ?",
          [t.id]));
      expect(await count('SELECT COUNT(*) n FROM automation_logs'), 0);
      expect(await tags.list(), isEmpty);
    });

    test('the same event is not run twice', () async {
      final r = await rule(
        trigger: const TaskCreatedTrigger(),
        actions: [const SendNotificationAction('hi')],
      );
      final t = await tasks.create(title: 'a');
      expect(notified, hasLength(1));
      final task = (await tasks.find(t.id))!;
      final report = await runner.runEvent(
        AutomationEvent.taskCreated(
          RuleTask(id: task.id, status: task.status),
          eventKey: 'created:${task.id}',
          today: LocalDate(2026, 11, 3),
        ),
        {task.id: RuleTask(id: task.id, status: task.status)},
      );
      expect(report.logged, isEmpty);
      expect(report.skipped.single.reason, SkipReason.alreadyRanForEvent);
      expect(r.id, isNotEmpty);
    });
  });

  group('time-based triggers run on the primary device only', () {
    test('a time-of-day rule creates its task once, with a deterministic id',
        () async {
      await rule(
        trigger: const TimeOfDayTrigger(minuteOfDay: 9 * 60),
        actions: [const CreateTaskAction(title: 'Daily review')],
      );
      final report = await runner.tick(
          today: LocalDate(2026, 11, 3), fromMinute: 8 * 60, toMinute: 10 * 60);
      expect(report.logged, hasLength(1));
      expect(
          await count(
              "SELECT COUNT(*) n FROM tasks WHERE title = 'Daily review'"),
          1);
      // The same tick again, or a later tick in the same day, is the same event.
      final again = await runner.tick(
          today: LocalDate(2026, 11, 3), fromMinute: 8 * 60, toMinute: 10 * 60);
      expect(again.logged, isEmpty);
      expect(
          await count(
              "SELECT COUNT(*) n FROM tasks WHERE title = 'Daily review'"),
          1);
    });

    test('a device that is not the primary one does nothing', () async {
      await rule(
        trigger: const TimeOfDayTrigger(minuteOfDay: 9 * 60),
        actions: [const CreateTaskAction(title: 'Daily review')],
      );
      await runner.setPrimaryDevice(primary: false);
      expect(await runner.isPrimaryDevice(), isFalse);
      final report = await runner.tick(
          today: LocalDate(2026, 11, 3), fromMinute: 8 * 60, toMinute: 10 * 60);
      expect(report.logged, isEmpty);
      expect(await runner.runSweep(), isA<AutomationRunReport>());
      expect(await count('SELECT COUNT(*) n FROM tasks'), 0);
      await runner.setPrimaryDevice(primary: true);
      expect(
          (await runner.tick(
                  today: LocalDate(2026, 11, 3),
                  fromMinute: 8 * 60,
                  toMinute: 10 * 60))
              .logged,
          hasLength(1));
    });

    test('the default primary device is the Windows one', () async {
      expect(await runner.isPrimaryDevice(), isTrue,
          reason: 'the fixture device reports windows');
      await db.customStatement("UPDATE device SET platform = 'android'");
      expect(await runner.isPrimaryDevice(), isFalse);
    });

    test(
        'two devices that both run the trigger create one task after the id '
        'merge', () async {
      // Device B: a second database that runs the same rule for the same day.
      final other = Fixture(openTestDatabase());
      addTearDown(other.db.close);
      await other.installDevice();
      final t2 = TombstoneService(other.db, other.sync);
      final rules2 = AutomationRuleRepository(other.db, other.sync, t2);
      final r = await rule(
        trigger: const TimeOfDayTrigger(minuteOfDay: 9 * 60),
        actions: [const CreateTaskAction(title: 'Daily review')],
      );
      await rules2.create(
        name: r.name,
        trigger: r.trigger,
        actions: r.actions,
      );
      // Same rule id on both devices is what a synced rule has; force it.
      await other.db.withCaptureSuspended(() => other.db
          .customStatement('UPDATE automation_rules SET id = ?', [r.id]));
      final runner2 = AutomationRunner(
        other.db,
        other.sync,
        rules: rules2,
        logs: AutomationLogRepository(other.db, other.sync),
        tasks: TaskRepository(other.db, other.sync, t2),
        tags: TagRepository(other.db, other.sync, t2),
        taskTags: TaskTagRepository(other.db, other.sync, t2),
        preferences: MemoryPreferenceStore(),
        now: () => now,
      );
      await runner.tick(
          today: LocalDate(2026, 11, 3), fromMinute: 8 * 60, toMinute: 10 * 60);
      await runner2.tick(
          today: LocalDate(2026, 11, 3), fromMinute: 8 * 60, toMinute: 10 * 60);
      final a = await db
          .customSelect("SELECT id FROM tasks WHERE title = 'Daily review'")
          .getSingle();
      final b = await other.db
          .customSelect("SELECT id FROM tasks WHERE title = 'Daily review'")
          .getSingle();
      expect(a.read<String>('id'), b.read<String>('id'));
      final la =
          await db.customSelect('SELECT id FROM automation_logs').getSingle();
      final lb = await other.db
          .customSelect('SELECT id FROM automation_logs')
          .getSingle();
      expect(la.read<String>('id'), lb.read<String>('id'));
    });

    test('the daily sweep runs date triggers once per task and day', () async {
      await rule(
        trigger: const DueDateReachedTrigger(),
        actions: [const ChangePriorityAction(Priority.veryHigh)],
      );
      await rule(
        name: 'soon',
        trigger: const DaysBeforeDueTrigger(days: 2),
        actions: [const AddTagAction('soon')],
      );
      final due =
          await tasks.create(title: 'due', dueDate: LocalDate(2026, 11, 3));
      final soon =
          await tasks.create(title: 'soon', dueDate: LocalDate(2026, 11, 5));
      await tasks.create(title: 'later', dueDate: LocalDate(2026, 12, 1));
      final report = await runner.runSweep();
      expect(report.logged, hasLength(2));
      expect((await tasks.find(due.id))!.priority, Priority.veryHigh);
      expect(await taskTags.tagIdsForTask(soon.id), hasLength(1));
      expect((await runner.runSweep()).logged, isEmpty);
    });

    test('scheduled triggers fire once a day on this device', () async {
      final triggers =
          ScheduledTriggerRepository(db, fixture.sync, tombstones, prefs);
      final t = await triggers.create(
          name: 'Stand up', minuteOfDay: 9 * 60, message: 'stand');
      final day = LocalDate(2026, 11, 3); // a Tuesday
      final fired = await runner.fireScheduledTriggers(triggers,
          today: day, fromMinute: 8 * 60, toMinute: 10 * 60);
      expect(fired.map((x) => x.id), [t.id]);
      expect(
          await runner.fireScheduledTriggers(triggers,
              today: day, fromMinute: 8 * 60, toMinute: 10 * 60),
          isEmpty);
      expect(
          await runner.fireScheduledTriggers(triggers,
              today: day.addDays(1), fromMinute: 8 * 60, toMinute: 10 * 60),
          hasLength(1));
      // lastFired is a preference, not a column.
      final cols = await db
          .customSelect("PRAGMA table_info('scheduled_triggers')")
          .get();
      expect([for (final c in cols) c.read<String>('name')],
          isNot(contains('last_fired_date')));
    });
  });

  group('scheduled triggers', () {
    late ScheduledTriggerRepository triggers;
    setUp(() => triggers =
        ScheduledTriggerRepository(db, fixture.sync, tombstones, prefs));

    test('validation, weekdays and edit', () async {
      expect(() => triggers.create(name: 'x', minuteOfDay: 1440),
          throwsArgumentError);
      expect(() => triggers.create(name: 'x', minuteOfDay: 5, weekdaysMask: 0),
          throwsArgumentError);
      expect(() => triggers.create(name: ' ', minuteOfDay: 5),
          throwsArgumentError);
      final t = await triggers.create(
          name: 'Mon only', minuteOfDay: 540, weekdaysMask: 1);
      expect(
          await triggers.due(
              today: LocalDate(2026, 11, 3), fromMinute: 0, toMinute: 1439),
          isEmpty,
          reason: 'Tuesday is not Monday');
      expect(
          await triggers.due(
              today: LocalDate(2026, 11, 2), fromMinute: 0, toMinute: 1439),
          hasLength(1));
      final u = await triggers.update(t.id, enabled: const Value(false));
      expect(u.enabled, isFalse);
      expect(
          await triggers.due(
              today: LocalDate(2026, 11, 2), fromMinute: 0, toMinute: 1439),
          isEmpty);
    });

    test('delete and undo', () async {
      final t = await triggers.create(name: 'x', minuteOfDay: 5);
      final done = await triggers.delete(t.id);
      expect(await triggers.list(), isEmpty);
      await triggers.restore(t.id, expectedHlc: done.deleteHlc!);
      expect(await triggers.list(), hasLength(1));
    });
  });

  group('the activity log', () {
    test('one entry per local task write, written by the repository layer',
        () async {
      final t = await tasks.create(title: 'a');
      for (final step in <Future<Object?> Function()>[
        () => tasks.update(t.id, title: const Value('b')),
        () => tasks.complete(t.id),
        () => tasks.reopen(t.id),
        () => tasks.delete(t.id),
      ]) {
        fixture.clock.advance(const Duration(seconds: 1));
        await step();
      }
      final e = await activity.entries();
      expect(e.map((x) => x.action), [
        ActivityAction.deleted,
        ActivityAction.updated,
        ActivityAction.completed,
        ActivityAction.updated,
        ActivityAction.created,
      ]);
      expect(e.last.entityName, 'a');
    });

    test('a bulk update and an undo each record per task', () async {
      final a = await tasks.create(title: 'a');
      final b = await tasks.create(title: 'b');
      await tasks
          .bulkUpdate({a.id, b.id}, const TaskPatch(isPinned: Value(true)));
      expect(await activity.count(), 4);
      final del = await tasks.bulkDelete({a.id});
      await tasks.restoreDeleted(del.deleteHlcs);
      expect((await activity.entries()).map((x) => x.action),
          containsAll([ActivityAction.deleted, ActivityAction.restored]));
    });

    test('a change that arrives by sync is not logged again', () async {
      final t = await tasks.create(title: 'a');
      final before = await activity.count();
      await db.withCaptureSuspended(() => db.customStatement(
          "UPDATE tasks SET title = 'from elsewhere', "
          "hlc = 'f' || substr(hlc, 2) WHERE id = ?",
          [t.id]));
      expect(await activity.count(), before);
    });

    test('grouping, filters and clear-old', () async {
      await activity.record(
          action: ActivityAction.created,
          entityType: 'task',
          entityId: 'x',
          entityName: 'Alpha');
      fixture.clock.advance(const Duration(days: 2));
      await activity.record(
          action: ActivityAction.completed,
          entityType: 'task',
          entityId: 'y',
          entityName: 'Beta');
      final days = await activity.grouped();
      expect(days, hasLength(2));
      expect(
          (await activity.grouped(search: 'alp'))
              .single
              .entries
              .single
              .entityName,
          'Alpha');
      expect(await activity.grouped(actions: {ActivityAction.completed}),
          hasLength(1));
      final cleared = await activity.clearBefore(days.first.date);
      expect(cleared, 1);
      expect(await activity.count(), 1);
    });

    test('the log is append-only', () async {
      await activity.record(
          action: ActivityAction.created,
          entityType: 'task',
          entityId: 'x',
          entityName: 'A');
      await expectLater(
        () => db.customStatement("UPDATE activity_log SET entity_label = 'z'"),
        throwsA(predicate((e) => '$e'.contains('tf_append'))),
      );
    });

    test('an entry for a deleted entity keeps its name snapshot', () async {
      final t = await tasks.create(title: 'Gone soon');
      await tasks.delete(t.id);
      final e = (await activity.entries()).where((x) => x.entityId == t.id);
      expect(e.every((x) => x.entityName == 'Gone soon'), isTrue);
    });
  });

  group('what the automation screens read and the notification wiring', () {
    test(
        'ruleTasks maps every live task with its tags; liveTaskTitles skips deleted',
        () async {
      final a = await tasks.create(title: 'A', priority: Priority.high);
      final b = await tasks.create(title: 'B');
      final tag = await tags.create(name: 'x');
      await taskTags.add(taskId: a.id, tagId: tag.id);
      await tasks.delete(b.id);
      final list = await rules.ruleTasks();
      expect(list.map((t) => t.title), ['A']);
      expect(list.single.tags, {'x'});
      expect(list.single.priority, Priority.high);
      expect(await rules.liveTaskTitles([a.id, b.id, 'nope']), {a.id: 'A'});
      expect(await rules.liveTaskTitles(const []), isEmpty);
    });

    test('lastFired reads the per-device day after a trigger fires', () async {
      final triggers =
          ScheduledTriggerRepository(db, fixture.sync, tombstones, prefs);
      final t = await triggers.create(name: 'Stand up', minuteOfDay: 540);
      expect(await triggers.lastFired(t.id), isNull);
      await triggers.markFired(t.id, LocalDate(2026, 11, 3));
      expect(await triggers.lastFired(t.id), LocalDate(2026, 11, 3));
    });

    test('a refused notification fails the action in the log, not the write',
        () async {
      final plain = TaskRepository(db, fixture.sync, tombstones);
      final refusing = AutomationRunner(
        db,
        fixture.sync,
        rules: rules,
        logs: logs,
        tasks: plain,
        tags: tags,
        taskTags: taskTags,
        preferences: prefs,
        now: () => now,
        onNotification: (rule, msg) =>
            throw UnsupportedError(automationNotificationsOffMessage),
      );
      final listening = TaskRepository(
        db,
        fixture.sync,
        tombstones,
        listener: refusing,
      );
      await rule(
        trigger: const TaskCreatedTrigger(),
        actions: [const SendNotificationAction('hi')],
      );
      final t = await listening.create(title: 'still created');
      expect(await tasks.find(t.id), isNotNull);
      final entry = (await logs.entries()).single;
      expect(entry.status, RunStatus.failed);
      expect(entry.message, automationNotificationsOffMessage);
    });

    test('an awaited notification that succeeds is logged as notified',
        () async {
      final seen = <String>[];
      final ok = AutomationRunner(
        db,
        fixture.sync,
        rules: rules,
        logs: logs,
        tasks: TaskRepository(db, fixture.sync, tombstones),
        tags: tags,
        taskTags: taskTags,
        preferences: prefs,
        now: () => now,
        onNotification: (rule, msg) async {
          await Future<void>.delayed(Duration.zero);
          seen.add('$rule|$msg');
        },
      );
      final listening =
          TaskRepository(db, fixture.sync, tombstones, listener: ok);
      await rule(
        name: 'Ping',
        trigger: const TaskCreatedTrigger(),
        actions: [const SendNotificationAction('hello')],
      );
      await listening.create(title: 'x');
      expect(seen, ['Ping|hello']);
      expect((await logs.entries()).single.status, RunStatus.success);
    });
  });
}
