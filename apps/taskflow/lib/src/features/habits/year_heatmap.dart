/// The year heatmap of S-37: one cell per day of a year, a column per week
/// (Monday first), scrolled horizontally inside its own region so a phone
/// never gets page-level horizontal scroll.
///
/// A tap on a cell calls [onDay]. The grid is one labelled region for assistive
/// technology (a summary, not 365 nodes); the keyboard and screen-reader way
/// to reach any day is the date field beside it on the detail screen, which
/// opens the same day dialog.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

/// Side of one day cell and the gap between cells, shared with the
/// calendar-wide completion heatmap (S-23).
const double kHeatmapCell = 14;
const double kHeatmapGap = 3;

/// The columns of a year grid: [items] (one per day, oldest first) laid out in
/// weeks that start on ISO weekday [firstWeekday] (1 Monday .. 7 Sunday), the
/// first and last column padded with nulls. A column is one week, a row one
/// weekday in the locale's order.
List<List<T?>> heatmapWeeks<T>(
  Iterable<T> items,
  LocalDate Function(T item) dateOf, {
  int firstWeekday = 1,
}) {
  final weeks = <List<T?>>[];
  var week = List<T?>.filled(7, null);
  for (final item in items) {
    final row = (dateOf(item).weekday - firstWeekday) % 7;
    week[row] = item;
    if (row == 6) {
      weeks.add(week);
      week = List<T?>.filled(7, null);
    }
  }
  if (week.any((c) => c != null)) weeks.add(week);
  return weeks;
}

class YearHeatmap extends StatefulWidget {
  const YearHeatmap({
    super.key,
    required this.cells,
    required this.year,
    required this.today,
    required this.summary,
    required this.onDay,
  });

  /// Every day of [year], oldest first (`HabitHistory.yearHeatmap`).
  final List<HabitDayCell> cells;
  final int year;
  final LocalDate today;

  /// What a screen reader says for the whole grid.
  final String summary;

  /// A past or present day was tapped.
  final ValueChanged<LocalDate> onDay;

  @override
  State<YearHeatmap> createState() => _YearHeatmapState();
}

class _YearHeatmapState extends State<YearHeatmap> {
  final _scroll = ScrollController();
  bool _placed = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Columns of the grid: each a Monday-first week, the first and last
  /// padded with nulls.
  List<List<HabitDayCell?>> _weeks() =>
      heatmapWeeks<HabitDayCell>(widget.cells, (c) => c.date);

  @override
  void didUpdateWidget(YearHeatmap old) {
    super.didUpdateWidget(old);
    if (old.year != widget.year) {
      _placed = false;
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final weeks = _weeks();
    // Open on the current week when showing the current year.
    final currentWeek = widget.today.year == widget.year
        ? weeks.indexWhere(
            (w) => w.any((cell) => cell?.date == widget.today),
          )
        : 0;
    final initial =
        (currentWeek * (kHeatmapCell + kHeatmapGap) - 120).clamp(0, 1e6);

    Color? fillOf(HabitDayState s) => switch (s) {
          HabitDayState.done => c.successFill,
          HabitDayState.skipped => c.borderStrong,
          HabitDayState.missed => c.dangerSoft,
          HabitDayState.notScheduled => c.surfaceSubtle,
          HabitDayState.future => null,
        };

    if (!_placed) {
      _placed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients || initial <= 0) return;
        _scroll.jumpTo(
          initial.toDouble().clamp(0, _scroll.position.maxScrollExtent),
        );
      });
    }

    return Semantics(
      container: true,
      label: widget.summary,
      excludeSemantics: true,
      child: SizedBox(
        height: 7 * kHeatmapCell + 6 * kHeatmapGap + 2,
        child: SingleChildScrollView(
          key: const ValueKey('year-heatmap'),
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          child: Builder(
            builder: (context) {
              return Row(
                children: [
                  for (final week in weeks) ...[
                    Column(
                      children: [
                        for (var i = 0; i < 7; i++) ...[
                          if (i > 0) const SizedBox(height: kHeatmapGap),
                          HeatmapCell(
                            present: week[i] != null,
                            fill:
                                week[i] == null ? null : fillOf(week[i]!.state),
                            outline: week[i]?.state == HabitDayState.future
                                ? c.borderInteractive
                                : null,
                            isToday: week[i]?.date == widget.today,
                            todayColour: c.primary,
                            onTap:
                                week[i] == null || week[i]!.date > widget.today
                                    ? null
                                    : () => widget.onDay(week[i]!.date),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(width: kHeatmapGap),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// One day of a heatmap: a small rounded square, outlined when it is today or
/// selected. [fill] null leaves it empty (a future day shows only [outline]).
///
/// With a [semanticLabel] the cell is one labelled node (no tap action, so it
/// is not a 14 px tap target); the tap still works for a pointer. Without one
/// the cell is drawn only, and the surrounding region carries the summary.
class HeatmapCell extends StatelessWidget {
  const HeatmapCell({
    super.key,
    required this.present,
    required this.fill,
    required this.outline,
    required this.isToday,
    required this.todayColour,
    required this.onTap,
    this.selected = false,
    this.selectedColour,
    this.size = kHeatmapCell,
    this.semanticLabel,
  });

  /// False for the padding before the first and after the last day.
  final bool present;
  final Color? fill;
  final Color? outline;
  final bool isToday;
  final Color todayColour;
  final VoidCallback? onTap;
  final bool selected;
  final Color? selectedColour;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (!present) return SizedBox(width: size, height: size);
    final box = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(3),
        border: selected
            ? Border.all(color: selectedColour ?? todayColour, width: 2)
            : isToday
                ? Border.all(color: todayColour, width: 2)
                : outline == null
                    ? null
                    : Border.all(color: outline!),
      ),
    );
    Widget cell = box;
    if (onTap != null) {
      cell = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: box,
        ),
      );
    }
    final label = semanticLabel;
    if (label == null) return cell;
    return Semantics(
      container: true,
      label: label,
      selected: selected,
      excludeSemantics: true,
      child: cell,
    );
  }
}
