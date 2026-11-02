/// The figures of the wellness screens are derived from the logs: averages,
/// streaks, bedtime consistency and the series a chart draws.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/wellness/wellness_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

final LocalDate today = LocalDate(2026, 11, 1);

MoodLogRow mood(int back, int level) => MoodLogRow(
      id: 'm$back',
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      date: today.addDays(-back),
      level: level,
    );

SleepLogRow sleep(int back, String bed, String wake) => SleepLogRow(
      id: 's$back',
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      date: today.addDays(-back),
      bedtime: bed,
      wakeTime: wake,
    );

void main() {
  group('streakOf', () {
    test('counts days ending today', () {
      expect(
        streakOf({today, today.addDays(-1), today.addDays(-2)}, today),
        3,
      );
    });

    test('an unlogged today does not end a run that reached yesterday', () {
      expect(streakOf({today.addDays(-1), today.addDays(-2)}, today), 2);
    });

    test('a gap ends the run', () {
      expect(streakOf({today, today.addDays(-2)}, today), 1);
    });

    test('nothing since the day before yesterday is no streak', () {
      expect(streakOf({today.addDays(-2)}, today), 0);
      expect(streakOf({}, today), 0);
    });
  });

  group('mood', () {
    test('average and streak come from the rows', () {
      final stats = MoodStats.of([mood(2, 3), mood(1, 4), mood(0, 5)], today);
      expect(stats.average, 4);
      expect(stats.loggedDays, 3);
      expect(stats.streak, 3);
    });

    test('no rows give no average, not zero', () {
      final stats = MoodStats.of(const [], today);
      expect(stats.average, isNull);
      expect(stats.loggedDays, 0);
      expect(stats.streak, 0);
    });

    test('rows older than the window do not count toward the average', () {
      final stats = MoodStats.of([mood(40, 1), mood(0, 5)], today);
      expect(stats.average, 5);
      expect(stats.loggedDays, 1);
    });
  });

  group('sleep', () {
    test('a night across midnight is counted, not rejected', () {
      expect(nightMinutes(sleep(0, '23:30', '07:00')), 450);
      expect(nightMinutes(sleep(0, '22:30', '06:45')), 495);
    });

    test('bedtimes either side of midnight are close together', () {
      expect(bedtimeScale('23:30'), 1410);
      expect(bedtimeScale('00:30'), 1470);
      final stats = SleepStats.of([
        sleep(2, '23:30', '07:00'),
        sleep(1, '00:30', '08:00'),
      ], today);
      // 1410 and 1470: a spread of 30 minutes, not 23 hours.
      expect(stats.consistencyMinutes, 30);
      expect(stats.averageMinutes, 450);
    });

    test('one night has no consistency to report', () {
      final stats = SleepStats.of([sleep(0, '23:00', '07:00')], today);
      expect(stats.consistencyMinutes, isNull);
      expect(stats.averageMinutes, 480);
      expect(stats.loggedNights, 1);
    });

    test('no nights give no figures', () {
      final stats = SleepStats.of(const [], today);
      expect(stats.averageMinutes, isNull);
      expect(stats.consistencyMinutes, isNull);
    });
  });

  group('counts against a goal', () {
    test('the goal streak counts days at or above the goal', () {
      final stats = CountStats.of({
        today: 8,
        today.addDays(-1): 9,
        today.addDays(-2): 3,
        today.addDays(-3): 8,
      }, today, 8);
      expect(stats.goalStreak, 2);
      expect(stats.loggedDays, 4);
      expect(stats.average, 7);
    });

    test('a goal of 0 is never met', () {
      expect(CountStats.of({today: 5}, today, 0).goalStreak, 0);
      expect(goalFraction(5, 0), 0);
    });

    test('a fraction is clamped to 0..1', () {
      expect(goalFraction(12, 8), 1);
      expect(goalFraction(4, 8), 0.5);
    });
  });

  group('series', () {
    test('a day without a log is a gap, not a zero', () {
      final s = dailySeries({today: 4, today.addDays(-2): 2}, today, 4);
      expect(s, [null, 2, null, 4]);
    });

    test('mean of nothing is null', () {
      expect(mean(const <int>[]), isNull);
      expect(standardDeviation([5]), isNull);
    });
  });

  test('a day with no water is not a day of water, and the same for steps', () {
    WellnessDayRow row(int back, int water, int steps) => WellnessDayRow(
          id: 'w$back',
          hlc: 'h',
          updatedAt: 0,
          lastDeviceId: 'd',
          date: today.addDays(-back),
          waterCount: water,
          steps: steps,
        );
    final rows = [row(0, 8, 0), row(1, 0, 5000)];
    expect(waterByDay(rows), {today: 8});
    expect(stepsByDay(rows), {today.addDays(-1): 5000});
  });

  test('gratitude counts lines per day', () {
    GratitudeEntryRow row(int back, int pos) => GratitudeEntryRow(
          id: 'g$back$pos',
          hlc: 'h',
          updatedAt: 0,
          lastDeviceId: 'd',
          date: today.addDays(-back),
          position: pos,
          body: 'x',
        );
    final rows = [row(0, 0), row(0, 1), row(1, 0)];
    expect(gratitudeCounts(rows), {today: 2, today.addDays(-1): 1});
    expect(gratitudeDays(rows), {today, today.addDays(-1)});
  });
}
