/// The time axis behind the Timeline mode and the Gantt roadmap (P7-T09).
///
/// Calendar maths uses [LocalDate] only, never a `DateTime`, so a daylight
/// saving change or a leap day cannot move a bar by an hour or a day. A bar
/// covers whole days, start and end both included.
library;

import '../value_objects/local_date.dart';
import 'graph_core.dart';

/// The scales of the axis menu.
enum TimelineScale {
  day(pxPerDay: 44),
  week(pxPerDay: 18),
  month(pxPerDay: 6),
  quarter(pxPerDay: 2);

  const TimelineScale({required this.pxPerDay});

  /// Width of one day at this scale.
  final double pxPerDay;

  /// The unit of the column labels.
  TimeUnit get unit => switch (this) {
        TimelineScale.day => TimeUnit.day,
        TimelineScale.week => TimeUnit.week,
        TimelineScale.month => TimeUnit.month,
        TimelineScale.quarter => TimeUnit.quarter,
      };

  /// The unit of the heading above the labels.
  TimeUnit get headingUnit => switch (this) {
        TimelineScale.day => TimeUnit.month,
        TimelineScale.week => TimeUnit.month,
        TimelineScale.month => TimeUnit.year,
        TimelineScale.quarter => TimeUnit.year,
      };

  static TimelineScale? fromName(String? name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return null;
  }
}

enum TimeUnit { day, week, month, quarter, year }

/// One column of the axis: [start] to [end] inclusive.
final class TimeBucket {
  const TimeBucket(this.unit, this.start, this.end);

  final TimeUnit unit;
  final LocalDate start;
  final LocalDate end;

  int get days => start.daysUntil(end) + 1;

  @override
  bool operator ==(Object other) =>
      other is TimeBucket &&
      other.unit == unit &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(unit, start, end);

  @override
  String toString() => '${unit.name}[$start..$end]';
}

/// First day of the bucket of [unit] that holds [date]. Weeks start on Monday.
LocalDate bucketStart(TimeUnit unit, LocalDate date) => switch (unit) {
      TimeUnit.day => date,
      TimeUnit.week => date.addDays(1 - date.weekday),
      TimeUnit.month => LocalDate(date.year, date.month, 1),
      TimeUnit.quarter =>
        LocalDate(date.year, ((date.month - 1) ~/ 3) * 3 + 1, 1),
      TimeUnit.year => LocalDate(date.year, 1, 1),
    };

/// Last day of the bucket that starts at [start].
LocalDate bucketEnd(TimeUnit unit, LocalDate start) => switch (unit) {
      TimeUnit.day => start,
      TimeUnit.week => start.addDays(6),
      TimeUnit.month => start.addMonths(1).addDays(-1),
      TimeUnit.quarter => start.addMonths(3).addDays(-1),
      TimeUnit.year => start.addYears(1).addDays(-1),
    };

/// The buckets of [unit] that cover [from] to [to] inclusive. The first starts
/// on or before [from] and the last ends on or after [to].
List<TimeBucket> bucketsBetween(
  TimeUnit unit,
  LocalDate from,
  LocalDate to,
) {
  if (to.isBefore(from)) return const [];
  final out = <TimeBucket>[];
  var start = bucketStart(unit, from);
  while (!start.isAfter(to)) {
    final end = bucketEnd(unit, start);
    out.add(TimeBucket(unit, start, end));
    start = end.addDays(1);
  }
  return out;
}

/// The mapping between dates and horizontal positions.
final class TimelineAxis {
  TimelineAxis({
    required this.start,
    required this.end,
    required this.scale,
    double? pxPerDay,
  }) : pxPerDay = pxPerDay ?? scale.pxPerDay {
    assert(!end.isBefore(start), 'an axis cannot end before it starts');
  }

