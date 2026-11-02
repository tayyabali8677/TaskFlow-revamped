/// The weekly wellbeing report (S-45) and the burnout indicator, computed from
/// the logs on each read. There is no stored summary: a report is a function of
/// the rows of its week and the week before.
///
/// Where the data is not there the figure is null, never zero. The screens turn
/// a null into "no mood logged this week", so a week with no logs reads as
/// missing data, not as a bad week (SI S-45).
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'wellness_model.dart';

/// A calendar week, Monday to Sunday (ISO).
final class WellbeingWeek {
  const WellbeingWeek._(this.monday);

  /// The week that contains [date].
  factory WellbeingWeek.of(LocalDate date) {
    // `weekday` is 1 (Monday) to 7 (Sunday).
    return WellbeingWeek._(date.addDays(1 - date.weekday));
  }

  final LocalDate monday;

  LocalDate get sunday => monday.addDays(6);

  WellbeingWeek get previous => WellbeingWeek._(monday.addDays(-7));
  WellbeingWeek get next => WellbeingWeek._(monday.addDays(7));

  /// The seven days, Monday first.
  List<LocalDate> get days => [for (var i = 0; i < 7; i++) monday.addDays(i)];

  bool contains(LocalDate d) => d >= monday && d <= sunday;

  @override
  bool operator ==(Object other) =>
      other is WellbeingWeek && other.monday == monday;

  @override
  int get hashCode => monday.hashCode;
}

/// What one week's logs add up to. Every figure is null when the week has no
/// log of that kind.
final class WeekMetrics {
  const WeekMetrics({
    required this.moodAverage,
    required this.moodDays,
    required this.sleepTotalMinutes,
    required this.sleepAverageMinutes,
    required this.sleepNights,
    required this.sleepConsistencyMinutes,
    required this.waterAverage,
    required this.waterDays,
    required this.stepsAverage,
    required this.stepsDays,
    required this.gratitudeLines,
    required this.gratitudeDays,
    required this.moodSeries,
    required this.sleepSeries,
  });

  factory WeekMetrics.of(
    WellbeingWeek week, {
    required List<MoodLogRow> moods,
    required List<SleepLogRow> sleeps,
    required List<WellnessDayRow> days,
    required List<GratitudeEntryRow> gratitude,
  }) {
    final m = [
      for (final r in moods)
        if (week.contains(r.date)) r,
    ];
    final s = [
      for (final r in sleeps)
        if (week.contains(r.date)) r,
    ];
    final d = [
      for (final r in days)
        if (week.contains(r.date)) r,
    ];
    final g = [
      for (final r in gratitude)
        if (week.contains(r.date)) r,
    ];
    final minutes = [for (final r in s) nightMinutes(r)];
    // A day with a row but no water (or no steps) logged is not a day of water
    // or steps: only counts above zero are data.
    final water = [
      for (final r in d)
        if (r.waterCount > 0) r.waterCount,
    ];
    final steps = [
      for (final r in d)
        if (r.steps > 0) r.steps,
    ];
    return WeekMetrics(
      moodAverage: mean([for (final r in m) r.level]),
      moodDays: m.length,
      sleepTotalMinutes:
          minutes.isEmpty ? null : minutes.fold<int>(0, (a, b) => a + b),
      sleepAverageMinutes: mean(minutes),
      sleepNights: s.length,
      sleepConsistencyMinutes: standardDeviation(
        [for (final r in s) bedtimeScale(r.bedtime)],
      ),
      waterAverage: mean(water),
      waterDays: water.length,
      stepsAverage: mean(steps),
      stepsDays: steps.length,
      gratitudeLines: g.length,
      gratitudeDays: {for (final r in g) r.date}.length,
      moodSeries: dailySeries(moodByDay(m), week.sunday, 7),
      sleepSeries: dailySeries(sleepByDay(s), week.sunday, 7),
    );
  }

  final double? moodAverage;
  final int moodDays;
  final int? sleepTotalMinutes;
  final double? sleepAverageMinutes;
  final int sleepNights;

  /// Standard deviation of the bedtime; null under two nights.
  final double? sleepConsistencyMinutes;
  final double? waterAverage;
  final int waterDays;
  final double? stepsAverage;
  final int stepsDays;
  final int gratitudeLines;
  final int gratitudeDays;

  /// Mood level and minutes slept for each day Monday to Sunday; null on a day
  /// with nothing logged.
  final List<double?> moodSeries;
  final List<double?> sleepSeries;

  /// Whether nothing at all was logged.
  bool get isEmpty =>
      moodDays == 0 &&
      sleepNights == 0 &&
      waterDays == 0 &&
      stepsDays == 0 &&
      gratitudeLines == 0;
}

/// The metrics a report can lack.
enum WellbeingPart { mood, sleep, water, steps, gratitude }

/// One metric of this week against last week.
final class Comparison {
  const Comparison(this.current, this.previous);

  final double? current;
  final double? previous;

  /// This week minus last week; null when either week has nothing to compare.
  double? get delta =>
      current == null || previous == null ? null : current! - previous!;

  /// Whether last week was missing, so the screen says so instead of
  /// comparing with zero.
  bool get previousMissing => current != null && previous == null;
}

/// A week's report: this week, last week, and what is missing.
final class WellbeingReport {
  const WellbeingReport({
    required this.week,
    required this.current,
    required this.previous,
  });

  factory WellbeingReport.build(
    WellbeingWeek week, {
    required List<MoodLogRow> moods,
    required List<SleepLogRow> sleeps,
    required List<WellnessDayRow> days,
    required List<GratitudeEntryRow> gratitude,
  }) =>
      WellbeingReport(
        week: week,
        current: WeekMetrics.of(
          week,
          moods: moods,
          sleeps: sleeps,
          days: days,
          gratitude: gratitude,
        ),
        previous: WeekMetrics.of(
          week.previous,
          moods: moods,
          sleeps: sleeps,
          days: days,
          gratitude: gratitude,
        ),
      );

