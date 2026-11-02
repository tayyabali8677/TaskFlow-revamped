/// One occurrence of a repeating task as a list row, and the collapsed
/// "older overdue" row. Both are used by the Tasks list and by Today.
///
/// An occurrence is not a task: its checkbox completes only that day, its menu
/// offers skip, move, priority, note and "put back", and "Edit repeat" opens
/// the rule. Nothing here writes the template task.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../projects/projects_providers.dart';
import '../tasks/task_pickers.dart';
import 'occurrence_actions.dart';
import 'occurrence_model.dart';
import 'occurrence_providers.dart';
import 'occurrence_sheet.dart';
import 'recurrence_form.dart';
import 'rule_text.dart';

class OccurrenceRow extends ConsumerStatefulWidget {
  const OccurrenceRow({super.key, required this.item});

  final OccurrenceItem item;

  @override
  ConsumerState<OccurrenceRow> createState() => _OccurrenceRowState();
}

class _OccurrenceRowState extends ConsumerState<OccurrenceRow> {
  /// True from the tap until the write settles; the box visibly unchecks again
  /// if the write fails.
  bool _pending = false;

  OccurrenceItem get _item => widget.item;
  OccurrenceActions get _actions => OccurrenceActions(ref);

  void _complete() {
    if (_pending) return;
    setState(() => _pending = true);
    void revert() {
      if (mounted) setState(() => _pending = false);
    }

    _actions.complete(context, _item, revert: revert).then((ok) {
      if (!ok) revert();
    });
  }

  Future<void> _move() async {
    final picked = await pickDueDate(
      context,
      today: ref.read(todayProvider),
      current: _item.effectiveDate,
    );
    final date = picked?.date;
    if (date == null || !mounted) return;
    await _actions.reschedule(context, _item, date);
  }

  void _openTask() => TaskDetailRoute(_item.taskId).go(context);

  Future<void> _openSheet() async {
    final result = await showOccurrenceSheet(
      context,
      item: _item,
      today: ref.read(todayProvider),
    );
    if (result == null || !mounted) return;
    switch (result) {
      case OccurrenceSheetSave():
        await _actions.edit(
          context,
          _item,
          rescheduledTo: result.rescheduledTo,
          priority: result.priority,
          notes: result.notes,
        );
      case OccurrenceSheetClear():
        await _actions.clearChanges(context, _item);
      case OccurrenceSheetOpenTask():
        _openTask();
    }
  }

  List<TfMenuEntry> _entries() {
    final l10n = context.l10n;
    final item = _item;
    return [
      TfMenuItem(
        label: l10n.occActionComplete,
        icon: TfIcons.check,
        onSelected: _complete,
      ),
      TfMenuItem(
        label: l10n.occActionSkip,
        icon: TfIcons.skip,
        onSelected: () => _actions.skip(context, item),
      ),
      TfMenuItem(
        label: l10n.occActionMove,
        icon: TfIcons.dueDate,
        onSelected: _move,
      ),
      TfMenuItem(
        label: l10n.occActionPriority,
        submenu: [
          for (final p in Priority.values)
            TfMenuItem(
              label: priorityName(l10n, p),
              checked: item.priority == p,
              onSelected: () => _actions.setPriority(
                context,
                item,
                p == item.templatePriority ? null : p,
              ),
            ),
        ],
      ),
      TfMenuItem(
        label: l10n.occActionEdit,
        icon: TfIcons.edit,
        onSelected: _openSheet,
      ),
      if (item.hasOverride)
        TfMenuItem(
          label: l10n.occActionClear,
          icon: TfIcons.restore,
          onSelected: () => _actions.clearChanges(context, item),
        ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.rstopOpenTask,
        onSelected: _openTask,
      ),
      TfMenuItem(
        label: l10n.occActionEditRepeat,
        icon: TfIcons.recurring,
        onSelected: () => openRecurrenceForm(context, taskId: item.taskId),
      ),
    ];
  }

