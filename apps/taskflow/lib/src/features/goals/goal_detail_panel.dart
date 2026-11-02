/// The detail panel of one goal (S-29): its description, key results with
/// edit and delete, what serves it (tasks, habits, projects) with unlink, and
/// the actions that change its status or copy it to the next quarter.
///
/// A side drawer on a wide window and a full route on a phone.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../projects/entity_menu.dart';
import 'goal_actions.dart';
import 'goal_card.dart';
import 'goal_forms.dart';
import 'goal_labels.dart';
import 'goals_model.dart';
import 'goals_providers.dart';

/// Opens the panel of [goalId].
Future<void> openGoalDetail(BuildContext context, String goalId) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: l10n.goalsDetailTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.goalsDetailResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => GoalDetailPanel(goalId: goalId),
  );
}

class GoalDetailPanel extends ConsumerStatefulWidget {
  const GoalDetailPanel({super.key, required this.goalId});

  final String goalId;

  @override
  ConsumerState<GoalDetailPanel> createState() => _GoalDetailPanelState();
}

class _GoalDetailPanelState extends ConsumerState<GoalDetailPanel> {
  late final GoalActions _actions = GoalActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final card = ref.watch(goalCardProvider(widget.goalId));
    return card.when(
      skipLoadingOnReload: true,
      loading: () => Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: TfSkeleton(
          semanticLabel: l10n.commonLoading,
          child: const TfSkeletonLines(lines: 5),
        ),
      ),
      error: (_, __) => Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: TfErrorState.component(
          title: l10n.goalsDetailErrorTitle,
          message: l10n.goalsLoadError,
          retryLabel: l10n.goalsRetry,
          onRetry: () => ref.invalidate(goalCardProvider(widget.goalId)),
        ),
      ),
      data: (model) {
        if (model == null) {
          return Padding(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: Text(
              key: const ValueKey('goal-gone'),
              l10n.goalsDetailGone,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          );
        }
        return _Detail(model: model, actions: _actions);
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.model, required this.actions});

  final GoalCardModel model;
  final GoalActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final goal = model.goal;
    final badge = goalStatusBadge(context, goal.status);
    return ListView(
      key: ValueKey('goal-detail-${goal.id}'),
      padding: const EdgeInsets.all(TfSpacing.s5),
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s3,
          children: [
            Semantics(
              header: true,
              child: Text(goal.title, style: theme.textTheme.headlineSmall),
            ),
            if (badge != null) badge,
          ],
        ),
        const SizedBox(height: TfSpacing.s1),
        Text(
          quarterLabel(l10n, goal.quarter),
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        if (goal.description != null) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(goal.description!, style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: TfSpacing.s4),
        GoalProgressLine(model: model),
        const SizedBox(height: TfSpacing.s5),
        Semantics(
          header: true,
          child: Text(
            l10n.goalsKeyResultsTitle,
            style: theme.textTheme.titleMedium,
          ),
        ),
        if (model.keyResults.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s2),
            child: Text(
              l10n.goalsNoKeyResultsHelp,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
          )
        else
          for (final kr in model.keyResults)
            KeyResultTile(
              key: ValueKey('detail-kr-${kr.id}'),
              kr: kr,
              actions: actions,
              menu: EntityMenuButton(
                label: l10n.goalsKrMenuLabel(kr.title),
                entriesBuilder: () => [
                  TfMenuItem(
                    label: l10n.goalsMenuEdit,
                    icon: TfIcons.edit,
                    onSelected: () => openKeyResultForm(
                      context,
                      goalId: goal.id,
                      keyResult: kr,
                    ),
                  ),
                  TfMenuItem(
                    label: l10n.goalsMenuDelete,
                    icon: TfIcons.delete,
                    destructive: true,
                    onSelected: () => actions.deleteKeyResult(kr),
                  ),
                ],
              ),
            ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TfButton.tertiary(
            label: l10n.goalsAddKeyResult,
            onPressed: () => openKeyResultForm(context, goalId: goal.id),
          ),
        ),
        const SizedBox(height: TfSpacing.s5),
        Semantics(
          header: true,
          child: Text(
            l10n.goalsLinkedTitle,
            style: theme.textTheme.titleMedium,
          ),
        ),
        if (model.links.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s2),
            child: Text(
              l10n.goalsNothingLinkedHelp,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
          )
        else
          for (final type in const ['project', 'habit', 'task'])
            if (model.count(type) > 0) ...[
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s3),
                child: Text(
                  linkCountText(l10n, type, model.count(type)),
                  style: theme.textTheme.labelLarge,
                ),
              ),
              for (final item in model.ofType(type))
                Wrap(
                  key: ValueKey('link-${item.type}-${item.id}'),
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: TfSpacing.s3,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Text(
                        item.done ? l10n.goalsLinkDone(item.name) : item.name,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    TfButton.tertiary(
                      label: l10n.goalsUnlinkAction(item.name),
                      onPressed: () => actions.unlink(goal.id, item),
                    ),
                  ],
                ),
            ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TfButton.tertiary(
            label: l10n.goalsMenuLink,
            onPressed: () => openLinkPicker(context, goal.id),
          ),
        ),
        const SizedBox(height: TfSpacing.s5),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            if (goal.status == 'active') ...[
              TfButton.primary(
                label: l10n.goalsMenuAchieved,
                onPressed: () => actions.markAchieved(goal),
              ),
              TfButton.secondary(
                label: l10n.goalsMenuAbandon,
                onPressed: () => actions.abandon(goal),
              ),
            ] else
              TfButton.secondary(
                label: l10n.goalsMenuReopen,
                onPressed: () => actions.reopen(goal),
              ),
            TfButton.secondary(
              label: l10n.goalsMenuDuplicate,
              onPressed: () => actions.duplicate(goal),
            ),
            TfButton.tertiary(
              label: l10n.goalsMenuEdit,
              onPressed: () => openGoalForm(
                context,
                quarter: goal.quarter,
                goal: goal,
              ),
            ),
            TfButton.destructive(
              label: l10n.goalsMenuDelete,
              onPressed: () async {
                final navigator = Navigator.of(context);
                final deleted = await actions.delete(goal);
                if (deleted) navigator.maybePop();
              },
            ),
          ],
        ),
      ],
    );
  }
}
