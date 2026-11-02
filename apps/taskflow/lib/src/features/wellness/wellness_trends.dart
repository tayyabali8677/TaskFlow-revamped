/// A chart and its figures for each metric, over the last N days: the "7-day
/// trend" of every hub card and the 30-day charts of the detail screens.
///
/// Each one derives everything from the rows it is given (`wellness_model.dart`)
/// and writes the same numbers as text next to the picture.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'wellness_labels.dart';
import 'wellness_model.dart';
import 'wellness_widgets.dart';

String _oneDecimal(double v) => v.toStringAsFixed(1);

Widget _stats(List<Widget> children) => Wrap(
      spacing: TfSpacing.s6,
      runSpacing: TfSpacing.s3,
      children: children,
    );

class MoodTrend extends StatelessWidget {
  const MoodTrend({
    super.key,
    required this.rows,
    required this.today,
    required this.days,
  });

  final List<MoodLogRow> rows;
  final LocalDate today;
  final int days;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stats = MoodStats.of(rows, today, days: days);
    final avg = stats.average;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TrendLineChart(
          values: dailySeries(moodByDay(rows), today, days),
          min: 1,
          max: 5,
          minLabel: '1',
          maxLabel: '5',
          startLabel: l10n.wellChartDate(dateTimeOf(windowStart(today, days))),
          endLabel: l10n.wellChartDate(dateTimeOf(today)),
          semanticLabel: avg == null
              ? l10n.moodChartEmpty(days)
              : l10n.moodChartLabel(days, _oneDecimal(avg), stats.loggedDays),
        ),
        const SizedBox(height: TfSpacing.s4),
        _stats([
          StatText(
            value: avg == null
                ? l10n.wellNone
                : l10n.moodAverageValue(_oneDecimal(avg)),
            label: l10n.wellStatAverage,
          ),
          StatText(
            value: l10n.wellStreakValue(stats.streak),
            label: l10n.wellStatStreak,
          ),
        ]),
      ],
    );
  }
}

class SleepTrend extends StatelessWidget {
  const SleepTrend({
    super.key,
    required this.rows,
    required this.today,
    required this.days,
    required this.goalMinutes,
  });

  final List<SleepLogRow> rows;
  final LocalDate today;
  final int days;
  final int goalMinutes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final stats = SleepStats.of(rows, today, days: days);
    final series = dailySeries(sleepByDay(rows), today, days);
    final top = series.whereType<double>().fold<double>(
          goalMinutes.toDouble(),
          math.max,
        );
    final avg = stats.averageMinutes;
    final spread = stats.consistencyMinutes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DayBarsChart(
          values: series,
          max: top,
          goal: goalMinutes.toDouble(),
          color: metricColour(c, WellnessMetric.sleep),
          startLabel: l10n.wellChartDate(dateTimeOf(windowStart(today, days))),
          endLabel: l10n.wellChartDate(dateTimeOf(today)),
          semanticLabel: avg == null
              ? l10n.sleepChartEmpty(days)
              : l10n.sleepChartLabel(
                  days,
                  durationText(l10n, avg.round()),
                  stats.loggedNights,
                ),
        ),
        const SizedBox(height: TfSpacing.s4),
        _stats([
          StatText(
            value:
                avg == null ? l10n.wellNone : durationText(l10n, avg.round()),
            label: l10n.sleepStatAverage,
          ),
          StatText(
            value: spread == null
                ? l10n.sleepConsistencyNeedsTwo
                : durationText(l10n, spread.round()),
            label: l10n.sleepStatConsistency,
          ),
        ]),
      ],
    );
  }
}

/// Water glasses or steps against a goal.
class CountTrend extends StatelessWidget {
  const CountTrend({
    super.key,
    required this.byDay,
    required this.today,
    required this.days,
    required this.goal,
    required this.metric,
  }) : assert(metric == WellnessMetric.water || metric == WellnessMetric.steps);

  final Map<LocalDate, int> byDay;
  final LocalDate today;
  final int days;
  final int goal;
  final WellnessMetric metric;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final stats = CountStats.of(byDay, today, goal, days: days);
    final series = dailySeries(
      {for (final e in byDay.entries) e.key: e.value.toDouble()},
      today,
      days,
    );
    final top = series.whereType<double>().fold<double>(
          goal.toDouble(),
          math.max,
        );
    final avg = stats.average;
    final isWater = metric == WellnessMetric.water;
    String figure(double v) =>
        isWater ? _oneDecimal(v) : groupedNumber(context, v.round());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DayBarsChart(
          values: series,
          max: top <= 0 ? 1 : top,
          goal: goal.toDouble(),
          color: metricColour(c, metric),
          startLabel: l10n.wellChartDate(dateTimeOf(windowStart(today, days))),
          endLabel: l10n.wellChartDate(dateTimeOf(today)),
          semanticLabel: avg == null
              ? (isWater
                  ? l10n.wellWaterChartEmpty(days)
                  : l10n.wellStepsChartEmpty(days))
              : (isWater
                  ? l10n.wellWaterChartLabel(
                      days, figure(avg), stats.loggedDays)
                  : l10n.wellStepsChartLabel(
                      days,
                      figure(avg),
                      stats.loggedDays,
                    )),
        ),
        const SizedBox(height: TfSpacing.s4),
        _stats([
          StatText(
            value: avg == null ? l10n.wellNone : figure(avg),
            label: l10n.wellStatDailyAverage,
          ),
          StatText(
            value: l10n.wellStreakValue(stats.goalStreak),
            label: l10n.wellStatGoalStreak,
          ),
        ]),
      ],
    );
  }
}

class GratitudeTrend extends StatelessWidget {
  const GratitudeTrend({
    super.key,
    required this.rows,
    required this.today,
    required this.days,
  });

  final List<GratitudeEntryRow> rows;
  final LocalDate today;
  final int days;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final counts = gratitudeCounts(rows);
    final from = windowStart(today, days);
    final inWindow = {
      for (final e in counts.entries)
        if (e.key >= from && e.key <= today) e.key: e.value,
    };
    final total = inWindow.values.fold<int>(0, (a, b) => a + b);
    final streak = streakOf(gratitudeDays(rows), today);
    final series = dailySeries(
      {for (final e in inWindow.entries) e.key: e.value.toDouble()},
      today,
      days,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DayBarsChart(
          values: series,
          max: gratitudeSlots.toDouble(),
          color: metricColour(c, WellnessMetric.gratitude),
          startLabel: l10n.wellChartDate(dateTimeOf(from)),
          endLabel: l10n.wellChartDate(dateTimeOf(today)),
          semanticLabel: l10n.wellGratChartLabel(days, total, inWindow.length),
        ),
        const SizedBox(height: TfSpacing.s4),
        _stats([
          StatText(
            value: l10n.wellGratDaysValue(inWindow.length, days),
            label: l10n.wellGratStatDays,
          ),
          StatText(
            value: l10n.wellStreakValue(streak),
            label: l10n.wellStatStreak,
          ),
        ]),
      ],
    );
  }
}
