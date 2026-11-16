/// The Calendar destination (S-21 week, S-22 month).
///
/// A wide page (no reading-column cap: a seven-day grid needs the room) with a
/// header of title, navigation, the week/month switch and the filters over the
/// current view. The header scrolls when text is large and the window short,
/// so the grid always keeps the rest of the height.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../tasks/form/task_form.dart';
import '../tasks/form/task_form_values.dart';
import 'calendar_labels.dart';
import 'calendar_model.dart';
import 'calendar_providers.dart';
import 'month_view.dart';
import 'week_view.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.link});

  /// A deep link's view and day; null (or empty) keeps what was last shown.
  final CalendarRoute? link;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  @override
  void initState() {
    super.initState();
    _applyLink();
  }

  @override
  void didUpdateWidget(CalendarScreen old) {
    super.didUpdateWidget(old);
    if (old.link != widget.link) _applyLink();
  }

  /// Moves the view state to the link, after the frame: a provider may not
  /// change while the tree builds.
  void _applyLink() {
    final link = widget.link;
    if (link == null || (link.view == null && link.date == null)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(calendarViewProvider.notifier).open(
            mode: link.view,
            date: link.date,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final mode = ref.watch(calendarViewProvider.select((v) => v.mode));
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 3.0);
    return LayoutBuilder(
      builder: (context, box) {
        final inner = box.maxWidth - 2 * gutter;
        final columns = TfTimeGrid.columnsForWidth(inner);
        // The grid needs room for its own day header and all-day row plus a
        // few hours; the header above it takes up to 45% of the page. On a
        // phone with large text the screen is shorter than that, so the page
        // scrolls instead of squeezing the grid until it overflows.
        final minPage = minPageHeight(scale);
        final scrolls = box.maxHeight < minPage;
        final height = scrolls ? minPage : box.maxHeight;
        final page = Padding(
          key: const ValueKey(TfDestination.calendar),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: height * 0.45),
                child: SingleChildScrollView(
                  child: CalendarHeader(columns: columns),
                ),
              ),
              const SizedBox(height: TfSpacing.s4),
              Expanded(
                child: mode == CalendarView.month
                    ? MonthView(width: inner)
                    : WeekView(columns: columns),
              ),
            ],
          ),
        );
        if (!scrolls) return page;
        return SingleChildScrollView(
          child: SizedBox(height: height, child: page),
        );
      },
    );
  }

  /// The least page height at which the grid still fits its own header: the
  /// grid's share (55% of the page) must hold [_minGridHeight] at normal text,
  /// growing with the text scale because the day header and the all-day row
  /// do.
  static double minPageHeight(double textScale) =>
      (_minGridHeight + 160 * (textScale - 1)) / 0.55;

  static const double _minGridHeight = 380;
}

/// Title, previous / today / next, the week/month switch, the filters and the
/// add button.
class CalendarHeader extends ConsumerWidget {
  const CalendarHeader({super.key, required this.columns});

  final int columns;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final view = ref.watch(calendarViewProvider);
    final weekStart = ref.watch(weekStartProvider);
    final today = ref.watch(todayProvider);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final notifier = ref.read(calendarViewProvider.notifier);
    final month = view.mode == CalendarView.month;

    final days = weekViewDays(view.anchor, columns, weekStart);
    final title = month
        ? l10n.calMonthTitle(dateTimeOf(view.anchor))
        : switch (columns) {
            1 => l10n.calDayTitle(dateTimeOf(days.first)),
            _ => l10n.calRangeTitle(
                dateTimeOf(days.first),
                dateTimeOf(days.last),
              ),
          };
    final week = weekNumber(days.first, weekStart: weekStart).week;
    final step = days.length;
    final previousLabel = month
        ? l10n.calPreviousMonth
        : switch (columns) {
            1 => l10n.calPreviousDay,
            3 => l10n.calPreviousDays,
            _ => l10n.calPreviousWeek,
          };
    final nextLabel = month
        ? l10n.calNextMonth
        : switch (columns) {
            1 => l10n.calNextDay,
            3 => l10n.calNextDays,
            _ => l10n.calNextWeek,
          };
    void previous() => notifier.goTo(
          month ? view.anchor.addMonths(-1) : view.anchor.addDays(-step),
        );
    void next() => notifier.goTo(
          month ? view.anchor.addMonths(1) : view.anchor.addDays(step),
        );

