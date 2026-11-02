/// What the wellness screens show, derived from the logs (S-40 to S-45).
///
/// Nothing here is stored: averages, streaks, consistency and the series a
/// chart draws are computed on each read from the rows the repositories give.
/// Pure functions on rows and dates, so they are tested without a widget.
library;

import 'dart:math' as math;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// How many days the live windows read. Streaks are counted inside it.
const int wellnessWindowDays = 60;

/// Days the charts of the detail screens draw.
const int chartDays = 30;

/// Days the hub's small trends draw.
const int hubTrendDays = 7;

/// The first day of a window of [days] days that ends on [end].
LocalDate windowStart(LocalDate end, [int days = wellnessWindowDays]) =>
    end.addDays(1 - days);

/// The daily goals. Kept on this device (see `wellness_providers.dart`).
final class WellnessGoals {
  const WellnessGoals({
    this.waterGlasses = defaultWater,
    this.steps = defaultSteps,
    this.sleepMinutes = defaultSleepMinutes,
  });

  static const int defaultWater = 8;
  static const int defaultSteps = 10000;
  static const int defaultSleepMinutes = 480;

  final int waterGlasses;
  final int steps;
  final int sleepMinutes;

  WellnessGoals copyWith({int? waterGlasses, int? steps, int? sleepMinutes}) =>
      WellnessGoals(
        waterGlasses: waterGlasses ?? this.waterGlasses,
        steps: steps ?? this.steps,
        sleepMinutes: sleepMinutes ?? this.sleepMinutes,
      );

  @override
  bool operator ==(Object other) =>
      other is WellnessGoals &&
      other.waterGlasses == waterGlasses &&
      other.steps == steps &&
      other.sleepMinutes == sleepMinutes;

  @override
  int get hashCode => Object.hash(waterGlasses, steps, sleepMinutes);
}

/// One value per day for the [days] days ending on [end], oldest first; null
/// where nothing was logged (a gap, never a zero).
List<double?> dailySeries(
  Map<LocalDate, double> byDay,
  LocalDate end,
  int days,
) =>
    [for (var i = days - 1; i >= 0; i--) byDay[end.addDays(-i)]];

/// The mean of [values], or null when there are none.
double? mean(Iterable<num> values) {
  var n = 0;
  num sum = 0;
  for (final v in values) {
    sum += v;
    n++;
  }
  return n == 0 ? null : sum / n;
}

/// The population standard deviation of [values], or null under two values.
double? standardDeviation(List<num> values) {
  if (values.length < 2) return null;
  final m = mean(values)!;
  final variance =
      values.fold<double>(0, (a, v) => a + (v - m) * (v - m)) / values.length;
  return math.sqrt(variance);
}

/// The run of consecutive days in [days] that ends today. A day not yet logged
/// does not end a run that reached yesterday: the day is not over.
int streakOf(Set<LocalDate> days, LocalDate today) {
  var day = days.contains(today) ? today : today.addDays(-1);
  var n = 0;
  while (days.contains(day)) {
    n++;
    day = day.addDays(-1);
  }
  return n;
}

/// The last [days] days of [rows] ending on [today], by date.
Iterable<T> _within<T>(
  Iterable<T> rows,
  LocalDate Function(T) dateOf,
  LocalDate today,
  int days,
) {
  final from = windowStart(today, days);
  return rows.where((r) {
    final d = dateOf(r);
    return d >= from && d <= today;
  });
}

// ── mood ────────────────────────────────────────────────────────────────

/// Derived figures of the mood log.
final class MoodStats {
  const MoodStats({
    required this.average,
    required this.loggedDays,
    required this.streak,
  });

  factory MoodStats.of(
    List<MoodLogRow> rows,
    LocalDate today, {
    int days = chartDays,
  }) {
    final inWindow = _within(rows, (r) => r.date, today, days).toList();
    return MoodStats(
      average: mean([for (final r in inWindow) r.level]),
      loggedDays: inWindow.length,
      streak: streakOf({for (final r in rows) r.date}, today),
    );
  }

  /// Mean level over the window, null when nothing was logged.
  final double? average;
  final int loggedDays;

  /// Consecutive days with a mood, ending today (or yesterday).
  final int streak;
}

/// Levels by date, for the chart.
Map<LocalDate, double> moodByDay(List<MoodLogRow> rows) => {
      for (final r in rows) r.date: r.level.toDouble(),
    };

