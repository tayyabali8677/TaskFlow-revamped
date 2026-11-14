/// The charts of the analytics screen (S-77).
///
/// Each chart reads only the data sections it needs (see
/// `analytics_providers.dart`), runs the tf_domain calculator and hands a
/// `ChartResult` to `ChartFrame`. The domain's own "needs" text is English;
/// every chart gives the frame its own localised sentence instead.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart' show todayProvider;
import '../../l10n/l10n.dart';
import '../habits/habit_labels.dart' show weekdayShort;
import '../tasks/task_pickers.dart' show priorityName, statusName;
import 'analytics_providers.dart';
import 'chart_frame.dart';
import 'chart_painters.dart';

// ── text helpers ────────────────────────────────────────────────────────────

String dayText(AppLocalizations l10n, LocalDate d) =>
    l10n.anlDate(DateTime(d.year, d.month, d.day));

String rangeText(AppLocalizations l10n, DayBucket b) => b.start == b.end
    ? dayText(l10n, b.start)
    : l10n.anlRangeShort(
        DateTime(b.start.year, b.start.month, b.start.day),
        DateTime(b.end.year, b.end.month, b.end.day),
      );

String minutesText(AppLocalizations l10n, int minutes) => minutes < 60
    ? l10n.anlMinutes(minutes)
    : l10n.anlHoursMinutes(minutes ~/ 60, minutes % 60);

String oneDecimal(num v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

BucketSize bucketFor(AnalyticsPeriod p) => p.days <= 31
    ? BucketSize.day
    : p.days <= 140
        ? BucketSize.week
        : BucketSize.month;

TextStyle axisStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .labelSmall!
    .copyWith(color: TfColorSet.of(context).textSecondary, fontSize: 10);

/// Spoken summary of a list of "label value" pairs, in order.
String joinPairs(Iterable<({String label, String value})> items) =>
    items.map((i) => '${i.label} ${i.value}').join(', ');

AsyncValue<ChartResult<T>> _asyncChart<A, T>(
  AsyncValue<A> a,
  ChartResult<T> Function(A a) f,
) =>
    mapAsync(a, f);

// ── completion trend ────────────────────────────────────────────────────────

class TrendChart extends ConsumerWidget {
  const TrendChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final value = _asyncChart<List<AnalyticsTask>, List<TrendPoint>>(
      ref.watch(analyticsTasksProvider),
      (t) => TaskAnalytics.completionTrend(t, period, size: bucketFor(period)),
    );
    return ChartFrame<List<TrendPoint>>(
      chartKey: 'trend',
      title: l10n.anlTrendTitle,
      needs: l10n.anlNeedsTrend,
      value: value,
      onRetry: () => ref.invalidate(analyticsTasksProvider),
      build: (context, points) {
        final lead = chartLead(c);
        final secondary = chartNeutral(c, 0);
        final created = points.fold<int>(0, (a, p) => a + p.created);
        final completed = points.fold<int>(0, (a, p) => a + p.completed);
        final cohort = points.fold<int>(0, (a, p) => a + p.cohortTotal);
        final cohortDone = points.fold<int>(0, (a, p) => a + p.cohortCompleted);
        return ChartBody(
          minWidth: points.length > 14 ? points.length * 22.0 : 0,
          chart: ChartDrawIn(
              builder: (context, progress) => CustomPaint(
                    painter: LinesPainter(
                      series: [
                        [for (final p in points) p.created.toDouble()],
                        [for (final p in points) p.completed.toDouble()],
                      ],
                      colors: [secondary, lead],
                      xLabels: [
                        for (final p in points) dayText(l10n, p.bucket.start)
                      ],
                      style: axisStyle(context),
                      axis: c.borderStrong,
                      progress: progress,
                    ),
                  )),
          legend: [
            (label: l10n.anlLegendCreated, color: secondary),
            (label: l10n.anlLegendCompleted, color: lead),
          ],
          summary: l10n.anlTrendSummary(
            created,
            completed,
            analyticsPercentOf(cohortDone, cohort),
          ),
          rows: [
            for (final p in points)
              (
                label: rangeText(l10n, p.bucket),
                value: l10n.anlTrendRow(p.created, p.completed),
              ),
          ],
        );
      },
    );
  }
}

// ── weekly velocity ─────────────────────────────────────────────────────────

