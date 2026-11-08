/// Task analytics: completion, trends, velocity, distributions, estimate
/// accuracy, heatmap, burndown and time allocation.
///
/// Ported from the old app's analytics components where they had logic, with
/// two deliberate changes noted where they apply: cancelled tasks are left out
/// of completion rates (cancelled work is not failed work), and every date is
/// a local calendar day rather than the first ten characters of a UTC string.
library;

import '../enums/priority.dart';
import '../enums/task_status.dart';
import '../time/week_math.dart';
import '../value_objects/local_date.dart';
import 'analytics_core.dart';

/// Completed over total for a cohort of tasks.
final class CompletionRate {
  const CompletionRate({required this.completed, required this.total});

  final int completed;
  final int total;

  /// Integer percent, half up.
  int get percent => analyticsPercentOf(completed, total);
}

/// One bucket of a trend.
final class TrendPoint {
  const TrendPoint({
    required this.bucket,
    required this.created,
    required this.completed,
    required this.cohortCompleted,
    required this.cohortTotal,
  });

  final DayBucket bucket;

  /// Tasks created in the bucket (cancelled excluded).
  final int created;

  /// Tasks completed in the bucket.
  final int completed;

  /// Of the tasks created in the bucket, how many are completed now.
  final int cohortCompleted;
  final int cohortTotal;

  int get ratePercent => analyticsPercentOf(cohortCompleted, cohortTotal);
}

/// One count in a distribution.
final class CountShare<K> {
  const CountShare(this.key, this.count, this.percent);

  final K key;
  final int count;
  final int percent;
}

/// Average tracked time for one priority.
final class PriorityTime {
  const PriorityTime({
    required this.priority,
    required this.avgMinutes,
    required this.taskCount,
    required this.totalMinutes,
  });

  final Priority priority;

  /// Mean minutes per task, rounded half up.
  final int avgMinutes;
  final int taskCount;
  final int totalMinutes;
}

/// Estimate against actual.
final class EstimateAccuracy {
  const EstimateAccuracy({
    required this.total,
    required this.over,
    required this.onTrack,
    required this.under,
    required this.estimatedMinutes,
    required this.loggedMinutes,
  });

  /// Tasks with both an estimate and logged time.
  final int total;

  /// More than 10% over the estimate.
  final int over;

  /// Within 10% either way.
  final int onTrack;

  /// More than 10% under the estimate.
  final int under;
  final int estimatedMinutes;
  final int loggedMinutes;

  /// `round((onTrack + under / 2) / total * 100)`, the old accuracy score.
  int get accuracyScore => ((onTrack + under * 0.5) * 100 / total).round();

  /// Logged minus estimated over all tasks measured.
  int get varianceMinutes => loggedMinutes - estimatedMinutes;
}

/// Completions by weekday and hour.
final class HourlyHeatmap {
  const HourlyHeatmap({required this.grid, required this.total});

  /// `grid[weekday - 1][hour]`, Monday first.
  final List<List<int>> grid;
  final int total;

  int get max => grid.expand((r) => r).fold<int>(0, (a, b) => a > b ? a : b);

  /// The hour with the most completions across all weekdays (ties go to the
  /// earlier hour), or null with no data.
  int? get peakHour {
    if (total == 0) return null;
    var best = 0;
    var bestCount = -1;
    for (var h = 0; h < 24; h++) {
      final c = grid.fold<int>(0, (s, row) => s + row[h]);
      if (c > bestCount) {
        bestCount = c;
        best = h;
      }
    }
    return best;
  }

  /// The ISO weekday with the most completions (ties go to the earlier day).
  int? get peakWeekday {
    if (total == 0) return null;
    var best = 1;
    var bestCount = -1;
    for (var w = 0; w < 7; w++) {
      final c = grid[w].fold<int>(0, (s, v) => s + v);
      if (c > bestCount) {
        bestCount = c;
        best = w + 1;
      }
    }
    return best;
  }

  /// Heat level 0..4 of a cell, by share of the busiest cell (the old
  /// thresholds: 0, under 25%, 25%, 50%, 75%).
  int levelAt(int weekday, int hour) {
    final v = grid[weekday - 1][hour];
    if (v == 0 || max == 0) return 0;
    final r = v / max;
    if (r >= 0.75) return 4;
    if (r >= 0.5) return 3;
    if (r >= 0.25) return 2;
    return 1;
  }
}

