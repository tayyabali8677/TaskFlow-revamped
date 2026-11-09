/// The plan's candidates (S-06): open tasks due on, or flagged for, the day
/// that have no time yet, under tabs by priority.
///
/// Each row is the tap alternative and the drag source at once: activating it
/// (click, Enter, tap) selects the task for placing and the grid then asks
/// where; dragging it (pointer, or a long press on touch) drops it straight
/// onto the grid.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart';
import '../today/today_providers.dart' show projectNameProvider;
import 'plan_model.dart';

class UnscheduledList extends ConsumerWidget {
  const UnscheduledList({
    super.key,
    required this.rows,
    required this.tab,
    required this.onTab,
    required this.onPlace,
    this.placingId,
  });

  final List<TaskRow> rows;
  final PlanTab tab;
  final ValueChanged<PlanTab> onTab;

  /// A row was activated: place this task.
  final ValueChanged<TaskRow> onPlace;

  /// The task being placed, highlighted.
  final String? placingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final counts = tabCounts(rows);
    final shown = candidatesIn(rows, tab);
    const tabs = PlanTab.values;

    return Column(
      key: const ValueKey('plan-unscheduled'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.planUnscheduledTitle,
            style: theme.textTheme.labelLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        TfTabs(
          semanticLabel: l10n.planUnscheduledTabs,
          selectedIndex: tabs.indexOf(tab),
          onChanged: (i) => onTab(tabs[i]),
          tabs: [
            for (final t in tabs)
              TfTab(label: _tabName(l10n, t), count: '${counts[t] ?? 0}'),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s4),
            child: Text(
              rows.isEmpty ? l10n.planUnscheduledEmpty : l10n.planTabEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.borderDivider)),
            ),
            child: Column(
              children: [
                for (final task in shown)
                  _Row(
                    key: ValueKey('unscheduled-${task.id}'),
                    task: task,
                    placing: task.id == placingId,
                    onPlace: () => onPlace(task),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

String _tabName(AppLocalizations l10n, PlanTab tab) => switch (tab) {
      PlanTab.all => l10n.planTabAll,
      PlanTab.high => l10n.planTabHigh,
      PlanTab.medium => l10n.planTabMedium,
      PlanTab.low => l10n.planTabLow,
    };

class _Row extends ConsumerWidget {
  const _Row({
    super.key,
    required this.task,
    required this.placing,
    required this.onPlace,
  });

  final TaskRow task;
  final bool placing;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final projectId = task.projectId;
    final project =
        projectId == null ? null : ref.watch(projectNameProvider(projectId));
    final estimate = task.estimateMinutes;
    final caption = theme.textTheme.bodySmall?.copyWith(color: c.textSecondary);

    final row = DecoratedBox(
      decoration: BoxDecoration(
        color: placing ? c.primary.withValues(alpha: 0.08) : null,
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Semantics(
        button: true,
        label: l10n.planPlaceLabel(task.title),
        excludeSemantics: true,
        child: InkWell(
          onTap: onPlace,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: TfSpacing.s3,
              horizontal: TfSpacing.s2,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!android)
                  const Padding(
                    padding:
                        EdgeInsetsDirectional.only(top: 2, end: TfSpacing.s2),
                    child: ExcludeSemantics(
                      child: Icon(TfIcons.dragHandle, size: 20),
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(task.title, style: theme.textTheme.bodyLarge),
                      Wrap(
                        spacing: TfSpacing.s3,
                        runSpacing: TfSpacing.s1,
                        children: [
                          if (project?.value != null)
                            Text(project!.value!, style: caption),
                          Text(
                            _priorityName(l10n, task.priority),
                            style: caption,
                          ),
                          Text(
                            estimate == null
                                ? l10n.planNoEstimate
                                : durationText(l10n, estimate),
                            style: caption,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final feedback = Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(TfRadius.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s3),
          child: Text(task.title, style: theme.textTheme.bodyMedium),
        ),
      ),
    );
    return android
        ? LongPressDraggable<TaskRow>(
            data: task,
            feedback: feedback,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            child: row,
          )
        : Draggable<TaskRow>(
            data: task,
            feedback: feedback,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            child: row,
          );
  }
}

String _priorityName(AppLocalizations l10n, Priority p) => switch (p) {
      Priority.veryHigh => l10n.priorityVeryHigh,
      Priority.high => l10n.priorityHigh,
      Priority.medium => l10n.priorityMedium,
      Priority.low => l10n.priorityLow,
      Priority.veryLow => l10n.priorityVeryLow,
    };