class VelocityChart extends ConsumerWidget {
  const VelocityChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final today = ref.watch(todayProvider);
    final value = _asyncChart<List<AnalyticsTask>,
        List<({LocalDate weekStart, int count, bool isCurrent})>>(
      ref.watch(analyticsTasksProvider),
      (t) {
        final v = TaskAnalytics.weeklyVelocity(t, today: today);
        return v.every((w) => w.count == 0)
            ? const ChartResult.insufficient(needs: '')
            : ChartResult.data(v);
      },
    );
    return ChartFrame<List<({LocalDate weekStart, int count, bool isCurrent})>>(
      chartKey: 'velocity',
      title: l10n.anlVelocityTitle,
      subtitle: l10n.anlVelocitySubtitle,
      needs: l10n.anlNeedsVelocity,
      value: value,
      onRetry: () => ref.invalidate(analyticsTasksProvider),
      build: (context, weeks) {
        final avg = TaskAnalytics.averageVelocity(weeks);
        return ChartBody(
          minWidth: 0,
          chart: ChartDrawIn(
              builder: (context, progress) => CustomPaint(
                    painter: BarsPainter(
                      series: [
                        [for (final w in weeks) w.count.toDouble()],
                      ],
                      colors: [chartLead(c)],
                      xLabels: [
                        for (final w in weeks) dayText(l10n, w.weekStart)
                      ],
                      style: axisStyle(context),
                      axis: c.borderStrong,
                      showValues: true,
                      progress: progress,
                    ),
                  )),
          summary: l10n.anlVelocitySummary(oneDecimal(avg), weeks.last.count),
          rows: [
            for (final w in weeks)
              (
                label: l10n.anlWeekOf(
                  DateTime(
                      w.weekStart.year, w.weekStart.month, w.weekStart.day),
                ),
                value: '${w.count}',
              ),
          ],
        );
      },
    );
  }
}

// ── status and priority ─────────────────────────────────────────────────────

/// The status being tracked (completed) takes the lead accent; every other
/// status is a neutral step. Status colour stays on dots and chips.
Color _statusColor(TfColorSet c, TaskStatus s) => switch (s) {
      TaskStatus.completed => chartLead(c),
      TaskStatus.inProgress => chartNeutral(c, 1),
      TaskStatus.pending => chartNeutral(c, 3),
      TaskStatus.notStarted => chartNeutral(c, 2),
      TaskStatus.onHold => chartNeutral(c, 0),
      TaskStatus.cancelled => chartNeutral(c, 1),
    };

class StatusChart extends ConsumerWidget {
  const StatusChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final value =
        _asyncChart<List<AnalyticsTask>, List<CountShare<TaskStatus>>>(
      ref.watch(analyticsTasksProvider),
      (t) => TaskAnalytics.statusDistribution(t, period),
    );
    return ChartFrame<List<CountShare<TaskStatus>>>(
      chartKey: 'status',
      title: l10n.anlStatusTitle,
      needs: l10n.anlNeedsStatus,
      value: value,
      onRetry: () => ref.invalidate(analyticsTasksProvider),
      build: (context, shares) {
        final total = shares.fold<int>(0, (a, s) => a + s.count);
        final pairs = [
          for (final s in shares)
            (
              label: statusName(l10n, s.key),
              value: l10n.anlCountPercent(s.count, s.percent),
            ),
        ];
        return ChartBody(
          height: 150,
          chart: Stack(
            alignment: Alignment.center,
            children: [
              ChartDrawIn(
                  builder: (context, progress) => CustomPaint(
                        size: const Size.square(150),
                        painter: DonutPainter(
                          values: [for (final s in shares) s.count.toDouble()],
                          colors: [
                            for (final s in shares) _statusColor(c, s.key)
                          ],
                          hole: c.surface,
                          progress: progress,
                        ),
                      )),
              Text(
                '$total',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ],
          ),
          legend: [
            for (final s in shares)
              (
                label:
                    '${statusName(l10n, s.key)} ${l10n.anlCountPercent(s.count, s.percent)}',
                color: _statusColor(c, s.key),
              ),
          ],
          summary: l10n.anlStatusSummary(total, joinPairs(pairs)),
          rows: [for (final p in pairs) (label: p.label, value: p.value)],
        );
      },
    );
  }
}

