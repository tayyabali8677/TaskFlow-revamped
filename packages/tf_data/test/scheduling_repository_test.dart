/// Tests for the scheduling repository (P3-T03): time blocks are a task's
/// date, start minute and estimate, written through the same stamped path as
/// every other task edit.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TaskRepository tasks;
  late SchedulingRepository schedule;
  late RecurrenceRuleRepository rules;
  late RecurrenceOverrideRepository overrides;

  final mon = LocalDate(2026, 11, 2);
  final tue = LocalDate(2026, 11, 3);
  final wed = LocalDate(2026, 11, 4);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    final tombstones = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, tombstones);
    schedule = SchedulingRepository(db, fixture.sync);
    rules = RecurrenceRuleRepository(db, fixture.sync, tombstones);
    overrides = RecurrenceOverrideRepository(db, fixture.sync, tombstones);
  });

  tearDown(() => db.close());

  Future<String> hlcOf(String id) async =>
      (await fixture.read<String>('tasks', id, 'hlc'))!;

  group('writing a block', () {
    test('scheduleBlock sets date, start and estimate in one stamped write',
        () async {
      final t = await tasks.create(title: 'Write report');
      final before = await hlcOf(t.id);
      final change = await schedule.scheduleBlock(
        t.id,
        date: mon,
        startMinute: 9 * 60,
        estimateMinutes: 90,
      );
      final row = (await tasks.find(t.id))!;
      expect(row.scheduledDate, mon);
      expect(row.scheduledStartMinute, 540);
      expect(row.estimateMinutes, 90);
      expect((await hlcOf(t.id)).compareTo(before), greaterThan(0));
      expect(change.taskId, t.id);
      expect(change.before, const TaskSchedule());
      expect(
        change.after,
        TaskSchedule(date: mon, startMinute: 540, estimateMinutes: 90),
      );
      expect(change.hlc, await hlcOf(t.id));
    });

    test('without an estimate the existing one is kept', () async {
      final t = await tasks.create(title: 'T', estimateMinutes: 25);
      await schedule.scheduleBlock(t.id, date: mon, startMinute: 600);
      expect((await tasks.find(t.id))!.estimateMinutes, 25);
    });

    test('only the touched columns move their field clocks', () async {
      final t = await tasks.create(title: 'T', notes: 'n');
      Future<Map<String, String>> clocks() async => {
            for (final r in await db.customSelect(
              'SELECT column_name, hlc FROM sync_field_clock '
              "WHERE entity_table = 'tasks' AND row_id = ?",
              variables: [Variable<String>(t.id)],
            ).get())
              r.read<String>('column_name'): r.read<String>('hlc'),
          };
      final before = await clocks();
      await schedule.scheduleBlock(t.id, date: mon, startMinute: 600);
      final after = await clocks();
      final moved = {
        for (final k in after.keys)
          if (after[k] != before[k]) k,
      };
      expect(moved, {'scheduled_date', 'scheduled_start_minute'});
      expect(after['title'], before['title']);
    });

    test('a block may overlap another (the layout packs columns)', () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      await schedule.scheduleBlock(a.id,
          date: mon, startMinute: 600, estimateMinutes: 60);
      await schedule.scheduleBlock(b.id,
          date: mon, startMinute: 630, estimateMinutes: 60);
      final rows = await schedule.watchScheduledBetween(mon, mon).first;
      expect(rows.map((r) => r.title), ['A', 'B']);
    });

    test('moveBlock keeps the estimate; it needs an existing block', () async {
      final t = await tasks.create(title: 'T');
      await expectLater(
        schedule.moveBlock(t.id, date: tue, startMinute: 600),
        throwsStateError,
      );
      await schedule.scheduleBlock(t.id,
          date: mon, startMinute: 540, estimateMinutes: 45);
      final c = await schedule.moveBlock(t.id, date: tue, startMinute: 780);
      final row = (await tasks.find(t.id))!;
      expect(row.scheduledDate, tue);
      expect(row.scheduledStartMinute, 780);
      expect(row.estimateMinutes, 45);
      expect(c.before.date, mon);
      expect(c.after.date, tue);
    });

    test('resizeBlock edits only the estimate', () async {
      final t = await tasks.create(title: 'T');
      await schedule.scheduleBlock(t.id,
          date: mon, startMinute: 540, estimateMinutes: 45);
      final c = await schedule.resizeBlock(t.id, estimateMinutes: 120);
      final row = (await tasks.find(t.id))!;
      expect(row.estimateMinutes, 120);
      expect(row.scheduledStartMinute, 540);
      expect(row.scheduledDate, mon);
      expect(c.before.estimateMinutes, 45);
    });

    test('unschedule clears the block; keepDate leaves the day', () async {
      final a = await tasks.create(title: 'A');
      final b = await tasks.create(title: 'B');
      for (final t in [a, b]) {
        await schedule.scheduleBlock(t.id,
            date: mon, startMinute: 540, estimateMinutes: 30);
      }
      await schedule.unschedule(a.id);
      final ra = (await tasks.find(a.id))!;
      expect(ra.scheduledDate, isNull);
      expect(ra.scheduledStartMinute, isNull);
      expect(ra.estimateMinutes, 30, reason: 'the estimate is the task\'s');

      await schedule.unschedule(b.id, keepDate: true);
      final rb = (await tasks.find(b.id))!;
      expect(rb.scheduledDate, mon);
      expect(rb.scheduledStartMinute, isNull);
    });
  });

  group('a failed write leaves the previous values', () {
    test('invalid input throws before anything is written', () async {
      final t = await tasks.create(title: 'T');
      await schedule.scheduleBlock(t.id,
          date: mon, startMinute: 540, estimateMinutes: 30);
      final hlc = await hlcOf(t.id);
      for (final bad in [-1, 1440]) {
        await expectLater(
          schedule.scheduleBlock(t.id, date: tue, startMinute: bad),
          throwsArgumentError,
        );
        await expectLater(
          schedule.moveBlock(t.id, date: tue, startMinute: bad),
          throwsArgumentError,
        );
      }
      for (final bad in [0, -5, 1441]) {
        await expectLater(
          schedule.scheduleBlock(t.id,
              date: tue, startMinute: 600, estimateMinutes: bad),
          throwsArgumentError,
        );
        await expectLater(
          schedule.resizeBlock(t.id, estimateMinutes: bad),
          throwsArgumentError,
        );
      }
      final row = (await tasks.find(t.id))!;
      expect(row.scheduledDate, mon);
      expect(row.scheduledStartMinute, 540);
      expect(row.estimateMinutes, 30);
      expect(await hlcOf(t.id), hlc);
    });

    test('a database error mid-write rolls the row back', () async {
      final t = await tasks.create(title: 'T');
      await schedule.scheduleBlock(t.id, date: mon, startMinute: 540);
      final hlc = await hlcOf(t.id);
      // Make the UPDATE itself fail inside the transaction.
      await db.customStatement(
        'CREATE TRIGGER fail_schedule BEFORE UPDATE OF scheduled_date ON tasks '
        "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
      );
      await expectLater(
        schedule.scheduleBlock(t.id, date: wed, startMinute: 700),
        throwsA(anything),
      );
      await db.customStatement('DROP TRIGGER fail_schedule');
      final row = (await tasks.find(t.id))!;
      expect(row.scheduledDate, mon);
      expect(row.scheduledStartMinute, 540);
      expect(await hlcOf(t.id), hlc);
    });

    test('a missing or deleted task is a StateError and writes nothing',
        () async {
      await expectLater(
        schedule.scheduleBlock('nope', date: mon, startMinute: 1),
        throwsStateError,
      );
      final t = await tasks.create(title: 'T');
      await tasks.delete(t.id);
      await expectLater(
        schedule.scheduleBlock(t.id, date: mon, startMinute: 1),
        throwsStateError,
      );
      await expectLater(schedule.unschedule(t.id), throwsStateError);
      expect(
          await fixture.read<String>('tasks', t.id, 'scheduled_date'), isNull);
    });
  });

  group('undo', () {
    test('undo puts the previous block back when nothing changed since',
        () async {
      final t = await tasks.create(title: 'T');
      await schedule.scheduleBlock(t.id,
          date: mon, startMinute: 540, estimateMinutes: 30);
      final move = await schedule.moveBlock(t.id, date: tue, startMinute: 600);
      await schedule.undo(move);
      final row = (await tasks.find(t.id))!;
      expect(row.scheduledDate, mon);
      expect(row.scheduledStartMinute, 540);
      expect(row.estimateMinutes, 30);
      // The undo is a new stamped write, not a rewind of the clock.
      expect(await hlcOf(t.id), isNot(move.hlc));
    });

    test('undo of the first scheduling clears it again', () async {
      final t = await tasks.create(title: 'T');
      final c = await schedule.scheduleBlock(t.id, date: mon, startMinute: 1);
      await schedule.undo(c);
      final row = (await tasks.find(t.id))!;
      expect(row.scheduledDate, isNull);
      expect(row.scheduledStartMinute, isNull);
    });

    test('undo is refused when the task changed afterwards', () async {
      final t = await tasks.create(title: 'T');
      final c = await schedule.scheduleBlock(t.id, date: mon, startMinute: 1);
      await tasks.update(t.id, title: const Value('Renamed'));
      await expectLater(schedule.undo(c), throwsA(isA<ScheduleUndoRefused>()));
      final row = (await tasks.find(t.id))!;
      expect(row.scheduledDate, mon, reason: 'untouched');
      expect(row.title, 'Renamed');
    });

    test('undo is refused when the task was deleted since', () async {
      final t = await tasks.create(title: 'T');
      final c = await schedule.scheduleBlock(t.id, date: mon, startMinute: 1);
      await tasks.delete(t.id);
      await expectLater(schedule.undo(c), throwsA(isA<ScheduleUndoRefused>()));
    });

    test('an undo cannot be applied twice', () async {
      final t = await tasks.create(title: 'T');
      final c = await schedule.scheduleBlock(t.id, date: mon, startMinute: 1);
      await schedule.undo(c);
      await expectLater(schedule.undo(c), throwsA(isA<ScheduleUndoRefused>()));
    });
  });

  group('queries', () {
    test('watchScheduledBetween: inclusive window, live visible tasks only',
        () async {
      Future<TaskRow> block(String title, LocalDate d, int minute) async {
        final t = await tasks.create(title: title);
        await schedule.scheduleBlock(t.id, date: d, startMinute: minute);
        return t;
      }

      await block('mon late', mon, 15 * 60);
      await block('mon early', mon, 8 * 60);
      await block('wed', wed, 8 * 60);
      await block('outside', LocalDate(2026, 11, 9), 8 * 60);
      final gone = await block('deleted', tue, 600);
      await tasks.delete(gone.id);
      final archived = await block('archived', tue, 600);
      await tasks.update(archived.id, isArchived: const Value(true));
      final dayOnly = await tasks.create(title: 'all day');
      await schedule.scheduleBlock(dayOnly.id, date: tue, startMinute: 0);
      await schedule.unschedule(dayOnly.id, keepDate: true);
      await tasks.create(title: 'no date');

      final rows = await schedule.watchScheduledBetween(mon, wed).first;
      expect(rows.map((r) => r.title), [
        'mon early',
        'mon late',
        'all day', // tuesday, no start: all-day
        'wed',
      ]);
    });

    test('watchScheduledBetween re-emits when a block moves', () async {
      final t = await tasks.create(title: 'T');
      await schedule.scheduleBlock(t.id, date: mon, startMinute: 540);
      final seen = <List<String>>[];
      final sub = schedule
          .watchScheduledBetween(mon, mon)
          .listen((r) => seen.add([for (final x in r) x.title]));
      await pumpEventQueue();
      await schedule.moveBlock(t.id, date: tue, startMinute: 540);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.first, ['T']);
      expect(seen.last, isEmpty);
    });

    test('watchOnCalendarBetween: scheduled day, else due day, live only',
        () async {
      final timed = await tasks.create(title: 'timed', dueDate: wed);
      await schedule.scheduleBlock(timed.id, date: mon, startMinute: 540);
      await tasks.create(title: 'due only', dueDate: tue);
      await tasks.create(title: 'flagged', scheduledDate: wed);
      await tasks.create(title: 'outside', dueDate: LocalDate(2026, 11, 9));
      await tasks.create(title: 'no date');
      // Scheduled outside the window wins over a due date inside it.
      final moved = await tasks.create(title: 'moved', dueDate: tue);
      await schedule.scheduleBlock(moved.id,
          date: LocalDate(2026, 11, 20), startMinute: 600);
      final gone = await tasks.create(title: 'gone', dueDate: tue);
      await tasks.delete(gone.id);
      final done = await tasks.create(title: 'done', dueDate: tue);
      await tasks.setStatus(done.id, TaskStatus.completed);

      final rows = await schedule.watchOnCalendarBetween(mon, wed).first;
      expect(
        rows.map((r) => r.title).toSet(),
        {'timed', 'due only', 'flagged', 'done'},
      );
    });

    test('watchUnscheduledFor: due or flagged that day, no start, open',
        () async {
      final dueToday = await tasks.create(title: 'due', dueDate: mon);
      final flagged = await tasks.create(title: 'flagged', scheduledDate: mon);
      final timed = await tasks.create(title: 'timed', dueDate: mon);
      await schedule.scheduleBlock(timed.id, date: mon, startMinute: 540);
      final done = await tasks.create(title: 'done', dueDate: mon);
      await tasks.update(done.id, status: const Value(TaskStatus.completed));
      await tasks.create(title: 'other day', dueDate: tue);
      await tasks.create(title: 'no date');
      final tmpl = await tasks.create(title: 'template', dueDate: mon);
      await db.customStatement(
          'UPDATE tasks SET is_template = 1, hlc = ? WHERE id = ?',
          [fixture.sync.stamp().hlcSql, tmpl.id]);

      final rows = await schedule.watchUnscheduledFor(mon).first;
      expect(rows.map((r) => r.id).toSet(), {dueToday.id, flagged.id});
    });

    test('dayDensity counts open tasks per day with priority weights',
        () async {
      final a = await tasks.create(
          title: 'a', scheduledDate: mon, priority: Priority.veryHigh);
      await tasks.create(title: 'b', dueDate: mon, priority: Priority.low);
      await tasks.create(title: 'c', dueDate: wed, priority: Priority.medium);
      // Scheduled date wins over due date for the day a task counts on.
      await tasks.create(
          title: 'd',
          dueDate: mon,
          scheduledDate: tue,
          priority: Priority.veryLow);
      final closed = await tasks.create(title: 'e', scheduledDate: mon);
      await tasks.update(closed.id, status: const Value(TaskStatus.completed));
      await tasks.create(title: 'outside', dueDate: LocalDate(2026, 12, 1));
      expect(a.scheduledDate, mon);

      final d = await schedule.dayDensity(mon, wed);
      expect(d.keys.toSet(), {mon, tue, wed});
      expect(d[mon]!.count, 2);
      expect(
          d[mon]!.weightedPriority,
          DayDensity.weightOf(Priority.veryHigh) +
              DayDensity.weightOf(Priority.low));
      expect(d[tue]!.count, 1);
      expect(d[wed]!.count, 1);
      expect(d[wed]!.weightedPriority, DayDensity.weightOf(Priority.medium));
    });

    test('dayDensity includes recurring occurrences and honours overrides',
        () async {
      final rule = await rules.createWithTemplate(
        title: 'Standup',
        rule: RecurrenceRule(frequency: Frequency.daily, startDate: mon),
      );
      // Skip Tuesday, move Wednesday's to Thursday.
      await overrides.upsert(rule.id, tue, status: TaskStatus.cancelled);
      await overrides.upsert(rule.id, wed,
          rescheduledTo: LocalDate(2026, 11, 5));
      final d = await schedule.dayDensity(mon, LocalDate(2026, 11, 5));
      expect(d[mon]?.count, 1);
      expect(d[tue]?.count ?? 0, 0);
      expect(d[wed]?.count ?? 0, 0);
      expect(d[LocalDate(2026, 11, 5)]?.count, 2,
          reason: 'its own occurrence and the one moved onto it');
    });

    test('the template host itself is never counted', () async {
      final host = await tasks.create(title: 'Host', scheduledDate: mon);
      await rules.create(
        taskId: host.id,
        hostTask: true,
        rule: RecurrenceRule(frequency: Frequency.weekly, startDate: tue),
      );
      final d = await schedule.dayDensity(mon, mon);
      expect(d[mon]?.count ?? 0, 0);
    });
  });

  group('sync discipline', () {
    test('every write passes the stamp guard and is captured', () async {
      final t = await tasks.create(title: 'T');
      await schedule.scheduleBlock(t.id, date: mon, startMinute: 1);
      await schedule.moveBlock(t.id, date: tue, startMinute: 2);
      await schedule.resizeBlock(t.id, estimateMinutes: 10);
      await schedule.unschedule(t.id);
      final clock = await db.customSelect(
        "SELECT hlc FROM sync_field_clock WHERE entity_table = 'tasks' "
        "AND row_id = ? AND column_name = 'scheduled_start_minute'",
        variables: [Variable<String>(t.id)],
      ).getSingle();
      expect(clock.read<String>('hlc'), await hlcOf(t.id));
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('the repository never deletes: a deleted task keeps its block',
        () async {
      final t = await tasks.create(title: 'T');
      await schedule.scheduleBlock(t.id, date: mon, startMinute: 600);
      await tasks.delete(t.id);
      expect(await fixture.read<String>('tasks', t.id, 'scheduled_date'),
          '2026-11-02');
      expect(await fixture.read<int>('tasks', t.id, 'scheduled_start_minute'),
          600);
    });
  });
}
