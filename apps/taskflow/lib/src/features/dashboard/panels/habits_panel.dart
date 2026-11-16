/// Today's habits as dots (P12-T01): each habit due or done today with a check
/// for today and its last seven days as a strip of dots. The dots carry a
/// glyph per state (done, skipped, missed), so colour is never alone, and each
/// is named for screen readers by the strip itself.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart' show habitsPath;
import '../../habits/habit_actions.dart';
import '../../habits/habit_labels.dart';
import '../../habits/habit_model.dart';
import '../../habits/habit_widgets.dart';
import '../../habits/habits_providers.dart';
import '../../projects/entity_style.dart' show entityColour;
import 'panel_frame.dart';

/// Habits listed before the rest fold into "+N more".
const int habitsVisible = 5;

/// Days in each habit's strip, today last.
const int habitStripDays = 7;

class HabitsPanel extends ConsumerWidget {
  const HabitsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return TodayPanelFrame(
      key: const ValueKey('today-habits'),
      title: l10n.dashwKindHabits,
      linkLabel:
          l10n.tdashOpenNamed(destinationLabel(context, TfDestination.habits)),
      linkPath: habitsPath,
      child: ErrorBoundary<HabitBoard>(
        value: ref.watch(habitBoardProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'TodayHabits',
        onRetry: () => ref.invalidate(habitBoardProvider),
        loading: (_) => const PanelLoading(),
        data: (context, board) {
          if (board.isEmpty) return PanelMessage(l10n.tdashHabitsNone);
          final due = [
            for (final m in board.active)
              if (m.doneToday || m.dueToday) m,
          ];
          if (due.isEmpty) return PanelMessage(l10n.tdashHabitsEmpty);
          final shown = due.take(habitsVisible).toList();
          final done = due.where((m) => m.doneToday).length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.dashwProgressSummary(done, due.length),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: TfSpacing.s3),
              for (final m in shown) _HabitLine(model: m),
              if (due.length > shown.length)
                Text(
                  l10n.tdashHabitsMore(due.length - shown.length),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _HabitLine extends ConsumerWidget {
  const _HabitLine({required this.model});

  final HabitRowModel model;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final habit = model.habit;
    final today = model.today;
    final pending =
        ref.watch(pendingChecksProvider)[pendingCheckKey(habit.id, today)];
    final checked = pending?.desired ?? model.doneToday;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RoundCheck(
            key: ValueKey('today-habit-${habit.id}'),
            checked: checked,
            pending: pending?.inFlight ?? false,
            size: 24,
            color: entityColour(habit.colour),
            label: l10n.habitsToggleLabel(habit.name),
            onChanged: () => HabitActions(context, ref).toggleDay(model, today),
          ),
          const SizedBox(width: TfSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.name,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: TfSpacing.s1),
                // The days share the row (each keeps a full-height target)
                // up to a comfortable width.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 7 * 40),
                  child: DayStrip(
                    cells: [
                      for (final cell in model.strip(habitStripDays))
                        stripCell(l10n, cell.date, cell.state),
                    ],
                    today: today,
                    onTap: null,
                    cellSize: 16,
                    stretch: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