class PriorityChart extends ConsumerWidget {
  const PriorityChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final value = _asyncChart<List<AnalyticsTask>, List<CountShare<Priority>>>(
      ref.watch(analyticsTasksProvider),
      (t) => TaskAnalytics.priorityDistribution(t, period),
    );
    return ChartFrame<List<CountShare<Priority>>>(
      chartKey: 'priority',
      title: l10n.anlPriorityTitle,
      needs: l10n.anlNeedsPriority,
      value: value,
      onRetry: () => ref.invalidate(analyticsTasksProvider),
      skeletonHeight: 140,
      build: (context, shares) {
        final top = shares.fold<int>(1, (a, s) => s.count > a ? s.count : a);
        final pairs = [
          for (final s in shares)
            (
              label: priorityName(l10n, s.key),
              value: l10n.anlCountPercent(s.count, s.percent),
            ),
        ];
        return ChartBody.flow(
          chart: HBarList(
            color: chartLead(c),
            items: [
              for (var i = 0; i < shares.length; i++)
                (
                  label: pairs[i].label,
                  fraction: shares[i].count / top,
                  value: pairs[i].value,
                ),
            ],
          ),
          summary: joinPairs(pairs),
          rows: [for (final p in pairs) (label: p.label, value: p.value)],
        );
      },
    );
  }
}

class TimePerPriorityChart extends ConsumerWidget {
  const TimePerPriorityChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final value = _asyncChart<List<AnalyticsTask>, List<PriorityTime>>(
      ref.watch(analyticsTasksProvider),
      (t) => TaskAnalytics.timePerPriority(t, period),
    );
    return ChartFrame<List<PriorityTime>>(
      chartKey: 'timePerPriority',
      title: l10n.anlTimePriorityTitle,
      subtitle: l10n.anlTimePrioritySubtitle,
      needs: l10n.anlNeedsTimePriority,
      value: value,
      onRetry: () => ref.invalidate(analyticsTasksProvider),
      skeletonHeight: 140,
      build: (context, list) {
        final top =
            list.fold<int>(1, (a, p) => p.avgMinutes > a ? p.avgMinutes : a);
        final pairs = [
          for (final p in list)
            (
              label: priorityName(l10n, p.priority),
              value: l10n.anlTimePriorityRow(
                minutesText(l10n, p.avgMinutes),
                p.taskCount,
              ),
            ),
        ];
        return ChartBody.flow(
          chart: HBarList(
            color: chartLead(c),
            items: [
              for (var i = 0; i < list.length; i++)
                (
                  label: pairs[i].label,
                  fraction: list[i].avgMinutes / top,
                  value: pairs[i].value,
                ),
            ],
          ),
          summary: joinPairs(pairs),
          rows: [for (final p in pairs) (label: p.label, value: p.value)],
        );
      },
    );
  }
}

// ── estimates ───────────────────────────────────────────────────────────────

class EstimatesChart extends ConsumerWidget {
  const EstimatesChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final value = _asyncChart<List<AnalyticsTask>, EstimateAccuracy>(
      ref.watch(analyticsTasksProvider),
      (t) => TaskAnalytics.estimateAccuracy(t, period),
    );
    return ChartFrame<EstimateAccuracy>(
      chartKey: 'estimates',
      title: l10n.anlEstimatesTitle,
      needs: l10n.anlNeedsEstimates,
      value: value,
      onRetry: () => ref.invalidate(analyticsTasksProvider),
      skeletonHeight: 140,
      build: (context, e) {
        final pairs = [
          (label: l10n.anlLegendOver, n: e.over),
          (label: l10n.anlLegendOnTrack, n: e.onTrack),
          (label: l10n.anlLegendUnder, n: e.under),
        ];
        final variance = e.varianceMinutes;
        return ChartBody.flow(
          chart: HBarList(
            color: chartLead(c),
            items: [
              for (final p in pairs)
                (
                  label: p.label,
                  fraction: p.n / e.total,
                  value: '${p.n}',
                ),
            ],
          ),
          summary: l10n.anlEstimatesSummary(
            e.total,
            minutesText(l10n, e.estimatedMinutes),
            minutesText(l10n, e.loggedMinutes),
            e.accuracyScore,
          ),
          rows: [
            for (final p in pairs) (label: p.label, value: '${p.n}'),
            (
              label: l10n.anlEstimatesVariance,
              value: variance == 0
                  ? l10n.anlEstimatesNoVariance
                  : (variance > 0
                      ? l10n.anlEstimatesOver(minutesText(l10n, variance))
                      : l10n.anlEstimatesUnder(minutesText(l10n, -variance))),
            ),
          ],
        );
      },
    );
  }
}

