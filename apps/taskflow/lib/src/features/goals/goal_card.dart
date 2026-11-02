/// A goal's card and its key result rows (S-29).
///
/// A card is a title, a progress bar with its percentage in text, the counts of
/// what serves it as plain words (no icon-in-a-circle rows), and the key
/// results. On a desktop the key results are open and updated with an inline
/// stepper; on a phone they start collapsed and are updated through a sheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../l10n/l10n.dart';
import '../habits/habit_labels.dart' show habitIcon;
import '../projects/entity_menu.dart';
import '../projects/entity_style.dart';
import 'goal_actions.dart';
import 'goal_forms.dart';
import 'goal_labels.dart';
import 'goals_model.dart';
import 'goals_providers.dart';

/// Whether the person is on a phone: key results collapse and update through
/// a sheet.
bool goalsTouch(WidgetRef ref) =>
    ref.watch(platformKindProvider) == TfPlatformKind.android;

/// The status of a goal as a badge; nothing for an active goal.
Widget? goalStatusBadge(BuildContext context, String status) {
  if (status == 'active') return null;
  final l10n = context.l10n;
  return TfBadge.label(
    label: goalStatusName(l10n, status),
    variant:
        status == 'achieved' ? TfBadgeVariant.success : TfBadgeVariant.neutral,
  );
}

/// The progress bar of a goal with its percentage written beside it. A goal
/// with no key results says so instead of reading 0% (or 100%).
class GoalProgressLine extends StatelessWidget {
  const GoalProgressLine({super.key, required this.model});

  final GoalCardModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    if (!model.progress.hasKeyResults) {
      return Text(
        key: ValueKey('goal-progress-${model.goal.id}'),
        l10n.goalsNoKeyResults,
        style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
      );
    }
    return Row(
      children: [
        Expanded(
          child: TfProgressBar(
            value: model.progress.fraction,
            semanticLabel: l10n.goalsProgressLabel(model.goal.title),
          ),
        ),
        const SizedBox(width: TfSpacing.s3),
        Text(
          key: ValueKey('goal-progress-${model.goal.id}'),
          l10n.goalsPercent(model.percent),
          style: theme.textTheme.titleSmall,
        ),
      ],
    );
  }
}

/// The counts of what serves a goal, in words: "2 tasks, 1 habit".
class GoalLinkCounts extends StatelessWidget {
  const GoalLinkCounts({super.key, required this.model});

  final GoalCardModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final parts = [
      for (final t in const ['project', 'habit', 'task'])
        if (model.count(t) > 0) linkCountText(l10n, t, model.count(t)),
    ];
    return Text(
      key: ValueKey('goal-links-${model.goal.id}'),
      parts.isEmpty
          ? l10n.goalsNothingLinked
          : parts.join(l10n.goalsListSeparator),
      style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
    );
  }
}

/// One key result: its title, value against target, a stepper and the bar.
class KeyResultTile extends ConsumerWidget {
  const KeyResultTile({
    super.key,
    required this.kr,
    required this.actions,
    this.menu,
  });

  final KeyResultRow kr;
  final GoalActions actions;

  /// An overflow menu (edit, delete) beside the value, or null.
  final Widget? menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final entry = ref.watch(pendingKeyResultsProvider)[kr.id];
    final shown = entry?.value ?? kr.currentValue;
    final touch = goalsTouch(ref);
    final fraction = keyResultFraction(shown, kr.targetValue);
    final text = keyResultText(l10n, kr, shown);
    return Opacity(
      opacity: (entry?.inFlight ?? 0) > 0 ? 0.7 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s1,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Text(kr.title, style: theme.textTheme.titleSmall),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!touch)
                      TfIconButton(
                        icon: Icons.remove,
                        semanticLabel: l10n.goalsKrLessFor(kr.title),
                        onPressed:
                            shown <= 0 ? null : () => actions.step(kr, -1),
                      ),
                    Semantics(
                      container: true,
                      excludeSemantics: true,
                      button: true,
                      label: l10n.goalsKrEditValue(kr.title, text),
                      onTap: () => openKeyResultValueSheet(context, kr),
                      child: TfInteractive(
                        onActivate: () => openKeyResultValueSheet(context, kr),
                        builder: (context, state) => DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(TfRadius.sm),
                            boxShadow: tfFocusRing(c, focused: state.focused),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: TfSpacing.s2,
                              vertical: TfSpacing.s3,
                            ),
                            child: Text(
                              key: ValueKey('kr-value-${kr.id}'),
                              text,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!touch)
                      TfIconButton(
                        icon: TfIcons.add,
                        semanticLabel: l10n.goalsKrMoreFor(kr.title),
                        onPressed: () => actions.step(kr, 1),
                      ),
                    if (menu != null) menu!,
                  ],
                ),
              ],
            ),
            TfProgressBar(
              value: fraction,
              semanticLabel: l10n.goalsKrProgressLabel(kr.title),
            ),
          ],
        ),
      ),
    );
  }
}

