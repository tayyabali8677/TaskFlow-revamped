/// The Calendar destination (S-21 week, S-22 month).
///
/// A wide page (no reading-column cap: a seven-day grid needs the room) with a
/// header of title, navigation and filters over the current view. The header
/// scrolls when text is large and the window short, so the grid always keeps
/// the rest of the height.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../tasks/form/task_form.dart';
import '../tasks/form/task_form_values.dart';
import 'calendar_labels.dart';
import 'calendar_model.dart';
import 'calendar_providers.dart';
import 'week_view.dart';

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    return LayoutBuilder(
      builder: (context, box) {
        final columns = TfTimeGrid.columnsForWidth(box.maxWidth - 2 * gutter);
        return Padding(
          key: const ValueKey(TfDestination.calendar),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight * 0.45),
                child: SingleChildScrollView(
                  child: CalendarHeader(columns: columns),
                ),
              ),
              const SizedBox(height: TfSpacing.s4),
              Expanded(child: WeekView(columns: columns)),
            ],
          ),
        );
      },
    );
  }
}

/// Title, previous / today / next, the filters and the add button.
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

    final days = weekViewDays(view.anchor, columns, weekStart);
    final title = switch (columns) {
      1 => l10n.calDayTitle(dateTimeOf(days.first)),
      _ => l10n.calRangeTitle(dateTimeOf(days.first), dateTimeOf(days.last)),
    };
    final week = weekNumber(days.first, weekStart: weekStart).week;
    final step = days.length;
    final previousLabel = switch (columns) {
      1 => l10n.calPreviousDay,
      3 => l10n.calPreviousDays,
      _ => l10n.calPreviousWeek,
    };
    final nextLabel = switch (columns) {
      1 => l10n.calNextDay,
      3 => l10n.calNextDays,
      _ => l10n.calNextWeek,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
                  onPressed: () => notifier.goTo(view.anchor.addDays(-step)),
                ),
                const SizedBox(width: TfSpacing.s2),
                TfButton.secondary(
                  label: l10n.calToday,
                  onPressed: () => notifier.goTo(today),
                ),
                const SizedBox(width: TfSpacing.s2),
                TfIconButton(
                  icon: TfIcons.next,
                  semanticLabel: nextLabel,
                  onPressed: () => notifier.goTo(view.anchor.addDays(step)),
                ),
              ],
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
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.calWeekNumber(week),
          style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s3),
        _Filters(filters: view.filters),
      ],
    );
  }
}

/// What the grid shows: tasks, repeating tasks, focus phases (habits arrive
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
