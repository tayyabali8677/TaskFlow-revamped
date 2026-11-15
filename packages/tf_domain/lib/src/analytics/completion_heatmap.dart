/// The year heatmap of completions (S-23): how many tasks and habit days were
/// finished on each local day.
///
/// Pure Dart. The caller supplies the local day of every completion (the
/// reader in `tf_data` converts the stored instant to the device's local day
/// in one place); this file only counts and ranks. Nothing is stored.
///
/// ### Rules
///
/// - A cell is one local day. Its count is the number of tasks completed that
///   day plus the number of habit completions logged for that day.
/// - Only days inside `from..to` count; a completion outside is ignored.
/// - The intensity [CompletionHeatmap.levelOf] is a step from 0 (nothing) to
///   [CompletionHeatmap.maxLevel], by the share of the busiest day, so a
///   single busy day does not wash out the rest. Level is never zero for a
///   non-zero count and never above the maximum.
/// - Streaks count consecutive days with at least one completion. The current
///   streak ends today, or yesterday if today has none yet (a day that has not
///   finished does not break a streak).
library;

import '../value_objects/local_date.dart';

/// What was completed on one day.
final class CompletionDay {
  const CompletionDay({
    required this.date,
    required this.tasks,
    required this.habits,
  });

  final LocalDate date;
  final int tasks;
  final int habits;

  int get total => tasks + habits;
}

/// Which completions a view counts.
enum CompletionMetric { all, tasks, habits }

final class CompletionHeatmap {
  CompletionHeatmap._({
    required this.from,
    required this.to,
    required this.metric,
    required Map<LocalDate, CompletionDay> days,
  }) : _days = days;

  /// Counts [tasks] and [habits] (day to count) over [from]..[to].
  ///
  /// [tasks] and [habits] map a local day to how many completions fell on it.
  factory CompletionHeatmap.build({
    required LocalDate from,
    required LocalDate to,
    required Map<LocalDate, int> tasks,
    required Map<LocalDate, int> habits,
    CompletionMetric metric = CompletionMetric.all,
  }) {
    final days = <LocalDate, CompletionDay>{};
    for (var d = from; d <= to; d = d.addDays(1)) {
      final t = metric == CompletionMetric.habits ? 0 : (tasks[d] ?? 0);
      final h = metric == CompletionMetric.tasks ? 0 : (habits[d] ?? 0);
      days[d] = CompletionDay(date: d, tasks: t, habits: h);
    }
    return CompletionHeatmap._(from: from, to: to, metric: metric, days: days);
  }

  final LocalDate from;
  final LocalDate to;
  final CompletionMetric metric;
  final Map<LocalDate, CompletionDay> _days;

  /// The highest [levelOf] result.
  static const int maxLevel = 4;

  /// Every day of the range, oldest first.
  Iterable<CompletionDay> get days => _days.values;

  /// The day [date], or null outside the range.
  CompletionDay? dayAt(LocalDate date) => _days[date];

  /// Completions on [date]; zero outside the range.
  int countOn(LocalDate date) => _days[date]?.total ?? 0;

  /// Completions over the whole range.
  int get total => _days.values.fold(0, (a, d) => a + d.total);

  int get totalTasks => _days.values.fold(0, (a, d) => a + d.tasks);
  int get totalHabits => _days.values.fold(0, (a, d) => a + d.habits);

  /// Days with at least one completion.
  int get activeDays => _days.values.where((d) => d.total > 0).length;

  /// The busiest day (the earliest on a tie), or null when nothing was done.
  CompletionDay? get bestDay {
    CompletionDay? best;
    for (final d in _days.values) {
      if (d.total > 0 && (best == null || d.total > best.total)) best = d;
    }
    return best;
  }

  int get _peak => bestDay?.total ?? 0;

  /// Intensity of [count] from 0 to [maxLevel].
  int levelOf(int count) {
    if (count <= 0 || _peak == 0) return 0;
    final step = (count * maxLevel + _peak - 1) ~/ _peak;
    return step.clamp(1, maxLevel);
  }

  /// The longest run of consecutive active days.
  int get longestStreak {
    var best = 0;
    var run = 0;
    for (final d in _days.values) {
      run = d.total > 0 ? run + 1 : 0;
      if (run > best) best = run;
    }
    return best;
  }

  /// The run of active days ending [today], or yesterday when [today] has no
  /// completion yet. Zero when neither has one.
  int currentStreak(LocalDate today) {
    var day = today;
    if (countOn(day) == 0) day = day.addDays(-1);
    var run = 0;
    while (countOn(day) > 0) {
      run++;
      day = day.addDays(-1);
    }
    return run;
  }

  /// Completions per month of the range, in month order: `(year, month,
  /// tasks, habits)` for every month that the range touches.
  List<({int year, int month, int tasks, int habits})> get byMonth {
    final out = <({int year, int month, int tasks, int habits})>[];
    var year = from.year;
    var month = from.month;
    var tasks = 0;
    var habits = 0;
    for (final d in _days.values) {
      if (d.date.year != year || d.date.month != month) {
        out.add((year: year, month: month, tasks: tasks, habits: habits));
        year = d.date.year;
        month = d.date.month;
        tasks = 0;
        habits = 0;
      }
      tasks += d.tasks;
      habits += d.habits;
    }
    out.add((year: year, month: month, tasks: tasks, habits: habits));
    return out;
  }
}
