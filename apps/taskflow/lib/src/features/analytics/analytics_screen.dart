/// Analytics (S-77): how the last 7 days, 30 days, 90 days, year or a chosen
/// range went, from the stored tasks, focus sessions, habits, moods and goals.
///
/// * one lead tile (the productivity score) and a few compact figures, each
///   against the previous period of the same length;
/// * a grid of charts, one column on a phone and two from 760 px, each in its
///   own frame: a chart with too little data says what it needs (never an
///   empty axis set), a failing read breaks only the charts that use it;
/// * the charts are drawn locally; each has a spoken summary and the same
///   numbers as text (see `chart_frame.dart`);
/// * the person can switch charts off (kept on this device).
///
/// Not built from the plan: the report export hook (P7-T39 does not exist
/// yet) and a separate chart detail overlay (the numbers table is the detail).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../tasks/form/form_labels.dart';
import 'analytics_providers.dart';
import 'charts.dart';

/// From this width the charts sit in two columns.
const double analyticsTwoColumnBreakpoint = 760;

String periodLabel(AppLocalizations l10n, PeriodKind k) => switch (k) {
      PeriodKind.last7 => l10n.anlPeriod7d,
      PeriodKind.last30 => l10n.anlPeriod30d,
      PeriodKind.last90 => l10n.anlPeriod90d,
      PeriodKind.last365 => l10n.anlPeriod1y,
      PeriodKind.custom => l10n.anlPeriodCustom,
    };

String chartName(AppLocalizations l10n, AnalyticsChart c) => switch (c) {
      AnalyticsChart.trend => l10n.anlTrendTitle,
      AnalyticsChart.velocity => l10n.anlVelocityTitle,
      AnalyticsChart.status => l10n.anlStatusTitle,
      AnalyticsChart.priority => l10n.anlPriorityTitle,
      AnalyticsChart.timePerPriority => l10n.anlTimePriorityTitle,
      AnalyticsChart.estimates => l10n.anlEstimatesTitle,
      AnalyticsChart.heatmap => l10n.anlHeatTitle,
      AnalyticsChart.burndown => l10n.anlBurndownTitle,
      AnalyticsChart.timePerProject => l10n.anlTimeProjectTitle,
      AnalyticsChart.timePerArea => l10n.anlTimeAreaTitle,
      AnalyticsChart.focus => l10n.anlFocusTitle,
      AnalyticsChart.habits => l10n.anlHabitsTitle,
      AnalyticsChart.mood => l10n.anlMoodTitle,
      AnalyticsChart.goals => l10n.anlGoalsTitle,
      AnalyticsChart.monthly => l10n.anlMonthlyChooserName,
    };

