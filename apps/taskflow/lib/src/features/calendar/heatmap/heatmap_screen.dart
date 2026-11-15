/// The year heatmap (S-23): every task finished and every habit ticked, one
/// square a day, for a whole year. A drill-down from the Calendar.
///
/// * **One lead figure row**, not a row of cards: the total, the current and
///   longest streak, the best day and the number of active days, as plain
///   label and value pairs.
/// * **The grid** (`heatmap_grid.dart`): the year runs along the text
///   direction, weeks start where the language starts them, colour is the
///   lead accent in lightness steps. Every square is a labelled node with its
///   date and count; the readout under the grid and the month table give the
///   same numbers as text, so colour is never the only carrier.
/// * **Year and metric**: previous and next year, and tasks, habits or both.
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
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final year = ref.watch(heatmapYearProvider);
    final metric = ref.watch(heatmapMetricProvider);
    final today = ref.watch(todayProvider);
    final format = TfFormatScope.of(context);
    final desktop = ref.watch(platformKindProvider) == TfPlatformKind.desktop;
    final value = ref.watch(completionHeatmapProvider);
    final yearText = format.digits('$year');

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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TfIconButton(
                        key: const ValueKey('heatmap-previous-year'),
                        icon: TfIcons.previous,
                        semanticLabel: l10n.heatPreviousYear,
                        onPressed: () {
                          setState(() => _selected = null);
                          ref.read(heatmapYearProvider.notifier).previous();
                        },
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
                        onPressed: () {
                          setState(() => _selected = null);
                          ref.read(heatmapYearProvider.notifier).next();
                        },
                      ),
                    ],
                  ),
                  if (year != today.year)
                    IntrinsicWidth(
                      child: TfButton.tertiary(
                        key: const ValueKey('heatmap-this-year'),
                        label: l10n.heatThisYear,
                        onPressed: () {
                          setState(() => _selected = null);
                          ref
                              .read(heatmapYearProvider.notifier)
                              .set(today.year);
                        },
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
                  builder: (context, box) =>
                      _body(context, heatmap, today, desktop, box.maxWidth),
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
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final year = heatmap.from.year;

    var size = kHeatmapCell;
    final labelled = scaler.scale(10) + 4;
    if (labelled > size) size = labelled;
    if (desktop) {
      // A full year fits: 53 columns after the card's padding, the grid's
      // margin and the weekday names.
      final fit = (available - 24 - 6 - TfSpacing.s3 - 96) / 53 - kHeatmapGap;
      if (fit > size) size = fit.clamp(size, 22.0);
    }

    String dayLabel(CompletionDay d) =>
        l10n.heatDayLabel(dateTimeOf(d.date), d.total);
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
        figure(l10n.heatTotal, l10n.heatCount(heatmap.total)),
        figure(l10n.heatCurrentStreak, l10n.heatDays(streak)),
        figure(l10n.heatLongestStreak, l10n.heatDays(heatmap.longestStreak)),
        figure(
          l10n.heatBestDay,
          best == null
              ? l10n.heatNone
              : l10n.heatBestDayValue(dateTimeOf(best.date), best.total),
        ),
        figure(l10n.heatActiveDays, format.formatInt(heatmap.activeDays)),
      ],
    );

    final readout = Semantics(
      liveRegion: true,
      container: true,
      child: Text(
        selected == null
            ? l10n.heatSelectHint
            : '${l10n.heatDayLabel(dateTimeOf(selected.date), selected.total)}'
                '${selected.total == 0 ? '' : ' (${l10n.heatDayBreakdown(selected.tasks, selected.habits)})'}',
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
                  firstWeekday: format.firstWeekday,
                  selected: _selected,
                  onSelect: (d) => setState(() => _selected = d),
                  cellSize: size,
                  dayLabel: dayLabel,
                  monthLabel: (d) => l10n.heatMonthShort(dateTimeOf(d)),
                  weekdayLabel: (w) => weekdayShort(context, w),
                  summary: l10n.heatGridLabel(
                    format.digits('$year'),
                    heatmap.total,
                  ),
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
                  l10n.heatEmptyTitle(format.digits('$year')),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: TfSpacing.s2),
                Text(
                  l10n.heatEmptyBody,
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

    Widget pad(Widget w, {bool end = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
          child: Align(
            alignment: end
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: w,
          ),
        );

    return Semantics(
      container: true,
      label: l10n.heatTableCaption,
      child: Table(
        key: const ValueKey('heatmap-table'),
        columnWidths: const {
          0: FlexColumnWidth(2),
          1: FlexColumnWidth(1),
          2: FlexColumnWidth(1),
          3: FlexColumnWidth(1),
        },
        border: TableBorder(
          horizontalInside: BorderSide(color: c.borderDivider),
        ),
        children: [
          TableRow(
            children: [
              pad(Text(l10n.heatTableMonth, style: head)),
              pad(Text(l10n.heatTableTasks, style: head), end: true),
              pad(Text(l10n.heatTableHabits, style: head), end: true),
              pad(Text(l10n.heatTableTotal, style: head), end: true),
            ],
          ),
          for (final m in heatmap.byMonth)
            TableRow(
              children: [
                pad(Text(
                  l10n.heatMonthLong(DateTime(m.year, m.month)),
                  style: cell,
                )),
                pad(Text(format.formatInt(m.tasks), style: cell), end: true),
                pad(Text(format.formatInt(m.habits), style: cell), end: true),
                pad(
                  Text(format.formatInt(m.tasks + m.habits), style: cell),
                  end: true,
                ),
              ],
            ),
          TableRow(
            children: [
              pad(Text(l10n.heatTableTotal, style: head)),
              pad(
                Text(format.formatInt(heatmap.totalTasks), style: head),
                end: true,
              ),
              pad(
                Text(format.formatInt(heatmap.totalHabits), style: head),
                end: true,
              ),
              pad(
                Text(format.formatInt(heatmap.total), style: head),
                end: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
