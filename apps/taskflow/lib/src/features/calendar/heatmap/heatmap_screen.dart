/// The year heatmap (S-23): every task finished and every habit ticked, one
/// square a day, for a whole year. A drill-down from the Calendar.
///
/// * **One lead figure row**, not a row of cards: the total, the current and
///   longest streak, the best day and the number of active days, as plain
///   label and value pairs.
/// * **The grid** (`heatmap_grid.dart`): the year runs along the text
///   direction, weeks start on the first day of the week setting (by
///   default the language's), as on the Calendar, colour is the
///   lead accent in lightness steps. Every square is a labelled node with its
///   date and count; the readout under the grid and the month table give the
///   same numbers as text, so colour is never the only carrier.
/// * **Period and metric**: this year, the last twelve months or a chosen
///   year (previous and next), and tasks, habits, both, or focus minutes.
///   Minutes are never added to completions: the focus metric has its own
///   words for every figure, square and table column.
/// * **States**: a skeleton while the counts load, a retry card on a failed
///   read, and for a year with nothing in it the empty grid plus a sentence
///   saying what fills it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../di/platform.dart';
import '../../../di/providers.dart' show todayProvider;
import '../../../l10n/format_scope.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../habits/habit_labels.dart' show weekdayShort;
import '../../habits/year_heatmap.dart' show kHeatmapCell, kHeatmapGap;
import '../calendar_labels.dart' show dateTimeOf;
import '../calendar_providers.dart' show weekStartProvider;
import 'heatmap_grid.dart';
import 'heatmap_providers.dart';

class CalendarHeatmapScreen extends ConsumerStatefulWidget {
  const CalendarHeatmapScreen({super.key});

  @override
  ConsumerState<CalendarHeatmapScreen> createState() =>
      _CalendarHeatmapScreenState();
}

class _CalendarHeatmapScreenState extends ConsumerState<CalendarHeatmapScreen> {
  LocalDate? _selected;
  bool _table = false;

