/// From calendar items to what `TfTimeGrid` draws.
///
/// Shared by the week view and the daily plan: both lay one or more days out
/// with the domain's block layout and hand the grid finished columns.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../projects/entity_style.dart';
import 'calendar_labels.dart';
import 'calendar_model.dart';

/// The colour of [item]: its project's colour, or null (neutral) for no
/// project, an unknown one, a focus phase or a colour that cannot be read.
Color? itemColour(CalendarItem item, Map<String, String?> colourKeys) {
  if (item.kind == CalendarItemKind.focus) return null;
  final project = item.projectId;
  return project == null ? null : entityColour(colourKeys[project]);
}

TfBlockKind _blockKind(CalendarItemKind kind) => switch (kind) {
      CalendarItemKind.task => TfBlockKind.task,
      CalendarItemKind.recurring => TfBlockKind.recurring,
      CalendarItemKind.focus => TfBlockKind.focusSession,
    };

/// The grid column of [date]: all-day entries, packed blocks, the header text
/// and, on [today], the current-time line at [nowMinute].
TfTimeGridDay gridDay(
  BuildContext context, {
  required LocalDate date,
  required List<CalendarItem> items,
  required Map<String, String?> colourKeys,
  required LocalDate today,
  required int nowMinute,
  required int rangeStart,
  required int rangeEnd,
  List<TfTimeGridZone> zones = const [],
  bool showTotals = true,
}) {
  final l10n = context.l10n;
  final plan = planDay(items);
  final totals = totalsOf(items);
  final isToday = date == today;
  final when = dateTimeOf(date);
  return TfTimeGridDay(
    label: l10n.calDayLabel(when),
    semanticLabel: l10n.calDaySemantics(
      when,
      isToday ? 'yes' : 'no',
      totals.count,
    ),
    secondaryLabel: showTotals ? dayTotalsText(l10n, totals) : null,
    isToday: isToday,
    zones: zones,
    nowMinute: isToday && nowMinute >= rangeStart && nowMinute <= rangeEnd
        ? nowMinute
        : null,
    nowLabel: isToday ? l10n.calTime(clockTime(nowMinute)) : null,
    allDayOverflowText: plan.allDay.length > 2
        ? l10n.calAllDayMore(plan.allDay.length - 2)
        : null,
    allDay: [
      for (final i in plan.allDay)
        TfAllDayItem(
          id: i.id,
          title: i.title,
          semanticLabel: blockSemantics(l10n, i),
          color: itemColour(i, colourKeys),
        ),
    ],
    blocks: [
      for (final p in plan.timed)
        TfTimeBlock(
          id: p.item.id,
          title: p.item.title.isEmpty ? l10n.calFocusUntitled : p.item.title,
          startMinute: p.placed.entry.startMinute!,
          endMinute: p.placed.visualEndMinute,
          semanticLabel: blockSemantics(l10n, p.item),
          timeText: rangeText(l10n, p.item.startMinute!, p.item.endMinute),
          color: itemColour(p.item, colourKeys),
          kind: _blockKind(p.item.kind),
          lane: p.placed.column,
          laneCount: p.placed.columnCount,
          laneSpan: p.placed.columnSpan,
          completed: p.item.completed,
          editable: p.item.editable,
        ),
    ],
  );
}