// ── hour of day heat ────────────────────────────────────────────────────────

class HeatmapChart extends ConsumerWidget {
  const HeatmapChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final value = _asyncChart<List<AnalyticsTask>, HourlyHeatmap>(
      ref.watch(analyticsTasksProvider),
      (t) => TaskAnalytics.hourlyHeatmap(t, period),
    );
    return ChartFrame<HourlyHeatmap>(
      chartKey: 'heatmap',
      title: l10n.anlHeatTitle,
      subtitle: l10n.anlHeatSubtitle,
      needs: l10n.anlNeedsHeat,
      value: value,
      onRetry: () => ref.invalidate(analyticsTasksProvider),
      build: (context, heat) {
        final days = [for (var d = 1; d <= 7; d++) weekdayShort(context, d)];
        final peakHour = heat.peakHour!;
        final peakDay = heat.peakWeekday!;
        return ChartBody(
          height: 170,
          minWidth: 460,
          chart: ChartDrawIn(
              builder: (context, progress) => CustomPaint(
                    painter: HeatPainter(
                      levels: [
                        for (var d = 1; d <= 7; d++)
                          [for (var h = 0; h < 24; h++) heat.levelAt(d, h)],
                      ],
                      rowLabels: days,
                      base: c.copperFill,
                      empty: c.surfaceSubtle,
                      style: axisStyle(context),
                      progress: progress,
                    ),
                  )),
          summary: l10n.anlHeatSummary(
            heat.total,
            days[peakDay - 1],
            l10n.anlHour(peakHour),
          ),
          rows: [
            for (var d = 1; d <= 7; d++)
              (
                label: days[d - 1],
                value: '${heat.grid[d - 1].fold<int>(0, (a, b) => a + b)}',
              ),
          ],
        );
      },
    );
  }
}

// ── burndown ────────────────────────────────────────────────────────────────

class BurndownChart extends ConsumerWidget {
  const BurndownChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final value = _asyncChart<List<AnalyticsTask>, List<BurndownPoint>>(
      ref.watch(analyticsTasksProvider),
      (t) => TaskAnalytics.burndown(t, period),
    );
    return ChartFrame<List<BurndownPoint>>(
      chartKey: 'burndown',
      title: l10n.anlBurndownTitle,
      subtitle: l10n.anlBurndownSubtitle,
      needs: l10n.anlNeedsBurndown,
      value: value,
      onRetry: () => ref.invalidate(analyticsTasksProvider),
      build: (context, points) {
        final lead = chartLead(c);
        final ideal = chartNeutral(c, 0);
        final n = points.length;
        final sampled = n <= 31
            ? points
            : [
                for (var i = 0; i < n; i++)
                  if (i % 7 == 0 || i == n - 1) points[i],
              ];
        return ChartBody(
          minWidth: n > 31 ? n * 8.0 : (n > 14 ? n * 22.0 : 0),
          chart: ChartDrawIn(
              builder: (context, progress) => CustomPaint(
                    painter: LinesPainter(
                      series: [
                        [for (final p in points) p.remaining.toDouble()],
                        [for (final p in points) p.ideal.toDouble()],
                      ],
                      colors: [lead, ideal],
                      xLabels: [for (final p in points) dayText(l10n, p.date)],
                      style: axisStyle(context),
                      axis: c.borderStrong,
                      fillFirst: true,
                      dashedLast: true,
                      progress: progress,
                    ),
                  )),
          legend: [
            (label: l10n.anlLegendRemaining, color: lead),
            (label: l10n.anlLegendIdeal, color: ideal),
          ],
          summary: l10n.anlBurndownSummary(
            points.first.remaining,
            points.last.remaining,
          ),
          rows: [
            for (final p in sampled)
              (
                label: dayText(l10n, p.date),
                value: l10n.anlBurndownRow(p.remaining, p.ideal),
              ),
          ],
        );
      },
    );
  }
}

// ── time per project and area ───────────────────────────────────────────────

class TimeShareChart extends ConsumerWidget {
  const TimeShareChart({super.key, required this.byArea});

