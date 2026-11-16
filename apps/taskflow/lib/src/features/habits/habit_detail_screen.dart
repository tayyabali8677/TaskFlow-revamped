/// One habit's history and statistics (S-37) with its challenges (S-38).
///
/// Streaks, rates, the best weekday and every chart are derived from the
/// habit's completions and skips on each read (`tf_domain` habit statistics);
/// the screen never stores a figure. Any past day can be marked done, skipped
/// or taken back, from the year heatmap or from the day field beside it (the
/// field is the keyboard and screen-reader way in).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/errors/error_reporter.dart';
import '../../core/routes/route_ids.dart';
import '../../core/routes/unavailable_route_state.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import '../projects/entity_menu.dart';
import '../tasks/form/form_labels.dart';
import 'challenge_form.dart';
import 'challenge_panel.dart';
import 'day_dialog.dart';
import 'habit_actions.dart';
import 'habit_form.dart';
import 'habit_labels.dart';
import 'habit_model.dart';
import 'habits_providers.dart';
import 'rate_bars.dart';
import 'year_heatmap.dart';

/// Widest the detail column grows.
const double _maxWidth = 1100;

/// Width from which the two rate charts sit side by side.
const double _chartsSideBySide = 820;

class HabitDetailScreen extends ConsumerWidget {
  const HabitDetailScreen({super.key, required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    void toList() => const HabitsRoute().go(context);
    Widget unavailable() => UnavailableRouteState(
          actionLabel: l10n.habitdUnavailableAction,
          onAction: toList,
        );
    final id = validRouteId(habitId);
    if (id == null) return unavailable();
    return ErrorBoundary<HabitRowModel?>(
      value: ref.watch(habitDetailProvider(id)),
      reportAs: 'HabitDetailScreen',
      onRetry: () => ref.invalidate(habitDetailProvider(id)),
      onBack: toList,
      data: (context, model) => model == null
          ? unavailable()
          : _Detail(key: ValueKey('habit-detail:$id'), model: model),
    );
  }
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({super.key, required this.model});

  final HabitRowModel model;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  late final HabitActions _actions = HabitActions(context, ref);
  int? _year;

  HabitRowModel get _model => widget.model;

  Future<void> _pickDay(LocalDate date) async {
    if (date > _model.today) return;
    final choice = await showDayDialog(
      context,
      model: _model,
      initial: date,
    );
    if (choice == null || !mounted) return;
    await _actions.applyChoice(_model, choice);
  }

  Future<void> _delete() async {
    final deleted = await _actions.delete(_model.habit);
    if (deleted && mounted) goBackOr(context, const HabitsRoute());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final model = _model;
    final habit = model.habit;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final year = _year ?? model.today.year;
    ref.listen(habitDetailProvider(habit.id), (_, next) {
      if (next.hasValue) ref.read(pendingChecksProvider.notifier).settle();
    });

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('habit-detail'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IntrinsicWidth(
                child: TfButton.tertiary(
                  label: l10n.habitdBack,
                  onPressed: () => goBackOr(context, const HabitsRoute()),
                ),
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s3,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(habitIcon(habit.icon), size: TfIcons.feature),
                    const SizedBox(width: TfSpacing.s3),
                    Flexible(
                      child: Semantics(
                        header: true,
                        child: Text(
                          habit.name,
                          style: theme.textTheme.headlineLarge,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TfButton.secondary(
                      label: l10n.habitdEdit,
                      onPressed: () => openHabitForm(context, habit: habit),
                    ),
                    const SizedBox(width: TfSpacing.s2),
                    EntityMenuButton(
                      label: l10n.habitsMenuLabel(habit.name),
                      entriesBuilder: () => [
                        TfMenuItem(
                          label: l10n.habitsMenuArchive,
                          icon: TfIcons.archive,
                          onSelected: () => _actions.archive(habit),
                        ),
                        TfMenuItem(
                          label: l10n.habitsMenuDelete,
                          icon: TfIcons.delete,
                          destructive: true,
                          onSelected: _delete,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            if (habit.description != null && habit.description!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s2),
                child: Text(
                  habit.description!,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: TfSpacing.s6),
            _Facts(model: model),
            const SizedBox(height: TfSpacing.s7),
            _Calendar(
              model: model,
              year: year,
              onYear: (y) => setState(() => _year = y),
              onDay: _pickDay,
            ),
            const SizedBox(height: TfSpacing.s7),
            LayoutBuilder(
              builder: (context, box) {
                final weekly = _ChartSection(
                  title: l10n.habitdWeeklyTitle,
                  child: IsolatedSection(
                    onError: (e, s) => ref
                        .read(errorReporterProvider)
                        .report(e, s, where: 'habit.weeklyChart'),
                    build: () => RateBars(bars: _weeklyBars(context, model)),
                  ),
                );
                final monthly = _ChartSection(
                  title: l10n.habitdMonthlyTitle,
                  child: IsolatedSection(
                    onError: (e, s) => ref
                        .read(errorReporterProvider)
                        .report(e, s, where: 'habit.monthlyChart'),
                    build: () => RateBars(bars: _monthlyBars(context, model)),
                  ),
                );
                if (box.maxWidth >= _chartsSideBySide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: weekly),
                      const SizedBox(width: TfSpacing.s6),
                      Expanded(child: monthly),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    weekly,
                    const SizedBox(height: TfSpacing.s6),
                    monthly,
                  ],
                );
              },
            ),
            const SizedBox(height: TfSpacing.s7),
            _Skips(habitId: habit.id),
            const SizedBox(height: TfSpacing.s7),
            ChallengePanel(
              model: model,
              onStart: () => openChallengeForm(context, habit: habit),
              onAbandon: (v) => _actions.abandonChallenge(v.row),
            ),
          ],
        ),
      ),
    );
  }

  List<RateBar> _weeklyBars(BuildContext context, HabitRowModel model) {
    final l10n = context.l10n;
    return [
      for (final s in model.history.weeklyRates(model.today, weeks: 12))
        RateBar(
          label: l10n.habitdWeekShort(dateTimeOf(s.start)),
          semantics: s.hasData
              ? l10n.habitdBarWeek(
                  dateTimeOf(s.start),
                  s.completed,
                  s.eligible,
                )
              : l10n.habitdBarWeekNone(dateTimeOf(s.start)),
          stats: s,
        ),
    ];
  }

  List<RateBar> _monthlyBars(BuildContext context, HabitRowModel model) {
    final l10n = context.l10n;
    return [
      for (final s in model.history.monthlyRates(model.today, months: 12))
        RateBar(
          label: l10n.habitdMonthShort(dateTimeOf(s.start)),
          semantics: s.hasData
              ? l10n.habitdBarMonth(
                  dateTimeOf(s.start),
                  s.completed,
                  s.eligible,
                )
              : l10n.habitdBarMonthNone(dateTimeOf(s.start)),
          stats: s,
        ),
    ];
  }
}

class _ChartSection extends StatelessWidget {
  const _ChartSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: TfSpacing.s4),
        child,
      ],
    );
  }
}

