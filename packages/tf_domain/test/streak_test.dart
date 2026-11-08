import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);

/// A Friday, used as "today" throughout so weekday schedules are exercised.
final today = d('2026-03-20');

Set<LocalDate> days(List<String> isos) => isos.map(d).toSet();

/// Consecutive days ending on [end], most recent first.
Set<LocalDate> run(int length, {LocalDate? end}) {
  final last = end ?? today;
  return {for (var i = 0; i < length; i++) last.addDays(-i)};
}

StreakCalculator daily({
  Set<LocalDate> completions = const {},
  Set<LocalDate> skips = const {},
  LocalDate? startedOn,
}) => StreakCalculator(
  schedule: const HabitSchedule.daily(),
  completions: completions,
  skips: skips,
  startedOn: startedOn,
);

void main() {
  group('the anchor rule', () {
    test('a run ending today counts', () {
      final result = daily(completions: run(5)).calculate(today: today);
      expect(result.current, 5);
    });

    test('a run ending yesterday still counts, because today is not over', () {
      // The old app special-cased this as "the streak must start today or
      // yesterday". Here it falls out of treating today as not-yet-missed.
      final result = daily(completions: run(5, end: today.addDays(-1)))
          .calculate(today: today);
      expect(result.current, 5);
    });

    test('a run ending two days ago is broken', () {
      final result = daily(completions: run(5, end: today.addDays(-2)))
          .calculate(today: today);
      expect(result.current, 0);
    });

    test('no completions at all is zero, not an error or a hang', () {
      final result = daily().calculate(today: today);
      expect(result.current, 0);
      expect(result.longest, 0);
      expect(result.lastCompleted, isNull);
    });

    test('a single completion today is a streak of one', () {
      expect(daily(completions: {today}).calculate(today: today).current, 1);
    });
  });

  group('gaps', () {
    test('a gap of one day breaks the streak with no shield', () {
      final completions = {
        today,
        today.addDays(-1),
        // -2 missing
        today.addDays(-3),
        today.addDays(-4),
      };
      expect(
        daily(completions: completions).calculate(today: today).current,
        2,
      );
    });

    test('a gap of two days breaks it just the same', () {
      final completions = {
        today,
        // -1 and -2 missing
        today.addDays(-3),
      };
      expect(
        daily(completions: completions).calculate(today: today).current,
        1,
      );
    });

    test('duplicate dates cannot inflate a streak', () {
      // A Set makes this structural. The old code deduplicated defensively
      // because nothing stopped two rows for the same day; the schema now
      // enforces UNIQUE(habit_id, date).
      final completions = {today, today, today.addDays(-1), today.addDays(-1)};
      expect(completions.length, 2);
      expect(
        daily(completions: completions).calculate(today: today).current,
        2,
      );
    });
  });

  group('shields', () {
    test('one shield covers a one-day gap', () {
      final completions = {
        today,
        today.addDays(-1),
        // -2 missing
        today.addDays(-3),
        today.addDays(-4),
      };
      final result = daily(completions: completions)
          .calculate(today: today, availableShields: 1);

      expect(result.current, 4, reason: 'the gap is bridged');
      expect(result.shieldsUsed, 1);
    });

    test('one shield does not cover a two-day gap', () {
      final completions = {
        today,
        // -1 and -2 missing
        today.addDays(-3),
      };
      final result = daily(completions: completions)
          .calculate(today: today, availableShields: 1);

      expect(result.current, 1, reason: 'the second missed day stops it');
      expect(result.shieldsUsed, 1, reason: 'the shield was still spent');
    });

    test('two shields do cover a two-day gap', () {
      final completions = {today, today.addDays(-3), today.addDays(-4)};
      final result = daily(completions: completions)
          .calculate(today: today, availableShields: 2);

      expect(result.current, 3);
      expect(result.shieldsUsed, 2);
    });

    test('shields are only spent when actually needed', () {
      final result = daily(completions: run(5))
          .calculate(today: today, availableShields: 3);
      expect(result.current, 5);
      expect(result.shieldsUsed, 0);
    });

    test('a negative shield count is rejected', () {
      expect(
        () =>
            daily(completions: run(3))
                .calculate(today: today, availableShields: -1),
        throwsArgumentError,
      );
    });

    test('shields never extend the longest streak', () {
      // Shields are a present-tense resource the user spends. They do not
      // retroactively rewrite history.
      final completions = {
        today,
        today.addDays(-1),
        today.addDays(-3),
        today.addDays(-4),
        today.addDays(-5),
      };
      final result = daily(completions: completions)
          .calculate(today: today, availableShields: 1);

      expect(result.current, 5, reason: 'the shield bridges the gap');
      expect(result.longest, 3, reason: 'history shows a best run of three');
    });
  });

  group('skips', () {
    test('a skip does not break the streak', () {
      final completions = {
        today,
        today.addDays(-1),
        today.addDays(-3),
        today.addDays(-4),
      };
      final result = daily(
        completions: completions,
        skips: {today.addDays(-2)},
      ).calculate(today: today);

      expect(result.current, 4);
      expect(result.shieldsUsed, 0, reason: 'a skip is free');
    });

    test('a skip does not count as a completion either', () {
      final result = daily(
        completions: {today, today.addDays(-2)},
        skips: {today.addDays(-1)},
      ).calculate(today: today);

      expect(result.current, 2, reason: 'two completions, the skip adds none');
    });

    test('several consecutive skips are all free', () {
      final completions = {today, today.addDays(-5)};
      final result = daily(
        completions: completions,
        skips: {
          today.addDays(-1),
          today.addDays(-2),
          today.addDays(-3),
          today.addDays(-4),
        },
      ).calculate(today: today);

      expect(result.current, 2);
      expect(result.shieldsUsed, 0);
    });

    test('a skip is honoured in the longest streak too', () {
      // A skip was a decision made at the time, unlike a shield.
      final completions = {
        today.addDays(-10),
        today.addDays(-9),
        today.addDays(-7),
        today.addDays(-6),
      };
      final result = daily(
        completions: completions,
        skips: {today.addDays(-8)},
      ).calculate(today: today);

      expect(result.longest, 4);
    });
  });

  group('scheduled habits', () {
    final monWedFri = HabitSchedule.onWeekdays(const {1, 3, 5});

    StreakCalculator mwf({
      Set<LocalDate> completions = const {},
      Set<LocalDate> skips = const {},
    }) => StreakCalculator(
      schedule: monWedFri,
      completions: completions,
      skips: skips,
    );

    test('a day that is not scheduled is not a miss', () {
      // The rule this generalises. A Mon/Wed/Fri habit has not failed on
      // Tuesday, and the old "today or yesterday" rule could not express that.
      final completions = days([
        '2026-03-20', // Fri
        '2026-03-18', // Wed
        '2026-03-16', // Mon
      ]);
      expect(mwf(completions: completions).calculate(today: today).current, 3);
    });

    test('stays alive on a non-scheduled day', () {
      // Sunday. The last scheduled day was Friday, and it was done.
      final sunday = d('2026-03-22');
      expect(sunday.weekday, 7);

      final completions = days(['2026-03-20', '2026-03-18', '2026-03-16']);
      final result = mwf(completions: completions).calculate(today: sunday);

      expect(result.current, 3);
      expect(result.isDueToday, isFalse);
      expect(result.isAtRisk, isFalse, reason: 'nothing is due today');
    });

    test('a missed scheduled day breaks it', () {
      final completions = days([
        '2026-03-20', // Fri
        // Wed 18th missed
        '2026-03-16', // Mon
      ]);
      expect(mwf(completions: completions).calculate(today: today).current, 1);
    });

    test('a completion on an unscheduled day does not extend the streak', () {
      final completions = days([
        '2026-03-20', // Fri, scheduled
        '2026-03-19', // Thu, not scheduled
        // Wed 18th missed
      ]);
      expect(mwf(completions: completions).calculate(today: today).current, 1);
    });

    test('weekends-only habits work', () {
      final weekends = StreakCalculator(
        schedule: HabitSchedule.onWeekdays(const {6, 7}),
        completions: days(['2026-03-15', '2026-03-14', '2026-03-08']),
      );
      // Sunday 15th and Saturday 14th are consecutive scheduled days; the
      // previous scheduled day is Sunday 8th, which is also done.
      final result = weekends.calculate(today: d('2026-03-15'));
      expect(result.current, 3);
    });

    test('a weekday habit is not broken by the weekend', () {
      final weekdaysOnly = StreakCalculator(
        schedule: HabitSchedule.weekdaysOnly(),
        completions: days([
          '2026-03-20', // Fri
          '2026-03-19',
          '2026-03-18',
          '2026-03-17',
          '2026-03-16', // Mon
          '2026-03-13', // the previous Friday
        ]),
      );
      expect(weekdaysOnly.calculate(today: today).current, 6);
    });
  });

  group('start date', () {
    test('days before the habit existed are not misses', () {
      // A habit created on Wednesday should not be retroactively guilty
      // about Monday.
      final startedOn = today.addDays(-2);
      final result = daily(
        completions: {today, today.addDays(-1), startedOn},
        startedOn: startedOn,
      ).calculate(today: today);

      expect(result.current, 3);
    });

    test('a brand new habit completed today has a streak of one', () {
      final result = daily(
        completions: {today},
        startedOn: today,
      ).calculate(today: today);
      expect(result.current, 1);
      expect(result.isPersonalBest, isTrue);
    });
  });

  group('status flags', () {
    test('reports whether it is due and done today', () {
      final done = daily(completions: {today}).calculate(today: today);
      expect(done.isDueToday, isTrue);
      expect(done.isCompletedToday, isTrue);
      expect(done.isAtRisk, isFalse);

      final notDone = daily(completions: {today.addDays(-1)})
          .calculate(today: today);
      expect(notDone.isDueToday, isTrue);
      expect(notDone.isCompletedToday, isFalse);
      expect(notDone.isAtRisk, isTrue, reason: 'a live streak is exposed');
    });

    test('is not at risk without a streak to lose', () {
      final result = daily().calculate(today: today);
      expect(result.isAtRisk, isFalse);
      expect(result.hasStreak, isFalse);
    });

    test('tracks the most recent completion', () {
      final result = daily(
        completions: {today.addDays(-5), today.addDays(-2), today.addDays(-9)},
      ).calculate(today: today);
      expect(result.lastCompleted, today.addDays(-2));
    });

    test('recognises a personal best', () {
      final current = daily(completions: run(4)).calculate(today: today);
      expect(current.isPersonalBest, isTrue);

      final beaten = daily(
        completions: {
          ...run(2),
          ...run(6, end: today.addDays(-10)),
        },
      ).calculate(today: today);
      expect(beaten.current, 2);
      expect(beaten.longest, 6);
      expect(beaten.isPersonalBest, isFalse);
    });
  });

  group('longest streak', () {
    test('finds the best run in history, not the current one', () {
      final completions = {
        ...run(3),
        ...run(7, end: today.addDays(-10)),
        ...run(2, end: today.addDays(-30)),
      };
      final result = daily(completions: completions).calculate(today: today);

      expect(result.current, 3);
      expect(result.longest, 7);
    });

    test('equals the current streak when it is the only run', () {
      final result = daily(completions: run(5)).calculate(today: today);
      expect(result.current, 5);
      expect(result.longest, 5);
    });

    test('an unfinished today does not cut the run short', () {
      final result = daily(completions: run(4, end: today.addDays(-1)))
          .calculate(today: today);
      expect(result.current, 4);
      expect(result.longest, 4);
    });
  });

  group('completion rate', () {
    test('is completions over scheduled days', () {
      final calc = daily(
        completions: {today, today.addDays(-1), today.addDays(-3)},
      );
      // A seven-day window, three done.
      expect(
        calc.completionRate(today.addDays(-6), today),
        closeTo(3 / 7, 1e-9),
      );
    });

    test('counts only scheduled days for a scheduled habit', () {
      final calc = StreakCalculator(
        schedule: HabitSchedule.onWeekdays(const {1, 3, 5}),
        completions: days(['2026-03-20', '2026-03-18', '2026-03-16']),
      );
      // Mon 16 to Fri 20 holds exactly three scheduled days, all done.
      expect(calc.completionRate(d('2026-03-16'), d('2026-03-20')), 1.0);
    });

    test('skipped days leave the denominator', () {
      // A deliberate pause should not read as a failure.
      final calc = daily(
        completions: {today, today.addDays(-1)},
        skips: {today.addDays(-2)},
      );
      expect(calc.completionRate(today.addDays(-2), today), 1.0);
    });

    test('is zero when nothing was scheduled', () {
      final calc = StreakCalculator(
        schedule: HabitSchedule.onWeekdays(const {6, 7}),
        completions: const {},
      );
      // Mon to Wed contains no weekend day.
      expect(calc.completionRate(d('2026-03-16'), d('2026-03-18')), 0);
    });

    test('excludes days before the habit started', () {
      final startedOn = today.addDays(-2);
      final calc = daily(
        completions: {today, today.addDays(-1), startedOn},
        startedOn: startedOn,
      );
      expect(calc.completionRate(today.addDays(-10), today), 1.0);
    });
  });

  group('missed days', () {
    test('lists scheduled days that were neither done nor skipped', () {
      final calc = daily(
        completions: {today, today.addDays(-3)},
        skips: {today.addDays(-1)},
      );
      final missed = calc.missedBetween(today.addDays(-3), today);

      expect(missed.map((m) => m.toString()), [today.addDays(-2).toString()]);
    });

    test('is empty for a perfect window', () {
      expect(
        daily(completions: run(7)).missedBetween(today.addDays(-6), today),
        isEmpty,
      );
    });
  });

  group('HabitSchedule', () {
    test('daily is scheduled every day', () {
      const schedule = HabitSchedule.daily();
      for (var i = 0; i < 14; i++) {
        expect(schedule.isScheduledOn(today.addDays(i)), isTrue);
      }
      expect(schedule.timesPerWeek, 7);
    });

    test('rejects an empty weekday set', () {
      expect(() => HabitSchedule.onWeekdays(const {}), throwsArgumentError);
    });

    test('rejects weekday numbers outside ISO range', () {
      // The old app used 0 for Sunday. The domain is ISO throughout, and the
      // conversion belongs at the database boundary.
      expect(() => HabitSchedule.onWeekdays(const {0}), throwsArgumentError);
      expect(() => HabitSchedule.onWeekdays(const {8}), throwsArgumentError);
    });

    test('finds the previous and next scheduled day', () {
      final mwf = HabitSchedule.onWeekdays(const {1, 3, 5});
      // Saturday 21st: the last scheduled day was Friday 20th.
      expect(mwf.scheduledOnOrBefore(d('2026-03-21')), d('2026-03-20'));
      // Next after Friday is Monday.
      expect(mwf.scheduledAfter(d('2026-03-20')), d('2026-03-23'));
    });

    test('scheduledOnOrBefore returns the day itself when scheduled', () {
      final mwf = HabitSchedule.onWeekdays(const {1, 3, 5});
      expect(mwf.scheduledOnOrBefore(today), today);
    });

    test('lists scheduled days in a range', () {
      final mwf = HabitSchedule.onWeekdays(const {1, 3, 5});
      final week = mwf.scheduledBetween(d('2026-03-16'), d('2026-03-22'));
      expect(week.map((x) => x.toString()), [
        '2026-03-16',
        '2026-03-18',
        '2026-03-20',
      ]);
    });

    test('an inverted range is empty', () {
      expect(
        const HabitSchedule.daily().scheduledBetween(
          d('2026-03-20'),
          d('2026-03-10'),
        ),
        isEmpty,
      );
    });

    test('describes itself in plain language', () {
      expect(const HabitSchedule.daily().describe(), 'Every day');
      expect(HabitSchedule.weekdaysOnly().describe(), 'Every weekday');
      expect(HabitSchedule.onWeekdays(const {6, 7}).describe(), 'Weekends');
      expect(
        HabitSchedule.onWeekdays(const {1, 3, 5}).describe(),
        'Mon, Wed, Fri',
      );
      expect(
        HabitSchedule.onWeekdays(const {1, 2, 3, 4, 5, 6, 7}).describe(),
        'Every day',
      );
    });

    test('compares by value regardless of set order', () {
      expect(
        HabitSchedule.onWeekdays(const {1, 3, 5}),
        HabitSchedule.onWeekdays(const {5, 3, 1}),
      );
      expect(
        HabitSchedule.onWeekdays(const {1, 3, 5}).hashCode,
        HabitSchedule.onWeekdays(const {5, 3, 1}).hashCode,
      );
      expect(
        HabitSchedule.onWeekdays(const {1, 3, 5}),
        isNot(HabitSchedule.onWeekdays(const {1, 3})),
      );
    });
  });

  group('performance', () {
    test('a long history does not crawl', () {
      // Ten years of daily completions. The walk is bounded by the earliest
      // completion, not by an arbitrary scan.
      final completions = {for (var i = 0; i < 3650; i++) today.addDays(-i)};
      final stopwatch = Stopwatch()..start();
      final result = daily(completions: completions).calculate(today: today);
      stopwatch.stop();

      expect(result.current, 3650);
      expect(result.longest, 3650);
      expect(stopwatch.elapsedMilliseconds, lessThan(500));
    });

    test('an empty history terminates immediately', () {
      final stopwatch = Stopwatch()..start();
      final result = daily().calculate(today: today);
      stopwatch.stop();

      expect(result.current, 0);
      expect(stopwatch.elapsedMilliseconds, lessThan(500));
    });
  });
}
