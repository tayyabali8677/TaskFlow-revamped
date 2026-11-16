/// The grid of the year heatmap (S-23): a column per week and a row per
/// weekday, in the order the language starts its week, with month names above
/// and weekday names beside.
///
/// It reuses the cell and the week layout of the habit heatmap
/// (`year_heatmap.dart`). Differences: the colour is the theme's lead chart
/// accent in four lightness steps over an empty cell (never another hue),
/// every day is one labelled node ("date, count") without a tap action, a
/// selected day shows in a readout outside this widget, and the keyboard
/// moves the selection.
///
/// **Direction.** The time axis follows the text direction (D-12): the first
/// week sits at the start edge, so in a right-to-left language the year runs
/// from right to left and the month names follow. The grid scrolls
/// horizontally inside its own region when the year is wider than the screen,
/// so the page never scrolls sideways.
///
/// **Keyboard.** Tab reaches the grid. Up and Down move a day, Left and Right
/// a week (mirrored in right-to-left), Home and End the first and last day of
/// the year.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../analytics/chart_painters.dart' show chartLead;
import '../../habits/year_heatmap.dart';

/// Lightness of the lead colour for levels 1 to 4 (level 0 is the empty cell).
const List<int> heatmapLevelAlphas = [0, 80, 135, 195, 255];

/// The fill of a cell at [level] (0 to 4): the empty surface, or the lead
/// accent at a step of lightness.
Color heatmapLevelColour(TfColorSet c, int level) => level <= 0
    ? c.surfaceSubtle
    : chartLead(c).withAlpha(heatmapLevelAlphas[level.clamp(1, 4)]);

class CompletionHeatmapGrid extends StatefulWidget {
  const CompletionHeatmapGrid({
    super.key,
    required this.heatmap,
    required this.today,
    required this.firstWeekday,
    required this.selected,
    required this.onSelect,
    required this.dayLabel,
    required this.monthLabel,
    required this.weekdayLabel,
    required this.summary,
    this.cellSize = kHeatmapCell,
  });

  final CompletionHeatmap heatmap;
  final LocalDate today;

  /// ISO weekday the week starts on (`TfLocaleFormat.firstWeekday`).
  final int firstWeekday;
  final LocalDate? selected;
  final ValueChanged<LocalDate> onSelect;

  /// What a screen reader says for one day: its date and count.
  final String Function(CompletionDay day) dayLabel;

  /// The short month name written above the first week of a month.
  final String Function(LocalDate firstOfMonth) monthLabel;

  /// The short weekday name of an ISO weekday.
  final String Function(int isoWeekday) weekdayLabel;

  /// Spoken name of the whole grid: the year and its total.
  final String summary;

  final double cellSize;

  @override
  State<CompletionHeatmapGrid> createState() => _CompletionHeatmapGridState();
}

class _CompletionHeatmapGridState extends State<CompletionHeatmapGrid> {
  final _scroll = ScrollController();
  final _focus = FocusNode(debugLabel: 'year heatmap');
  final _selectedKey = GlobalKey();
  bool _placed = false;

