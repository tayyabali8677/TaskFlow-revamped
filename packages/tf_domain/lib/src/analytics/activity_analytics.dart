/// Focus, habit, mood, goal, productivity and streak analytics, plus the
/// monthly report. Pure functions over the records in `analytics_core.dart`.
library;

import 'dart:math' as math;

import '../value_objects/local_date.dart';
import '../value_objects/local_month.dart';
import 'analytics_core.dart';

/// Focus totals for a period.
final class FocusTotals {
  const FocusTotals({
    required this.totalMinutes,
    required this.sessions,
    required this.activeDays,
    required this.bestDayMinutes,
    this.bestDay,
    required this.minutesByWeekday,
    required this.daily,
  });

  final int totalMinutes;
  final int sessions;

  /// Days with at least one session.
  final int activeDays;
  final int bestDayMinutes;
  final LocalDate? bestDay;

  /// Minutes by ISO weekday, index 0 = Monday.
  final List<int> minutesByWeekday;

  /// Minutes for every day of the period, oldest first, zero where none.
  final List<({LocalDate date, int minutes})> daily;

  /// Mean session length, rounded half up.
  int get averageSessionMinutes =>
      sessions == 0 ? 0 : (totalMinutes / sessions).round();

  /// Mean minutes over the days that had focus, rounded half up.
  int get averageActiveDayMinutes =>
      activeDays == 0 ? 0 : (totalMinutes / activeDays).round();
}

/// One habit's rate in a period.
final class HabitRate {
  const HabitRate({
    required this.habitId,
    required this.done,
    required this.eligible,
  });

  final String habitId;
  final int done;

  /// Scheduled days that count: not skipped.
  final int eligible;

  int get percent => analyticsPercentOf(done, eligible);
}

/// Habit completion rates for a period.
final class HabitRates {
  const HabitRates({
    required this.perHabit,
    required this.done,
    required this.eligible,
    required this.dailyPercent,
  });

  /// Sorted by rate, best first, then by id.
  final List<HabitRate> perHabit;
  final int done;
  final int eligible;

  /// Overall percent across every habit.
  int get percent => analyticsPercentOf(done, eligible);

  /// For each day with an eligible habit: the percent done that day.
  final List<({LocalDate date, int percent})> dailyPercent;
}

/// A paired day for the mood chart.
final class MoodPoint {
  const MoodPoint({
    required this.date,
    required this.mood,
    required this.focusMinutes,
    required this.tasksDone,
    required this.productivity,
  });

  final LocalDate date;
  final int mood;
  final int focusMinutes;
  final int tasksDone;
  final int productivity;
}

/// How strongly mood and productivity move together.
enum CorrelationStrength {
  strongPositive,
  moderatePositive,
  weak,
  moderateNegative,
  strongNegative,
}

/// Mood against productivity.
final class MoodCorrelation {
  const MoodCorrelation({required this.points, required this.r});

  final List<MoodPoint> points;

  /// Pearson r, -1..1. Zero when either series is constant.
  final double r;

  /// The old chart's labels: above 0.6 strong, above 0.3 moderate, between
  /// -0.3 and 0.3 weak, and the mirror for negatives.
  CorrelationStrength get strength {
    if (r > 0.6) return CorrelationStrength.strongPositive;
    if (r > 0.3) return CorrelationStrength.moderatePositive;
    if (r > -0.3) return CorrelationStrength.weak;
    if (r > -0.6) return CorrelationStrength.moderateNegative;
    return CorrelationStrength.strongNegative;
  }
}

/// Progress and pace of one goal.
final class GoalPace {
  const GoalPace({
    required this.goalId,
    required this.progressPercent,
    required this.timePercent,
    required this.velocity,
    required this.projectedPercent,
    required this.onTrack,
    required this.daysLeft,
  });

  final String goalId;

  /// Mean of the key results' percent complete, rounded.
  final int progressPercent;

  /// How much of the goal's window has passed.
  final int timePercent;

  /// Progress per percent of time: 1.0 is exactly on pace.
  final double velocity;

  /// `min(100, velocity * 100)`, rounded.
  final int projectedPercent;

  /// Projected to reach at least 75%.
  final bool onTrack;
  final int daysLeft;
}

/// The current and longest run of consecutive active days.
final class ActivityStreakSummary {
  const ActivityStreakSummary({
    required this.current,
    required this.longest,
    required this.activeDaysInPeriod,
    this.lastActive,
  });