    if (MediaQuery.sizeOf(context).width < 600) {
      return _CompactHeader(
        title: title,
        week: month ? null : week,
        view: view,
        previousLabel: previousLabel,
        nextLabel: nextLabel,
        onPrevious: previous,
        onNext: next,
        onToday: () => notifier.goTo(today),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s5,
          runSpacing: TfSpacing.s3,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s5,
              runSpacing: TfSpacing.s3,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.headlineLarge),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TfIconButton(
                      icon: TfIcons.previous,
                      semanticLabel: previousLabel,
                      onPressed: previous,
                    ),
                    const SizedBox(width: TfSpacing.s2),
                    Flexible(
                      child: IntrinsicWidth(
                        child: TfButton.secondary(
                          label: l10n.calToday,
                          onPressed: () => notifier.goTo(today),
                        ),
                      ),
                    ),
                    const SizedBox(width: TfSpacing.s2),
                    TfIconButton(
                      icon: TfIcons.next,
                      semanticLabel: nextLabel,
                      onPressed: next,
                    ),
                  ],
                ),
              ],
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 240),
                  child: TfSegmentedControl<CalendarView>(
                    semanticLabel: l10n.calModeLabel,
                    value: view.mode,
                    onChanged: notifier.setMode,
                    segments: [
                      TfSegment(
                        value: CalendarView.week,
                        label: l10n.calModeWeek,
                      ),
                      TfSegment(
                        value: CalendarView.month,
                        label: l10n.calModeMonth,
                      ),
                    ],
                  ),
                ),
                TfButton.tertiary(
                  label: l10n.planFromCalendar,
                  onPressed: () => PlanRoute(date: view.anchor).go(context),
                ),
                TfButton.tertiary(
                  key: const ValueKey('calendar-heatmap-link'),
                  label: l10n.heatOpen,
                  onPressed: () => const CalendarHeatmapRoute().go(context),
                ),
                if (!android)
                  TfButton.primary(
                    label: l10n.calAddTask,
                    onPressed: () => showTaskForm(
                      context,
                      initial: TaskFormInitial(dueDate: view.anchor),
                    ),
                  ),
              ],
            ),
          ],
        ),
        if (!month) ...[
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.calWeekNumber(week),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ],
        const SizedBox(height: TfSpacing.s3),
        _Filters(filters: view.filters),
      ],
    );
  }
}

/// What the views show: tasks, repeating tasks, focus phases (habits arrive
/// with the habits area).
class _Filters extends ConsumerWidget {
  const _Filters({required this.filters});

  final CalendarFilters filters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notifier = ref.read(calendarViewProvider.notifier);
    return Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s2,
      children: [
        TfChip.selectable(
          label: l10n.calFilterTasks,
          selected: filters.tasks,
          onSelectedChanged: (v) =>
              notifier.setFilters(filters.copyWith(tasks: v)),
        ),
        TfChip.selectable(
          label: l10n.calFilterRepeating,
          selected: filters.recurring,
          onSelectedChanged: (v) =>
              notifier.setFilters(filters.copyWith(recurring: v)),
        ),
        TfChip.selectable(
          label: l10n.calFilterFocus,
          selected: filters.focus,
          onSelectedChanged: (v) =>
              notifier.setFilters(filters.copyWith(focus: v)),
        ),
      ],
    );
  }
}