/// One day of a burndown.
final class BurndownPoint {
  const BurndownPoint(this.date, this.remaining, this.ideal);

  final LocalDate date;

  /// Tasks open at the end of the day.
  final int remaining;

  /// The straight line from the opening count to zero.
  final int ideal;
}

/// Time attributed to one project or area.
final class TimeShare {
  const TimeShare(this.id, this.minutes, this.percent);

  /// The project or area id, or null for time with none.
  final String? id;
  final int minutes;
  final int percent;
}

/// The task calculators.
abstract final class TaskAnalytics {
  /// Completion rate of the tasks **created in [period]**, cancelled ones
  /// excluded. Insufficient with no such tasks.
  static ChartResult<CompletionRate> completionRate(
    Iterable<AnalyticsTask> tasks,
    AnalyticsPeriod period,
  ) {
    final cohort = tasks.where(
      (t) =>
          !t.isCancelled &&
          t.createdOn != null &&
          period.contains(t.createdOn!),
    );
    final total = cohort.length;
    if (total == 0) {
      return const ChartResult.insufficient(
        needs: 'at least one task created in this period',
      );
    }
    return ChartResult.data(
      CompletionRate(
        completed: cohort.where((t) => t.isCompleted).length,
        total: total,
      ),
    );
  }

  /// Created, completed and cohort rate per bucket across [period].
  ///
  /// Insufficient with fewer than two buckets that hold any task (a trend of
  /// one point is not a trend).
  static ChartResult<List<TrendPoint>> completionTrend(
    Iterable<AnalyticsTask> tasks,
    AnalyticsPeriod period, {
    BucketSize size = BucketSize.week,
    WeekStart weekStart = WeekStart.monday,
  }) {
    final list = tasks.toList();
    final points = <TrendPoint>[];
    for (final b in bucketsFor(period, size, weekStart: weekStart)) {
      final created = list.where(
        (t) =>
            !t.isCancelled && t.createdOn != null && b.contains(t.createdOn!),
      );
      final completed = list.where(
        (t) =>
            t.isCompleted &&
            t.completedOn != null &&
            b.contains(t.completedOn!),
      );
      points.add(
        TrendPoint(
          bucket: b,
          created: created.length,
          completed: completed.length,
          cohortCompleted: created.where((t) => t.isCompleted).length,
          cohortTotal: created.length,
        ),
      );
    }
    final active = points.where((p) => p.created > 0 || p.completed > 0).length;
    if (active < 2) {
      return const ChartResult.insufficient(
        needs: 'task activity in at least two weeks of this period',
      );
    }
    return ChartResult.data(points);
  }

  /// Tasks completed per week for the last [weeks] weeks ending in the week of
  /// [today] (the old "weekly velocity", 12 weeks). Always returns [weeks]
  /// points; the last is the current, partial week.
  static List<({LocalDate weekStart, int count, bool isCurrent})>
  weeklyVelocity(
    Iterable<AnalyticsTask> tasks, {
    required LocalDate today,
    int weeks = 12,
    WeekStart weekStart = WeekStart.monday,
  }) {
    final thisWeek = startOfWeek(today, weekStart: weekStart);
    final done = tasks
        .where((t) => t.isCompleted && t.completedOn != null)
        .map((t) => t.completedOn!)
        .toList();
    return [
      for (var i = weeks - 1; i >= 0; i--)
        (
          weekStart: thisWeek.addDays(-7 * i),
          count: done
              .where(
                (d) => d.isBetween(
                  thisWeek.addDays(-7 * i),
                  thisWeek.addDays(-7 * i + 6),
                ),
              )
              .length,
          isCurrent: i == 0,
        ),
    ];
  }

  /// Mean completions per week over the weeks of [velocity] (the old "avg
  /// tasks completed per week").
  static double averageVelocity(
    List<({LocalDate weekStart, int count, bool isCurrent})> velocity,
  ) => velocity.isEmpty
      ? 0
      : velocity.fold<int>(0, (s, p) => s + p.count) / velocity.length;

  /// Tasks in [period] by status, in the status declaration order, empty
  /// statuses left out.
  static ChartResult<List<CountShare<TaskStatus>>> statusDistribution(
    Iterable<AnalyticsTask> tasks,
    AnalyticsPeriod period,
  ) {
    final scope = tasks.where((t) => t.inPeriod(period)).toList();
    if (scope.isEmpty) {
      return const ChartResult.insufficient(
        needs: 'at least one task created, due or completed in this period',
      );
    }
    return ChartResult.data([
      for (final s in TaskStatus.values)
        if (scope.any((t) => t.status == s))
          CountShare(
            s,
            scope.where((t) => t.status == s).length,
            analyticsPercentOf(
              scope.where((t) => t.status == s).length,
              scope.length,
            ),
          ),
    ]);
  }

