/// The shared vocabulary of the analytics calculators (S-77).
///
/// Everything in `analytics/` is a pure function over **plain record lists**.
/// The data layer reads rows and maps them to these records; nothing here
/// touches a database, a clock or a zone. Dates are [LocalDate] only: a task
/// completed at 23:30 on 3 March is a 3 March completion whatever zone the
/// device is in now, and the hour of day is the stored local hour, never
/// re-derived from a UTC instant (so DST and travel cannot shift a bucket).
library;

import '../enums/priority.dart';
import '../enums/task_status.dart';
import '../time/week_math.dart';
import '../value_objects/local_date.dart';

/// The period choices of the period selector.
enum PeriodKind {
  last7('7D', 7),
  last30('30D', 30),
  last90('90D', 90),
  last365('1Y', 365),
  custom('Custom', 0);

  const PeriodKind(this.label, this.days);
  final String label;

  /// Length in days. Zero for [custom].
  final int days;
}

/// A closed range of local days with a previous-period comparison.
final class AnalyticsPeriod {
  /// A custom range, [start] and [end] inclusive. Throws if [end] is before
  /// [start].
  factory AnalyticsPeriod.custom(LocalDate start, LocalDate end) {
    if (end.isBefore(start)) {
      throw ArgumentError.value(end, 'end', 'is before start $start');
    }
    return AnalyticsPeriod._(PeriodKind.custom, start, end);
  }

  /// A preset ending on [today] (inclusive): 7D is today and the six days
  /// before.
  factory AnalyticsPeriod.preset(PeriodKind kind, {required LocalDate today}) {
    if (kind == PeriodKind.custom) {
      throw ArgumentError.value(kind, 'kind', 'use AnalyticsPeriod.custom');
    }
    return AnalyticsPeriod._(kind, today.addDays(1 - kind.days), today);
  }

  const AnalyticsPeriod._(this.kind, this.start, this.end);

  final PeriodKind kind;
  final LocalDate start;

  /// Inclusive.
  final LocalDate end;

  /// Number of days, inclusive of both ends.
  int get days => start.daysUntil(end) + 1;

  bool contains(LocalDate d) => d.isBetween(start, end);

  /// The equally long period immediately before this one, for the "versus
  /// previous period" comparison. A custom period stays custom.
  AnalyticsPeriod get previous {
    final prevEnd = start.addDays(-1);
    return AnalyticsPeriod._(kind, prevEnd.addDays(1 - days), prevEnd);
  }

  /// Every date in the period, oldest first.
  List<LocalDate> get dates => [
    for (var i = 0; i < days; i++) start.addDays(i),
  ];

  @override
  bool operator ==(Object other) =>
      other is AnalyticsPeriod &&
      other.kind == kind &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(kind, start, end);

  @override
  String toString() => '${kind.label} $start..$end';
}

/// A figure for this period set against the previous period.
final class PeriodDelta {
  const PeriodDelta({required this.current, required this.previous});

  final num current;
  final num previous;

  num get change => current - previous;

  /// Percent change from the previous period, or null when the previous is
  /// zero (there is no meaningful baseline, and the screen says so rather than
  /// showing infinity).
  double? get percentChange =>
      previous == 0 ? null : (current - previous) * 100 / previous;
}

/// What one chart gets: data, or a plain statement of what it needs.
///
/// S-77: a chart with no data must never render as an empty axis set; it says
/// what it needs.
sealed class ChartResult<T> {
  const ChartResult();

  const factory ChartResult.data(T data) = ChartData<T>;
  const factory ChartResult.insufficient({required String needs}) =
      ChartInsufficient<T>;

  /// The data, or null when insufficient.
  T? get dataOrNull;

  bool get isInsufficient => this is ChartInsufficient<T>;
}

final class ChartData<T> extends ChartResult<T> {
  const ChartData(this.data);

  final T data;

  @override
  T? get dataOrNull => data;
}

final class ChartInsufficient<T> extends ChartResult<T> {
  const ChartInsufficient({required this.needs});

  /// For example "at least 3 days with a mood log and focus or completed
  /// tasks".
  final String needs;

  @override
  T? get dataOrNull => null;
}

/// A task as analytics sees it.
final class AnalyticsTask {
  const AnalyticsTask({
    required this.id,
    required this.status,
    this.priority,
    this.createdOn,
    this.dueDate,
    this.completedOn,
    this.completedHour,
    this.estimateMinutes,
    this.loggedMinutes = 0,
    this.projectId,
    this.areaId,
    this.category,
  });

  final String id;
  final TaskStatus status;
  final Priority? priority;