  String _metricName(AppLocalizations l10n, CompletionMetric m) => switch (m) {
        CompletionMetric.all => l10n.heatMetricAll,
        CompletionMetric.tasks => l10n.heatMetricTasks,
        CompletionMetric.habits => l10n.heatMetricHabits,
        CompletionMetric.focus => l10n.heatMetricFocus,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final period = ref.watch(heatmapPeriodProvider);
    final metric = ref.watch(heatmapMetricProvider);
    final today = ref.watch(todayProvider);
    final format = TfFormatScope.of(context);
    final desktop = ref.watch(platformKindProvider) == TfPlatformKind.desktop;
    final value = ref.watch(completionHeatmapProvider);
    final year = period.yearOn(today);
    final range = period.range(today);
    final yearText = year == null ? null : format.digits('$year');
    final rangeText = format.digits(
      l10n.heatRangeLabel(dateTimeOf(range.from), dateTimeOf(range.to)),
    );
    final notifier = ref.read(heatmapPeriodProvider.notifier);
    void change(void Function() action) {
      setState(() => _selected = null);
      action();
    }

    return SingleChildScrollView(
      key: const ValueKey('heatmap-scroll'),
      padding: EdgeInsets.all(gutter),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: TfSpacing.s4,
                runSpacing: TfSpacing.s3,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TfIconButton(
                    key: const ValueKey('heatmap-back'),
                    icon: TfIcons.back,
                    semanticLabel: l10n.heatBack,
                    onPressed: () => const CalendarRoute().go(context),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.heatTitle,
                      style: theme.textTheme.headlineLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TfSpacing.s2),
              Text(
                l10n.heatSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: TfSpacing.s5),
              Wrap(
                spacing: TfSpacing.s5,
                runSpacing: TfSpacing.s3,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TfSegmentedControl<HeatmapPeriodKind>(
                    key: const ValueKey('heatmap-period'),
                    semanticLabel: l10n.heatPeriodLabel,
                    value: period.kind,
                    segments: [
                      TfSegment(
                        value: HeatmapPeriodKind.thisYear,
                        label: l10n.heatThisYear,
                      ),
                      TfSegment(
                        value: HeatmapPeriodKind.last12Months,
                        label: l10n.heatPeriodLast12,
                      ),
                      TfSegment(
                        value: HeatmapPeriodKind.year,
                        label: l10n.heatPeriodYear,
                      ),
                    ],
                    onChanged: (kind) => change(() {
                      switch (kind) {
                        case HeatmapPeriodKind.thisYear:
                          notifier.set(const HeatmapPeriod.thisYear());
                        case HeatmapPeriodKind.last12Months:
                          notifier.set(const HeatmapPeriod.last12Months());
                        case HeatmapPeriodKind.year:
                          // Choosing "pick a year" starts on last year.
                          if (period.kind != HeatmapPeriodKind.year) {
                            notifier.set(HeatmapPeriod.year(today.year - 1));
                          }
                      }
                    }),
                  ),
                  if (yearText == null)
                    Text(
                      rangeText,
                      key: const ValueKey('heatmap-range'),
                      style: theme.textTheme.titleMedium,
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TfIconButton(
                          key: const ValueKey('heatmap-previous-year'),
                          icon: TfIcons.previous,
                          semanticLabel: l10n.heatPreviousYear,
                          onPressed: () => change(notifier.previous),
                        ),
                        Semantics(
                          label: l10n.heatYearLabel,
                          value: yearText,
                          excludeSemantics: true,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: TfSpacing.s4,
                            ),
                            child: Text(
                              yearText,
                              key: const ValueKey('heatmap-year'),
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                        ),
                        TfIconButton(
                          key: const ValueKey('heatmap-next-year'),
                          icon: TfIcons.next,
                          semanticLabel: l10n.heatNextYear,
                          onPressed: () => change(notifier.next),
                        ),
                      ],
                    ),
                  if (period.kind == HeatmapPeriodKind.year)
                    IntrinsicWidth(
                      child: TfButton.tertiary(
                        key: const ValueKey('heatmap-this-year'),
                        label: l10n.heatThisYear,
                        onPressed: () => change(
                          () => notifier.set(const HeatmapPeriod.thisYear()),
                        ),
                      ),
                    ),
                  TfSegmentedControl<CompletionMetric>(
                    semanticLabel: l10n.heatMetricLabel,
                    value: metric,
                    segments: [
                      for (final m in CompletionMetric.values)
                        TfSegment(value: m, label: _metricName(l10n, m)),
                    ],
                    onChanged: (m) =>
                        ref.read(heatmapMetricProvider.notifier).set(m),
                  ),
                ],
              ),
              const SizedBox(height: TfSpacing.s5),
              ErrorBoundary<CompletionHeatmap>(
                value: value,
                level: ErrorBoundaryLevel.component,
                reportAs: 'CalendarHeatmapScreen',
                title: l10n.heatErrorTitle,
                message: l10n.heatErrorBody,
                onRetry: () => ref.invalidate(heatmapCountsProvider),
                loading: (_) => TfSkeleton(
                  semanticLabel: l10n.commonLoading,
                  child: const TfSkeletonBlock(height: 180),
                ),
                data: (context, heatmap) => LayoutBuilder(
                  builder: (context, box) => _body(
                    context,
                    heatmap,
                    today,
                    desktop,
                    box.maxWidth,
                    yearText ?? rangeText,
                    lastTwelve: yearText == null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    CompletionHeatmap heatmap,
    LocalDate today,
    bool desktop,
    double available,
    String periodText, {
    required bool lastTwelve,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final minutes = heatmap.metric.isMinutes;
    final weekStart = ref.watch(weekStartProvider);

    var size = kHeatmapCell;
    final labelled = scaler.scale(10) + 4;
    if (labelled > size) size = labelled;
    if (desktop) {
      // A full year fits: 53 columns after the card's padding, the grid's
      // margin and the weekday names.
      final fit = (available - 24 - 6 - TfSpacing.s3 - 96) / 53 - kHeatmapGap;
      if (fit > size) size = fit.clamp(size, 22.0);
    }

    String dayLabel(CompletionDay d) => minutes
        ? l10n.heatFocusDayLabel(dateTimeOf(d.date), d.total)
        : l10n.heatDayLabel(dateTimeOf(d.date), d.total);
    final best = heatmap.bestDay;
    final selected = _selected == null ? null : heatmap.dayAt(_selected!);

    Widget figure(String label, String value) => Semantics(
          container: true,
          label: label,
          value: value,
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
              Text(value, style: theme.textTheme.titleMedium),
            ],
          ),
        );

    final streak = heatmap.currentStreak(today);
    final figures = Wrap(
      key: const ValueKey('heatmap-figures'),
      spacing: TfSpacing.s7,
      runSpacing: TfSpacing.s4,
      children: [
        if (minutes)
          figure(l10n.heatFocusTotal, l10n.heatMinutes(heatmap.total))
        else
          figure(l10n.heatTotal, l10n.heatCount(heatmap.total)),
        figure(l10n.heatCurrentStreak, l10n.heatDays(streak)),
        figure(l10n.heatLongestStreak, l10n.heatDays(heatmap.longestStreak)),
        figure(
          l10n.heatBestDay,
          best == null
              ? l10n.heatNone
              : minutes
                  ? l10n.heatBestDayMinutes(dateTimeOf(best.date), best.total)
                  : l10n.heatBestDayValue(dateTimeOf(best.date), best.total),
        ),
        figure(
          minutes ? l10n.heatFocusActiveDays : l10n.heatActiveDays,
          format.formatInt(heatmap.activeDays),
        ),
      ],
    );

    final readout = Semantics(
      liveRegion: true,
      container: true,
      child: Text(
        selected == null
            ? l10n.heatSelectHint
            : '${dayLabel(selected)}'
                '${selected.total == 0 || minutes ? '' : ' (${l10n.heatDayBreakdown(selected.tasks, selected.habits)})'}',
        key: const ValueKey('heatmap-readout'),
        style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
      ),
    );

    final legend = Wrap(
      spacing: TfSpacing.s3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(l10n.heatLegendLess, style: theme.textTheme.bodySmall),
        for (var level = 0; level <= CompletionHeatmap.maxLevel; level++)
          ExcludeSemantics(
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: heatmapLevelColour(c, level),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        Text(l10n.heatLegendMore, style: theme.textTheme.bodySmall),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        figures,
        const SizedBox(height: TfSpacing.s5),
        Container(
          padding: const EdgeInsets.all(TfSpacing.s4),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.borderDivider),
            borderRadius: BorderRadius.circular(TfRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_table)
                _MonthTable(heatmap: heatmap)
              else
                CompletionHeatmapGrid(
                  heatmap: heatmap,
                  today: today,
                  firstWeekday: weekStart.isoWeekday,
                  selected: _selected,
                  onSelect: (d) => setState(() => _selected = d),
                  cellSize: size,
                  dayLabel: dayLabel,
                  monthLabel: (d) => l10n.heatMonthShort(dateTimeOf(d)),
                  weekdayLabel: (w) => weekdayShort(context, w),
                  summary: minutes
                      ? l10n.heatFocusGridLabel(periodText, heatmap.total)
                      : l10n.heatGridLabel(periodText, heatmap.total),
                ),
              const SizedBox(height: TfSpacing.s3),
              if (!_table) ...[
                readout,
                const SizedBox(height: TfSpacing.s3),
                legend,
              ],
            ],
          ),
        ),
        if (heatmap.total == 0) ...[
          const SizedBox(height: TfSpacing.s4),
          Semantics(
            container: true,
            child: Column(
              key: const ValueKey('heatmap-empty'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  switch ((minutes, lastTwelve)) {
                    (true, true) => l10n.heatFocusEmptyRange,
                    (true, false) => l10n.heatFocusEmptyTitle(periodText),
                    (false, true) => l10n.heatEmptyRange,
                    (false, false) => l10n.heatEmptyTitle(periodText),
                  },
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: TfSpacing.s2),
                Text(
                  minutes ? l10n.heatFocusEmptyBody : l10n.heatEmptyBody,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: TfSpacing.s4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.tertiary(
              key: const ValueKey('heatmap-table-toggle'),
              label: _table ? l10n.heatShowGrid : l10n.heatShowTable,
              onPressed: () => setState(() => _table = !_table),
            ),
          ),
        ),
      ],
    );
  }
}

