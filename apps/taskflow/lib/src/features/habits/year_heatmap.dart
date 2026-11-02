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

const double _cell = 14;
const double _gap = 3;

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
  List<List<HabitDayCell?>> _weeks() {
    final cells = widget.cells;
    final weeks = <List<HabitDayCell?>>[];
    var week = List<HabitDayCell?>.filled(7, null);
    for (final cell in cells) {
      week[cell.date.weekday - 1] = cell;
      if (cell.date.weekday == 7) {
        weeks.add(week);
        week = List<HabitDayCell?>.filled(7, null);
      }
    }
    if (week.any((c) => c != null)) weeks.add(week);
    return weeks;
  }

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
    final initial = (currentWeek * (_cell + _gap) - 120).clamp(0, 1e6);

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
        height: 7 * _cell + 6 * _gap + 2,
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
                          if (i > 0) const SizedBox(height: _gap),
                          _Cell(
                            cell: week[i],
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
                    const SizedBox(width: _gap),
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

class _Cell extends StatelessWidget {
  const _Cell({
    required this.cell,
    required this.fill,
    required this.outline,
    required this.isToday,
    required this.todayColour,
    required this.onTap,
  });

  final HabitDayCell? cell;
  final Color? fill;
  final Color? outline;
  final bool isToday;
  final Color todayColour;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (cell == null) return const SizedBox(width: _cell, height: _cell);
    final box = Container(
      width: _cell,
      height: _cell,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(3),
        border: isToday
            ? Border.all(color: todayColour, width: 2)
            : outline == null
                ? null
                : Border.all(color: outline!),
      ),
    );
    if (onTap == null) return box;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: box,
      ),
    );
  }
}
