/// What the weekly review derives from the week's data: task counts and their
/// change, habit consistency, focus minutes, mood and sleep, goals, and the
/// goal snapshot. Nothing is stored; each loader reads the repositories.
library;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/review/review_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

final _week = WeekRange.containing(testToday); // Mon Oct 26 .. Sun Nov 1

int _at(LocalDate d, [int hour = 12, int minute = 0, int second = 0]) =>
    DateTime(d.year, d.month, d.day, hour, minute, second)
        .millisecondsSinceEpoch;

FocusRecord _focus(LocalDate day, int minutes, {String id = 'f'}) =>
    FocusRecord(
      id: '$id-$day',
      kind: FocusPhase.work,
      taskId: null,
      taskTitle: null,
      startedAtMs: _at(day, 10),
      endedAtMs: _at(day, 10) + minutes * 60000,
      plannedSeconds: minutes * 60,
      actualSeconds: minutes * 60,
      completed: true,
      localDate: day,
    );

Future<AppHarness> _open(WidgetTester tester) =>
    pumpApp(tester, home: const SizedBox());

/// Runs [body] on the real event loop (the database needs it).
Future<T> _run<T>(AppHarness h, Future<T> Function() body) async =>
    (await h.tester.runAsync(body)) as T;

void main() {
  group('tasks', () {
    testWidgets('counts completions inside the week by their local day',
        (tester) async {
      final h = await _open(tester);
      final tasks = h.container.read(taskRepositoryProvider);
      final r = await _run(h, () async {
        Future<void> done(String title, int millis) async {
          final t = await tasks.create(title: title);
          await tasks.update(
            t.id,
            status: const Value(TaskStatus.completed),
            completedAt: Value(millis),
          );
        }

        await done('monday 00:00', _at(_week.start, 0));
        await done('sunday 23:59', _at(_week.end, 23, 59, 59));
        await done('before', _at(_week.start.addDays(-1), 23, 59, 59));
        await done('after', _at(_week.end.addDays(1), 0));
        await done('last week a', _at(_week.previous.start.addDays(2)));
        await done('last week b', _at(_week.previous.start.addDays(3)));
        await tasks.create(
            title: 'open, due Wed', dueDate: _week.start.addDays(2));
        await tasks.create(title: 'open, undated');
        return loadWeekTasks(tasks, _week);
      });
      expect(
        r.completed.map((t) => t.title),
        ['monday 00:00', 'sunday 23:59'],
      );
      expect(r.slipped.map((t) => t.title), ['open, due Wed']);
      expect(r.previousCompleted, 3, reason: '"before" is Sunday last week');
      expect(r.completedChange, -33);
      expect(r.isEmpty, isFalse);
      await h.dispose();
    });

    testWidgets('an empty week is empty and has no change', (tester) async {
      final h = await _open(tester);
      final r = await _run(h, () async {
        return loadWeekTasks(h.container.read(taskRepositoryProvider), _week);
      });
      expect(r.isEmpty, isTrue);
      expect(r.completedChange, isNull);
      await h.dispose();
    });

    testWidgets('carry candidates include what is overdue from earlier weeks',
        (tester) async {
      final h = await _open(tester);
      final tasks = h.container.read(taskRepositoryProvider);
      final rows = await _run(h, () async {
        await tasks.create(title: 'old', dueDate: _week.start.addDays(-20));
        await tasks.create(title: 'this week', scheduledDate: _week.end);
        await tasks.create(title: 'future', dueDate: _week.end.addDays(1));
        return loadCarryCandidates(tasks, _week);
      });
      expect(rows.map((t) => t.title), ['old', 'this week']);
      await h.dispose();
    });
  });

  group('habits', () {
    testWidgets('consistency counts eligible days and compares with last week',
        (tester) async {
      final h = await _open(tester);
      final habits = h.container.read(habitRepositoryProvider);
      final r = await _run(h, () async {
        final a = await habits.create(
          name: 'Read',
          startDate: _week.previous.start,
        );
        // Last week: all seven days. This week: Mon to Wed of Mon..Sat.
        for (final d in _week.previous.days) {
          await habits.complete(a.id, d);
        }
        for (final d in _week.days.take(3)) {
          await habits.complete(a.id, d);
        }
        final archived = await habits.create(
          name: 'Old',
          startDate: _week.previous.start,
        );
        await habits.archive(archived.id);
        return loadWeekHabits(habits, _week, testToday);
      });
      expect(r.habitCount, 1, reason: 'archived habits do not count');
      // Mon..Sat count (Sunday is today and not done), 3 of 6.
      expect(r.completed, 3);
      expect(r.eligible, 6);
      expect(r.rate, closeTo(0.5, 1e-9));
      expect(r.previousRate, 1.0);
      expect(r.change, -50);
      await h.dispose();
    });

    testWidgets('a skipped day is neither done nor missed', (tester) async {
      final h = await _open(tester);
      final habits = h.container.read(habitRepositoryProvider);
      final r = await _run(h, () async {
        final a = await habits.create(name: 'Run', startDate: _week.start);
        await habits.complete(a.id, _week.start);
        await habits.skip(a.id, _week.start.addDays(1));
        return loadWeekHabits(habits, _week, testToday);
      });
      expect(r.completed, 1);
      expect(r.eligible, 5, reason: 'six past days, one skipped');
      await h.dispose();
    });

    testWidgets('no habits means no rate, never zero', (tester) async {
      final h = await _open(tester);
      final r = await _run(h, () async {
        return loadWeekHabits(
          h.container.read(habitRepositoryProvider),
          _week,
          testToday,
        );
      });
      expect(r.habitCount, 0);
      expect(r.rate, isNull);
      expect(r.change, isNull);
      await h.dispose();
    });

    testWidgets('a habit that starts today has no eligible day yet',
        (tester) async {
      final h = await _open(tester);
      final habits = h.container.read(habitRepositoryProvider);
      final r = await _run(h, () async {
        await habits.create(name: 'New', startDate: testToday);
        return loadWeekHabits(habits, _week, testToday);
      });
      expect(r.habitCount, 1);
      expect(r.rate, isNull);
      await h.dispose();
    });
  });

  group('focus', () {
    testWidgets('sums work minutes; a week with none is not tracked',
        (tester) async {
      final h = await _open(tester);
      final focus = h.container.read(focusSessionRepositoryProvider);
      final none = await _run(h, () => loadWeekFocus(focus, _week));
      expect(none.minutes, isNull);
      expect(none.change, isNull);
      final r = await _run(h, () async {
        await focus.append(_focus(_week.start, 25, id: 'a'));
        await focus.append(_focus(_week.start.addDays(2), 35, id: 'b'));
        await focus.append(_focus(_week.previous.start, 30, id: 'c'));
        return loadWeekFocus(focus, _week);
      });
      expect(r.minutes, 60);
      expect(r.previousMinutes, 30);
      expect(r.change, 100);
      await h.dispose();
    });
  });

  group('mood and sleep', () {
    testWidgets('means, days logged, change, and a night across midnight',
        (tester) async {
      final h = await _open(tester);
      final moods = h.container.read(moodRepositoryProvider);
      final sleep = h.container.read(sleepRepositoryProvider);
      final r = await _run(h, () async {
        await moods.log(_week.start, 4);
        await moods.log(_week.start.addDays(1), 5);
        await moods.log(_week.start.addDays(2), 3);
        await moods.log(_week.previous.start, 2);
        await sleep.log(_week.start, bedtime: '23:30', wakeTime: '07:00');
        await sleep.log(
          _week.start.addDays(1),
          bedtime: '00:00',
          wakeTime: '06:00',
        );
        return loadWeekWellness(moods, sleep, _week);
      });
      expect(r.mood, closeTo(4, 1e-9));
      expect(r.moodDays, 3);
      expect(r.previousMood, 2);
      expect(r.moodChange, closeTo(2, 1e-9));
      expect(r.sleepNights, 2);
      expect(r.sleepMinutes, closeTo((450 + 360) / 2, 1e-9));
      expect(r.isEmpty, isFalse);
      await h.dispose();
    });

    testWidgets('nothing logged is empty, not zero', (tester) async {
      final h = await _open(tester);
      final r = await _run(h, () async {
        return loadWeekWellness(
          h.container.read(moodRepositoryProvider),
          h.container.read(sleepRepositoryProvider),
          _week,
        );
      });
      expect(r.isEmpty, isTrue);
      expect(r.mood, isNull);
      expect(r.moodChange, isNull);
      await h.dispose();
    });
  });

  group('goals', () {
    testWidgets('lists the quarter the week ends in, without abandoned goals',
        (tester) async {
      final h = await _open(tester);
      final goals = h.container.read(goalRepositoryProvider);
      final list = await _run(h, () async {
        final a = await goals.create(title: 'Ship', quarter: '2026-Q4');
        await goals.addKeyResult(a.id,
            title: 'Features', target: 4, current: 1);
        await goals.addKeyResult(a.id, title: 'Docs', target: 2, current: 2);
        await goals.create(title: 'Empty', quarter: '2026-Q4');
        final gone = await goals.create(title: 'Dropped', quarter: '2026-Q4');
        await goals.abandon(gone.id);
        await goals.create(title: 'Last quarter', quarter: '2026-Q3');
        return loadWeekGoals(goals, _week);
      });
      expect(list.map((g) => g.title), ['Ship', 'Empty']);
      expect(list[0].fraction, closeTo(0.625, 1e-9));
      expect(list[0].hasKeyResults, isTrue);
      expect(list[1].hasKeyResults, isFalse);
      await h.dispose();
    });

    test('the snapshot is plain data and reads back', () {
      final snap = goalsSnapshot(const [
        WeekGoal(
          id: 'g1',
          title: 'Ship',
          status: 'active',
          fraction: 0.625,
          hasKeyResults: true,
        ),
        WeekGoal(
          id: 'g2',
          title: 'Empty',
          status: 'active',
          fraction: 0,
          hasKeyResults: false,
        ),
      ]);
      expect(readGoalsSnapshot(snap), [
        (title: 'Ship', percent: 63),
        (title: 'Empty', percent: null),
      ]);
    });

    test('a malformed snapshot is read as nothing, not an error', () {
      expect(readGoalsSnapshot(null), isEmpty);
      expect(readGoalsSnapshot('x'), isEmpty);
      expect(
        readGoalsSnapshot([
          {'title': 3},
          'junk',
          {'title': 'ok'},
        ]),
        [(title: 'ok', percent: null)],
      );
    });
  });

  test('startOfDayMillis is local midnight', () {
    final d = LocalDate(2026, 11, 2);
    expect(
      DateTime.fromMillisecondsSinceEpoch(startOfDayMillis(d)),
      DateTime(2026, 11, 2),
    );
  });
}