class GoalCard extends ConsumerWidget {
  const GoalCard({
    super.key,
    required this.model,
    required this.actions,
    required this.onOpen,
    required this.onEdit,
    required this.selected,
  });

  final GoalCardModel model;
  final GoalActions actions;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final bool selected;

  List<TfMenuEntry> _menu(BuildContext context) {
    final l10n = context.l10n;
    final goal = model.goal;
    return [
      TfMenuItem(
        label: l10n.goalsMenuOpen,
        icon: TfIcons.chevronRight,
        onSelected: onOpen,
      ),
      TfMenuItem(
        label: l10n.goalsMenuEdit,
        icon: TfIcons.edit,
        onSelected: onEdit,
      ),
      TfMenuItem(
        label: l10n.goalsMenuAddKeyResult,
        icon: TfIcons.add,
        onSelected: () => openKeyResultForm(context, goalId: goal.id),
      ),
      TfMenuItem(
        label: l10n.goalsMenuLink,
        icon: TfIcons.project,
        onSelected: () => openLinkPicker(context, goal.id),
      ),
      const TfMenuDivider(),
      if (goal.status == 'active') ...[
        TfMenuItem(
          label: l10n.goalsMenuAchieved,
          icon: TfIcons.check,
          onSelected: () => actions.markAchieved(goal),
        ),
        TfMenuItem(
          label: l10n.goalsMenuAbandon,
          icon: TfIcons.archive,
          onSelected: () => actions.abandon(goal),
        ),
      ] else
        TfMenuItem(
          label: l10n.goalsMenuReopen,
          icon: TfIcons.restore,
          onSelected: () => actions.reopen(goal),
        ),
      TfMenuItem(
        label: l10n.goalsMenuDuplicate,
        icon: TfIcons.folderMove,
        onSelected: () => actions.duplicate(goal),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.goalsMenuDelete,
        icon: TfIcons.delete,
        destructive: true,
        onSelected: () => actions.delete(goal),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final goal = model.goal;
    final touch = goalsTouch(ref);
    final expanded = ref.watch(expandedGoalsProvider).contains(goal.id);
    final showKrs = !touch || expanded;
    final badge = goalStatusBadge(context, goal.status);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(
          color: selected ? c.primary : c.borderDivider,
          width: selected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  habitIcon(goal.icon),
                  size: TfIcons.standard,
                  color: entityColour(goal.colour) ?? c.textSecondary,
                ),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: Semantics(
                    container: true,
                    excludeSemantics: true,
                    button: true,
                    label: l10n.goalsOpenLabel(goal.title),
                    onTap: onOpen,
                    child: TfInteractive(
                      onActivate: onOpen,
                      builder: (context, state) => DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(TfRadius.sm),
                          boxShadow: tfFocusRing(c, focused: state.focused),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(goal.title,
                                style: theme.textTheme.titleMedium),
                            if (goal.description != null)
                              Text(
                                goal.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: TfSpacing.s2),
                  badge,
                ],
                EntityMenuButton(
                  label: l10n.goalsMenuLabel(goal.title),
                  entriesBuilder: () => _menu(context),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s3),
            GoalProgressLine(model: model),
            const SizedBox(height: TfSpacing.s2),
            GoalLinkCounts(model: model),
            if (touch && model.keyResults.isNotEmpty) ...[
              const SizedBox(height: TfSpacing.s2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TfButton.tertiary(
                  label: expanded
                      ? l10n.goalsHideKeyResults
                      : l10n.goalsShowKeyResults(model.keyResults.length),
                  onPressed: () =>
                      ref.read(expandedGoalsProvider.notifier).toggle(goal.id),
                ),
              ),
            ],
            if (showKrs) ...[
              const SizedBox(height: TfSpacing.s3),
              for (final kr in model.keyResults)
                KeyResultTile(
                  key: ValueKey('kr-${kr.id}'),
                  kr: kr,
                  actions: actions,
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TfButton.tertiary(
                  label: l10n.goalsAddKeyResult,
                  onPressed: () => openKeyResultForm(context, goalId: goal.id),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