Widget _chartWidget(AnalyticsChart c) => switch (c) {
      AnalyticsChart.trend => const TrendChart(),
      AnalyticsChart.velocity => const VelocityChart(),
      AnalyticsChart.status => const StatusChart(),
      AnalyticsChart.priority => const PriorityChart(),
      AnalyticsChart.timePerPriority => const TimePerPriorityChart(),
      AnalyticsChart.estimates => const EstimatesChart(),
      AnalyticsChart.heatmap => const HeatmapChart(),
      AnalyticsChart.burndown => const BurndownChart(),
      AnalyticsChart.timePerProject => const TimeShareChart(byArea: false),
      AnalyticsChart.timePerArea => const TimeShareChart(byArea: true),
      AnalyticsChart.focus => const FocusChart(),
      AnalyticsChart.habits => const HabitsChart(),
      AnalyticsChart.mood => const MoodChart(),
      AnalyticsChart.goals => const GoalsChart(),
      AnalyticsChart.monthly => const MonthlyChart(),
    };

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final hidden = ref.watch(hiddenChartsProvider);
    final shown = [
      for (final c in AnalyticsChart.values)
        if (!(hidden.asData?.value.contains(c) ?? false)) c,
    ];
    return SingleChildScrollView(
      key: const ValueKey('analytics-scroll'),
      padding: EdgeInsets.all(gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TfSpacing.s4,
            runSpacing: TfSpacing.s3,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.anlTitle,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ),
                  Text(
                    l10n.anlSubtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: TfColorSet.of(context).textSecondary,
                        ),
                  ),
                ],
              ),
              Wrap(
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                children: [
                  IntrinsicWidth(
                    child: TfButton.secondary(
                      key: const ValueKey('analytics-activity'),
                      label: l10n.anlActivityLink,
                      onPressed: () => const ActivityRoute().go(context),
                    ),
                  ),
                  IntrinsicWidth(
                    child: TfButton.secondary(
                      key: const ValueKey('analytics-choose'),
                      label: l10n.anlChooseCharts,
                      onPressed: () => showChartChooser(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s5),
          const PeriodPicker(),
          const SizedBox(height: TfSpacing.s5),
          const _LeadTile(),
          const SizedBox(height: TfSpacing.s4),
          const _Figures(),
          const SizedBox(height: TfSpacing.s5),
          if (hidden.hasError && !hidden.hasValue)
            const SizedBox.shrink()
          else if (shown.isEmpty)
            TfEmptyState.noResults(
              title: l10n.anlAllHiddenTitle,
              message: l10n.anlAllHiddenBody,
              clearLabel: l10n.anlChooseShowAll,
              onClear: () => runWrite(
                context,
                ref,
                where: 'analytics.showAll',
                write: () => ref.read(hiddenChartsProvider.notifier).showAll(),
              ),
            )
          else
            _Grid(charts: shown),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.charts});

  final List<AnalyticsChart> charts;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < analyticsTwoColumnBreakpoint) {
          return Column(
            key: const ValueKey('analytics-grid-1'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final c in charts)
                Padding(
                  padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                  child: _chartWidget(c),
                ),
            ],
          );
        }
        Widget col(int parity) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = parity; i < charts.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                    child: _chartWidget(charts[i]),
                  ),
              ],
            );
        return Row(
          key: const ValueKey('analytics-grid-2'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: col(0)),
            const SizedBox(width: TfSpacing.s4),
            Expanded(child: col(1)),
          ],
        );
      },
    );
  }
}

// ── period ─────────────────────────────────────────────────────────────────

class PeriodPicker extends ConsumerWidget {
  const PeriodPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final choice = ref.watch(periodChoiceProvider);
    final period = ref.watch(analyticsPeriodProvider);
    final notifier = ref.read(periodChoiceProvider.notifier);
    return Wrap(
      spacing: TfSpacing.s5,
      runSpacing: TfSpacing.s3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: TfSegmentedControl<PeriodKind>(
            key: const ValueKey('analytics-period'),
            semanticLabel: l10n.anlPeriodControl,
            value: choice.kind,
            segments: [
              for (final k in PeriodKind.values)
                TfSegment(value: k, label: periodLabel(l10n, k)),
            ],
            onChanged: (k) async {
              if (k == PeriodKind.custom) {
                await showCustomPeriod(context, ref);
              } else {
                notifier.preset(k);
              }
            },
          ),
        ),
        Text(
          key: const ValueKey('analytics-range'),
          l10n.anlRange(
            DateTime(period.start.year, period.start.month, period.start.day),
            DateTime(period.end.year, period.end.month, period.end.day),
          ),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
        ),
      ],
    );
  }
}

Future<void> showCustomPeriod(BuildContext context, WidgetRef ref) =>
    showTfDialog<void>(
      context,
      barrierLabel: context.l10n.anlCustomCancel,
      builder: (_) => const TfDismissOnEscape(child: _CustomPeriodDialog()),
    );

class _CustomPeriodDialog extends ConsumerStatefulWidget {
  const _CustomPeriodDialog();

  @override
  ConsumerState<_CustomPeriodDialog> createState() =>
      _CustomPeriodDialogState();
}