/// The figures of the habit as a quiet definition list, not a row of cards.
class _Facts extends StatelessWidget {
  const _Facts({required this.model});

  final HabitRowModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final best = model.history.bestWeekday(model.today);
    final facts = <(String, String)>[
      (l10n.habitdFactStreak, l10n.habitsStreakDay(model.streak.current)),
      (l10n.habitdFactLongest, l10n.habitsDays(model.streak.longest)),
      (l10n.habitdFactTotal, '${model.history.totalCompletions}'),
      (
        l10n.habitdFactRate,
        model.rate.hasData
            ? l10n.habitsRateText(percentOf(model.rate.rate))
            : l10n.habitdFactNone,
      ),
      (
        l10n.habitdFactBestDay,
        best == null
            ? l10n.habitdFactNone
            : l10n.habitdBestDayValue(
                weekdayShort(context, best.weekday),
                best.completed,
                best.eligible,
              ),
      ),
      (
        l10n.habitdFactShields,
        l10n.habitdShieldsValue(
          model.streak.shieldsUsed,
          model.habit.shieldsAvailable,
        ),
      ),
    ];
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Wrap(
      key: const ValueKey('habit-facts'),
      spacing: TfSpacing.s7,
      runSpacing: TfSpacing.s5,
      children: [
        for (final (label, value) in facts)
          Semantics(
            container: true,
            label: '$label: $value',
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 96),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  Text(value, style: theme.textTheme.titleLarge),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.model,
    required this.year,
    required this.onYear,
    required this.onDay,
  });

