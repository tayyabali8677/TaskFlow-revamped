/// The weekly wellbeing report and the burnout indicator are computed from the
/// logs. The burnout cases use golden numbers worked out by hand from the old
/// app's `BurnoutIndicator.tsx` thresholds.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/wellness/wellbeing_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

// 2026-11-01 is a Sunday; the week is Mon 2026-10-26 to Sun 2026-11-01.
final LocalDate sunday = LocalDate(2026, 11, 1);
final WellbeingWeek week = WellbeingWeek.of(sunday);

MoodLogRow mood(LocalDate d, int level) => MoodLogRow(
      id: 'm$d',
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      date: d,
      level: level,
    );

SleepLogRow sleep(LocalDate d, String bed, String wake) => SleepLogRow(
      id: 's$d',
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      date: d,
      bedtime: bed,
      wakeTime: wake,
    );

WellnessDayRow day(LocalDate d, {int water = 0, int steps = 0}) =>
    WellnessDayRow(
      id: 'w$d',
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      date: d,
      waterCount: water,
      steps: steps,
    );

GratitudeEntryRow grat(LocalDate d, int pos) => GratitudeEntryRow(
      id: 'g$d$pos',
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      date: d,
      position: pos,
      body: 'x',
    );

void main() {
  group('WellbeingWeek', () {
    test('a week runs Monday to Sunday', () {
      expect(week.monday, LocalDate(2026, 10, 26));
      expect(week.sunday, sunday);
      expect(week.days, hasLength(7));
      expect(WellbeingWeek.of(LocalDate(2026, 10, 26)), week);
      expect(WellbeingWeek.of(LocalDate(2026, 10, 29)), week);
    });

    test('previous and next move by seven days', () {
      expect(week.previous.monday, LocalDate(2026, 10, 19));
      expect(week.next.monday, LocalDate(2026, 11, 2));
      expect(week.contains(LocalDate(2026, 11, 2)), isFalse);
    });

    test('a week across a year end', () {
      final w = WellbeingWeek.of(LocalDate(2027, 1, 1));
      expect(w.monday, LocalDate(2026, 12, 28));
      expect(w.sunday, LocalDate(2027, 1, 3));
    });
  });

  group('week metrics', () {
    test('only the rows of the week count', () {
      final m = WeekMetrics.of(
        week,
        moods: [
          mood(LocalDate(2026, 10, 25), 1), // the Sunday before
          mood(LocalDate(2026, 10, 27), 4),
          mood(LocalDate(2026, 10, 30), 5),
        ],
        sleeps: [
          sleep(LocalDate(2026, 10, 28), '23:30', '07:00'),
          sleep(LocalDate(2026, 10, 29), '00:30', '08:00'),
        ],
        days: [
          day(LocalDate(2026, 10, 28), water: 6, steps: 8000),
          day(LocalDate(2026, 10, 29), water: 8, steps: 10000),
        ],
        gratitude: [
          grat(LocalDate(2026, 10, 28), 0),
          grat(LocalDate(2026, 10, 28), 1),
          grat(LocalDate(2026, 10, 30), 0),
        ],
      );
      expect(m.moodAverage, 4.5);
      expect(m.moodDays, 2);
      expect(m.sleepTotalMinutes, 900);
      expect(m.sleepAverageMinutes, 450);
      expect(m.sleepNights, 2);
      expect(m.sleepConsistencyMinutes, 30);
      expect(m.waterAverage, 7);
      expect(m.stepsAverage, 9000);
      expect(m.gratitudeLines, 3);
      expect(m.gratitudeDays, 2);
      expect(m.isEmpty, isFalse);
    });

    test('the daily series run Monday to Sunday with gaps for missing days',
        () {
      final m = WeekMetrics.of(
        week,
        moods: [
          mood(LocalDate(2026, 10, 26), 2),
          mood(LocalDate(2026, 11, 1), 5),
        ],
        sleeps: [sleep(LocalDate(2026, 10, 28), '23:00', '07:00')],
        days: const [],
        gratitude: const [],
      );
      expect(m.moodSeries, [2, null, null, null, null, null, 5]);
      expect(m.sleepSeries, [null, null, 480, null, null, null, null]);
    });

    test('a week with no logs has no figures, not zeros', () {
      final m = WeekMetrics.of(
        week,
        moods: const [],
        sleeps: const [],
        days: const [],
        gratitude: const [],
      );
      expect(m.moodAverage, isNull);
      expect(m.sleepAverageMinutes, isNull);
      expect(m.sleepTotalMinutes, isNull);
      expect(m.waterAverage, isNull);
      expect(m.stepsAverage, isNull);
      expect(m.isEmpty, isTrue);
    });

    test('a day row with zero water is not a day of water', () {
      final m = WeekMetrics.of(
        week,
        moods: const [],
        sleeps: const [],
        days: [day(LocalDate(2026, 10, 28), steps: 5000)],
        gratitude: const [],
      );
      expect(m.waterAverage, isNull);
      expect(m.waterDays, 0);
      expect(m.stepsAverage, 5000);
    });

    test('one night has no consistency', () {
      final m = WeekMetrics.of(
        week,
        moods: const [],
        sleeps: [sleep(LocalDate(2026, 10, 28), '23:00', '07:00')],
        days: const [],
        gratitude: const [],
      );
      expect(m.sleepConsistencyMinutes, isNull);
      expect(m.sleepAverageMinutes, 480);
    });
  });

  group('report', () {
    WellbeingReport build({
      List<MoodLogRow> moods = const [],
      List<SleepLogRow> sleeps = const [],
    }) =>
        WellbeingReport.build(
          week,
          moods: moods,
          sleeps: sleeps,
          days: const [],
          gratitude: const [],
        );

    test('compares with the previous week', () {
      final r = build(moods: [
        mood(LocalDate(2026, 10, 27), 4),
        mood(LocalDate(2026, 10, 20), 3),
      ]);
      expect(r.mood.current, 4);
      expect(r.mood.previous, 3);
      expect(r.mood.delta, 1);
      expect(r.mood.previousMissing, isFalse);
    });

    test('a missing previous week is said, not compared with zero', () {
      final r = build(moods: [mood(LocalDate(2026, 10, 27), 4)]);
      expect(r.mood.delta, isNull);
      expect(r.mood.previousMissing, isTrue);
    });

    test('names the parts the week lacks', () {
      final r = build(moods: [mood(LocalDate(2026, 10, 27), 4)]);
      expect(r.missing, [
        WellbeingPart.sleep,
        WellbeingPart.water,
        WellbeingPart.steps,
        WellbeingPart.gratitude,
      ]);
    });
  });

  group('burnout indicator', () {
    List<MoodLogRow> moods(List<int> levels) => [
          for (var i = 0; i < levels.length; i++)
            mood(sunday.addDays(-i), levels[i]),
        ];
    List<SleepLogRow> sleeps(List<(String, String)> nights) => [
          for (var i = 0; i < nights.length; i++)
            sleep(sunday.addDays(-i), nights[i].$1, nights[i].$2),
        ];

    test('golden: 5 overdue, mood 2.5, sleep 6.5 h, 4 focus days is 50%', () {
      final b = BurnoutIndicator.build(
        overdue: 5, // score 2
        moods: moods([2, 3]), // 2.5 -> score 2
        sleeps: sleeps([('23:30', '06:00'), ('00:00', '07:00')]), // 6.5 h -> 1
        focusDays: 4, // score 1
        focusTracked: true,
      );
      expect(b.factors.map((f) => f.score), [2, 2, 1, 1]);
      expect(b.riskPercent, 50);
      expect(b.level, BurnoutLevel.moderate);
      // 10 - round(0.5 * 7) = 10 - 4 (JS Math.round(3.5) is 4)
      expect(b.balanceScore, 6);
    });

    test('golden: everything fine is 0% and low', () {
      final b = BurnoutIndicator.build(
        overdue: 0,
        moods: moods([5, 4]),
        sleeps: sleeps([('23:00', '07:00')]),
        focusDays: 6,
        focusTracked: true,
      );
      expect(b.riskPercent, 0);
      expect(b.level, BurnoutLevel.low);
      expect(b.balanceScore, 10);
    });

    test('golden: everything bad is 100% and critical', () {
      final b = BurnoutIndicator.build(
        overdue: 9,
        moods: moods([1, 1]),
        sleeps: sleeps([('02:00', '06:00')]),
        focusDays: 0,
        focusTracked: true,
      );
      expect(b.factors.map((f) => f.score), [3, 3, 3, 3]);
      expect(b.riskPercent, 100);
      expect(b.level, BurnoutLevel.critical);
      expect(b.balanceScore, 3);
    });

    test('thresholds: overdue 0, 3, 7 and 8', () {
      int score(int overdue) => BurnoutIndicator.build(
            overdue: overdue,
            moods: moods([5]),
            sleeps: const [],
            focusDays: 0,
            focusTracked: false,
          ).factors.first.score!;
      expect([score(0), score(3), score(7), score(8)], [0, 1, 2, 3]);
    });

    test('level boundaries: 25, 50 and 75 percent', () {
      BurnoutIndicator at(int overdue, List<int> mood) =>
          BurnoutIndicator.build(
            overdue: overdue,
            moods: moods(mood),
            sleeps: const [],
            focusDays: 0,
            focusTracked: false,
          );
      // Two inputs, max 6: 1 of 6 is 17% (low), 3 of 6 is 50% (moderate),
      // 4 of 6 is 67% (high), 6 of 6 is 100% (critical).
      expect(at(1, [5]).level, BurnoutLevel.low);
      expect(at(8, [4]).riskPercent, 50);
      expect(at(8, [4]).level, BurnoutLevel.moderate);
      expect(at(8, [3]).level, BurnoutLevel.high);
      expect(at(8, [1]).level, BurnoutLevel.critical);
    });

    test('inputs with no data are left out, not filled with defaults', () {
      final b = BurnoutIndicator.build(
        overdue: 0,
        moods: const [],
        sleeps: const [],
        focusDays: 0,
        focusTracked: false,
      );
      expect(
        b.missing,
        [
          BurnoutFactorKind.mood,
          BurnoutFactorKind.sleep,
          BurnoutFactorKind.focus,
        ],
      );
      // Only one input has data: the indicator says it cannot tell.
      expect(b.enoughData, isFalse);
      expect(b.level, isNull);
      expect(b.balanceScore, isNull);
    });

    test('untracked focus is not seven idle days', () {
      final b = BurnoutIndicator.build(
        overdue: 0,
        moods: moods([4]),
        sleeps: const [],
        focusDays: 0,
        focusTracked: false,
      );
      expect(b.factors.last.score, isNull);
      expect(b.riskPercent, 0);
    });
  });
}
