/// The selected day of the month view: its tasks, its total, and the ways to
/// add to it or move something off it (S-22). A side panel on desktop, a list
/// under the grid on Android.
///
/// Dragging a task from here onto a day cell moves it (desktop); the "Move
/// to" button on every row is the tap alternative that works everywhere
/// (03 section 7.1).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../projects/entity_style.dart';
import '../tasks/form/task_form.dart';
import '../tasks/form/task_form_values.dart';
import '../tasks/task_pickers.dart' show pickDueDate;
import 'calendar_labels.dart';
import 'calendar_model.dart';
import 'schedule_actions.dart';

class DayDetailPanel extends ConsumerWidget {
  const DayDetailPanel({
    super.key,
    required this.date,
    required this.items,
    required this.colourKeys,
    this.loading = false,
  });

  final LocalDate date;
  final List<CalendarItem> items;
  final Map<String, String?> colourKeys;
  final bool loading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final totals = totalsOf(items);
    final summary = dayTotalsText(l10n, totals);
    final tasks = [
      for (final i in items)
        if (i.kind != CalendarItemKind.focus) i,
    ];
    return Column(
      key: const ValueKey('day-detail'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.calDetailTitle(dateTimeOf(date)),
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: TfSpacing.s1),
        if (!loading)
          Text(
            summary ?? l10n.calDetailEmptyTitle,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
        const SizedBox(height: TfSpacing.s3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TfButton.secondary(
            label: l10n.calDetailAdd,
            onPressed: () => showTaskForm(
              context,
              initial: TaskFormInitial(dueDate: date),
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        if (tasks.isEmpty && !loading)
          Text(
            l10n.calDetailEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderDivider)),
            ),
            child: Column(
              children: [
                for (final item in tasks)
                  _DayRow(
                    key: ValueKey('day-row-${item.id}'),
                    item: item,
                    colourKeys: colourKeys,
                    // The panel's own context outlives the row, so the Undo
                    // toast still shows once the task has left this day.
                    onMove: (date) => ScheduleActions(context, ref).moveToDay(
                      item.taskId!,
                      title: item.title,
                      date: date,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayRow extends ConsumerWidget {
  const _DayRow({
    super.key,
    required this.item,
    required this.colourKeys,
    required this.onMove,
  });

  final CalendarItem item;
  final Map<String, String?> colourKeys;
  final Future<bool> Function(LocalDate date) onMove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final movable = item.kind == CalendarItemKind.task;
    final caption = item.isTimed
        ? rangeText(l10n, item.startMinute!, item.endMinute)
        : (item.kind == CalendarItemKind.recurring
            ? l10n.calDetailRepeats
            : null);
    final project = item.projectId;
    final colour = project == null ? null : entityColour(colourKeys[project]);

    final row = DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ColourDot(colour: colour),
          const SizedBox(width: TfSpacing.s3),
          Expanded(
            child: InkWell(
              onTap: item.taskId == null
                  ? null
                  : () => TaskDetailRoute(item.taskId!).go(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        decoration:
                            item.completed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (caption != null)
                      Text(
                        caption,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: c.textSecondary),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (movable)
            Builder(
              builder: (anchor) => TfIconButton(
                icon: TfIcons.dueDate,
                semanticLabel: l10n.calDetailMoveTo(item.title),
                tooltip: l10n.calDetailMove,
                onPressed: () async {
                  final picked = await pickDueDate(
                    anchor,
                    today: ref.read(todayProvider),
                    current: item.date,
                  );
                  final date = picked?.date;
                  if (date == null) return;
                  await onMove(date);
                },
              ),
            ),
        ],
      ),
    );
    if (!movable) return row;
    final feedback = Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(TfRadius.sm),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s3),
        child: Text(item.title, style: theme.textTheme.bodyMedium),
      ),
    );
    return android
        ? LongPressDraggable<CalendarItem>(
            data: item,
            feedback: feedback,
            child: row,
          )
        : Draggable<CalendarItem>(data: item, feedback: feedback, child: row);
  }
}