  /// Tasks in [period] by priority, most urgent first, tasks with no priority
  /// left out.
  static ChartResult<List<CountShare<Priority>>> priorityDistribution(
    Iterable<AnalyticsTask> tasks,
    AnalyticsPeriod period,
  ) {
    final scope = tasks
        .where((t) => t.inPeriod(period) && t.priority != null)
        .toList();
    if (scope.isEmpty) {
      return const ChartResult.insufficient(
        needs: 'at least one task with a priority in this period',
      );
    }
    return ChartResult.data([
      for (final p in Priority.values)
        if (scope.any((t) => t.priority == p))
          CountShare(
            p,
            scope.where((t) => t.priority == p).length,
            analyticsPercentOf(
              scope.where((t) => t.priority == p).length,
              scope.length,
            ),
          ),
    ]);
  }

  /// Average tracked minutes per task, by priority, over tasks in [period]
  /// that have time logged.
  static ChartResult<List<PriorityTime>> timePerPriority(
    Iterable<AnalyticsTask> tasks,
    AnalyticsPeriod period,
  ) {
    final scope = tasks
        .where(
          (t) =>
              t.inPeriod(period) && t.loggedMinutes > 0 && t.priority != null,
        )
        .toList();
    if (scope.isEmpty) {
      return const ChartResult.insufficient(
        needs: 'time logged on tasks that have a priority',
      );
    }
    return ChartResult.data([
      for (final p in Priority.values)
        if (scope.any((t) => t.priority == p))
          () {
            final of = scope.where((t) => t.priority == p).toList();
            final total = of.fold<int>(0, (s, t) => s + t.loggedMinutes);
            return PriorityTime(
              priority: p,
              avgMinutes: (total / of.length).round(),
              taskCount: of.length,
              totalMinutes: total,
            );
          }(),
    ]);
  }

  /// Estimate against logged time for tasks in [period] with both. Over and
  /// under are judged at 10%: `(logged - estimate) / estimate`.
  static ChartResult<EstimateAccuracy> estimateAccuracy(
    Iterable<AnalyticsTask> tasks,
    AnalyticsPeriod period,
  ) {
    final both = tasks
        .where(
          (t) =>
              t.inPeriod(period) &&
              (t.estimateMinutes ?? 0) > 0 &&
              t.loggedMinutes > 0,
        )
        .toList();
    if (both.isEmpty) {
      return const ChartResult.insufficient(
        needs: 'tasks with both an estimate and logged time',
      );
    }
    var over = 0;
    var under = 0;
    var on = 0;
    var est = 0;
    var log = 0;
    for (final t in both) {
      final e = t.estimateMinutes!;
      est += e;
      log += t.loggedMinutes;
      // Integer form of pct > 10 / pct < -10 with pct = (logged - e) * 100 / e.
      final diff100 = (t.loggedMinutes - e) * 100;
      if (diff100 > 10 * e) {
        over++;
      } else if (diff100 < -10 * e) {
        under++;
      } else {
        on++;
      }
    }
    return ChartResult.data(
      EstimateAccuracy(
        total: both.length,
        over: over,
        onTrack: on,
        under: under,
        estimatedMinutes: est,
        loggedMinutes: log,
      ),
    );
  }

  /// Share of tasks completed in [period] that were completed after their due
  /// date (the old "overdue rate"). Insufficient with no completions.
  static ChartResult<CompletionRate> lateCompletionRate(
    Iterable<AnalyticsTask> tasks,
    AnalyticsPeriod period,
  ) {
    final done = tasks.where(
      (t) =>
          t.isCompleted &&
          t.completedOn != null &&
          period.contains(t.completedOn!),
    );
    if (done.isEmpty) {
      return const ChartResult.insufficient(
        needs: 'at least one task completed in this period',
      );
    }
    return ChartResult.data(
      CompletionRate(
        completed: done.where((t) => t.completedLate).length,
        total: done.length,
      ),
    );
  }