  /// Local day the task was created.
  final LocalDate? createdOn;
  final LocalDate? dueDate;

  /// Local day it was completed, when it was.
  final LocalDate? completedOn;

  /// The stored local hour 0..23 of completion.
  final int? completedHour;
  final int? estimateMinutes;

  /// Minutes tracked against the task.
  final int loggedMinutes;
  final String? projectId;
  final String? areaId;
  final String? category;

  bool get isCompleted => status == TaskStatus.completed;
  bool get isCancelled => status == TaskStatus.cancelled;

  /// Whether the task belongs in [period]: it was created, completed or due in
  /// it.
  bool inPeriod(AnalyticsPeriod period) =>
      (createdOn != null && period.contains(createdOn!)) ||
      (completedOn != null && period.contains(completedOn!)) ||
      (dueDate != null && period.contains(dueDate!));

  /// Whether it was completed after its due date.
  bool get completedLate =>
      completedOn != null && dueDate != null && completedOn!.isAfter(dueDate!);
}

/// One finished focus session.
final class AnalyticsFocus {
  const AnalyticsFocus({
    required this.date,
    required this.minutes,
    this.startHour,
    this.projectId,
    this.taskId,
  });

  final LocalDate date;
  final int minutes;

  /// Stored local start hour 0..23.
  final int? startHour;
  final String? projectId;
  final String? taskId;
}

/// Tracked time. The data layer unions focus sessions and manual time logs
/// once each, so a session that also logged time on a task is not counted
/// twice.
final class AnalyticsTimeEntry {
  const AnalyticsTimeEntry({
    required this.date,
    required this.minutes,
    this.projectId,
    this.areaId,
  });

  final LocalDate date;
  final int minutes;
  final String? projectId;
  final String? areaId;
}

/// A mood log (1 to 5) for one day.
final class AnalyticsMood {
  const AnalyticsMood({required this.date, required this.mood});

  final LocalDate date;
  final int mood;
}

/// One habit on one scheduled day. The data layer produces one row per
/// scheduled day that is over (or done) using the habit rules in
/// `habits/habit_stats.dart`; a skipped day is marked and excluded from rates.
final class AnalyticsHabitDay {
  const AnalyticsHabitDay({
    required this.habitId,
    required this.date,
    required this.done,
    this.skipped = false,
  });

  final String habitId;
  final LocalDate date;
  final bool done;
  final bool skipped;
}

/// A goal with its key results.
final class AnalyticsGoal {
  const AnalyticsGoal({
    required this.id,
    required this.name,
    required this.start,
    required this.end,
    required this.keyResults,
  });

  final String id;
  final String name;

  /// First and last day of the goal's window (for a quarter, about 91 days).
  final LocalDate start;
  final LocalDate end;
  final List<({double current, double target})> keyResults;
}

/// A bucket of consecutive days inside a period.
final class DayBucket {
  const DayBucket(this.start, this.end, {required this.isPartial});

  final LocalDate start;
  final LocalDate end;

  /// True for a first or last bucket clipped by the period edge.
  final bool isPartial;

  bool contains(LocalDate d) => d.isBetween(start, end);
}

enum BucketSize { day, week, month }

/// Splits [period] into buckets, clipped to the period edges.
List<DayBucket> bucketsFor(
  AnalyticsPeriod period,
  BucketSize size, {
  WeekStart weekStart = WeekStart.monday,
}) {
  final out = <DayBucket>[];
  var cursor = period.start;
  while (!cursor.isAfter(period.end)) {
    final LocalDate naturalStart;
    final LocalDate naturalEnd;
    switch (size) {
      case BucketSize.day:
        naturalStart = cursor;
        naturalEnd = cursor;
      case BucketSize.week:
        naturalStart = startOfWeek(cursor, weekStart: weekStart);
        naturalEnd = naturalStart.addDays(6);
      case BucketSize.month:
        naturalStart = cursor.startOfMonth;
        naturalEnd = cursor.endOfMonth;
    }
    final s = naturalStart.isBefore(period.start) ? period.start : naturalStart;
    final e = naturalEnd.isAfter(period.end) ? period.end : naturalEnd;
    out.add(DayBucket(s, e, isPartial: s != naturalStart || e != naturalEnd));
    cursor = naturalEnd.addDays(1);
  }
  return out;
}

/// Integer percent of [part] in [whole], rounded half up, 0 when [whole] is 0.
int analyticsPercentOf(int part, int whole) =>
    whole == 0 ? 0 : (part * 100 + whole ~/ 2) ~/ whole;