  /// An axis that covers every date in [dates] and [today], with a bucket of
  /// room on each side, snapped to whole buckets of the scale.
  factory TimelineAxis.covering(
    Iterable<LocalDate> dates,
    TimelineScale scale, {
    required LocalDate today,
    double? pxPerDay,
  }) {
    var lo = today;
    var hi = today;
    for (final d in dates) {
      if (d.isBefore(lo)) lo = d;
      if (d.isAfter(hi)) hi = d;
    }
    final first = bucketStart(scale.unit, lo);
    final before = bucketStart(scale.unit, first.addDays(-1));
    final lastEnd = bucketEnd(scale.unit, bucketStart(scale.unit, hi));
    final after = bucketEnd(scale.unit, lastEnd.addDays(1));
    return TimelineAxis(
      start: before,
      end: after,
      scale: scale,
      pxPerDay: pxPerDay,
    );
  }

  final LocalDate start;
  final LocalDate end;
  final TimelineScale scale;
  final double pxPerDay;

  int get dayCount => start.daysUntil(end) + 1;
  double get width => dayCount * pxPerDay;

  /// Left edge of [date]'s day.
  double xOf(LocalDate date) => start.daysUntil(date) * pxPerDay;

  /// The day under horizontal position [x], clamped to the axis.
  LocalDate dateAt(double x) {
    var days = (x / pxPerDay).floor();
    if (days < 0) days = 0;
    if (days > dayCount - 1) days = dayCount - 1;
    return start.addDays(days);
  }

  /// The whole days a drag of [dx] moves a bar: rounded, never a fraction.
  int daysFor(double dx) => (dx / pxPerDay).round();

  /// Left and width of a bar for [span].
  ({double left, double width}) barOf(TimelineSpan span) =>
      (left: xOf(span.start), width: span.days * pxPerDay);

  List<TimeBucket> get labels => bucketsBetween(scale.unit, start, end);
  List<TimeBucket> get headings =>
      bucketsBetween(scale.headingUnit, start, end);
}

/// Which dates of a task a bar was made from. Decides what a move writes.
enum SpanSource { startAndDue, startOnly, dueOnly, scheduledOnly }

/// A bar: whole days, [start] to [end] inclusive.
final class TimelineSpan {
  TimelineSpan(this.start, this.end, this.source)
      : assert(!end.isBefore(start), 'a span cannot end before it starts');

  final LocalDate start;
  final LocalDate end;
  final SpanSource source;

  int get days => start.daysUntil(end) + 1;

  /// A scheduled-only task is a one-day marker: it moves but is not stretched.
  bool get resizable => source != SpanSource.scheduledOnly;

  TimelineSpan copyWith({LocalDate? start, LocalDate? end}) =>
      TimelineSpan(start ?? this.start, end ?? this.end, source);

  @override
  bool operator ==(Object other) =>
      other is TimelineSpan &&
      other.start == start &&
      other.end == end &&
      other.source == source;

  @override
  int get hashCode => Object.hash(start, end, source);

  @override
  String toString() => 'TimelineSpan($start..$end, ${source.name})';
}

/// The bar of a task with these dates, or null when it has none to plot.
/// A start after the due date plots as a one-day bar on the due date (the
/// data is wrong, the bar must not be).
TimelineSpan? spanOfDates({
  LocalDate? startDate,
  LocalDate? dueDate,
  LocalDate? scheduledDate,
}) {
  if (startDate != null && dueDate != null) {
    return dueDate.isBefore(startDate)
        ? TimelineSpan(dueDate, dueDate, SpanSource.startAndDue)
        : TimelineSpan(startDate, dueDate, SpanSource.startAndDue);
  }
  if (startDate != null) {
    return TimelineSpan(startDate, startDate, SpanSource.startOnly);
  }
  if (dueDate != null) {
    return TimelineSpan(dueDate, dueDate, SpanSource.dueOnly);
  }
  if (scheduledDate != null) {
    return TimelineSpan(scheduledDate, scheduledDate, SpanSource.scheduledOnly);
  }
  return null;
}

/// What a reschedule writes. A null field is left as it is.
final class RescheduleEdit {
  const RescheduleEdit({this.startDate, this.dueDate, this.scheduledDate});

  final LocalDate? startDate;
  final LocalDate? dueDate;
  final LocalDate? scheduledDate;

  bool get isEmpty =>
      startDate == null && dueDate == null && scheduledDate == null;

  @override
  bool operator ==(Object other) =>
      other is RescheduleEdit &&
      other.startDate == startDate &&
      other.dueDate == dueDate &&
      other.scheduledDate == scheduledDate;