  final WellbeingWeek week;
  final WeekMetrics current;
  final WeekMetrics previous;

  Comparison get mood => Comparison(current.moodAverage, previous.moodAverage);
  Comparison get sleep =>
      Comparison(current.sleepAverageMinutes, previous.sleepAverageMinutes);
  Comparison get water =>
      Comparison(current.waterAverage, previous.waterAverage);
  Comparison get steps =>
      Comparison(current.stepsAverage, previous.stepsAverage);

  /// The parts this week has no log of, so the report can name them.
  List<WellbeingPart> get missing => [
        if (current.moodDays == 0) WellbeingPart.mood,
        if (current.sleepNights == 0) WellbeingPart.sleep,
        if (current.waterDays == 0) WellbeingPart.water,
        if (current.stepsDays == 0) WellbeingPart.steps,
        if (current.gratitudeLines == 0) WellbeingPart.gratitude,
      ];
}

// ── burnout ─────────────────────────────────────────────────────────────

enum BurnoutLevel { low, moderate, high, critical }

enum BurnoutFactorKind { overdue, mood, sleep, focus }

/// One input of the indicator, scored 0 (good) to 3 (bad). [score] is null when
/// the input has no data, and then it takes no part in the total.
final class BurnoutFactor {
  const BurnoutFactor({
    required this.kind,
    required this.score,
    this.count,
    this.average,
  });

  final BurnoutFactorKind kind;
  final int? score;

  /// Overdue tasks, or days with a focus session in the last 7.
  final int? count;

  /// Mean mood (1 to 5) or mean hours of sleep.
  final double? average;

  bool get hasData => score != null;
}

/// The burnout indicator: workload against rest, from the same four inputs and
/// thresholds as the old app's `BurnoutIndicator.tsx`.
///
/// Differences from the old code, both deliberate: an input with no data is
/// left out of the total instead of being filled with a default (the old app
/// scored a missing mood as 3 of 5 and missing sleep as 7 hours, so an empty
/// log looked like a healthy one), and with fewer than [minFactors] inputs the
/// indicator says it cannot tell instead of showing a level.
final class BurnoutIndicator {
  const BurnoutIndicator._(this.factors, this.riskPercent);

  /// Inputs needed before a level is shown.
  static const int minFactors = 2;

  /// Builds the indicator.
  ///
  /// [overdue] is the number of unfinished tasks past their due date. [moods]
  /// and [sleeps] are the last 7 logged days of each (any order). [focusDays]
  /// is how many of the last 7 days had a focus session, and [focusTracked]
  /// whether any session was logged lately at all: a person who does not use
  /// the focus timer has no focus data, not seven idle days.
  factory BurnoutIndicator.build({
    required int overdue,
    required List<MoodLogRow> moods,
    required List<SleepLogRow> sleeps,
    required int focusDays,
    required bool focusTracked,
  }) {
    final overdueScore = overdue == 0
        ? 0
        : overdue <= 3
            ? 1
            : overdue <= 7
                ? 2
                : 3;
    final avgMood = mean([for (final m in moods) m.level]);
    final moodScore = avgMood == null
        ? null
        : avgMood >= 4
            ? 0
            : avgMood >= 3
                ? 1
                : avgMood >= 2
                    ? 2
                    : 3;
    final avgSleep = mean([for (final s in sleeps) nightMinutes(s)]);
    final sleepHours = avgSleep == null ? null : avgSleep / 60;
    final sleepScore = sleepHours == null
        ? null
        : sleepHours >= 7
            ? 0
            : sleepHours >= 6
                ? 1
                : sleepHours >= 5
                    ? 2
                    : 3;
    final focusScore = !focusTracked
        ? null
        : focusDays >= 5
            ? 0
            : focusDays >= 3
                ? 1
                : focusDays >= 1
                    ? 2
                    : 3;
    final factors = [
      BurnoutFactor(
        kind: BurnoutFactorKind.overdue,
        score: overdueScore,
        count: overdue,
      ),
      BurnoutFactor(
        kind: BurnoutFactorKind.mood,
        score: moodScore,
        average: avgMood,
      ),
      BurnoutFactor(
        kind: BurnoutFactorKind.sleep,
        score: sleepScore,
        average: sleepHours,
      ),
      BurnoutFactor(
        kind: BurnoutFactorKind.focus,
        score: focusScore,
        count: focusTracked ? focusDays : null,
      ),
    ];
    final scored = [
      for (final f in factors)
        if (f.score != null) f.score!
    ];
    final risk = scored.length < minFactors
        ? null
        : (scored.fold<int>(0, (a, b) => a + b) / (scored.length * 3) * 100)
            .round();
    return BurnoutIndicator._(factors, risk);
  }

  final List<BurnoutFactor> factors;

  /// 0 to 100, or null when there is too little data to tell.
  final int? riskPercent;

  bool get enoughData => riskPercent != null;

  /// The inputs that have nothing to score.
  List<BurnoutFactorKind> get missing => [
        for (final f in factors)
          if (!f.hasData) f.kind,
      ];

  BurnoutLevel? get level {
    final r = riskPercent;
    if (r == null) return null;
    if (r <= 25) return BurnoutLevel.low;
    if (r <= 50) return BurnoutLevel.moderate;
    if (r <= 75) return BurnoutLevel.high;
    return BurnoutLevel.critical;
  }

  /// Work-life balance, 1 to 10 (10 is balanced).
  int? get balanceScore {
    final r = riskPercent;
    return r == null ? null : 10 - (r / 100 * 7).round();
  }
}