  final int current;
  final int longest;
  final int activeDaysInPeriod;
  final LocalDate? lastActive;
}

/// One cell of a calendar heatmap.
final class HeatCell {
  const HeatCell(this.date, this.count, this.level);

  final LocalDate date;
  final int count;

  /// 0..4.
  final int level;
}

/// A productivity score for a period.
final class ProductivityScore {
  const ProductivityScore({
    required this.score,
    required this.completionPercent,
    required this.onTimePercent,
    required this.focusDaysPercent,
  });

  /// 0..100.
  final int score;

  /// Each component, or null when there was nothing to measure it from.
  final int? completionPercent;
  final int? onTimePercent;
  final int? focusDaysPercent;
}

/// The month in review.
final class MonthlyReport {
  const MonthlyReport({
    required this.month,
    required this.tasksCreated,
    required this.tasksCompleted,
    required this.focusMinutes,
    required this.focusSessions,
    required this.averageMood,
    required this.moodDays,
    required this.habitPercent,
    required this.topCategories,
  });

  final LocalMonth month;
  final int tasksCreated;
  final int tasksCompleted;
  final int focusMinutes;
  final int focusSessions;

  /// Mean mood 1..5, or null when none was logged.
  final double? averageMood;
  final int moodDays;

  /// Habit completion percent, or null with no scheduled habit days.
  final int? habitPercent;

  /// The three categories with the most completed tasks (ties by name).
  final List<({String category, int count})> topCategories;
}

/// Calculators over activity records.
abstract final class ActivityAnalytics {
  // -- focus ------------------------------------------------------------------

  /// Focus totals for [period].
  static ChartResult<FocusTotals> focusTotals(
    Iterable<AnalyticsFocus> sessions,
    AnalyticsPeriod period,
  ) {
    final inRange = sessions
        .where((s) => period.contains(s.date) && s.minutes > 0)
        .toList();
    if (inRange.isEmpty) {
      return const ChartResult.insufficient(
        needs: 'at least one finished focus session in this period',
      );
    }
    final byDay = <LocalDate, int>{};
    final byWeekday = List.filled(7, 0);
    var total = 0;
    for (final s in inRange) {
      byDay[s.date] = (byDay[s.date] ?? 0) + s.minutes;
      byWeekday[s.date.weekday - 1] += s.minutes;
      total += s.minutes;
    }
    LocalDate? bestDay;
    var best = 0;
    for (final e in byDay.entries) {
      if (e.value > best || (e.value == best && e.key.isBefore(bestDay!))) {
        best = e.value;
        bestDay = e.key;
      }
    }
    return ChartResult.data(
      FocusTotals(
        totalMinutes: total,
        sessions: inRange.length,
        activeDays: byDay.length,
        bestDayMinutes: best,
        bestDay: bestDay,
        minutesByWeekday: List.unmodifiable(byWeekday),
        daily: [
          for (final d in period.dates) (date: d, minutes: byDay[d] ?? 0),
        ],
      ),
    );
  }

  /// Total focus minutes in [period], zero when none (for comparisons).
  static int focusMinutes(
    Iterable<AnalyticsFocus> sessions,
    AnalyticsPeriod period,
  ) => sessions
      .where((s) => period.contains(s.date))
      .fold<int>(0, (a, s) => a + s.minutes);

  // -- habits -----------------------------------------------------------------

  /// Habit completion rates for [period]. A skipped day counts for neither
  /// side.
  static ChartResult<HabitRates> habitRates(
    Iterable<AnalyticsHabitDay> days,
    AnalyticsPeriod period,
  ) {
    final counted = days
        .where((d) => period.contains(d.date) && !d.skipped)
        .toList();
    if (counted.isEmpty) {
      return const ChartResult.insufficient(
        needs: 'at least one scheduled habit day in this period',
      );
    }
    final perHabit = <String, ({int done, int eligible})>{};
    final perDay = <LocalDate, ({int done, int eligible})>{};
    var done = 0;
    for (final d in counted) {
      final h = perHabit[d.habitId] ?? (done: 0, eligible: 0);
      perHabit[d.habitId] = (
        done: h.done + (d.done ? 1 : 0),
        eligible: h.eligible + 1,
      );
      final p = perDay[d.date] ?? (done: 0, eligible: 0);
      perDay[d.date] = (
        done: p.done + (d.done ? 1 : 0),
        eligible: p.eligible + 1,
      );
      if (d.done) done++;
    }
    final rates =
        [
          for (final e in perHabit.entries)
            HabitRate(
              habitId: e.key,
              done: e.value.done,
              eligible: e.value.eligible,
            ),
        ]..sort((a, b) {
          final c =
              b.done * a.eligible - a.done * b.eligible; // b.rate - a.rate
          return c != 0 ? c : a.habitId.compareTo(b.habitId);
        });
    final dates = perDay.keys.toList()..sort();
    return ChartResult.data(
      HabitRates(
        perHabit: rates,
        done: done,
        eligible: counted.length,
        dailyPercent: [
          for (final d in dates)
            (
              date: d,
              percent: analyticsPercentOf(perDay[d]!.done, perDay[d]!.eligible),
            ),
        ],
      ),
    );
  }

