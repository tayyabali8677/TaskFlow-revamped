import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);

/// A Friday.
final today = d('2026-03-20');

Set<LocalDate> days(List<String> isos) => isos.map(d).toSet();

HabitHistory daily({
  Set<LocalDate> completions = const {},
  Set<LocalDate> skips = const {},
  LocalDate? startedOn,
}) => HabitHistory(
  schedule: const HabitSchedule.daily(),
  completions: completions,
  skips: skips,
  startedOn: startedOn,
);

HabitHistory mwf({
  Set<LocalDate> completions = const {},
  Set<LocalDate> skips = const {},
  LocalDate? startedOn,
}) => HabitHistory(
  schedule: HabitSchedule.onWeekdays(const {1, 3, 5}),
  completions: completions,
  skips: skips,
  startedOn: startedOn,
);

void main() {
  group('day state', () {
    final h = mwf(
      completions: days(['2026-03-16', '2026-03-17']),
      skips: days(['2026-03-18']),
    );

    test('done wins, including on an unscheduled day', () {
      expect(h.stateOn(d('2026-03-16'), today), HabitDayState.done);
      expect(h.stateOn(d('2026-03-17'), today), HabitDayState.done);
    });

    test('skipped, missed, notScheduled and future', () {
      expect(h.stateOn(d('2026-03-18'), today), HabitDayState.skipped);
      expect(h.stateOn(d('2026-03-13'), today), HabitDayState.missed);
      expect(h.stateOn(d('2026-03-14'), today), HabitDayState.notScheduled);
      expect(h.stateOn(d('2026-03-23'), today), HabitDayState.future);
    });

    test('today not yet done is future, not missed', () {
      expect(h.stateOn(today, today), HabitDayState.future);
    });

    test('days before the start date are not scheduled', () {
      final started = daily(startedOn: d('2026-03-18'));
      expect(
        started.stateOn(d('2026-03-17'), today),
        HabitDayState.notScheduled,
      );
      expect(started.stateOn(d('2026-03-18'), today), HabitDayState.missed);
    });

    test('a skip on an unscheduled day is ignored', () {
      final x = mwf(skips: days(['2026-03-17']));
      expect(x.stateOn(d('2026-03-17'), today), HabitDayState.notScheduled);
      expect(x.totalSkips, 0);
    });
  });

  group('heatmap and strip', () {
    test('year heatmap has one cell per day, 365 or 366', () {
      expect(daily().yearHeatmap(2026, today), hasLength(365));
      expect(daily().yearHeatmap(2028, today), hasLength(366));
      expect(daily().yearHeatmap(2024, today).last.date, d('2024-12-31'));
    });

    test('leap day is a cell in a leap year only', () {
      final cells = daily().yearHeatmap(2028, today).map((c) => c.date);
      expect(cells, contains(d('2028-02-29')));
      final common = daily().yearHeatmap(2026, today).map((c) => c.date);
      expect(common, contains(d('2026-03-01')));
      expect(common.where((x) => x.month == 2), hasLength(28));
    });

    test('week strip ends on today and is oldest first', () {
      final strip = daily(completions: days(['2026-03-20'])).weekStrip(today);
      expect(strip, hasLength(7));
      expect(strip.first.date, d('2026-03-14'));
      expect(strip.last, HabitDayCell(today, HabitDayState.done));
      expect(daily().weekStrip(today, days: 30), hasLength(30));
      expect(() => daily().weekStrip(today, days: 0), throwsArgumentError);
    });
  });

  group('period stats', () {
    test('counts completed over eligible days', () {
      final h = daily(completions: days(['2026-03-16', '2026-03-17']));
      final s = h.periodStats(d('2026-03-16'), d('2026-03-19'), today);
      expect((s.completed, s.eligible, s.skipped), (2, 4, 0));
      expect(s.rate, 0.5);
    });

    test('skipped days leave the denominator and are counted separately', () {
      final h = daily(
        completions: days(['2026-03-16']),
        skips: days(['2026-03-17', '2026-03-18']),
      );
      final s = h.periodStats(d('2026-03-16'), d('2026-03-19'), today);
      expect((s.completed, s.eligible, s.skipped), (1, 2, 2));
    });

    test('a skip never penalises: all-skipped window has no data', () {
      final h = daily(skips: days(['2026-03-16', '2026-03-17']));
      final s = h.periodStats(d('2026-03-16'), d('2026-03-17'), today);
      expect(s.hasData, isFalse);
      expect(s.rate, 0);
    });

    test('today not yet done is not eligible; today done is', () {
      final open = daily().periodStats(today, today, today);
      expect(open.eligible, 0);
      final done = daily(completions: {today}).periodStats(today, today, today);
      expect((done.completed, done.eligible), (1, 1));
    });

    test('a completion on an unscheduled day does not inflate the rate', () {
      final h = mwf(completions: days(['2026-03-16', '2026-03-17']));
      final s = h.periodStats(d('2026-03-16'), d('2026-03-19'), today);
      // Mon done, Wed missed; Tue completion is real but not scheduled.
      expect((s.completed, s.eligible), (1, 2));
      expect(h.totalCompletions, 2);
    });

    test('a habit started mid-week is not guilty about earlier days', () {
      final h = daily(startedOn: d('2026-03-18'));
      final s = h.periodStats(d('2026-03-16'), d('2026-03-20'), today);
      expect(s.eligible, 2); // Wed, Thu missed; Fri is today
    });

    test('weekdays-only schedule ignores the weekend', () {
      final h = HabitHistory(
        schedule: HabitSchedule.weekdaysOnly(),
        completions: days(['2026-03-09', '2026-03-10', '2026-03-11']),
      );
      final s = h.periodStats(d('2026-03-09'), d('2026-03-15'), today);
      expect((s.completed, s.eligible), (3, 5));
    });
  });

  group('weekly and monthly rates', () {
    test('weeks start on Monday and the last one contains today', () {
      final weeks = daily().weeklyRates(today, weeks: 3);
      expect(weeks, hasLength(3));
      expect(weeks.last.start, d('2026-03-16'));
      expect(weeks.last.end, d('2026-03-22'));
      expect(weeks.first.start, d('2026-03-02'));
    });

    test('Sunday-start weeks shift the boundary', () {
      final weeks = daily().weeklyRates(
        today,
        weeks: 1,
        weekStart: WeekStart.sunday,
      );
      expect(weeks.single.start, d('2026-03-15'));
      expect(weeks.single.end, d('2026-03-21'));
    });

    test('Sunday belongs to the week that started the Monday before', () {
      final sunday = d('2026-03-22');
      final w = daily(completions: {sunday}).weeklyRates(sunday, weeks: 1);
      expect(w.single.start, d('2026-03-16'));
      expect(w.single.completed, 1);
    });

    test('current week counts only days that are over', () {
      final w = daily(completions: days(['2026-03-16', '2026-03-17']))
          .weeklyRates(today, weeks: 1)
          .single;
      expect((w.completed, w.eligible), (2, 4)); // Mon..Thu over, Fri open
    });

    test('months cover the whole calendar month, leap February included', () {
      final now = d('2028-03-10');
      final months = daily().monthlyRates(now, months: 2);
      expect(months.first.start, d('2028-02-01'));
      expect(months.first.end, d('2028-02-29'));
      expect(months.first.eligible, 29);
      expect(months.last.start, d('2028-03-01'));
      expect(months.last.eligible, 9);
    });

    test('month ends: 31 January to a short February', () {
      final months = daily().monthlyRates(d('2026-02-28'), months: 2);
      expect(months.first.end, d('2026-01-31'));
      expect(months.last.end, d('2026-02-28'));
    });

    test('year boundary', () {
      final months = daily().monthlyRates(d('2026-01-05'), months: 2);
      expect(months.first.start, d('2025-12-01'));
    });

    test('rejects non-positive counts', () {
      expect(() => daily().weeklyRates(today, weeks: 0), throwsArgumentError);
      expect(() => daily().monthlyRates(today, months: 0), throwsArgumentError);
    });
  });

  group('best weekday', () {
    test('null when nothing was ever done', () {
      expect(daily().bestWeekday(today), isNull);
    });

    test('picks the weekday with the best rate', () {
      final h = daily(
        startedOn: d('2026-03-02'),
        completions: days([
          '2026-03-02',
          '2026-03-09',
          '2026-03-16',
          '2026-03-03',
        ]),
      );
      final best = h.bestWeekday(today)!;
      expect(best.weekday, 1);
      expect((best.completed, best.eligible), (3, 3));
    });

    test('ties on rate go to more completions, then the earlier weekday', () {
      final h = daily(
        startedOn: d('2026-03-16'),
        completions: days(['2026-03-16', '2026-03-17']),
      );
      expect(h.bestWeekday(d('2026-03-18'))!.weekday, 1);
      final g = daily(
        startedOn: d('2026-03-09'),
        completions: days(['2026-03-16', '2026-03-10', '2026-03-17']),
      );
      expect(g.bestWeekday(d('2026-03-18'))!.weekday, 2);
    });

    test('skipped days are not held against a weekday', () {
      final h = daily(
        startedOn: d('2026-03-09'),
        completions: days(['2026-03-16']),
        skips: days(['2026-03-09']),
      );
      final best = h.bestWeekday(d('2026-03-17'))!;
      expect((best.weekday, best.completed, best.eligible), (1, 1, 1));
    });
  });

  group('isAtRisk', () {
    final streak = days(['2026-03-18', '2026-03-19']);

    LocalMoment at(int hour) => LocalMoment(today, hour * 60);

    test('due, undone, with a streak, after the reminder time', () {
      expect(
        daily(completions: streak).isAtRisk(at(20), reminderMinute: 19 * 60),
        isTrue,
      );
    });

    test('before the reminder time it is not yet at risk', () {
      expect(
        daily(completions: streak).isAtRisk(at(9), reminderMinute: 19 * 60),
        isFalse,
      );
    });

    test('no reminder time means at risk all day', () {
      expect(daily(completions: streak).isAtRisk(at(0)), isTrue);
    });

    test('done or skipped today is safe', () {
      expect(daily(completions: {...streak, today}).isAtRisk(at(22)), isFalse);
      expect(
        daily(completions: streak, skips: {today}).isAtRisk(at(22)),
        isFalse,
      );
    });

    test('no streak, or not due today, means nothing to lose', () {
      expect(daily().isAtRisk(at(22)), isFalse);
      final saturday = LocalMoment(d('2026-03-21'), 22 * 60);
      expect(
        HabitHistory(
          schedule: HabitSchedule.weekdaysOnly(),
          completions: days(['2026-03-19', '2026-03-20']),
        ).isAtRisk(saturday),
        isFalse,
      );
    });

    test('rejects an out-of-range reminder minute', () {
      expect(
        () => daily().isAtRisk(at(1), reminderMinute: 1440),
        throwsArgumentError,
      );
    });
  });

  group('challenge progress', () {
    final challenge = HabitChallenge(
      startDate: d('2026-03-16'),
      endDate: d('2026-03-22'),
      targetDays: 7,
    );

    test('active with days remaining counting today', () {
      final p = ChallengeProgress.of(
        daily(completions: days(['2026-03-16', '2026-03-17', '2026-03-18'])),
        challenge,
        d('2026-03-19'),
      );
      expect(p.status, ChallengeStatus.active);
      expect((p.completed, p.remaining, p.daysRemaining), (3, 4, 4));
    });

    test('a missed scheduled day fails it', () {
      final p = ChallengeProgress.of(
        daily(completions: days(['2026-03-16', '2026-03-18'])),
        challenge,
        d('2026-03-19'),
      );
      expect(p.status, ChallengeStatus.failed);
      expect(p.missedDays, [d('2026-03-17')]);
    });

    test('a skipped day does not fail it', () {
      final p = ChallengeProgress.of(
        daily(
          completions: days(['2026-03-16', '2026-03-18']),
          skips: days(['2026-03-17']),
        ),
        challenge,
        d('2026-03-19'),
      );
      expect(p.status, ChallengeStatus.active);
    });

    test('unscheduled days inside the window are not misses', () {
      final c = HabitChallenge(
        startDate: d('2026-03-16'),
        endDate: d('2026-03-20'),
        targetDays: 3,
      );
      final p = ChallengeProgress.of(
        mwf(completions: days(['2026-03-16', '2026-03-18'])),
        c,
        d('2026-03-20'),
      );
      expect(p.status, ChallengeStatus.active);
      expect(p.missedDays, isEmpty);
    });

    test('completed on reaching the target; later gaps do not undo it', () {
      final c = HabitChallenge(
        startDate: d('2026-03-16'),
        endDate: d('2026-03-22'),
        targetDays: 3,
      );
      final p = ChallengeProgress.of(
        daily(completions: days(['2026-03-16', '2026-03-17', '2026-03-18'])),
        c,
        d('2026-03-21'),
      );
      expect(p.status, ChallengeStatus.completed);
      expect(p.remaining, 0);
    });

    test('a miss before the target was reached still fails it', () {
      final c = HabitChallenge(
        startDate: d('2026-03-16'),
        endDate: d('2026-03-22'),
        targetDays: 3,
      );
      final p = ChallengeProgress.of(
        daily(completions: days(['2026-03-16', '2026-03-18', '2026-03-19'])),
        c,
        d('2026-03-20'),
      );
      expect(p.status, ChallengeStatus.failed);
    });

    test('ending short of the target fails even when skips cover the gap', () {
      final p = ChallengeProgress.of(
        daily(
          completions: days(['2026-03-16']),
          skips: days([
            '2026-03-17',
            '2026-03-18',
            '2026-03-19',
            '2026-03-20',
            '2026-03-21',
            '2026-03-22',
          ]),
        ),
        challenge,
        d('2026-03-23'),
      );
      expect(p.status, ChallengeStatus.failed);
      expect(p.daysRemaining, 0);
    });

    test('not yet started: active, full window remaining', () {
      final p = ChallengeProgress.of(daily(), challenge, d('2026-03-10'));
      expect(p.status, ChallengeStatus.active);
      expect(p.daysRemaining, 7);
    });

    test('on the last day with target met is completed', () {
      final p = ChallengeProgress.of(
        daily(completions: {for (var i = 16; i <= 22; i++) d('2026-03-$i')}),
        challenge,
        d('2026-03-22'),
      );
      expect(p.status, ChallengeStatus.completed);
    });

    test('validates the challenge', () {
      expect(
        () => HabitChallenge(
          startDate: d('2026-03-02'),
          endDate: d('2026-03-01'),
          targetDays: 1,
        ),
        throwsArgumentError,
      );
      expect(
        () => HabitChallenge(
          startDate: d('2026-03-01'),
          endDate: d('2026-03-02'),
          targetDays: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('stack cycles', () {
    test('no cycle in a chain', () {
      expect(findStackCycle({'b': 'a', 'c': 'b'}), isNull);
      expect(findStackCycle({}), isNull);
    });

    test('finds a two-cycle and a self-cycle', () {
      expect(findStackCycle({'a': 'b', 'b': 'a'})!.toSet(), {'a', 'b'});
      expect(findStackCycle({'a': 'a'}), ['a']);
    });

    test('finds a cycle hanging off a tail', () {
      final cycle = findStackCycle({'x': 'a', 'a': 'b', 'b': 'c', 'c': 'a'})!;
      expect(cycle.toSet(), {'a', 'b', 'c'});
    });

    test('wouldCreateStackCycle', () {
      final stacks = {'b': 'a', 'c': 'b'};
      expect(wouldCreateStackCycle(stacks, habitId: 'a', afterId: 'c'), isTrue);
      expect(wouldCreateStackCycle(stacks, habitId: 'a', afterId: 'a'), isTrue);
      expect(
        wouldCreateStackCycle(stacks, habitId: 'd', afterId: 'c'),
        isFalse,
      );
      expect(
        wouldCreateStackCycle(stacks, habitId: 'c', afterId: 'a'),
        isFalse,
      );
    });
  });

  group('invariants over seeded random histories', () {
    for (var seed = 0; seed < 40; seed++) {
      test('seed $seed', () {
        final rng = Random(seed);
        final schedule = rng.nextBool()
            ? const HabitSchedule.daily()
            : HabitSchedule.onWeekdays({
                for (var w = 1; w <= 7; w++)
                  if (rng.nextInt(3) == 0) w,
                1 + rng.nextInt(7),
              });
        final start = d('2026-01-01').addDays(rng.nextInt(60));
        final now = d('2026-03-20').addDays(rng.nextInt(30));
        final completions = <LocalDate>{};
        final skips = <LocalDate>{};
        for (var i = 0; i < 120; i++) {
          final day = start.addDays(i - 5);
          final roll = rng.nextInt(10);
          if (roll < 5) {
            completions.add(day);
          } else if (roll < 6) {
            skips.add(day);
          }
        }
        final h = HabitHistory(
          schedule: schedule,
          completions: completions,
          skips: skips,
          startedOn: start,
        );

        final stats = h.periodStats(start, now, now);
        expect(stats.completed, lessThanOrEqualTo(stats.eligible));
        expect(stats.rate, inInclusiveRange(0, 1));

        // Heatmap tallies agree with periodStats.
        final cells = [
          for (var y = start.year; y <= now.year; y++) ...h.yearHeatmap(y, now),
        ].where((c) => c.date >= start && c.date <= now).toList();
        final missed = cells
            .where((c) => c.state == HabitDayState.missed)
            .length;
        final doneScheduled = cells
            .where(
              (c) =>
                  c.state == HabitDayState.done &&
                  schedule.isScheduledOn(c.date),
            )
            .length;
        expect(stats.completed, doneScheduled);
        expect(stats.eligible, doneScheduled + missed);

        // Weekly and monthly windows partition time.
        final weeks = h.weeklyRates(now, weeks: 20);
        final span = h.periodStats(weeks.first.start, weeks.last.end, now);
        expect(weeks.fold<int>(0, (a, w) => a + w.eligible), span.eligible);
        expect(weeks.fold<int>(0, (a, w) => a + w.completed), span.completed);
        expect(weeks.fold<int>(0, (a, w) => a + w.skipped), span.skipped);

        final months = h.monthlyRates(now, months: 6);
        final mspan = h.periodStats(months.first.start, months.last.end, now);
        expect(months.fold<int>(0, (a, w) => a + w.eligible), mspan.eligible);

        final best = h.bestWeekday(now);
        if (best != null) {
          expect(schedule.weekdays, contains(best.weekday));
          expect(best.completed, lessThanOrEqualTo(best.eligible));
        }
      });
    }
  });
}
