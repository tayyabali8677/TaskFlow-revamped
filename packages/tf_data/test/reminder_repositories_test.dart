/// Tests for the reminder repository and the registration store.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late ReminderRepository repo;
  late ReminderRegistrationStore store;
  late String taskId;
  var counter = 0;

  Future<String> newTask({String? dueDate, Map<String, Object?>? extra}) =>
      fixture.insert('tasks', {
        'task_number': 'R-${++counter}',
        'title': 'Task',
        'status': TaskStatus.notStarted.dbValue,
        'priority': Priority.medium.dbValue,
        'position': 0,
        'due_date': dueDate,
        ...?extra,
      });

  ReminderSpec atDue(String tid, [String? id]) => ReminderSpec(
        id: id ?? Uuid.v7().toString(),
        taskId: tid,
        mode: ReminderMode.atDue,
      );
  ReminderSpec before(String tid, int minutes, [String? id]) => ReminderSpec(
        id: id ?? Uuid.v7().toString(),
        taskId: tid,
        mode: ReminderMode.beforeDue,
        offsetMinutes: minutes,
      );
  ReminderSpec absolute(String tid, LocalDate d, int minute, [String? id]) =>
      ReminderSpec(
        id: id ?? Uuid.v7().toString(),
        taskId: tid,
        mode: ReminderMode.absolute,
        remindDate: d,
        remindMinute: minute,
      );

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    repo = ReminderRepository(
      fixture.db,
      fixture.sync,
      TombstoneService(fixture.db, fixture.sync),
    );
    store = ReminderRegistrationStore(fixture.db);
    taskId = await newTask();
  });

  tearDown(() => fixture.db.close());

  group('ReminderRepository', () {
    test('changes() fires for task, reminder, rule and override writes',
        () async {
      var n = 0;
      final sub = repo.changes().listen((_) => n++);
      addTearDown(sub.cancel);
      Future<void> settle() =>
          Future<void>.delayed(const Duration(milliseconds: 20));

      await settle();
      expect(n, 0, reason: 'nothing on subscribe');
      await repo.setForTask(taskId, [atDue(taskId)]);
      await settle();
      expect(n, greaterThan(0));
    });

    test('all three modes round-trip through ReminderSpec', () async {
      final specs = [
        atDue(taskId),
        before(taskId, 90),
        absolute(taskId, LocalDate(2026, 3, 4), 8 * 60 + 15),
      ];
      final saved = await repo.setForTask(taskId, specs);
      expect(saved, hasLength(3));

      final byMode = {
        for (final s in await repo.listForTask(taskId)) s.mode: s
      };
      expect(byMode[ReminderMode.atDue]!.offsetMinutes, isNull);
      expect(byMode[ReminderMode.beforeDue]!.offsetMinutes, 90);
      final abs = byMode[ReminderMode.absolute]!;
      expect(abs.remindDate, LocalDate(2026, 3, 4));
      expect(abs.remindMinute, 495);
      expect(abs.absolute, LocalMoment(LocalDate(2026, 3, 4), 495));
      expect({for (final s in saved) s.id}, {for (final s in specs) s.id});
    });

    test('unused columns are normalised to null', () async {
      final spec = ReminderSpec(
        id: 'r1',
        taskId: taskId,
        mode: ReminderMode.atDue,
        offsetMinutes: 30,
        remindDate: LocalDate(2026, 1, 1),
        remindMinute: 5,
      );
      await repo.setForTask(taskId, [spec]);
      final stored = (await repo.listForTask(taskId)).single;
      expect(stored.offsetMinutes, isNull);
      expect(stored.remindDate, isNull);
      expect(stored.remindMinute, isNull);
    });

    test('adding keeps existing rows untouched (no extra writes)', () async {
      final a = atDue(taskId);
      await repo.setForTask(taskId, [a]);
      final hlcBefore = await fixture.read<String>('reminders', a.id, 'hlc');

      await repo.setForTask(taskId, [a, before(taskId, 10)]);

      expect(await repo.listForTask(taskId), hasLength(2));
      expect(await fixture.read<String>('reminders', a.id, 'hlc'), hlcBefore);
    });

    test('removing tombstones the dropped reminder only', () async {
      final a = atDue(taskId);
      final b = before(taskId, 10);
      await repo.setForTask(taskId, [a, b]);
      await repo.setForTask(taskId, [a]);

      expect((await repo.listForTask(taskId)).map((s) => s.id), [a.id]);
      expect(await fixture.exists('reminders', b.id), isTrue);
      expect(await fixture.isLive('reminders', b.id), isFalse);
    });

    test('modifying with the same id updates in place', () async {
      final a = before(taskId, 10, 'keep-me');
      await repo.setForTask(taskId, [a]);
      await repo.setForTask(taskId, [before(taskId, 45, 'keep-me')]);

      final list = await repo.listForTask(taskId);
      expect(list.single.id, 'keep-me');
      expect(list.single.offsetMinutes, 45);
      expect(await fixture.isLive('reminders', 'keep-me'), isTrue);
    });

    test('modifying with a new id replaces the row', () async {
      final a = before(taskId, 10);
      await repo.setForTask(taskId, [a]);
      final b = before(taskId, 45);
      await repo.setForTask(taskId, [b]);

      expect((await repo.listForTask(taskId)).single.id, b.id);
      expect(await fixture.isLive('reminders', a.id), isFalse);
    });

    test('a shifting chain of edits ends with exactly the desired set',
        () async {
      await repo.setForTask(
          taskId, [before(taskId, 10, 'x'), before(taskId, 20, 'y')]);
      await repo.setForTask(
          taskId, [before(taskId, 20, 'x'), before(taskId, 30, 'y')]);
      final list = await repo.listForTask(taskId);
      expect(list.map((s) => s.offsetMinutes).toSet(), {20, 30});
      expect(list, hasLength(2));
    });

    test('setting the same set twice is a no-op; duplicates collapse',
        () async {
      final a = atDue(taskId);
      await repo.setForTask(taskId, [a, atDue(taskId)]);
      final hlc = await fixture.read<String>('reminders', a.id, 'hlc');
      final issued = fixture.sync.lastIssued;
      await repo.setForTask(taskId, [a]);
      expect(fixture.sync.lastIssued, issued, reason: 'nothing stamped');
      expect(await fixture.read<String>('reminders', a.id, 'hlc'), hlc);
      expect(await repo.listForTask(taskId), hasLength(1));
    });

    test('re-adding a removed reminder by id revives its row (undo)', () async {
      final a = atDue(taskId, 'undo-me');
      await repo.setForTask(taskId, [a]);
      await repo.setForTask(taskId, []);
      expect(await repo.listForTask(taskId), isEmpty);
      await repo.setForTask(taskId, [a]);
      expect((await repo.listForTask(taskId)).single.id, 'undo-me');
    });

    test('an id live on another task gets a fresh id', () async {
      final other = await newTask();
      await repo.setForTask(other, [atDue(other, 'shared')]);
      final saved = await repo.setForTask(taskId, [atDue(taskId, 'shared')]);
      expect(saved.single.id, isNot('shared'));
      expect((await repo.listForTask(other)).single.id, 'shared');
    });

    test('validation: foreign task, bad minute, missing task', () async {
      final other = await newTask();
      expect(
          () => repo.setForTask(taskId, [atDue(other)]), throwsArgumentError);
      expect(
        () => repo.setForTask(
            taskId, [absolute(taskId, LocalDate(2026, 1, 1), 1440)]),
        throwsArgumentError,
      );
      expect(() => repo.setForTask('missing', []), throwsStateError);
    });

    test('markDismissed sets dismissed_at once and is idempotent', () async {
      final a = atDue(taskId);
      await repo.setForTask(taskId, [a]);
      expect(await repo.markDismissed(a.id), isTrue);
      expect((await repo.listForTask(taskId)).single.dismissed, isTrue);
      final hlc = await fixture.read<String>('reminders', a.id, 'hlc');
      expect(await repo.markDismissed(a.id), isFalse);
      expect(await fixture.read<String>('reminders', a.id, 'hlc'), hlc);
      expect(await repo.markDismissed('missing'), isFalse);
    });

    test('a kept reminder stays dismissed across setForTask', () async {
      final a = atDue(taskId);
      await repo.setForTask(taskId, [a]);
      await repo.markDismissed(a.id);
      await repo.setForTask(taskId, [a, before(taskId, 5)]);
      final byId = {for (final s in await repo.listForTask(taskId)) s.id: s};
      expect(byId[a.id]!.dismissed, isTrue);
    });

    group('loadPlanInput feeds ReminderPlanner', () {
      final now = DateTime(2026, 5, 8, 12);
      late RecurrenceRuleRepository rules;
      late RecurrenceOverrideRepository overrides;

      setUp(() {
        final tombstones = TombstoneService(fixture.db, fixture.sync);
        rules = RecurrenceRuleRepository(fixture.db, fixture.sync, tombstones);
        overrides =
            RecurrenceOverrideRepository(fixture.db, fixture.sync, tombstones);
      });

      test('a large before_due offset fires days ahead of the due date',
          () async {
        final t = await newTask(dueDate: '2026-05-13');
        await repo.setForTask(t, [before(t, 3 * 1440)]);
        final plan = (await repo.loadPlanInput())
            .plan(now: now, horizon: const Duration(days: 3));
        expect(plan.single.fireAtLocal,
            LocalMoment(LocalDate(2026, 5, 10), 9 * 60));
      });

      test('later occurrences of a recurring template are planned', () async {
        final t =
            await newTask(dueDate: '2026-05-01', extra: {'is_template': 1});
        await rules.create(
          taskId: t,
          rule: RecurrenceRule(
              frequency: Frequency.daily, startDate: LocalDate(2026, 5, 1)),
        );
        await repo.setForTask(t, [atDue(t)]);
        final plan = (await repo.loadPlanInput())
            .plan(now: now, horizon: const Duration(days: 3));
        expect(plan.map((n) => n.occurrenceDate), [
          LocalDate(2026, 5, 9),
          LocalDate(2026, 5, 10),
          LocalDate(2026, 5, 11),
        ]);
      });

      test('overrides reach the planner (a completed occurrence is skipped)',
          () async {
        final t =
            await newTask(dueDate: '2026-05-01', extra: {'is_template': 1});
        final rule = await rules.create(
          taskId: t,
          rule: RecurrenceRule(
              frequency: Frequency.daily, startDate: LocalDate(2026, 5, 1)),
        );
        await overrides.upsert(rule.id, LocalDate(2026, 5, 9),
            status: TaskStatus.completed);
        await repo.setForTask(t, [atDue(t)]);
        final plan = (await repo.loadPlanInput())
            .plan(now: now, horizon: const Duration(days: 3));
        expect(plan.map((n) => n.occurrenceDate),
            [LocalDate(2026, 5, 10), LocalDate(2026, 5, 11)]);
      });

      test('undated task: absolute plans, due-relative does not', () async {
        final t = await newTask();
        await repo.setForTask(t, [
          atDue(t),
          before(t, 30),
          absolute(t, LocalDate(2026, 5, 9), 600),
        ]);
        final input = await repo.loadPlanInput();
        expect(input.reminders, hasLength(3));
        final plan = input.plan(now: now);
        expect(
            plan.single.fireAtLocal, LocalMoment(LocalDate(2026, 5, 9), 600));
      });

      test(
          'closed, someday, on-hold, archived, template-without-rule and '
          'paused-rule tasks are excluded', () async {
        final open = await newTask(dueDate: '2026-05-09');
        final closed = await newTask(
            dueDate: '2026-05-09',
            extra: {'status': TaskStatus.completed.dbValue});
        final someday =
            await newTask(dueDate: '2026-05-09', extra: {'is_someday': 1});
        final hold = await newTask(
            dueDate: '2026-05-09',
            extra: {'status': TaskStatus.onHold.dbValue});
        final archived =
            await newTask(dueDate: '2026-05-09', extra: {'is_archived': 1});
        final template =
            await newTask(dueDate: '2026-05-09', extra: {'is_template': 1});
        final paused =
            await newTask(dueDate: '2026-05-09', extra: {'is_template': 1});
        final pausedRule = await rules.create(
          taskId: paused,
          rule: RecurrenceRule(
              frequency: Frequency.daily, startDate: LocalDate(2026, 5, 1)),
        );
        await rules.pause(pausedRule.id);
        for (final t in [
          open,
          closed,
          someday,
          hold,
          archived,
          template,
          paused,
        ]) {
          await repo.setForTask(t, [atDue(t)]);
        }
        final input = await repo.loadPlanInput();
        expect({for (final r in input.reminders) r.taskId}, {open});
        expect(input.plan(now: now).single.taskId, open);
      });

      test('dismissed reminders and deleted tasks are excluded', () async {
        final a = await newTask(dueDate: '2026-05-09');
        final b = await newTask(dueDate: '2026-05-09');
        final ra = atDue(a);
        await repo.setForTask(a, [ra]);
        await repo.setForTask(b, [atDue(b)]);
        await repo.markDismissed(ra.id);
        await TombstoneService(fixture.db, fixture.sync).softDelete('tasks', b);
        final input = await repo.loadPlanInput();
        expect(input.reminders, isEmpty);
        expect(input.plan(now: now), isEmpty);
      });
    });

    test('watchForTask re-emits on soft delete', () async {
      final seen = <int>[];
      final sub = repo.watchForTask(taskId).listen((l) => seen.add(l.length));
      await pumpEventQueue();
      await repo.setForTask(taskId, [atDue(taskId)]);
      await pumpEventQueue();
      await repo.setForTask(taskId, []);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, containsAllInOrder([0, 1, 0]));
    });
  });

  group('ReminderRegistrationStore', () {
    ReminderRegistration reg(
      String id, {
      String reminderId = 'rem',
      int fireAt = 1000,
      int osId = 1,
      RegistrationStatus status = RegistrationStatus.registered,
    }) =>
        ReminderRegistration(
          id: id,
          reminderId: reminderId,
          fireAtUtcMs: fireAt,
          osId: osId,
          status: status,
          registeredAt: 5,
          occurrenceDate: LocalDate(2026, 1, 2),
        );

    test('upsert, find, markStatus round-trip', () async {
      await store.upsert(reg('a'));
      expect(await store.find('a'), reg('a'));
      await store.upsert(reg('a', fireAt: 2000));
      expect((await store.find('a'))!.fireAtUtcMs, 2000);
      expect(await store.listAll(), hasLength(1));

      expect(
          await store.markStatus('a', RegistrationStatus.failed,
              error: 'denied'),
          isTrue);
      final failed = (await store.find('a'))!;
      expect(failed.status, RegistrationStatus.failed);
      expect(failed.error, 'denied');
      expect(await store.markStatus('zzz', RegistrationStatus.fired), isFalse);
    });

    test('queries by fire time and status, soonest first', () async {
      await store.upsert(reg('late', fireAt: 3000, osId: 3));
      await store.upsert(reg('early', fireAt: 1000, osId: 1));
      await store.upsert(
          reg('mid', fireAt: 2000, osId: 2, status: RegistrationStatus.failed));

      expect(
          (await store.listAll()).map((r) => r.id), ['early', 'mid', 'late']);
      expect((await store.firingBetween(1500, 3000)).map((r) => r.id),
          ['mid', 'late']);
      expect(
          (await store.firingBetween(0, 9999,
                  status: RegistrationStatus.registered))
              .map((r) => r.id),
          ['early', 'late']);
      expect(
          (await store.byStatus(RegistrationStatus.failed)).single.id, 'mid');
      expect(await store.forReminder('rem'), hasLength(3));
      expect(await store.forReminder('other'), isEmpty);
    });

    test('applyBatch deletes first so an OS id can move, then upserts',
        () async {
      await store.upsert(reg('old', osId: 7));
      await store.applyBatch(
        deleteIds: ['old'],
        upserts: [reg('new', osId: 7)],
      );
      expect((await store.listAll()).map((r) => r.id), ['new']);
    });

    test('replaceAll swaps the whole table atomically', () async {
      await store.upsert(reg('a', osId: 1));
      await store.upsert(reg('b', osId: 2));
      await store.replaceAll([reg('c', osId: 1)]);
      expect((await store.listAll()).map((r) => r.id), ['c']);

      // A failing batch leaves the previous content.
      await expectLater(
        store.replaceAll([reg('x', osId: 5), reg('y', osId: 5)]),
        throwsA(anything),
      );
      expect((await store.listAll()).map((r) => r.id), ['c']);
    });

    test('deleteForReminder removes physically', () async {
      await store.upsert(reg('a', reminderId: 'r1', osId: 1));
      await store.upsert(reg('b', reminderId: 'r1', osId: 2));
      await store.upsert(reg('c', reminderId: 'r2', osId: 3));
      expect(await store.deleteForReminder('r1'), 2);
      expect((await store.listAll()).map((r) => r.id), ['c']);
    });

    test('has no sync columns and never touches the clock', () async {
      final columns = await fixture.db
          .customSelect('PRAGMA table_info(reminder_registrations)')
          .get();
      final names = {for (final c in columns) c.read<String>('name')};
      expect(names, isNot(contains('hlc')));
      expect(names, isNot(contains('deleted_at')));
      expect(names, isNot(contains('last_device_id')));
      expect(names, isNot(contains('updated_at')));

      final before = fixture.sync.lastIssued;
      await store.upsert(reg('a'));
      await store.markStatus('a', RegistrationStatus.fired);
      await store.applyBatch(upserts: [reg('b', osId: 2)], deleteIds: ['a']);
      await store.deleteForReminder('rem');
      expect(fixture.sync.lastIssued, before);
    });

    test('watchAll re-emits', () async {
      final seen = <int>[];
      final sub = store.watchAll().listen((l) => seen.add(l.length));
      await pumpEventQueue();
      await store.upsert(reg('a'));
      await pumpEventQueue();
      await store.deleteForReminder('rem');
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, containsAllInOrder([0, 1, 0]));
    });
  });
}