// ── sleep ───────────────────────────────────────────────────────────────

/// Minutes of a bedtime on a scale where the evening sorts before the small
/// hours: 23:30 is 1410 and 00:30 is 1470, so a person who goes to bed between
/// 23:00 and 01:00 has a small spread, not a 23-hour one.
int bedtimeScale(String bedtime) {
  final m =
      int.parse(bedtime.substring(0, 2)) * 60 + int.parse(bedtime.substring(3));
  return m < 720 ? m + 1440 : m;
}

/// Minutes slept on [row]'s night.
int nightMinutes(SleepLogRow row) =>
    sleepDurationMinutes(row.bedtime, row.wakeTime);

/// Derived figures of the sleep log.
final class SleepStats {
  const SleepStats({
    required this.averageMinutes,
    required this.consistencyMinutes,
    required this.loggedNights,
    required this.streak,
  });

  factory SleepStats.of(
    List<SleepLogRow> rows,
    LocalDate today, {
    int days = chartDays,
  }) {
    final inWindow = _within(rows, (r) => r.date, today, days).toList();
    return SleepStats(
      averageMinutes: mean([for (final r in inWindow) nightMinutes(r)]),
      consistencyMinutes: standardDeviation(
        [for (final r in inWindow) bedtimeScale(r.bedtime)],
      ),
      loggedNights: inWindow.length,
      streak: streakOf({for (final r in rows) r.date}, today),
    );
  }

  /// Mean minutes per logged night, null when there are none.
  final double? averageMinutes;

  /// Standard deviation of the bedtime in minutes; null under two nights
  /// (one night has no spread to report).
  final double? consistencyMinutes;
  final int loggedNights;
  final int streak;
}

Map<LocalDate, double> sleepByDay(List<SleepLogRow> rows) => {
      for (final r in rows) r.date: nightMinutes(r).toDouble(),
    };

// ── water, steps ────────────────────────────────────────────────────────

/// A daily count against a goal (water or steps).
final class CountStats {
  const CountStats({
    required this.average,
    required this.loggedDays,
    required this.goalStreak,
  });

  /// [byDay] holds the logged counts. A day at or above [goal] counts toward
  /// the streak; a goal of 0 or less is never met.
  factory CountStats.of(
    Map<LocalDate, int> byDay,
    LocalDate today,
    int goal, {
    int days = chartDays,
  }) {
    final from = windowStart(today, days);
    final inWindow = [
      for (final e in byDay.entries)
        if (e.key >= from && e.key <= today) e.value,
    ];
    final met = {
      for (final e in byDay.entries)
        if (goal > 0 && e.value >= goal) e.key,
    };
    return CountStats(
      average: mean(inWindow),
      loggedDays: inWindow.length,
      goalStreak: streakOf(met, today),
    );
  }

  final double? average;
  final int loggedDays;
  final int goalStreak;
}

/// Water glasses by date. A day with a row but no glasses (steps were logged,
/// or the count went back to 0) is not a day of water, so it is left out and
/// never drags an average down.
Map<LocalDate, int> waterByDay(List<WellnessDayRow> rows) => {
      for (final r in rows)
        if (r.waterCount > 0) r.date: r.waterCount,
    };

/// Steps by date; a day with no steps is left out, as for water.
Map<LocalDate, int> stepsByDay(List<WellnessDayRow> rows) => {
      for (final r in rows)
        if (r.steps > 0) r.date: r.steps,
    };

/// Progress toward [goal], 0..1 (a goal of 0 or less reads as 0).
double goalFraction(int value, int goal) =>
    goal <= 0 ? 0 : (value / goal).clamp(0, 1).toDouble();

// ── gratitude ───────────────────────────────────────────────────────────

/// Days that have at least one line.
Set<LocalDate> gratitudeDays(List<GratitudeEntryRow> rows) =>
    {for (final r in rows) r.date};

/// Lines per date.
Map<LocalDate, int> gratitudeCounts(List<GratitudeEntryRow> rows) {
  final out = <LocalDate, int>{};
  for (final r in rows) {
    out[r.date] = (out[r.date] ?? 0) + 1;
  }
  return out;
}

/// Slots a day offers (SI S-43: typically three).
const int gratitudeSlots = 3;