  /// Completions by weekday and stored local hour in [period]. Tasks with no
  /// stored hour are left out (and say so by lowering the total).
  static ChartResult<HourlyHeatmap> hourlyHeatmap(
    Iterable<AnalyticsTask> tasks,
    AnalyticsPeriod period,
  ) {
    final grid = List.generate(7, (_) => List.filled(24, 0));
    var total = 0;
    for (final t in tasks) {
      if (!t.isCompleted ||
          t.completedOn == null ||
          t.completedHour == null ||
          !period.contains(t.completedOn!)) {
        continue;
      }
      final h = t.completedHour!;
      if (h < 0 || h > 23) continue;
      grid[t.completedOn!.weekday - 1][h]++;
      total++;
    }
    if (total < 5) {
      return const ChartResult.insufficient(
        needs: 'at least 5 completed tasks with a recorded time of day',
      );
    }
    return ChartResult.data(HourlyHeatmap(grid: grid, total: total));
  }

  /// Open tasks at the end of each day of [period], against an ideal straight
  /// line from the opening count to zero.
  ///
  /// A task is open on a day when it was created on or before it (a task with
  /// no creation date counts from the start) and not completed by the end of
  /// it. Cancelled tasks are never counted.
  static ChartResult<List<BurndownPoint>> burndown(
    Iterable<AnalyticsTask> tasks,
    AnalyticsPeriod period,
  ) {
    final live = tasks.where((t) => !t.isCancelled).toList();
    bool openOn(AnalyticsTask t, LocalDate d) {
      if (t.createdOn != null && t.createdOn!.isAfter(d)) return false;
      if (t.isCompleted &&
          t.completedOn != null &&
          !t.completedOn!.isAfter(d)) {
        return false;
      }
      return true;
    }

    final opening = live
        .where((t) => openOn(t, period.start.addDays(-1)))
        .length;
    final everOpen = live.where(
      (t) => t.createdOn == null || !t.createdOn!.isAfter(period.end),
    );
    if (everOpen.isEmpty) {
      return const ChartResult.insufficient(
        needs: 'at least one open task in this period',
      );
    }
    final points = <BurndownPoint>[];
    final days = period.days;
    // The ideal starts from what was open going in, or the day-one count when
    // the period opens with an empty board.
    final dayOne = live.where((t) => openOn(t, period.start)).length;
    final base = opening > 0 ? opening : dayOne;
    for (var i = 0; i < days; i++) {
      final d = period.start.addDays(i);
      final ideal = base - base * (i + 1) / days;
      points.add(
        BurndownPoint(
          d,
          live.where((t) => openOn(t, d)).length,
          ideal < 0 ? 0 : ideal.round(),
        ),
      );
    }
    return ChartResult.data(points);
  }

  /// Tracked minutes by project, most first, with `null` for time on no
  /// project. Insufficient with no time in [period].
  static ChartResult<List<TimeShare>> timePerProject(
    Iterable<AnalyticsTimeEntry> entries,
    AnalyticsPeriod period,
  ) => _timeBy(entries, period, (e) => e.projectId, 'a project');

  /// Tracked minutes by area, most first.
  static ChartResult<List<TimeShare>> timePerArea(
    Iterable<AnalyticsTimeEntry> entries,
    AnalyticsPeriod period,
  ) => _timeBy(entries, period, (e) => e.areaId, 'an area');

  static ChartResult<List<TimeShare>> _timeBy(
    Iterable<AnalyticsTimeEntry> entries,
    AnalyticsPeriod period,
    String? Function(AnalyticsTimeEntry) key,
    String noun,
  ) {
    final sums = <String?, int>{};
    var total = 0;
    for (final e in entries) {
      if (!period.contains(e.date) || e.minutes <= 0) continue;
      final k = key(e);
      sums[k] = (sums[k] ?? 0) + e.minutes;
      total += e.minutes;
    }
    if (total == 0) {
      return ChartResult.insufficient(
        needs: 'tracked time in this period, assigned to $noun',
      );
    }
    final rows = sums.entries.toList()
      ..sort((a, b) {
        final c = b.value.compareTo(a.value);
        if (c != 0) return c;
        // Stable: named first, then by id; the "none" row last on a tie.
        if (a.key == null) return 1;
        if (b.key == null) return -1;
        return a.key!.compareTo(b.key!);
      });
    return ChartResult.data([
      for (final r in rows)
        TimeShare(r.key, r.value, analyticsPercentOf(r.value, total)),
    ]);
  }
}