  final bool byArea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final kind = byArea ? 'area' : 'project';
    final focus = ref.watch(analyticsFocusProvider);
    final names = ref.watch(analyticsNamesProvider(kind));
    final value = joinAsync2<FocusData, Map<String, String>,
        ChartResult<List<TimeShare>>>(
      focus,
      names,
      (f, _) => byArea
          ? TaskAnalytics.timePerArea(f.time, period)
          : TaskAnalytics.timePerProject(f.time, period),
    );
    return ChartFrame<List<TimeShare>>(
      chartKey: byArea ? 'timePerArea' : 'timePerProject',
      title: byArea ? l10n.anlTimeAreaTitle : l10n.anlTimeProjectTitle,
      needs: byArea ? l10n.anlNeedsTimeArea : l10n.anlNeedsTimeProject,
      value: value,
      onRetry: () {
        ref.invalidate(analyticsFocusProvider);
        ref.invalidate(analyticsNamesProvider(kind));
      },
      skeletonHeight: 140,
      build: (context, shares) {
        final lookup = names.asData?.value ?? const <String, String>{};
        final top =
            shares.fold<int>(1, (a, s) => s.minutes > a ? s.minutes : a);
        final pairs = [
          for (final s in shares)
            (
              label:
                  lookup[s.id] ?? (byArea ? l10n.anlNoArea : l10n.anlNoProject),
              value: '${minutesText(l10n, s.minutes)} (${s.percent}%)',
            ),
        ];
        return ChartBody.flow(
          chart: HBarList(
            color: chartLead(c),
            items: [
              for (var i = 0; i < shares.length; i++)
                (
                  label: pairs[i].label,
                  fraction: shares[i].minutes / top,
                  value: pairs[i].value,
                ),
            ],
          ),
          summary: joinPairs(pairs.take(6)),
          rows: [for (final p in pairs) (label: p.label, value: p.value)],
        );
      },
    );
  }
}

// ── focus ───────────────────────────────────────────────────────────────────

class FocusChart extends ConsumerWidget {
  const FocusChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final value = _asyncChart<FocusData, FocusTotals>(
      ref.watch(analyticsFocusProvider),
      (f) => ActivityAnalytics.focusTotals(f.sessions, period),
    );
    return ChartFrame<FocusTotals>(
      chartKey: 'focus',
      title: l10n.anlFocusTitle,
      needs: l10n.anlNeedsFocus,
      value: value,
      onRetry: () => ref.invalidate(analyticsFocusProvider),
      build: (context, f) {
        // Days for a short period, weeks or months for a long one.
        final buckets = bucketsFor(period, bucketFor(period));
        final values = [
          for (final b in buckets)
            f.daily
                .where((d) => b.contains(d.date))
                .fold<int>(0, (a, d) => a + d.minutes)
                .toDouble(),
        ];
        final best = ActivityAnalytics.bestFocusWeekday(f);
        return ChartBody(
          minWidth: buckets.length > 14 ? buckets.length * 22.0 : 0,
          chart: ChartDrawIn(
              builder: (context, progress) => CustomPaint(
                    painter: BarsPainter(
                      series: [values],
                      colors: [chartLead(c)],
                      xLabels: [
                        for (final b in buckets) dayText(l10n, b.start)
                      ],
                      style: axisStyle(context),
                      axis: c.borderStrong,
                      progress: progress,
                    ),
                  )),
          summary: l10n.anlFocusSummary(
            minutesText(l10n, f.totalMinutes),
            f.sessions,
            f.activeDays,
            minutesText(l10n, f.averageSessionMinutes),
          ),
          rows: [
            (
              label: l10n.anlFocusTotal,
              value: minutesText(l10n, f.totalMinutes),
            ),
            (label: l10n.anlFocusSessions, value: '${f.sessions}'),
            (label: l10n.anlFocusActiveDays, value: '${f.activeDays}'),
            (
              label: l10n.anlFocusAverageDay,
              value: minutesText(l10n, f.averageActiveDayMinutes),
            ),
            if (f.bestDay != null)
              (
                label: l10n.anlFocusBestDay,
                value:
                    '${dayText(l10n, f.bestDay!)}, ${minutesText(l10n, f.bestDayMinutes)}',
              ),
            if (best != null)
              (
                label: l10n.anlFocusBestWeekday,
                value: weekdayShort(context, best),
              ),
          ],
        );
      },
    );
  }
}

// ── habits ──────────────────────────────────────────────────────────────────

