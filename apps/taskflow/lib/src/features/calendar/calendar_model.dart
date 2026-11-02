/// What the calendar shows, as plain data (no widgets, no database).
///
/// Tasks, occurrences of repeating tasks and finished focus phases are all
/// folded into [CalendarItem]s. Everything the grids need (columns, totals,
/// month density) is derived from them by the pure functions below, so the
/// layout rules are tested without pumping a widget.
///
/// Rules (plan P3-T05, decisions D4 and D19):
///  * a task sits on its scheduled date, or on its due date when it has no
///    scheduled one; with a start minute it is a timed block, without one it
///    is an all-day entry;
///  * an occurrence of a repeating task sits on its effective date, timed when
///    the series has a due time; it is never draggable (an occurrence is not a
///    row);
///  * a focus phase is a neutral block on the day it started, never draggable.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

enum CalendarItemKind { task, recurring, focus }

/// One thing on the calendar.
final class CalendarItem {
  const CalendarItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.date,
    required this.durationMinutes,
    this.startMinute,
    this.taskId,
    this.projectId,
    this.completed = false,
    this.hasBlock = false,
    this.dueOnly = false,
  });

  /// Unique on the calendar: the task id, `occ:<task>:<date>` or
  /// `focus:<id>`.
  final String id;
  final CalendarItemKind kind;
  final String title;
  final LocalDate date;

  /// Minutes after midnight, or null for an all-day entry.
  final int? startMinute;
  final int durationMinutes;

  /// The task to open (the host task for an occurrence); null for a focus
  /// phase that has no task.
  final String? taskId;
  final String? projectId;
  final bool completed;

  /// A task with a scheduled date and a start minute: it can be moved,
  /// resized and unscheduled.
  final bool hasBlock;

  /// The task has no scheduled date; it sits here by its due date.
  final bool dueOnly;

  bool get isTimed => startMinute != null;
  bool get editable => kind == CalendarItemKind.task && hasBlock;

  int get endMinute {
    final s = startMinute ?? 0;
    final e = s + durationMinutes;
    return e > minutesPerDay ? minutesPerDay : e;
  }
}

/// Which kinds of item the calendar shows (S-21 filter; habits arrive with
/// P4).
final class CalendarFilters {
  const CalendarFilters({
    this.tasks = true,
    this.recurring = true,
    this.focus = true,
  });

  final bool tasks;
  final bool recurring;
  final bool focus;

  bool allows(CalendarItemKind kind) => switch (kind) {
        CalendarItemKind.task => tasks,
        CalendarItemKind.recurring => recurring,
        CalendarItemKind.focus => focus,
      };

  CalendarFilters copyWith({bool? tasks, bool? recurring, bool? focus}) =>
      CalendarFilters(
        tasks: tasks ?? this.tasks,
        recurring: recurring ?? this.recurring,
        focus: focus ?? this.focus,
      );

  @override
  bool operator ==(Object other) =>
      other is CalendarFilters &&
      other.tasks == tasks &&
      other.recurring == recurring &&
      other.focus == focus;

  @override
  int get hashCode => Object.hash(tasks, recurring, focus);
}

/// A task row as a calendar item, or null when it has no day.
CalendarItem? itemOfTask(TaskRow t) {
  final scheduled = t.scheduledDate;
  final day = scheduled ?? t.dueDate;
  if (day == null) return null;
  final start = scheduled == null ? null : t.scheduledStartMinute;
  return CalendarItem(
    id: t.id,
    kind: CalendarItemKind.task,
    title: t.title,
    date: day,
    startMinute: start,
    durationMinutes: _length(t.estimateMinutes),
    taskId: t.id,
    projectId: t.projectId,
    completed: !t.status.isOpen,
    hasBlock: scheduled != null && start != null,
    dueOnly: scheduled == null,
  );
}

int _length(int? estimate) =>
    estimate == null || estimate <= 0 ? defaultBlockMinutes : estimate;

/// Open occurrences of [series] between [from] and [to].
List<CalendarItem> itemsOfSeries(
  Iterable<RecurrenceSeries> series,
  LocalDate from,
  LocalDate to,
) {
  final items = <CalendarItem>[];
  for (final s in series) {
    final occurrences = OccurrenceProjector.project(
      binding: s.binding,
      template: s.snapshot,
      from: from,
      to: to,
      overrides: s.overrides,
      openOnly: true,
    );
    for (final o in occurrences) {
      final start = o.dueTimeMinute;
      items.add(
        CalendarItem(
          id: 'occ:${o.taskId}:${o.effectiveDate}',
          kind: CalendarItemKind.recurring,
          title: o.title,
          date: o.effectiveDate,
          startMinute: start != null && start >= 0 && start < minutesPerDay
              ? start
              : null,
          durationMinutes: _length(o.estimateMinutes),
          taskId: o.taskId,
          projectId: s.template.projectId,
        ),
      );
    }
  }
  return items;
}