class _CustomPeriodDialogState extends ConsumerState<_CustomPeriodDialog> {
  late LocalDate _start;
  late LocalDate _end;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = ref.read(analyticsPeriodProvider);
    _start = p.start;
    _end = p.end;
  }

  Widget _date(String label, LocalDate value, void Function(LocalDate) set) {
    return TfFormField(
      label: label,
      reserveErrorSpace: false,
      child: TfDateField(
        value: toTfDate(value),
        displayText: dateText(context, value),
        hintText: context.l10n.taskFormDateHint,
        semanticLabel: label,
        labels: datePickerLabels(context),
        today: tfToday(ref.read(todayProvider)),
        reserveErrorSpace: false,
        onChanged: (d) {
          if (d != null) {
            setState(() {
              set(fromTfDate(d)!);
              _error = null;
            });
          }
        },
      ),
    );
  }

  void _apply() {
    if (_end.isBefore(_start)) {
      setState(() => _error = context.l10n.anlCustomInvalid);
      return;
    }
    ref.read(periodChoiceProvider.notifier).custom(_start, _end);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: l10n.anlCustomTitle,
      errorText: _error,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _date(l10n.anlCustomStart, _start, (d) => _start = d),
          const SizedBox(height: TfSpacing.s4),
          _date(l10n.anlCustomEnd, _end, (d) => _end = d),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.anlCustomCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('analytics-custom-apply'),
          label: l10n.anlCustomApply,
          onPressed: _apply,
        ),
      ],
    );
  }
}

// ── lead tile and figures ───────────────────────────────────────────────────

String deltaText(AppLocalizations l10n, PeriodDelta d, int days) {
  final pct = d.percentChange;
  if (pct == null) return l10n.anlDeltaNoBase(days);
  final r = pct.round();
  if (r == 0) return l10n.anlDeltaSame(days);
  return r > 0 ? l10n.anlDeltaUp(r, days) : l10n.anlDeltaDown(-r, days);
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s5),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: child,
    );
  }
}