class HabitsChart extends ConsumerWidget {
  const HabitsChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final names = ref.watch(analyticsNamesProvider('habit'));
    final value = joinAsync2<List<AnalyticsHabitDay>, Map<String, String>,
        ChartResult<HabitRates>>(
      ref.watch(analyticsHabitDaysProvider),
      names,
      (d, _) => ActivityAnalytics.habitRates(d, period),
    );
    return ChartFrame<HabitRates>(
      chartKey: 'habits',
      title: l10n.anlHabitsTitle,
      needs: l10n.anlNeedsHabits,
      value: value,
      onRetry: () {
        ref.invalidate(analyticsHabitDaysProvider);
        ref.invalidate(analyticsNamesProvider('habit'));
      },
      skeletonHeight: 140,
      build: (context, rates) {
        final lookup = names.asData?.value ?? const <String, String>{};
        final pairs = [
          for (final r in rates.perHabit)
            (
              label: lookup[r.habitId] ?? l10n.anlHabitGone,
              value: l10n.anlHabitRow(r.percent, r.done, r.eligible),
            ),
        ];
        return ChartBody.flow(
          chart: HBarList(
            color: chartLead(c),
            items: [
              for (var i = 0; i < rates.perHabit.length; i++)
                (
                  label: pairs[i].label,
                  fraction: rates.perHabit[i].percent / 100,
                  value: pairs[i].value,
                ),
            ],
          ),
          summary: l10n.anlHabitsSummary(
            rates.percent,
            rates.done,
            rates.eligible,
          ),
          rows: [for (final p in pairs) (label: p.label, value: p.value)],
        );
      },
    );
  }
}

// ── mood ────────────────────────────────────────────────────────────────────

String strengthText(AppLocalizations l10n, CorrelationStrength s) =>
    switch (s) {
      CorrelationStrength.strongPositive => l10n.anlMoodStrongPositive,
      CorrelationStrength.moderatePositive => l10n.anlMoodModeratePositive,
      CorrelationStrength.weak => l10n.anlMoodWeak,
      CorrelationStrength.moderateNegative => l10n.anlMoodModerateNegative,
      CorrelationStrength.strongNegative => l10n.anlMoodStrongNegative,
    };

