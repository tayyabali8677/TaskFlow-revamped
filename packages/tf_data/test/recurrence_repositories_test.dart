/// Tests for the recurrence rule and override repositories.
library;

import 'package:drift/drift.dart' show Value;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TombstoneService tombstones;
  late RecurrenceRuleRepository rules;
  late RecurrenceOverrideRepository overrides;
  var counter = 0;

  Future<String> newTask() => fixture.insert('tasks', {
        'task_number': 'T-${++counter}',
        'title': 'Template',
        'status': TaskStatus.notStarted.dbValue,
        'priority': Priority.medium.dbValue,
        'position': 0,
      });

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    tombstones = TombstoneService(fixture.db, fixture.sync);
    rules = RecurrenceRuleRepository(fixture.db, fixture.sync, tombstones);
    overrides =
        RecurrenceOverrideRepository(fixture.db, fixture.sync, tombstones);
  });

  tearDown(() => fixture.db.close());

  group('RecurrenceRuleRepository', () {
    test('round-trips every frequency and end kind through RecurrenceRule',
        () async {
      final start = LocalDate(2026, 1, 5);
      final cases = <RecurrenceRule>[
        RecurrenceRule(frequency: Frequency.daily, startDate: start),
        RecurrenceRule(frequency: Frequency.weekdays, startDate: start),
        RecurrenceRule(frequency: Frequency.weekly, startDate: start),
        RecurrenceRule(frequency: Frequency.biweekly, startDate: start),
        RecurrenceRule(frequency: Frequency.lastDayOfMonth, startDate: start),
        RecurrenceRule(
            frequency: Frequency.custom, startDate: start, interval: 3),
        RecurrenceRule(
          frequency: Frequency.daily,
          startDate: start,
          end: RecurrenceEnd.onDate(LocalDate(2026, 3, 1)),
        ),
        RecurrenceRule(
          frequency: Frequency.weekly,
          startDate: start,
          end: RecurrenceEnd.afterOccurrences(5),
        ),
      ];
      for (final rule in cases) {
        final created = await rules.create(taskId: await newTask(), rule: rule);
        expect(created.rule, rule, reason: rule.describe());
        expect((await rules.find(created.id))!.rule, rule);
      }
    });

    test('Feb-31 monthly case survives storage and still clamps', () async {
      final rule = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: LocalDate(2026, 1, 31),
      );
      final entry = await rules.create(taskId: await newTask(), rule: rule);
      final loaded = (await rules.forTask(entry.taskId))!.rule;

      expect(loaded.startDate, LocalDate(2026, 1, 31));
      expect(
        loaded.between(LocalDate(2026, 1, 1), LocalDate(2026, 4, 30)),
        [
          LocalDate(2026, 1, 31),
          LocalDate(2026, 2, 28),
          LocalDate(2026, 3, 31),
          LocalDate(2026, 4, 30),
        ],
      );
    });

    test('create stamps tracking columns and refuses a missing task', () async {
      final taskId = await newTask();
      final entry = await rules.create(
        taskId: taskId,
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
      );
      expect(await fixture.read<String>('recurrence_rules', entry.id, 'hlc'),
          fixture.sync.lastIssued.toString());
      expect(
        () => rules.create(
          taskId: 'nope',
          rule: RecurrenceRule(
              frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
        ),
        throwsStateError,
      );
    });

    test('exactly one live rule per task; a deleted rule frees the slot',
        () async {
      final taskId = await newTask();
      final rule = RecurrenceRule(
          frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1));
      final first = await rules.create(taskId: taskId, rule: rule);
      await expectLater(
          rules.create(taskId: taskId, rule: rule), throwsStateError);

      await rules.delete(first.id);
      expect(await rules.forTask(taskId), isNull);

      final second = await rules.create(taskId: taskId, rule: rule);
      expect(second.id, isNot(first.id));
      expect((await rules.forTask(taskId))!.id, second.id);
    });

    test('update replaces the formula and keeps the pause state', () async {
      final taskId = await newTask();
      final entry = await rules.create(
        taskId: taskId,
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
      );
      await rules.pause(entry.id);
      final next = RecurrenceRule(
        frequency: Frequency.custom,
        startDate: LocalDate(2026, 2, 1),
        interval: 4,
        end: RecurrenceEnd.afterOccurrences(3),
      );
      final updated = await rules.update(entry.id, next);
      expect(updated.rule, next);
      expect(updated.isPaused, isTrue);
      // Switching end kind clears the stale end columns.
      final back = await rules.update(
        entry.id,
        RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 2, 1)),
      );
      expect(back.rule.end, const RecurrenceEnd.never());
      expect(
          await fixture.read<int>(
              'recurrence_rules', entry.id, 'end_after_occurrences'),
          isNull);
    });

    test('pause and resume toggle paused_at and are idempotent', () async {
      final entry = await rules.create(
        taskId: await newTask(),
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
      );
      expect(entry.isPaused, isFalse);

      final paused = await rules.pause(entry.id);
      expect(paused.pausedAt, fixture.clock.millis);

      fixture.clock.advance(const Duration(hours: 1));
      expect((await rules.pause(entry.id)).pausedAt, paused.pausedAt);

      final resumed = await rules.resume(entry.id);
      expect(resumed.isPaused, isFalse);
      expect((await rules.resume(entry.id)).isPaused, isFalse);
    });

    test('watchAll re-emits on create, pause and soft delete', () async {
      final emissions = <List<RecurrenceRuleEntry>>[];
      final sub = rules.watchAll().listen(emissions.add);
      await pumpEventQueue();

      final entry = await rules.create(
        taskId: await newTask(),
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
      );
      await pumpEventQueue();
      await rules.pause(entry.id);
      await pumpEventQueue();
      await rules.delete(entry.id);
      await pumpEventQueue();
      await sub.cancel();

      expect(emissions.first, isEmpty);
      expect(emissions.any((e) => e.length == 1 && !e.single.isPaused), isTrue);
      expect(emissions.any((e) => e.length == 1 && e.single.isPaused), isTrue);
      expect(emissions.last, isEmpty);
    });

    test('operations on a deleted rule are refused', () async {
      final entry = await rules.create(
        taskId: await newTask(),
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
      );
      await rules.delete(entry.id);
      expect(() => rules.pause(entry.id), throwsStateError);
      expect(() => rules.resume(entry.id), throwsStateError);
      expect(await rules.find(entry.id), isNull);
    });
  });

  group('RecurrenceOverrideRepository', () {
    late String ruleId;
    final date = LocalDate(2026, 1, 12);

    setUp(() async {
      ruleId = (await rules.create(
        taskId: await newTask(),
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
      ))
          .id;
    });

    Future<int> rowCount() async => (await fixture.db
            .customSelect('SELECT COUNT(*) AS n FROM recurrence_overrides')
            .getSingle())
        .read<int>('n');

    test('upsert uses the deterministic uuidv5 id', () async {
      final row =
          await overrides.upsert(ruleId, date, status: TaskStatus.completed);
      expect(row.id, recurrenceOverrideId(ruleId, date).toString());
      expect(row.status, TaskStatus.completed);
    });

    test('upsert twice yields one row', () async {
      await overrides.upsert(ruleId, date, status: TaskStatus.completed);
      await overrides.upsert(ruleId, date, status: TaskStatus.completed);
      expect(await rowCount(), 1);
    });

    test('reschedule twice updates the same row', () async {
      final first = await overrides.upsert(ruleId, date,
          rescheduledTo: LocalDate(2026, 1, 14));
      fixture.clock.advance(const Duration(minutes: 1));
      final second = await overrides.upsert(ruleId, date,
          rescheduledTo: LocalDate(2026, 1, 15));

      expect(await rowCount(), 1);
      expect(second.id, first.id);
      expect(second.rescheduledTo, LocalDate(2026, 1, 15));
      expect(second.occurrenceDate, date, reason: 'identity stays scheduled');
      expect(second.hlc.compareTo(first.hlc), greaterThan(0));
    });

    test('stores priority and notes and maps to OccurrenceOverride', () async {
      await overrides.upsert(
        ruleId,
        date,
        priority: Priority.high,
        notes: 'bring umbrella',
        rescheduledTo: LocalDate(2026, 1, 13),
      );
      final list = await overrides.forRule(ruleId);
      expect(list, [
        OccurrenceOverride(
          scheduledDate: date,
          priority: Priority.high,
          notes: 'bring umbrella',
          rescheduledTo: LocalDate(2026, 1, 13),
        ),
      ]);
    });

    test('clear soft-deletes; clearing nothing returns false', () async {
      final row =
          await overrides.upsert(ruleId, date, status: TaskStatus.completed);
      expect(await overrides.clear(ruleId, date), isTrue);
      expect(await overrides.find(ruleId, date), isNull);
      expect(await overrides.forRule(ruleId), isEmpty);
      expect(await fixture.isLive('recurrence_overrides', row.id), isFalse);
      expect(await fixture.exists('recurrence_overrides', row.id), isTrue);
      expect(await overrides.clear(ruleId, date), isFalse);
    });

    test('clear then upsert revives the same id with deleted_at null',
        () async {
      final first =
          await overrides.upsert(ruleId, date, status: TaskStatus.completed);
      await overrides.clear(ruleId, date);
      expect(
          await fixture.read<int>(
              'recurrence_overrides', first.id, 'deleted_at'),
          isNotNull);

      fixture.clock.advance(const Duration(minutes: 1));
      final revived = await overrides.upsert(ruleId, date,
          rescheduledTo: LocalDate(2026, 1, 20));

      expect(revived.id, first.id);
      expect(revived.deletedAt, isNull);
      expect(revived.rescheduledTo, LocalDate(2026, 1, 20));
      expect(revived.status, isNull, reason: 'replaced, not merged');
      expect(await rowCount(), 1);
      expect(revived.hlc.compareTo(first.hlc), greaterThan(0));
    });

    test('undo/redo cycles are safe', () async {
      for (var i = 0; i < 4; i++) {
        await overrides.upsert(ruleId, date, status: TaskStatus.completed);
        expect(await overrides.clear(ruleId, date), isTrue);
      }
      await overrides.upsert(ruleId, date, status: TaskStatus.completed);
      expect(await rowCount(), 1);
      expect((await overrides.forRule(ruleId)).single.status,
          TaskStatus.completed);
    });

    test('refuses an override for a missing or deleted rule', () async {
      expect(() => overrides.upsert('nope', date), throwsStateError);
      await rules.delete(ruleId);
      expect(() => overrides.upsert(ruleId, date), throwsStateError);
    });

    test('watchForRule re-emits on clear', () async {
      final emissions = <int>[];
      final sub =
          overrides.watchForRule(ruleId).listen((l) => emissions.add(l.length));
      await pumpEventQueue();
      await overrides.upsert(ruleId, date, status: TaskStatus.completed);
      await pumpEventQueue();
      await overrides.clear(ruleId, date);
      await pumpEventQueue();
      await sub.cancel();
      expect(emissions, containsAllInOrder([0, 1, 0]));
    });

    group('modify', () {
      test('setStatus changes only the status of one occurrence', () async {
        await overrides.upsert(ruleId, date,
            rescheduledTo: LocalDate(2026, 1, 15), notes: 'keep');
        final row =
            await overrides.setStatus(ruleId, date, TaskStatus.completed);
        expect(row!.status, TaskStatus.completed);
        expect(row.rescheduledTo, LocalDate(2026, 1, 15));
        expect(row.notes, 'keep');
        expect(await rowCount(), 1);
      });

      test('complete then reschedule keeps status and notes', () async {
        await overrides.upsert(ruleId, date,
            status: TaskStatus.completed, notes: 'done early');
        final row = await overrides.modify(
          ruleId,
          date,
          (c) => c.copyWith(rescheduledTo: Value(LocalDate(2026, 1, 15))),
        );
        expect(row!.status, TaskStatus.completed);
        expect(row.notes, 'done early');
        expect(row.rescheduledTo, LocalDate(2026, 1, 15));
        expect(await rowCount(), 1);
      });

      test('reschedule then complete keeps rescheduledTo', () async {
        await overrides.modify(ruleId, date,
            (c) => c.copyWith(rescheduledTo: Value(LocalDate(2026, 1, 15))));
        final row = await overrides.modify(ruleId, date,
            (c) => c.copyWith(status: const Value(TaskStatus.completed)));
        expect(row!.rescheduledTo, LocalDate(2026, 1, 15));
        expect(row.status, TaskStatus.completed);
      });

      test('absent leaves a field alone, Value(null) clears it', () async {
        await overrides.upsert(ruleId, date,
            status: TaskStatus.completed,
            rescheduledTo: LocalDate(2026, 1, 15),
            notes: 'n');
        final row = await overrides.modify(
            ruleId, date, (c) => c.copyWith(rescheduledTo: const Value(null)));
        expect(row!.rescheduledTo, isNull);
        expect(row.status, TaskStatus.completed);
        expect(row.notes, 'n');
      });

      test('clearing the last field clears the override', () async {
        await overrides.upsert(ruleId, date, notes: 'n');
        final row = await overrides.modify(
            ruleId, date, (c) => c.copyWith(notes: const Value(null)));
        expect(row, isNull);
        expect(await overrides.find(ruleId, date), isNull);
      });

      test('modify on a tombstoned row revives it from a clean state',
          () async {
        final first = await overrides.upsert(ruleId, date,
            status: TaskStatus.completed, notes: 'old');
        await overrides.clear(ruleId, date);
        final row = await overrides.modify(ruleId, date,
            (c) => c.copyWith(rescheduledTo: Value(LocalDate(2026, 1, 20))));
        expect(row!.id, first.id);
        expect(row.deletedAt, isNull);
        expect(row.status, isNull);
        expect(row.notes, isNull);
        expect(row.rescheduledTo, LocalDate(2026, 1, 20));
        expect(await rowCount(), 1);
      });

      test('a throwing edit writes nothing', () async {
        await overrides.upsert(ruleId, date, status: TaskStatus.completed);
        final issued = fixture.sync.lastIssued;
        await expectLater(
          overrides.modify(ruleId, date, (c) => throw StateError('boom')),
          throwsStateError,
        );
        expect(fixture.sync.lastIssued, issued);
        expect(
            (await overrides.find(ruleId, date))!.status, TaskStatus.completed);
      });
    });

    test('overrides feed RecurrenceSchedule unchanged', () async {
      final entry = (await rules.find(ruleId))!;
      await overrides.upsert(ruleId, date, status: TaskStatus.completed);
      final schedule = RecurrenceSchedule(
        rule: entry.rule,
        defaultPriority: Priority.medium,
        overrides: await overrides.forRule(ruleId),
      );
      expect(schedule.resolve(date).status, TaskStatus.completed);
    });
  });

  group('task deletion', () {
    test('tombstones rule, overrides and reminders in one subtree', () async {
      final taskId = await newTask();
      final rule = await rules.create(
        taskId: taskId,
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
      );
      await overrides.upsert(rule.id, LocalDate(2026, 1, 3),
          status: TaskStatus.completed);
      await overrides.upsert(rule.id, LocalDate(2026, 1, 4),
          rescheduledTo: LocalDate(2026, 1, 6));
      await fixture.insert('reminders', {'task_id': taskId, 'mode': 'at_due'});

      final expected = await tombstones.subtreeCounts('tasks', taskId);
      expect(expected.byTable['recurrence_rules'], 1);
      expect(expected.byTable['recurrence_overrides'], 2);
      expect(expected.byTable['reminders'], 1);

      final actual = await tombstones.softDelete('tasks', taskId);
      expect(actual.byTable, expected.byTable);

      expect(await rules.forTask(taskId), isNull);
      expect(await overrides.forRule(rule.id), isEmpty);
      final hlcs = {
        for (final t in ['tasks', 'recurrence_rules'])
          await fixture.read<String>(t, t == 'tasks' ? taskId : rule.id, 'hlc'),
      };
      expect(hlcs, hasLength(1), reason: 'one causal reading for the subtree');
    });
  });
}