  final HabitRowModel model;
  final int year;
  final ValueChanged<int> onYear;
  final ValueChanged<LocalDate> onDay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final history = model.history;
    final today = model.today;
    final cells = history.yearHeatmap(year, today);
    final done = cells.where((x) => x.state == HabitDayState.done).length;
    final firstYear = [
      model.habit.startDate.year,
      if (history.completions.isNotEmpty)
        history.completions.map((d) => d.year).reduce((a, b) => a < b ? a : b),
    ].reduce((a, b) => a < b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s3,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s2,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.habitdCalendarTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                TfIconButton(
                  icon: TfIcons.previous,
                  semanticLabel: l10n.habitdYearPrev,
                  onPressed: year <= firstYear ? null : () => onYear(year - 1),
                ),
                Text(
                  '$year',
                  key: const ValueKey('heatmap-year'),
                  style: theme.textTheme.titleSmall,
                ),
                TfIconButton(
                  icon: TfIcons.next,
                  semanticLabel: l10n.habitdYearNext,
                  onPressed: year >= today.year ? null : () => onYear(year + 1),
                ),
              ],
            ),
            SizedBox(
              width: 220,
              child: TfDateField(
                value: null,
                hintText: l10n.habitdPickDay,
                semanticLabel: l10n.habitdPickDay,
                labels: datePickerLabels(context),
                today: tfToday(today),
                maxDate: toTfDate(today),
                reserveErrorSpace: false,
                onChanged: (d) {
                  final date = fromTfDate(d);
                  if (date != null) onDay(date);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        YearHeatmap(
          cells: cells,
          year: year,
          today: today,
          summary: l10n.habitdHeatmapLabel(year, done),
          onDay: onDay,
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s5,
          runSpacing: TfSpacing.s2,
          children: [
            _Legend(colour: c.successFill, label: l10n.habitdLegendDone),
            _Legend(colour: c.borderStrong, label: l10n.habitdLegendSkipped),
            _Legend(colour: c.dangerSoft, label: l10n.habitdLegendMissed),
            _Legend(
              colour: c.surfaceSubtle,
              label: l10n.habitdLegendNotScheduled,
            ),
          ],
        ),
        if (history.completions.isEmpty) ...[
          const SizedBox(height: TfSpacing.s4),
          Text(
            key: const ValueKey('calendar-empty'),
            l10n.habitdCalendarEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.colour, required this.label});

  final Color colour;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: colour,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: TfSpacing.s2),
        Flexible(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}

/// Skipped days with their reasons, newest first.
class _Skips extends ConsumerWidget {
  const _Skips({required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final skips = ref.watch(habitSkipsProvider(habitId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.habitdSkipsTitle,
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        skips.when(
          skipLoadingOnReload: true,
          loading: () => TfSkeletonList(
            semanticLabel: l10n.commonLoading,
            rows: 2,
          ),
          error: (e, _) => TfErrorState.component(
            title: l10n.habitdChartError,
            retryLabel: l10n.habitdRetry,
            onRetry: () => ref.invalidate(habitSkipsProvider(habitId)),
          ),
          data: (rows) {
            if (rows.isEmpty) {
              return Text(
                l10n.habitdSkipsEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              );
            }
            final newest = [...rows]..sort((a, b) => b.date.compareTo(a.date));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final s in newest)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                    child: Wrap(
                      spacing: TfSpacing.s4,
                      children: [
                        Text(
                          dateText(context, s.date),
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          s.reason == null || s.reason!.isEmpty
                              ? l10n.habitdSkipNoReason
                              : s.reason!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