  // -- mood -------------------------------------------------------------------

  /// The old daily productivity figure: `round(focusMinutes / 60 * 5 +
  /// tasksDone * 2)`.
  static int dailyProductivity({
    required int focusMinutes,
    required int tasksDone,
  }) => (focusMinutes / 60 * 5 + tasksDone * 2).round();

  /// Pearson correlation of two equally long series, or 0 when either is
  /// constant. Throws if the lengths differ or there are fewer than two points.
  static double pearson(List<num> xs, List<num> ys) {
    if (xs.length != ys.length) {
      throw ArgumentError(
        'series differ in length: ${xs.length} vs ${ys.length}',
      );
    }
    if (xs.length < 2) throw ArgumentError('need at least two points');
    final n = xs.length;
    final xm = xs.fold<num>(0, (a, b) => a + b) / n;
    final ym = ys.fold<num>(0, (a, b) => a + b) / n;
    var num0 = 0.0;
    var dx = 0.0;
    var dy = 0.0;
    for (var i = 0; i < n; i++) {
      num0 += (xs[i] - xm) * (ys[i] - ym);
      dx += math.pow(xs[i] - xm, 2);
      dy += math.pow(ys[i] - ym, 2);
    }
    if (dx == 0 || dy == 0) return 0;
    return num0 / (math.sqrt(dx) * math.sqrt(dy));
  }

  /// Mood against productivity over days in [period] that have a mood log and
  /// some activity (focus or a completed task). Needs at least 3 such days.
  static ChartResult<MoodCorrelation> moodVsProductivity({
    required Iterable<AnalyticsMood> moods,
    required Iterable<AnalyticsFocus> focus,
    required Iterable<AnalyticsTask> tasks,
    required AnalyticsPeriod period,
  }) {
    final focusBy = <LocalDate, int>{};
    for (final f in focus) {
      if (period.contains(f.date)) {
        focusBy[f.date] = (focusBy[f.date] ?? 0) + f.minutes;
      }
    }
    final doneBy = <LocalDate, int>{};
    for (final t in tasks) {
      final d = t.completedOn;
      if (t.isCompleted && d != null && period.contains(d)) {
        doneBy[d] = (doneBy[d] ?? 0) + 1;
      }
    }
    final points = <MoodPoint>[];
    final seen = <LocalDate>{};
    for (final m in moods) {
      if (!period.contains(m.date) || !seen.add(m.date)) continue;
      if (!focusBy.containsKey(m.date) && !doneBy.containsKey(m.date)) continue;
      final fm = focusBy[m.date] ?? 0;
      final td = doneBy[m.date] ?? 0;
      points.add(
        MoodPoint(
          date: m.date,
          mood: m.mood,
          focusMinutes: fm,
          tasksDone: td,
          productivity: dailyProductivity(focusMinutes: fm, tasksDone: td),
        ),
      );
    }
    points.sort((a, b) => a.date.compareTo(b.date));
    if (points.length < 3) {
      return const ChartResult.insufficient(
        needs:
            'at least 3 days with a mood log and either focus time or a '
            'completed task',
      );
    }
    return ChartResult.data(
      MoodCorrelation(
        points: points,
        r: pearson(
          [for (final p in points) p.mood],
          [for (final p in points) p.productivity],
        ),
      ),
    );
  }

  // -- goals ------------------------------------------------------------------