/// The phone header: the title with the week number under it and the two
/// arrows on one row; the view switch, Today and one "Filters and more" button
/// on the next. What the wide header spreads over four rows (plan the day, the
/// year view, the three filters) sits behind that button, so the timeline gets
/// most of the screen.
class _CompactHeader extends ConsumerWidget {
  const _CompactHeader({
    required this.title,
    required this.week,
    required this.view,
    required this.previousLabel,
    required this.nextLabel,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final String title;

  /// The week number, null in the month view.
  final int? week;
  final CalendarViewState view;
  final String previousLabel;
  final String nextLabel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final notifier = ref.read(calendarViewProvider.notifier);
    final filters = view.filters;
    final narrowed = !(filters.tasks && filters.recurring && filters.focus);

    void toggle(CalendarFilters next) => notifier.setFilters(next);
    void openMore() => showTfMenuSheet(
          context,
          title: l10n.calMoreLabel,
          dismissLabel: l10n.commonClose,
          semanticLabel: l10n.calMoreLabel,
          entries: [
            TfMenuItem(
              label: l10n.calFilterTasks,
              checked: filters.tasks,
              onSelected: () => toggle(filters.copyWith(tasks: !filters.tasks)),
            ),
            TfMenuItem(
              label: l10n.calFilterRepeating,
              checked: filters.recurring,
              onSelected: () =>
                  toggle(filters.copyWith(recurring: !filters.recurring)),
            ),
            TfMenuItem(
              label: l10n.calFilterFocus,
              checked: filters.focus,
              onSelected: () => toggle(filters.copyWith(focus: !filters.focus)),
            ),
            const TfMenuDivider(),
            TfMenuItem(
              label: l10n.planFromCalendar,
              onSelected: () => PlanRoute(date: view.anchor).go(context),
            ),
            TfMenuItem(
              label: l10n.heatOpen,
              onSelected: () => const CalendarHeatmapRoute().go(context),
            ),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (week != null)
                    Text(
                      l10n.calWeekNumber(week!),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: c.textSecondary),
                    ),
                ],
              ),
            ),
            TfIconButton(
              icon: TfIcons.previous,
              semanticLabel: previousLabel,
              onPressed: onPrevious,
            ),
            TfIconButton(
              icon: TfIcons.next,
              semanticLabel: nextLabel,
              onPressed: onNext,
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s2),
        LayoutBuilder(
          builder: (context, box) {
            // The switch, Today and the button share one row while the text
            // is at its normal size; larger text (or a longer language) puts
            // the switch on a row of its own instead of overflowing.
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final together = box.maxWidth >= 300 * scale;
            final switcher = TfSegmentedControl<CalendarView>(
              semanticLabel: l10n.calModeLabel,
              value: view.mode,
              onChanged: notifier.setMode,
              segments: [
                TfSegment(value: CalendarView.week, label: l10n.calModeWeek),
                TfSegment(
                  value: CalendarView.month,
                  label: l10n.calModeMonth,
                ),
              ],
            );
            final today = IntrinsicWidth(
              child: TfButton.secondary(
                label: l10n.calToday,
                onPressed: onToday,
              ),
            );
            final more = Stack(
              clipBehavior: Clip.none,
              children: [
                TfIconButton(
                  key: const ValueKey('calendar-more'),
                  icon: TfIcons.filter,
                  semanticLabel: l10n.calMoreLabel,
                  tooltip: l10n.calMoreLabel,
                  onPressed: openMore,
                ),
                // Something is filtered out: say so on the button.
                if (narrowed)
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: ExcludeSemantics(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: c.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            );
            if (together) {
              return Row(
                children: [
                  Expanded(child: switcher),
                  const SizedBox(width: TfSpacing.s2),
                  today,
                  const SizedBox(width: TfSpacing.s1),
                  more,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                switcher,
                const SizedBox(height: TfSpacing.s2),
                Row(
                  children: [
                    Flexible(child: today),
                    const Spacer(),
                    more,
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
