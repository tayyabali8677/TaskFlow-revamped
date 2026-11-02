/// The daily plan's pure rules: how much of the day is planned, which tasks
/// are candidates under which tab, and where a drop lands on the grid.
library;

import 'dart:math' as math;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../calendar/calendar_model.dart';

/// The working window capacity is measured against (09:00 to 17:00). A
/// setting for it is a later task; until then it is a constant.
const int planWindowStart = 9 * 60;
const int planWindowEnd = 17 * 60;

/// The hours the plan grid shows unless a block lies outside them.
const int planDefaultStart = 6 * 60;
const int planDefaultEnd = 22 * 60;

/// Snap of a drop and of the block drag, in minutes.
const int planSnapMinutes = 15;

/// The capacity of the day: planned time against the window, energy-aware.
/// Focus phases are history and take no part; all-day entries take no time.
PlanCapacity planCapacity(
  Iterable<CalendarItem> items,
  List<EnergyZone> zones,
) =>
    PlanCapacity.compute(
      [
        for (final i in items)
          if (i.kind != CalendarItemKind.focus && i.isTimed)
            ScheduleEntry(
              id: i.id,
              startMinute: i.startMinute,
              durationMinutes: i.durationMinutes,
            ),
      ],
      windowStart: planWindowStart,
      windowEnd: planWindowEnd,
      zones: zones,
    );

/// The visible hour range: 06:00 to 22:00, widened to whole hours around any
/// block outside it so no block is ever hidden.
({int start, int end}) planRange(Iterable<CalendarItem> items) {
  var start = planDefaultStart;
  var end = planDefaultEnd;
  for (final i in items) {
    if (!i.isTimed) continue;
    start = math.min(start, i.startMinute! ~/ 60 * 60);
    end = math.max(end, ((i.endMinute + 59) ~/ 60) * 60);
  }
  return (start: start, end: math.min(end, minutesPerDay));
}

/// The tabs of the candidate list.
enum PlanTab { all, high, medium, low }

bool _inTab(Priority p, PlanTab tab) => switch (tab) {
      PlanTab.all => true,
      PlanTab.high => p == Priority.veryHigh || p == Priority.high,
      PlanTab.medium => p == Priority.medium,
      PlanTab.low => p == Priority.low || p == Priority.veryLow,
    };

/// [rows] under [tab], in their given order.
List<TaskRow> candidatesIn(List<TaskRow> rows, PlanTab tab) => [
      for (final r in rows)
        if (_inTab(r.priority, tab)) r,
    ];

/// How many of [rows] each tab holds.
Map<PlanTab, int> tabCounts(List<TaskRow> rows) => {
      for (final t in PlanTab.values) t: candidatesIn(rows, t).length,
    };

/// The start minute a drop at [viewportDy] lands on: the pixel row inside the
/// scroll viewport, the scroll offset, the grid's pixels per minute and the
/// first visible minute. Snapped, and kept so a block of [length] minutes
/// still fits in the visible range.
int dropMinute({
  required double viewportDy,
  required double scrollOffset,
  required double pixelsPerMinute,
  required int rangeStart,
  required int rangeEnd,
  int length = planSnapMinutes,
}) {
  final raw = rangeStart + (viewportDy + scrollOffset) / pixelsPerMinute;
  final snapped = (raw / planSnapMinutes).round() * planSnapMinutes;
  final latest =
      math.max(rangeStart, rangeEnd - math.max(length, planSnapMinutes));
  return snapped.clamp(rangeStart, latest).toInt();
}