/// The same counts as the grid, as a table of twelve months: the way to read
/// the year without looking at colour or moving through 365 squares.
class _MonthTable extends StatelessWidget {
  const _MonthTable({required this.heatmap});

  final CompletionHeatmap heatmap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final head = theme.textTheme.bodySmall?.copyWith(
      color: c.textSecondary,
      fontWeight: FontWeight.w600,
    );
    final cell = theme.textTheme.bodyMedium;
    final minutes = heatmap.metric.isMinutes;

    Widget pad(Widget w, {bool end = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
          child: Align(
            alignment: end
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: w,
          ),
        );

    List<Widget> row(String month, List<int> values, TextStyle? style) => [
          pad(Text(month, style: style)),
          for (final v in values)
            pad(Text(format.formatInt(v), style: style), end: true),
        ];

    List<int> valuesOf(int tasks, int habits, int focus) =>
        minutes ? [focus] : [tasks, habits, tasks + habits];

    return Semantics(
      container: true,
      label: minutes ? l10n.heatTableCaptionFocus : l10n.heatTableCaption,
      child: Table(
        key: const ValueKey('heatmap-table'),
        columnWidths: {
          0: const FlexColumnWidth(2),
          for (var i = 1; i <= (minutes ? 1 : 3); i++)
            i: const FlexColumnWidth(1),
        },
        border: TableBorder(
          horizontalInside: BorderSide(color: c.borderDivider),
        ),
        children: [
          TableRow(
            children: [
              pad(Text(l10n.heatTableMonth, style: head)),
              if (minutes)
                pad(Text(l10n.heatMetricFocus, style: head), end: true)
              else ...[
                pad(Text(l10n.heatTableTasks, style: head), end: true),
                pad(Text(l10n.heatTableHabits, style: head), end: true),
                pad(Text(l10n.heatTableTotal, style: head), end: true),
              ],
            ],
          ),
          for (final m in heatmap.byMonth)
            TableRow(
              children: row(
                l10n.heatMonthLong(DateTime(m.year, m.month)),
                valuesOf(m.tasks, m.habits, m.focus),
                cell,
              ),
            ),
          TableRow(
            children: row(
              l10n.heatTableTotal,
              valuesOf(
                heatmap.totalTasks,
                heatmap.totalHabits,
                heatmap.totalFocusMinutes,
              ),
              head,
            ),
          ),
        ],
      ),
    );
  }
}
