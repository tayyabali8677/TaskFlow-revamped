/// P7 audit (automation side): re-entrancy, loops, scheduled triggers.
library;

import 'dart:async';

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
  late MemoryPreferenceStore prefs;
  late TaskRepository tasks;
  late AutomationRunner runner;
  late DateTime now;
  Future<void> Function(String rule)? onNotify;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    now = DateTime(2026, 11, 3, 9, 30);
    fixture.clock.millis = now.millisecondsSinceEpoch;
    tombstones = TombstoneService(db, fixture.sync);
    rules = AutomationRuleRepository(db, fixture.sync, tombstones);
    logs = AutomationLogRepository(db, fixture.sync);
    final tags = TagRepository(db, fixture.sync, tombstones);
    final taskTags = TaskTagRepository(db, fixture.sync, tombstones);
    prefs = MemoryPreferenceStore();
    onNotify = null;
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
      onNotification: (rule, msg) => onNotify?.call(rule),
    );
    tasks = TaskRepository(db, fixture.sync, tombstones, listener: runner);
  });

  tearDown(() => db.close());

  test(
      'a rule for a person\'s own write still runs while a time tick is '
      'waiting on a notification', () async {
    final t = await tasks.create(title: 'work');
    await rules.create(
      name: 'tick',
      trigger: const TimeOfDayTrigger(minuteOfDay: 9 * 60 + 30),
      actions: [const SendNotificationAction('tick')],
    );
    await rules.create(
      name: 'on done',
      trigger: const TaskCompletedTrigger(),
      actions: [const ChangePriorityAction(Priority.high)],
    );
    final gate = Completer<void>();
    onNotify = (rule) => rule == 'tick' ? gate.future : Future.value();
    final tick = runner.tick(
      today: LocalDate(2026, 11, 3),
      fromMinute: 9 * 60 + 29,
      toMinute: 9 * 60 + 30,
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await tasks.setStatus(t.id, TaskStatus.completed);
    gate.complete();
    await tick;
    final after = (await tasks.find(t.id))!;
    expect(after.priority, Priority.high,
        reason: 'the completion rule was skipped for the person\'s write');
  });

  test('a rule that creates a task whose creation triggers it stays bounded',
      () async {
    await rules.create(
      name: 'echo',
      trigger: const TaskCreatedTrigger(),
      actions: [const CreateTaskAction(title: 'echo')],
    );
    await tasks.create(title: 'seed');
    final n = (await db
            .customSelect(
                'SELECT COUNT(*) AS n FROM tasks WHERE deleted_at IS NULL')
            .getSingle())
        .read<int>('n');
    expect(n, lessThanOrEqualTo(4));
  });

  test(
      'moving a scheduled trigger to a later time today fires it at the new '
      'time even if it already fired earlier today', () async {
    final triggers =
        ScheduledTriggerRepository(db, fixture.sync, tombstones, prefs);
    final t = await triggers.create(name: 'water', minuteOfDay: 9 * 60);
    final today = LocalDate(2026, 11, 3);
    var fired = await runner.fireScheduledTriggers(triggers,
        today: today, fromMinute: 9 * 60 - 1, toMinute: 9 * 60);
    expect(fired.map((e) => e.id), [t.id]);
    await triggers.update(t.id, minuteOfDay: const Value(18 * 60));
    fired = await runner.fireScheduledTriggers(triggers,
        today: today, fromMinute: 18 * 60 - 1, toMinute: 18 * 60);
    expect(fired.map((e) => e.id), [t.id],
        reason: 'the edited time was never reached today');
    // The same time again is still once a day.
    fired = await runner.fireScheduledTriggers(triggers,
        today: today, fromMinute: 18 * 60 - 1, toMinute: 18 * 60);
    expect(fired, isEmpty);
  });
}