  @override
  int get hashCode => Object.hash(startDate, dueDate, scheduledDate);

  @override
  String toString() =>
      'RescheduleEdit(start: $startDate, due: $dueDate, scheduled: $scheduledDate)';
}

/// The span after moving [span] by [days] (negative is earlier).
TimelineSpan shiftSpan(TimelineSpan span, int days) =>
    span.copyWith(start: span.start.addDays(days), end: span.end.addDays(days));

/// The span after dragging its left edge to [newStart]; never past the end.
TimelineSpan resizeSpanStart(TimelineSpan span, LocalDate newStart) {
  if (!span.resizable) return span;
  return span.copyWith(start: newStart.isAfter(span.end) ? span.end : newStart);
}

/// The span after dragging its right edge to [newEnd]; never before the start.
TimelineSpan resizeSpanEnd(TimelineSpan span, LocalDate newEnd) {
  if (!span.resizable) return span;
  return span.copyWith(end: newEnd.isBefore(span.start) ? span.start : newEnd);
}

/// The dates to write so a task's bar becomes [next], given the bar it had.
///
/// A task with both dates gets both; a task with one date keeps to that date
/// when it is moved, and gets the second date when its bar is stretched; a
/// task with only a scheduled date moves that date. Nothing is written for a
/// bar that did not change.
RescheduleEdit planReschedule(TimelineSpan before, TimelineSpan next) {
  if (before == next) return const RescheduleEdit();
  final startMoved = before.start != next.start;
  final endMoved = before.end != next.end;
  switch (before.source) {
    case SpanSource.startAndDue:
      return RescheduleEdit(
        startDate: startMoved ? next.start : null,
        dueDate: endMoved ? next.end : null,
      );
    case SpanSource.startOnly:
      // Moving shifts the start; a stretched end adds the due date.
      return RescheduleEdit(
        startDate: startMoved ? next.start : null,
        dueDate: endMoved && next.days > 1 ? next.end : null,
      );
    case SpanSource.dueOnly:
      // Moving shifts the due date; a stretched start adds the start date.
      return RescheduleEdit(
        startDate: startMoved && next.days > 1 ? next.start : null,
        dueDate: endMoved ? next.end : null,
      );
    case SpanSource.scheduledOnly:
      return RescheduleEdit(scheduledDate: startMoved ? next.start : null);
  }
}

/// A moved bar that now breaks a "blocked by" relation.
final class DependencyConflict {
  const DependencyConflict({required this.blockerId, required this.blockedId});

  final String blockerId;
  final String blockedId;

  @override
  bool operator ==(Object other) =>
      other is DependencyConflict &&
      other.blockerId == blockerId &&
      other.blockedId == blockedId;

  @override
  int get hashCode => Object.hash(blockerId, blockedId);

  @override
  String toString() => '$blockerId blocks $blockedId';
}

/// The relations the bar of [taskId] breaks if it were [next]: the task starts
/// on or before a blocker's last day, or (when it is itself a blocker) ends on
/// or after the first day of a task it blocks. [arcs] run blocker -> blocked;
/// [spans] holds the bars of the other tasks (a task without one is skipped).
List<DependencyConflict> conflictsAfterReschedule({
  required String taskId,
  required TimelineSpan next,
  required Iterable<GraphArc> arcs,
  required Map<String, TimelineSpan> spans,
}) {
  final out = <DependencyConflict>[];
  for (final a in arcs) {
    if (a.to == taskId) {
      final blocker = spans[a.from];
      if (blocker != null && !next.start.isAfter(blocker.end)) {
        out.add(DependencyConflict(blockerId: a.from, blockedId: taskId));
      }
    } else if (a.from == taskId) {
      final blocked = spans[a.to];
      if (blocked != null && !next.end.isBefore(blocked.start)) {
        out.add(DependencyConflict(blockerId: taskId, blockedId: a.to));
      }
    }
  }
  out.sort((x, y) {
    final c = x.blockerId.compareTo(y.blockerId);
    return c != 0 ? c : x.blockedId.compareTo(y.blockedId);
  });
  return out;
}