  /// Progress and pace of [goal] as of [today]. Insufficient for a goal with no
  /// key results or whose window has not started.
  ///
  /// Ported from the old `GoalVelocity`, but the window length is the goal's
  /// own rather than a fixed 91 days.
  static ChartResult<GoalPace> goalPace(AnalyticsGoal goal, LocalDate today) {
    if (goal.keyResults.isEmpty) {
      return const ChartResult.insufficient(needs: 'at least one key result');
    }
    if (today.isBefore(goal.start)) {
      return const ChartResult.insufficient(needs: 'the goal to have started');
    }
    var sum = 0.0;
    for (final kr in goal.keyResults) {
      sum += kr.target > 0 ? kr.current / kr.target * 100 : 0;
    }
    final avg = sum / goal.keyResults.length;
    final total = goal.start.daysUntil(goal.end) + 1;
    final left = today.isAfter(goal.end) ? 0 : today.daysUntil(goal.end);
    final timePct = total <= 0 ? 100 : ((total - left) * 100 / total).round();
    final velocity = timePct > 0 ? avg / timePct : 0.0;
    final projected = math.min(100.0, velocity * 100);
    return ChartResult.data(
      GoalPace(
        goalId: goal.id,
        progressPercent: avg.round(),
        timePercent: timePct,
        velocity: velocity,
        projectedPercent: projected.round(),
        onTrack: projected >= 75,
        daysLeft: left,
      ),
    );
  }

  // -- streaks and heatmaps ---------------------------------------------------

  /// The current and longest run of consecutive active days.
  ///
  /// The current run counts back from [today], or from yesterday if today has
  /// no activity yet (the day is not over, so it does not break the run).
  static ActivityStreakSummary streakSummary(
    Set<LocalDate> activeDates, {
    required LocalDate today,
    AnalyticsPeriod? period,
  }) {
    var longest = 0;
    if (activeDates.isNotEmpty) {
      final sorted = activeDates.toList()..sort();
      var run = 1;
      longest = 1;
      for (var i = 1; i < sorted.length; i++) {
        run = sorted[i - 1].daysUntil(sorted[i]) == 1 ? run + 1 : 1;
        if (run > longest) longest = run;
      }
    }
    var cursor = activeDates.contains(today) ? today : today.addDays(-1);
    var current = 0;
    while (activeDates.contains(cursor)) {
      current++;
      cursor = cursor.addDays(-1);
    }
    LocalDate? last;
    for (final d in activeDates) {
      if (!d.isAfter(today) && (last == null || d.isAfter(last))) last = d;
    }
    return ActivityStreakSummary(
      current: current,
      longest: longest,
      activeDaysInPeriod: period == null
          ? activeDates.length
          : activeDates.where(period.contains).length,
      lastActive: last,
    );
  }

  /// A calendar heatmap over [period]: a cell per day with a level 0..4 by
  /// share of the busiest day (the same four thresholds as the hourly map).
  static List<HeatCell> dailyHeatmap(
    Map<LocalDate, int> countsByDay,
    AnalyticsPeriod period,
  ) {
    var max = 0;
    for (final d in period.dates) {
      final c = countsByDay[d] ?? 0;
      if (c > max) max = c;
    }
    int level(int c) {
      if (c <= 0 || max == 0) return 0;
      final r = c / max;
      if (r >= 0.75) return 4;
      if (r >= 0.5) return 3;
      if (r >= 0.25) return 2;
      return 1;
    }

    return [
      for (final d in period.dates)
        HeatCell(d, countsByDay[d] ?? 0, level(countsByDay[d] ?? 0)),
    ];
  }

  // -- productivity score and monthly report ----------------------------------

  /// Weights of the productivity score components.
  static const int completionWeight = 50;
  static const int onTimeWeight = 20;
  static const int focusDaysWeight = 30;

  /// Minutes of focus that make a day count as a focus day.
  static const int focusDayThresholdMinutes = 25;