  void _menu() {
    final l10n = context.l10n;
    showTfMenu(
      context,
      entries: _entries(),
      semanticLabel: l10n.occMenuLabel(_item.title),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = _item;
    final today = ref.watch(todayProvider);
    final touch = tfIsTouchPlatform(context);
    final locale = Localizations.localeOf(context).toString();
    final projects = ref.watch(projectsAllProvider).value;
    final project = item.projectId == null
        ? null
        : projects?.where((p) => p.id == item.projectId).firstOrNull;

    final due = DueLabel.of(
      due: item.effectiveDate,
      today: today,
      timeMinute: item.dueTimeMinute,
    );
    final dueText = switch (due.kind) {
      DueKind.today => l10n.tasklistDueToday,
      DueKind.tomorrow => l10n.tasklistDueTomorrow,
      DueKind.inDays => l10n.tasklistDueInDays(due.days),
      DueKind.overdue => l10n.tasklistDueOverdue(due.days),
      _ => null,
    };
    final kind = switch (due.kind) {
      DueKind.none => TfDueKind.none,
      DueKind.inDays => TfDueKind.future,
      DueKind.tomorrow => TfDueKind.tomorrow,
      DueKind.today => TfDueKind.today,
      DueKind.overdue => TfDueKind.overdue,
      DueKind.completedOnTime => TfDueKind.completedOnTime,
      DueKind.completedLate => TfDueKind.completedLate,
    };
    final marker = ruleSummary(l10n, item.rule);
    // A stored change is visible at a glance, not only in the tooltip.
    final changeTag = item.isRescheduled
        ? l10n.occTagMoved(dayMonth(locale, item.scheduledDate))
        : item.hasOverride
            ? l10n.occTagChanged
            : null;
    final estimate = item.estimateMinutes;
    final c = TfColorSet.of(context);

    Widget row = TfTaskRow(
      key: ValueKey('occ-row-${item.key}'),
      title: item.title,
      completed: _pending,
      completedLabel: l10n.tasklistCompleted,
      checkboxLabel: l10n.occCompleteLabel(item.title),
      onToggleComplete: (v) {
        if (v) _complete();
      },
      onOpen: _openSheet,
      priority: item.priority == Priority.medium
          ? null
          : priorityLevel(item.priority),
      priorityLabel: l10n.priorityLabel(priorityName(l10n, item.priority)),
      dueKind: kind,
      dueText: dueText,
      dueAbsoluteText: shortDate(locale, item.effectiveDate),
      projectName: project?.name,
      projectColor: TfPaletteColour.fromKey(project?.colour)?.color,
      estimateText: estimate == null || estimate <= 0
          ? null
          : estimate % 60 == 0
              ? l10n.tasklistEstimateH(estimate ~/ 60)
              : estimate < 60
                  ? l10n.tasklistEstimateM(estimate)
                  : l10n.tasklistEstimateHM(estimate ~/ 60, estimate % 60),
      recurrenceLabel: marker,
      tags: [if (changeTag != null) TfTaskRowTag(changeTag)],
      actions: [
        TfTaskRowAction(
          icon: TfIcons.skip,
          label: l10n.occActionSkip,
          onPressed: () => _actions.skip(context, item),
        ),
        TfTaskRowAction(
          icon: TfIcons.dueDate,
          label: l10n.occActionMove,
          onPressed: _move,
        ),
      ],
      moreLabel: l10n.occMenuLabel(item.title),
      onMore: _menu,
      startSwipe: touch
          ? TfSwipeAction(
              label: l10n.occActionComplete,
              icon: TfIcons.check,
              onTriggered: _complete,
            )
          : null,
      endSwipe: touch
          ? TfSwipeAction(
              label: l10n.occActionMore,
              icon: TfIcons.more,
              tone: TfSwipeTone.info,
              onTriggered: _menu,
            )
          : null,
    );
    row = DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: row,
    );
    if (touch) return row;
    return TfContextMenuRegion(
      entries: _entries(),
      semanticLabel: l10n.occMenuLabel(item.title),
      sheetDismissLabel: l10n.commonClose,
      child: row,
    );
  }
}

/// "70 older repeating tasks are overdue": the collapsed row that keeps a long
/// gap (a paused week, a holiday) from flooding the list. "Skip them all" is
/// one tap; "Show each one" expands the row into the individual occurrences
/// (at most [occurrenceCountFloorDays] back) so each can be completed or
/// skipped on its own.
class OlderOverdueRow extends ConsumerStatefulWidget {
  const OlderOverdueRow({super.key, required this.older});

  final OlderOverdue older;

  @override
  ConsumerState<OlderOverdueRow> createState() => _OlderOverdueRowState();
}

class _OlderOverdueRowState extends ConsumerState<OlderOverdueRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final older = widget.older;
    final items = _expanded
        ? olderOccurrenceItems(
            series: ref.watch(recurrenceSeriesProvider).value ?? const [],
            older: older,
            today: ref.watch(todayProvider),
          )
        : const <OccurrenceItem>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          key: const ValueKey('occ-older'),
          decoration: BoxDecoration(
            color: c.surfaceSubtle,
            border: Border(bottom: BorderSide(color: c.borderDivider)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TfSpacing.s4,
              vertical: TfSpacing.s3,
            ),
            child: Row(
              children: [
                Icon(TfIcons.overdue,
                    size: TfIcons.inline, color: c.textSecondary),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.occOlderTitle(older.count),
                        style: text.labelLarge,
                      ),
                      Text(
                        l10n.occOlderBody(occurrenceLookBackDays),
                        style: text.bodySmall?.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Wrap(
                  spacing: TfSpacing.s2,
                  children: [
                    TfButton.tertiary(
                      key: const ValueKey('occ-older-toggle'),
                      label:
                          _expanded ? l10n.occOlderHide : l10n.occOlderShowAll,
                      onPressed: () => setState(() => _expanded = !_expanded),
                    ),
                    TfButton.secondary(
                      key: const ValueKey('occ-older-skip'),
                      label: l10n.occOlderSkip,
                      onPressed: () =>
                          OccurrenceActions(ref).skipOlder(context, older),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        for (final item in items)
          OccurrenceRow(key: ValueKey('occ-${item.key}'), item: item),
      ],
    );
  }
}