  @override
  void dispose() {
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CompletionHeatmapGrid old) {
    super.didUpdateWidget(old);
    if (old.heatmap.from != widget.heatmap.from) {
      _placed = false;
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
    if (old.selected != widget.selected && widget.selected != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _selectedKey.currentContext;
        if (!mounted || ctx == null) return;
        Scrollable.ensureVisible(ctx, alignment: 0.5, duration: Duration.zero);
      });
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final from = widget.heatmap.from;
    final to = widget.heatmap.to;
    final current = widget.selected ??
        (widget.today >= from && widget.today <= to ? widget.today : from);
    final key = event.logicalKey;
    LocalDate? next;
    if (key == LogicalKeyboardKey.arrowUp) {
      next = current.addDays(-1);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      next = current.addDays(1);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      next = current.addDays(rtl ? 7 : -7);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      next = current.addDays(rtl ? -7 : 7);
    } else if (key == LogicalKeyboardKey.home) {
      next = from;
    } else if (key == LogicalKeyboardKey.end) {
      next = to;
    }
    if (next == null) return KeyEventResult.ignored;
    if (widget.selected == null) {
      // The first key press only lands on a day; it does not also move.
      next = current;
    }
    if (next >= from && next <= to) widget.onSelect(next);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final size = widget.cellSize;
    final heatmap = widget.heatmap;
    final weeks = heatmapWeeks<CompletionDay>(
      heatmap.days,
      (d) => d.date,
      firstWeekday: widget.firstWeekday,
    );
    final extent = size + kHeatmapGap;
    final labelStyle = theme.textTheme.labelSmall!.copyWith(
      color: c.textSecondary,
      fontSize: 10,
    );
    final monthRowHeight = scaler.scale(10) * 1.4 + 2;

    // Where each month's name goes: over the first column that holds its 1st.
    final starts = <({LocalDate first, int column})>[];
    for (var w = 0; w < weeks.length; w++) {
      for (final cell in weeks[w]) {
        if (cell != null && cell.date.day == 1) {
          starts.add((first: cell.date, column: w));
        }
      }
    }

    final currentWeek =
        widget.today >= heatmap.from && widget.today <= heatmap.to
            ? weeks.indexWhere((w) => w.any((d) => d?.date == widget.today))
            : 0;
    if (!_placed) {
      _placed = true;
      final initial = (currentWeek * extent - 120).clamp(0.0, 1e6);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients || initial <= 0) return;
        _scroll.jumpTo(initial.clamp(0.0, _scroll.position.maxScrollExtent));
      });
    }

    final order = [
      for (var i = 0; i < 7; i++) (widget.firstWeekday - 1 + i) % 7 + 1,
    ];

    Widget cellOf(CompletionDay? day) {
      if (day == null) {
        return HeatmapCell(
          present: false,
          fill: null,
          outline: null,
          isToday: false,
          todayColour: c.primary,
          onTap: null,
          size: size,
        );
      }
      final isSelected = widget.selected == day.date;
      final future = day.date > widget.today;
      return HeatmapCell(
        key: isSelected ? _selectedKey : ValueKey(day.date),
        present: true,
        fill: future ? null : heatmapLevelColour(c, heatmap.levelOf(day.total)),
        outline: future ? c.borderInteractive : null,
        isToday: day.date == widget.today,
        todayColour: c.primary,
        selected: isSelected,
        selectedColour: c.textPrimary,
        size: size,
        semanticLabel: widget.dayLabel(day),
        onTap: () {
          _focus.requestFocus();
          widget.onSelect(day.date);
        },
      );
    }

    final grid = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final week in weeks) ...[
          Column(
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(height: kHeatmapGap),
                cellOf(week[i]),
              ],
            ],
          ),
          const SizedBox(width: kHeatmapGap),
        ],
      ],
    );

    final months = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var m = 0; m < starts.length; m++)
          SizedBox(
            width:
                ((m + 1 < starts.length ? starts[m + 1].column : weeks.length) -
                        starts[m].column) *
                    extent,
            height: monthRowHeight,
            child: Text(
              widget.monthLabel(starts[m].first),
              style: labelStyle,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.clip,
            ),
          ),
      ],
    );

    return Semantics(
      container: true,
      label: widget.summary,
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        child: ListenableBuilder(
          listenable: _focus,
          builder: (context, child) => DecoratedBox(
            key: const ValueKey('heatmap-focus-frame'),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(TfRadius.sm),
              border: Border.all(
                color: _focus.hasFocus ? c.focusRing : Colors.transparent,
                width: 2,
              ),
            ),
            child: child,
          ),
          child: Padding(
            padding: const EdgeInsets.all(kHeatmapGap),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IntrinsicWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: monthRowHeight + kHeatmapGap),
                      for (var i = 0; i < 7; i++) ...[
                        if (i > 0) const SizedBox(height: kHeatmapGap),
                        SizedBox(
                          height: size,
                          child: ExcludeSemantics(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: i.isOdd
                                  ? Text(
                                      widget.weekdayLabel(order[i]),
                                      style: labelStyle,
                                      maxLines: 1,
                                      softWrap: false,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: SingleChildScrollView(
                    key: const ValueKey('completion-heatmap'),
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(child: months),
                        const SizedBox(height: kHeatmapGap),
                        grid,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