  /// A 0..100 score for [period]: 50% completion of tasks created in it, 20%
  /// completed on time, 30% share of days with at least 25 focus minutes.
  ///
  /// This is a new rule with no old-app equivalent (the old app only had a
  /// per-day figure). A component with nothing to measure is left out and the
  /// remaining weights are rescaled. Insufficient when no component can be
  /// measured.
  static ChartResult<ProductivityScore> productivityScore({
    required Iterable<AnalyticsTask> tasks,
    required Iterable<AnalyticsFocus> focus,
    required AnalyticsPeriod period,
  }) {
    final list = tasks.toList();
    final cohort = list
        .where(
          (t) =>
              !t.isCancelled &&
              t.createdOn != null &&
              period.contains(t.createdOn!),
        )
        .toList();
    final int? completion = cohort.isEmpty
        ? null
        : analyticsPercentOf(
            cohort.where((t) => t.isCompleted).length,
            cohort.length,
          );

    final done = list
        .where(
          (t) =>
              t.isCompleted &&
              t.completedOn != null &&
              period.contains(t.completedOn!) &&
              t.dueDate != null,
        )
        .toList();
    final int? onTime = done.isEmpty
        ? null
        : analyticsPercentOf(
            done.where((t) => !t.completedLate).length,
            done.length,
          );

    final byDay = <LocalDate, int>{};
    for (final f in focus) {
      if (period.contains(f.date)) {
        byDay[f.date] = (byDay[f.date] ?? 0) + f.minutes;
      }
    }
    final int? focusDays = byDay.isEmpty
        ? null
        : analyticsPercentOf(
            byDay.values.where((m) => m >= focusDayThresholdMinutes).length,
            period.days,
          );

    var weight = 0;
    var weighted = 0;
    void add(int? value, int w) {
      if (value == null) return;
      weight += w;
      weighted += value * w;
    }

    add(completion, completionWeight);
    add(onTime, onTimeWeight);
    add(focusDays, focusDaysWeight);
    if (weight == 0) {
      return const ChartResult.insufficient(
        needs: 'tasks created or completed, or focus sessions, in this period',
      );
    }
    return ChartResult.data(
      ProductivityScore(
        score: (weighted / weight).round(),
        completionPercent: completion,
        onTimePercent: onTime,
        focusDaysPercent: focusDays,
      ),
    );
  }

  /// The report for [month]. Insufficient when the month holds no task, focus
  /// session, mood log or habit day.
  static ChartResult<MonthlyReport> monthlyReport({
    required LocalMonth month,
    required Iterable<AnalyticsTask> tasks,
    required Iterable<AnalyticsFocus> focus,
    required Iterable<AnalyticsMood> moods,
    required Iterable<AnalyticsHabitDay> habitDays,
  }) {
    final period = AnalyticsPeriod.custom(month.start, month.end);
    final created = tasks
        .where(
          (t) =>
              !t.isCancelled &&
              t.createdOn != null &&
              period.contains(t.createdOn!),
        )
        .length;
    final completed = tasks
        .where(
          (t) =>
              t.isCompleted &&
              t.completedOn != null &&
              period.contains(t.completedOn!),
        )
        .toList();
    final fs = focus.where((f) => period.contains(f.date)).toList();
    final ms = moods.where((m) => period.contains(m.date)).toList();
    final hs = habitDays
        .where((h) => period.contains(h.date) && !h.skipped)
        .toList();
    if (created == 0 &&
        completed.isEmpty &&
        fs.isEmpty &&
        ms.isEmpty &&
        hs.isEmpty) {
      return ChartResult.insufficient(
        needs: 'some activity in ${month.toString()}',
      );
    }
    final cats = <String, int>{};
    for (final t in completed) {
      final c = t.category;
      if (c != null && c.isNotEmpty) cats[c] = (cats[c] ?? 0) + 1;
    }
    final top = cats.entries.toList()
      ..sort((a, b) {
        final c = b.value.compareTo(a.value);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    return ChartResult.data(
      MonthlyReport(
        month: month,
        tasksCreated: created,
        tasksCompleted: completed.length,
        focusMinutes: fs.fold<int>(0, (a, f) => a + f.minutes),
        focusSessions: fs.length,
        averageMood: ms.isEmpty
            ? null
            : ms.fold<int>(0, (a, m) => a + m.mood) / ms.length,
        moodDays: ms.map((m) => m.date).toSet().length,
        habitPercent: hs.isEmpty
            ? null
            : analyticsPercentOf(hs.where((h) => h.done).length, hs.length),
        topCategories: [
          for (final e in top.take(3)) (category: e.key, count: e.value),
        ],
      ),
    );
  }

  // -- comparisons ------------------------------------------------------------

  /// A figure for [period] against the previous period, from a function that
  /// computes the figure for any period.
  static PeriodDelta compare(
    AnalyticsPeriod period,
    num Function(AnalyticsPeriod) figure,
  ) => PeriodDelta(current: figure(period), previous: figure(period.previous));

  /// The weekday (ISO 1..7) with the most focus minutes, or null.
  static int? bestFocusWeekday(FocusTotals totals) {
    var best = -1;
    int? day;
    for (var i = 0; i < 7; i++) {
      if (totals.minutesByWeekday[i] > best) {
        best = totals.minutesByWeekday[i];
        day = i + 1;
      }
    }
    return best <= 0 ? null : day;
  }
}