/// Work phases as neutral blocks on the day they started. Breaks are not
/// shown: the calendar says where the effort went, not where the rests were.
List<CalendarItem> itemsOfFocus(Iterable<FocusSessionRow> sessions) {
  final items = <CalendarItem>[];
  for (final s in sessions) {
    if (s.kind != 'work') continue;
    final started = DateTime.fromMillisecondsSinceEpoch(s.startedAt);
    final start = started.hour * 60 + started.minute;
    final minutes = (s.actualSeconds / 60).ceil();
    items.add(
      CalendarItem(
        id: 'focus:${s.id}',
        kind: CalendarItemKind.focus,
        title: s.taskTitleSnapshot ?? '',
        date: s.localDate,
        startMinute: start,
        durationMinutes: minutes < 1 ? 1 : minutes,
        taskId: s.taskId,
        completed: s.completed,
      ),
    );
  }
  return items;
}

/// [items] that [filters] allow, grouped by day.
Map<LocalDate, List<CalendarItem>> groupByDay(
  Iterable<CalendarItem> items, {
  CalendarFilters filters = const CalendarFilters(),
}) {
  final byDay = <LocalDate, List<CalendarItem>>{};
  for (final item in items) {
    if (!filters.allows(item.kind)) continue;
    byDay.putIfAbsent(item.date, () => []).add(item);
  }
  for (final list in byDay.values) {
    list.sort((a, b) {
      final byStart = (a.startMinute ?? -1).compareTo(b.startMinute ?? -1);
      return byStart != 0 ? byStart : a.id.compareTo(b.id);
    });
  }
  return byDay;
}

/// A timed item with its column in the day's layout.
final class PlacedItem {
  const PlacedItem(this.item, this.placed);

  final CalendarItem item;
  final PlacedBlock placed;
}

/// One day split into the all-day row and the packed timed blocks.
final class DayPlan {
  const DayPlan({required this.allDay, required this.timed});

  final List<CalendarItem> allDay;
  final List<PlacedItem> timed;
}

/// Packs one day's [items] with the domain's block layout.
DayPlan planDay(Iterable<CalendarItem> items) {
  final byId = {for (final i in items) i.id: i};
  final layout = layoutDay([
    for (final i in items)
      ScheduleEntry(
        id: i.id,
        startMinute: i.startMinute,
        durationMinutes: i.durationMinutes,
      ),
  ]);
  return DayPlan(
    allDay: [for (final e in layout.allDay) byId[e.id]!],
    timed: [
      for (final p in layout.blocks) PlacedItem(byId[p.entry.id]!, p),
    ],
  );
}

/// What the header of a day says: how many things and how much scheduled
/// time. Focus phases are history, not plan, so they are not counted.
final class DayTotals {
  const DayTotals({required this.count, required this.scheduledMinutes});

  final int count;
  final int scheduledMinutes;

  static const DayTotals none = DayTotals(count: 0, scheduledMinutes: 0);
}

DayTotals totalsOf(Iterable<CalendarItem> items) {
  var count = 0;
  var minutes = 0;
  for (final i in items) {
    if (i.kind == CalendarItemKind.focus) continue;
    count++;
    if (i.isTimed) minutes += i.endMinute - i.startMinute!;
  }
  return DayTotals(count: count, scheduledMinutes: minutes);
}

/// The 0 to 4 level a day's [density] tints a month cell with.
int densityLevel(DayDensity? density) {
  if (density == null || density.count == 0) return 0;
  final w = density.weightedPriority;
  if (w <= 5) return 1;
  if (w <= 10) return 2;
  if (w <= 18) return 3;
  return 4;
}

/// Whether [items] on [day] hold work that is already late.
bool isOverdueDay(
        LocalDate day, LocalDate today, Iterable<CalendarItem> items) =>
    day < today &&
    items.any((i) => i.kind != CalendarItemKind.focus && !i.completed);

/// The cells of a month grid: whole weeks, with the days of the neighbouring
/// months, in display order.
List<LocalDate> monthCells(
  LocalDate anchor,
  WeekStart weekStart,
) =>
    [
      for (final week in monthGrid(
        anchor.year,
        anchor.month,
        weekStart: weekStart,
      ))
        ...week,
    ];

/// Total of the month's own days (not the neighbours'): tasks and scheduled
/// minutes.
DayTotals monthTotals(
  LocalDate anchor,
  Map<LocalDate, List<CalendarItem>> byDay,
) {
  var count = 0;
  var minutes = 0;
  for (final entry in byDay.entries) {
    if (!isInMonth(entry.key, anchor.year, anchor.month)) continue;
    final t = totalsOf(entry.value);
    count += t.count;
    minutes += t.scheduledMinutes;
  }
  return DayTotals(count: count, scheduledMinutes: minutes);
}
