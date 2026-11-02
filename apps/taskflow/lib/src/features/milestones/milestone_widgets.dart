/// The pieces both milestone views share: the row of one milestone and the
/// timeline strip.
///
/// A milestone's state is always written (a word, plus a mark for completed
/// and missed), never carried by colour alone, so it reads the same in
/// greyscale and for colour-blind users.
library;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import '../habits/habit_widgets.dart' show RoundCheck;
import '../projects/entity_menu.dart';
import 'milestone_actions.dart';
import 'milestone_forms.dart';
import 'milestones_model.dart';

/// The word for a milestone state.
String milestoneStateName(AppLocalizations l10n, MilestoneState state) =>
    switch (state) {
      MilestoneState.upcoming => l10n.milesStateUpcoming,
      MilestoneState.inProgress => l10n.milesStateInProgress,
      MilestoneState.completed => l10n.milesStateCompleted,
      MilestoneState.missed => l10n.milesStateMissed,
    };

/// "Due Oct 30, in 5 days", "Was due Oct 25, 3 days overdue" or "No due date".
String milestoneDueText(AppLocalizations l10n, MilestoneView v) {
  final due = v.milestone.dueDate;
  if (due == null) return l10n.milesDueNone;
  final date = dateTimeOf(due);
  final days = v.daysRemaining ?? 0;
  return switch (milestoneDue(v)) {
    MilestoneDue.none => l10n.milesDueNone,
    MilestoneDue.today => l10n.milesDueToday(date),
    MilestoneDue.future => l10n.milesDueFuture(date, days),
    MilestoneDue.overdue => l10n.milesDueOverdue(date, -days),
  };
}

class MilestoneTile extends StatelessWidget {
  const MilestoneTile({
    super.key,
    required this.view,
    required this.actions,
    this.projectName,
    this.onOpenProject,
    this.ordered,
    this.index,
  });

  final MilestoneView view;
  final MilestoneActions actions;

  /// The project's name, shown on the cross-project view.
  final String? projectName;
  final VoidCallback? onOpenProject;

  /// The ids of the project's milestones in order, and this one's place in
  /// them: when both are given the menu can move it up and down.
  final List<String>? ordered;
  final int? index;

  List<TfMenuEntry> _menu(BuildContext context) {
    final l10n = context.l10n;
    final m = view.milestone;
    final ids = ordered;
    final i = index;
    return [
      TfMenuItem(
        label: l10n.milesMenuEdit,
        icon: TfIcons.edit,
        onSelected: () => openMilestoneForm(
          context,
          projectId: m.projectId,
          milestone: m,
        ),
      ),
      TfMenuItem(
        label: l10n.milesMenuTasks,
        icon: TfIcons.subtask,
        onSelected: () => openMilestoneTasks(context, m),
      ),
      if (ids != null && i != null) ...[
        TfMenuItem(
          label: l10n.milesMenuMoveUp,
          icon: TfIcons.moveUp,
          onSelected: i == 0 ? null : () => actions.moveBy(ids, i, -1),
        ),
        TfMenuItem(
          label: l10n.milesMenuMoveDown,
          icon: TfIcons.moveDown,
          onSelected:
              i == ids.length - 1 ? null : () => actions.moveBy(ids, i, 1),
        ),
      ],
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.milesMenuDelete,
        icon: TfIcons.delete,
        destructive: true,
        onSelected: () => actions.delete(m),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final m = view.milestone;
    final done = view.state == MilestoneState.completed;
    final missed = view.state == MilestoneState.missed;
    final stateName = milestoneStateName(l10n, view.state);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RoundCheck(
            checked: done,
            label: done
                ? l10n.milesReopenLabel(m.name)
                : l10n.milesCompleteLabel(m.name),
            onChanged: () => done ? actions.reopen(m) : actions.complete(m),
          ),
          const SizedBox(width: TfSpacing.s4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: TfSpacing.s3,
                  runSpacing: TfSpacing.s1,
                  children: [
                    Text(
                      m.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (missed)
                      Icon(
                        Icons.warning_amber,
                        size: TfIcons.inline,
                        color: c.dangerText,
                      ),
                    Text(
                      key: ValueKey('milestone-state-${m.id}'),
                      stateName,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: missed
                            ? c.dangerText
                            : done
                                ? c.successText
                                : c.textSecondary,
                      ),
                    ),
                  ],
                ),
                Text(
                  key: ValueKey('milestone-due-${m.id}'),
                  milestoneDueText(l10n, view),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: missed ? c.dangerText : c.textPrimary,
                  ),
                ),
                if (projectName != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: onOpenProject == null
                        ? Text(projectName!, style: theme.textTheme.bodySmall)
                        : TfButton.tertiary(
                            label: projectName!,
                            onPressed: onOpenProject,
                          ),
                  ),
                if (m.description != null)
                  Text(
                    m.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                const SizedBox(height: TfSpacing.s2),
                if (view.hasTasks) ...[
                  Text(
                    key: ValueKey('milestone-progress-${m.id}'),
                    l10n.milesTasksDone(view.doneCount, view.taskCount),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s1),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: TfProgressBar(
                      value: view.completeness,
                      semanticLabel: l10n.milesProgressLabel(m.name),
                    ),
                  ),
                ] else
                  Text(
                    key: ValueKey('milestone-progress-${m.id}'),
                    l10n.milesNoTasks,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          EntityMenuButton(
            label: l10n.milesMenuLabel(m.name),
            entriesBuilder: () => _menu(context),
          ),
        ],
      ),
    );
  }
}

/// The dated milestones of a project as a strip, soonest first: a mark per
/// milestone on a line, its date above and its name below. Decorative: the
/// list under it carries the same facts for assistive technology.
class MilestoneTimeline extends StatelessWidget {
  const MilestoneTimeline({
    super.key,
    required this.nodes,
    required this.today,
  });

  final List<MilestoneView> nodes;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return ExcludeSemantics(
      child: Row(
        key: const ValueKey('milestone-timeline'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < nodes.length; i++)
            Expanded(
              child: Column(
                children: [
                  Text(
                    l10n.milesTimelineDate(
                      dateTimeOf(nodes[i].milestone.dueDate!),
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  SizedBox(
                    height: 24,
                    child: Row(
                      children: [
                        Expanded(
                          child: Divider(
                            height: 1,
                            color: i == 0 ? Colors.transparent : c.borderStrong,
                          ),
                        ),
                        _Node(view: nodes[i]),
                        Expanded(
                          child: Divider(
                            height: 1,
                            color: i == nodes.length - 1
                                ? Colors.transparent
                                : c.borderStrong,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TfSpacing.s1,
                    ),
                    child: Text(
                      nodes[i].milestone.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    milestoneStateName(l10n, nodes[i].state),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: nodes[i].state == MilestoneState.missed
                          ? c.dangerText
                          : c.textSecondary,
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

class _Node extends StatelessWidget {
  const _Node({required this.view});

  final MilestoneView view;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final (fill, border, mark) = switch (view.state) {
      MilestoneState.completed => (c.successFill, c.successFill, TfIcons.check),
      MilestoneState.missed => (
          c.dangerSoft,
          c.dangerText,
          Icons.priority_high
        ),
      MilestoneState.inProgress => (c.copperSubtle, c.primary, null),
      MilestoneState.upcoming => (c.surface, c.borderInteractive, null),
    };
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(color: border, width: 2),
      ),
      child: mark == null
          ? null
          : Icon(
              mark,
              size: 14,
              color: view.state == MilestoneState.completed
                  ? c.onPrimary
                  : c.dangerText,
            ),
    );
  }
}
