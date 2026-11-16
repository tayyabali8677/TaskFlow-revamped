/// The month at a glance (S-22): a week-per-row grid whose cells degrade from
/// titles to a count to dots as they narrow, and the selected day beside it
/// (wide windows) or under it (narrow ones).
///
/// Density tints a cell and is also spoken in its label, so it is never
/// colour alone. Selecting a day only moves the calendar's anchor; nothing is
/// written until a task is moved, which goes through [ScheduleActions] like
/// every other change of a task's day.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../recurrence/occurrence_providers.dart';
import 'calendar_grid.dart';
import 'calendar_labels.dart';
import 'calendar_model.dart';
import 'calendar_providers.dart';
import 'day_detail_panel.dart';
import 'schedule_actions.dart';

/// Window width from which the selected day sits beside the grid.
const double monthSidePanelFrom = 900;
const double _sidePanelWidth = 320;

/// How many titles a wide cell lists before "+N more".
const int _titlesPerCell = 3;

class MonthView extends ConsumerWidget {
  const MonthView({super.key, required this.width});

  /// The width this view has (not the window's).
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final view = ref.watch(calendarViewProvider);
    final weekStart = ref.watch(weekStartProvider);
    final today = ref.watch(todayProvider);
    final notifier = ref.read(calendarViewProvider.notifier);

    final dates = monthCells(view.anchor, weekStart);
    final window = (from: dates.first, to: dates.last);
    final items = ref.watch(calendarItemsProvider(window));
    final density = ref.watch(calendarDensityProvider(window)).value ??
        const <LocalDate, DayDensity>{};
    final colours =
        ref.watch(projectColourKeysProvider).value ?? const <String, String?>{};

    if (items.hasError && !items.hasValue) {
      return Center(
        child: TfErrorState.component(
          title: l10n.calLoadErrorTitle,
          message: l10n.calLoadError,
          retryLabel: l10n.calRetry,
          onRetry: () {
            ref
              ..invalidate(calendarTasksProvider(window))
              ..invalidate(calendarFocusProvider(window))
              ..invalidate(recurrenceSeriesProvider);
          },
        ),
      );
    }

    final loading = !items.hasValue;
    final byDay = groupByDay(
      items.value ?? const <CalendarItem>[],
      filters: view.filters,
    );
    final locale = Localizations.localeOf(context).toString();
    // 1 January 2024 is a Monday: ISO weekday n is the (n)th.
    final weekdays = [
      for (var i = 0; i < 7; i++)
        DateFormat.E(locale)
            .format(DateTime(2024, 1, (weekStart.isoWeekday - 1 + i) % 7 + 1)),
    ];

    final cells = <TfMonthCell>[
      for (final d in dates)
        _cell(
          context,
          date: d,
          today: today,
          month: view.anchor,
          items: byDay[d] ?? const [],
          density: density[d],
          colours: colours,
        ),
    ];

    final selected = dates.indexOf(view.anchor);
    final totals = monthTotals(view.anchor, byDay);
    final summary = dayTotalsText(l10n, totals);

    final grid = TfMonthGrid(
      cells: cells,
      selectedIndex: selected < 0 ? null : selected,
      onSelect: (i) => notifier.goTo(dates[i]),
      onPreviousMonth: () => notifier.goTo(view.anchor.addMonths(-1)),
      onNextMonth: () => notifier.goTo(view.anchor.addMonths(1)),
      onItemDropped: (i, data) {
        if (data is! CalendarItem || data.taskId == null) return;
        if (data.date == dates[i]) return;
        ScheduleActions(context, ref).moveToDay(
          data.taskId!,
          title: data.title,
          date: dates[i],
        );
      },
      labels: TfMonthGridLabels(
        gridLabel: l10n.calMonthGridLabel(dateTimeOf(view.anchor)),
        weekdays: weekdays,
        overdueLabel: l10n.calOverdue,
      ),
    );

    final panel = DayDetailPanel(
      date: view.anchor,
      items: byDay[view.anchor] ?? const [],
      colourKeys: colours,
      loading: loading,
    );

    // Never a false zero: while the month is still loading it says nothing.
    final summaryLine = loading
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: Text(
              summary == null
                  ? l10n.calMonthEmpty
                  : l10n.calMonthSummary(summary),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: TfColorSet.of(context).textSecondary,
                  ),
            ),
          );
    final progress = loading
        ? Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s2),
            child: TfProgressBar(semanticLabel: l10n.commonLoading),
          )
        : const SizedBox.shrink();

    if (width >= monthSidePanelFrom) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                progress,
                summaryLine,
                Expanded(child: grid),
              ],
            ),
          ),
          const SizedBox(width: TfSpacing.s6),
          SizedBox(
            width: _sidePanelWidth,
            child: SingleChildScrollView(child: panel),
          ),
        ],
      );
    }
    // Narrow: the grid, then the selected day under it, in one scroll.
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          progress,
          summaryLine,
          grid,
          const SizedBox(height: TfSpacing.s5),
          panel,
          const SizedBox(height: TfSpacing.s7),
        ],
      ),
    );
  }

  TfMonthCell _cell(
    BuildContext context, {
    required LocalDate date,
    required LocalDate today,
    required LocalDate month,
    required List<CalendarItem> items,
    required DayDensity? density,
    required Map<String, String?> colours,
  }) {
    final l10n = context.l10n;
    final plan = [
      for (final i in items)
        if (i.kind != CalendarItemKind.focus) i,
    ];
    final more = plan.length - _titlesPerCell;
    final level = densityLevel(density);
    final overdue = isOverdueDay(date, today, items);
    return TfMonthCell(
      dayText: l10n.calStripDay(dateTimeOf(date)),
      semanticLabel: l10n.calMonthCellLabel(
        dateTimeOf(date),
        date == today ? 'yes' : 'no',
        plan.length,
        const ['none', 'light', 'moderate', 'heavy', 'full'][level],
        overdue ? 'yes' : 'no',
      ),
      inMonth: isInMonth(date, month.year, month.month),
      isToday: date == today,
      overdue: overdue,
      density: level,
      countText: plan.isEmpty ? null : l10n.todayTaskCount(plan.length),
      // Every item goes to the grid: it lists what fits and counts dots from
      // them, and shows the overflow line only when there are more than it
      // lists.
      items: [
        for (final i in plan)
          TfMonthItem(
            title: i.title,
            color: itemColour(i, colours),
            completed: i.completed,
          ),
      ],
      overflowText: more > 0 ? l10n.calMonthMore(more) : null,
    );
  }
}