class MoodChart extends ConsumerWidget {
  const MoodChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final period = ref.watch(analyticsPeriodProvider);
    final moods = ref.watch(analyticsMoodsProvider);
    final tasks = ref.watch(analyticsTasksProvider);
    final focus = ref.watch(analyticsFocusProvider);
    final joined = joinAll<ChartResult<MoodCorrelation>>(
      [moods, tasks, focus],
      () => ActivityAnalytics.moodVsProductivity(
        moods: moods.requireValue,
        focus: focus.requireValue.sessions,
        tasks: tasks.requireValue,
        period: period,
      ),
    );
    return ChartFrame<MoodCorrelation>(
      chartKey: 'mood',
      title: l10n.anlMoodTitle,
      subtitle: l10n.anlMoodSubtitle,
      needs: l10n.anlNeedsMood,
      value: joined,
      onRetry: () {
        ref.invalidate(analyticsMoodsProvider);
        ref.invalidate(analyticsTasksProvider);
        ref.invalidate(analyticsFocusProvider);
      },
      build: (context, m) {
        return ChartBody(
          height: 190,
          chart: ChartDrawIn(
              builder: (context, progress) => CustomPaint(
                    painter: ScatterPainter(
                      points: [
                        for (final p in m.points)
                          Offset(p.mood.toDouble(), p.productivity.toDouble()),
                      ],
                      color: chartLead(c),
                      style: axisStyle(context),
                      axis: c.borderStrong,
                      progress: progress,
                    ),
                  )),
          summary: l10n.anlMoodSummary(
            strengthText(l10n, m.strength),
            m.r.toStringAsFixed(2),
            m.points.length,
          ),
          rows: [
            for (final p in m.points)
              (
                label: dayText(l10n, p.date),
                value: l10n.anlMoodRow(
                  p.mood,
                  p.productivity,
                  minutesText(l10n, p.focusMinutes),
                  p.tasksDone,
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── goals ───────────────────────────────────────────────────────────────────

typedef GoalLine = ({AnalyticsGoal goal, GoalPace pace});

class GoalsChart extends ConsumerWidget {
  const GoalsChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final today = ref.watch(todayProvider);
    final value = _asyncChart<List<AnalyticsGoal>, List<GoalLine>>(
      ref.watch(analyticsGoalsProvider),
      (goals) {
        final lines = <GoalLine>[];
        for (final g in goals) {
          final p = ActivityAnalytics.goalPace(g, today);
          if (p.dataOrNull case final pace?) lines.add((goal: g, pace: pace));
        }
        return lines.isEmpty
            ? const ChartResult.insufficient(needs: '')
            : ChartResult.data(lines);
      },
    );
    return ChartFrame<List<GoalLine>>(
      chartKey: 'goals',
      title: l10n.anlGoalsTitle,
      needs: l10n.anlNeedsGoals,
      value: value,
      onRetry: () => ref.invalidate(analyticsGoalsProvider),
      skeletonHeight: 120,
      build: (context, lines) {
        final pairs = [
          for (final l in lines)
            (
              label: l.goal.name,
              value: l10n.anlGoalRow(
                l.pace.progressPercent,
                l.pace.onTrack ? l10n.anlGoalOnTrack : l10n.anlGoalBehind,
              ),
            ),
        ];
        return ChartBody.flow(
          chart: HBarList(
            color: chartLead(c),
            items: [
              for (var i = 0; i < lines.length; i++)
                (
                  label: pairs[i].label,
                  fraction: lines[i].pace.progressPercent / 100,
                  value: pairs[i].value,
                ),
            ],
          ),
          summary: joinPairs(pairs.take(6)),
          rows: [
            for (var i = 0; i < lines.length; i++)
              (
                label: pairs[i].label,
                value: l10n.anlGoalDetail(
                  lines[i].pace.progressPercent,
                  lines[i].pace.timePercent,
                  lines[i].pace.projectedPercent,
                  lines[i].pace.daysLeft,
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── monthly report ──────────────────────────────────────────────────────────

class MonthlyChart extends ConsumerWidget {
  const MonthlyChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final period = ref.watch(analyticsPeriodProvider);
    final month = LocalMonth.of(period.end);
    final monthName = l10n.anlMonth(DateTime(month.year, month.month));
    final tasks = ref.watch(analyticsTasksProvider);
    final focus = ref.watch(analyticsFocusProvider);
    final moods = ref.watch(analyticsMoodsProvider);
    final habits = ref.watch(analyticsHabitDaysProvider);
    final ready = joinAll<ChartResult<MonthlyReport>>(
      [tasks, focus, moods, habits],
      () => ActivityAnalytics.monthlyReport(
        month: month,
        tasks: tasks.requireValue,
        focus: focus.requireValue.sessions,
        moods: moods.requireValue,
        habitDays: habits.requireValue,
      ),
    );
    return ChartFrame<MonthlyReport>(
      chartKey: 'monthly',
      title: l10n.anlMonthlyTitle(monthName),
      needs: l10n.anlNeedsMonthly(monthName),
      value: ready,
      onRetry: () {
        ref.invalidate(analyticsTasksProvider);
        ref.invalidate(analyticsFocusProvider);
        ref.invalidate(analyticsMoodsProvider);
        ref.invalidate(analyticsHabitDaysProvider);
      },
      skeletonHeight: 120,
      build: (context, r) {
        final rows = <ChartRow>[
          (label: l10n.anlMonthlyCreated, value: '${r.tasksCreated}'),
          (label: l10n.anlMonthlyCompleted, value: '${r.tasksCompleted}'),
          (
            label: l10n.anlMonthlyFocus,
            value: l10n.anlMonthlyFocusValue(
              minutesText(l10n, r.focusMinutes),
              r.focusSessions,
            ),
          ),
          if (r.averageMood != null)
            (
              label: l10n.anlMonthlyMood,
              value: l10n.anlMonthlyMoodValue(
                oneDecimal(r.averageMood!),
                r.moodDays,
              ),
            ),
          if (r.habitPercent != null)
            (label: l10n.anlMonthlyHabits, value: '${r.habitPercent}%'),
          for (final cat in r.topCategories)
            (
              label: l10n.anlMonthlyCategory(cat.category),
              value: '${cat.count}',
            ),
        ];
        return ChartBody.flow(
          chart: Column(
            children: [
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(child: Text(row.label)),
                      const SizedBox(width: TfSpacing.s3),
                      Flexible(
                        child: Text(
                          row.value,
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          summary: l10n.anlMonthlySummary(r.tasksCompleted, r.tasksCreated),
          rows: const [],
        );
      },
    );
  }
}