class _LeadTile extends ConsumerWidget {
  const _LeadTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final period = ref.watch(analyticsPeriodProvider);
    final tasks = ref.watch(analyticsTasksProvider);
    final focus = ref.watch(analyticsFocusProvider);
    final value = joinAll<
        ({
          ChartResult<ProductivityScore> now,
          ChartResult<ProductivityScore> before
        })>(
      [tasks, focus],
      () => (
        now: ActivityAnalytics.productivityScore(
          tasks: tasks.requireValue,
          focus: focus.requireValue.sessions,
          period: period,
        ),
        before: ActivityAnalytics.productivityScore(
          tasks: tasks.requireValue,
          focus: focus.requireValue.sessions,
          period: period.previous,
        ),
      ),
    );
    return _Tile(
      key: const ValueKey('analytics-lead'),
      child: ErrorBoundary<
          ({
            ChartResult<ProductivityScore> now,
            ChartResult<ProductivityScore> before
          })>(
        value: value,
        level: ErrorBoundaryLevel.component,
        reportAs: 'AnalyticsLead',
        onRetry: () {
          ref.invalidate(analyticsTasksProvider);
          ref.invalidate(analyticsFocusProvider);
        },
        title: l10n.anlChartErrorTitle(l10n.anlScoreTitle),
        message: l10n.anlChartErrorBody,
        loading: (_) => TfSkeleton(
          semanticLabel: l10n.commonLoading,
          child: const TfSkeletonBlock(height: 88),
        ),
        data: (context, v) {
          final theme = Theme.of(context);
          final c = TfColorSet.of(context);
          final now = v.now.dataOrNull;
          if (now == null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.anlScoreTitle, style: theme.textTheme.titleMedium),
                const SizedBox(height: TfSpacing.s2),
                Text(l10n.anlNotEnoughTitle),
                Text(
                  l10n.anlNotEnoughNeeds(l10n.anlNeedsScore),
                  key: const ValueKey('analytics-lead-needs'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            );
          }
          final before = v.before.dataOrNull;
          final parts = [
            if (now.completionPercent != null)
              l10n.anlScorePartCompletion(now.completionPercent!),
            if (now.onTimePercent != null)
              l10n.anlScorePartOnTime(now.onTimePercent!),
            if (now.focusDaysPercent != null)
              l10n.anlScorePartFocus(now.focusDaysPercent!),
          ];
          final compare = before == null
              ? l10n.anlScoreNoBase(period.days)
              : switch (now.score - before.score) {
                  0 => l10n.anlScoreSame(period.days),
                  final d when d > 0 => l10n.anlScoreUp(d, period.days),
                  final d => l10n.anlScoreDown(-d, period.days),
                };
          return Semantics(
            container: true,
            label: l10n.anlSpokenScore(
              l10n.anlScoreTitle,
              l10n.anlScoreValue(now.score),
              parts.join(', '),
              compare,
            ),
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.anlScoreTitle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: TfSpacing.s2),
                  TfNumberTween(
                    value: now.score.toDouble(),
                    builder: (context, v) => Text(
                      l10n.anlScoreValue(v.round()),
                      key: const ValueKey('analytics-score'),
                      style: tfTabular(theme.textTheme.displaySmall),
                    ),
                  ),
                  Text(parts.join(' · '), style: theme.textTheme.bodyMedium),
                  Text(
                    compare,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

typedef _FigureValue = ({String value, String? note});

class _Figures extends ConsumerWidget {
  const _Figures();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final period = ref.watch(analyticsPeriodProvider);
    final tasks = ref.watch(analyticsTasksProvider);
    final focus = ref.watch(analyticsFocusProvider);
    final habits = ref.watch(analyticsHabitDaysProvider);
    final today = ref.watch(todayProvider);
    final days = period.days;

    int doneIn(List<AnalyticsTask> t, AnalyticsPeriod p) => t
        .where((x) =>
            x.isCompleted &&
            x.completedOn != null &&
            p.contains(x.completedOn!))
        .length;

    final figures = <(String, String, AsyncValue<_FigureValue>, VoidCallback)>[
      (
        'completed',
        l10n.anlFigCompleted,
        mapAsync<List<AnalyticsTask>, _FigureValue>(tasks, (t) {
          final d = ActivityAnalytics.compare(period, (p) => doneIn(t, p));
          return (value: '${d.current}', note: deltaText(l10n, d, days));
        }),
        () => ref.invalidate(analyticsTasksProvider),
      ),
      (
        'rate',
        l10n.anlFigRate,
        mapAsync<List<AnalyticsTask>, _FigureValue>(tasks, (t) {
          int pct(AnalyticsPeriod p) =>
              TaskAnalytics.completionRate(t, p).dataOrNull?.percent ?? 0;
          final now = TaskAnalytics.completionRate(t, period).dataOrNull;
          if (now == null) {
            return (value: l10n.anlFigNone, note: l10n.anlFigRateNeeds);
          }
          final d = ActivityAnalytics.compare(period, pct);
          return (value: '${now.percent}%', note: deltaText(l10n, d, days));
        }),
        () => ref.invalidate(analyticsTasksProvider),
      ),
      (
        'focus',
        l10n.anlFigFocus,
        mapAsync<FocusData, _FigureValue>(focus, (f) {
          final d = ActivityAnalytics.compare(
            period,
            (p) => ActivityAnalytics.focusMinutes(f.sessions, p),
          );
          return (
            value: minutesText(l10n, d.current.toInt()),
            note: deltaText(l10n, d, days),
          );
        }),
        () => ref.invalidate(analyticsFocusProvider),
      ),
      (
        'habits',
        l10n.anlFigHabits,
        mapAsync<List<AnalyticsHabitDay>, _FigureValue>(habits, (h) {
          int pct(AnalyticsPeriod p) =>
              ActivityAnalytics.habitRates(h, p).dataOrNull?.percent ?? 0;
          final now = ActivityAnalytics.habitRates(h, period).dataOrNull;
          if (now == null) {
            return (value: l10n.anlFigNone, note: l10n.anlFigHabitsNeeds);
          }
          final d = ActivityAnalytics.compare(period, pct);
          return (value: '${now.percent}%', note: deltaText(l10n, d, days));
        }),
        () => ref.invalidate(analyticsHabitDaysProvider),
      ),
      (
        'streak',
        l10n.anlFigStreak,
        joinAll<_FigureValue>([tasks, focus], () {
          final active = <LocalDate>{
            for (final t in tasks.requireValue)
              if (t.isCompleted && t.completedOn != null) t.completedOn!,
            for (final f in focus.requireValue.sessions) f.date,
          };
          final s = ActivityAnalytics.streakSummary(active, today: today);
          return (
            value: l10n.anlFigDays(s.current),
            note: l10n.anlFigLongest(s.longest),
          );
        }),
        () {
          ref.invalidate(analyticsTasksProvider);
          ref.invalidate(analyticsFocusProvider);
        },
      ),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth >= 900
            ? 5
            : box.maxWidth >= 600
                ? 3
                : 2;
        final w = (box.maxWidth - TfSpacing.s4 * (cols - 1)) / cols;
        return Wrap(
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s4,
          children: [
            for (final f in figures)
              SizedBox(
                width: w.floorToDouble(),
                child: _Tile(
                  key: ValueKey('figure-${f.$1}'),
                  child: ErrorBoundary<_FigureValue>(
                    value: f.$3,
                    level: ErrorBoundaryLevel.component,
                    reportAs: 'AnalyticsFigure.${f.$1}',
                    onRetry: f.$4,
                    title: l10n.anlChartErrorTitle(f.$2),
                    message: l10n.anlChartErrorBody,
                    loading: (_) => TfSkeleton(
                      semanticLabel: l10n.commonLoading,
                      child: const TfSkeletonBlock(height: 56),
                    ),
                    data: (context, v) {
                      final theme = Theme.of(context);
                      return Semantics(
                        container: true,
                        label: v.note == null
                            ? l10n.anlSpokenFigure(f.$2, v.value)
                            : l10n.anlSpokenFigureNote(f.$2, v.value, v.note!),
                        child: ExcludeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(f.$2, style: theme.textTheme.bodyMedium),
                              Text(
                                v.value,
                                style: theme.textTheme.headlineSmall,
                              ),
                              if (v.note != null)
                                Text(
                                  v.note!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: TfColorSet.of(context).textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── choose charts ───────────────────────────────────────────────────────────

Future<void> showChartChooser(BuildContext context) => showTfDialog<void>(
      context,
      barrierLabel: context.l10n.anlChooseDone,
      builder: (_) => const TfDismissOnEscape(child: _ChartChooser()),
    );

class _ChartChooser extends ConsumerWidget {
  const _ChartChooser();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hidden = ref.watch(hiddenChartsProvider).asData?.value ?? const {};
    return TfDialog(
      title: l10n.anlChooseTitle,
      message: l10n.anlChooseBody,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in AnalyticsChart.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
              child: TfCheckbox(
                key: ValueKey('choose-${c.name}'),
                value: !hidden.contains(c),
                label: chartName(l10n, c),
                onChanged: (v) => runWrite(
                  context,
                  ref,
                  where: 'analytics.choose',
                  write: () => ref
                      .read(hiddenChartsProvider.notifier)
                      .setVisible(c, v ?? false),
                ),
              ),
            ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          key: const ValueKey('choose-all'),
          label: l10n.anlChooseShowAll,
          onPressed: () => runWrite(
            context,
            ref,
            where: 'analytics.showAll',
            write: () => ref.read(hiddenChartsProvider.notifier).showAll(),
          ),
        ),
        TfButton.primary(
          label: l10n.anlChooseDone,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
