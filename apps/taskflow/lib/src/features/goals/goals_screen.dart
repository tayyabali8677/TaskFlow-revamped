/// Goals (S-29): quarterly objectives above the project layer, each with key
/// results that drive its progress, and tasks, habits and projects that serve
/// it.
///
/// A quarter selector, a card for every goal, a weekly check-in banner (a local
/// reminder, never data), and the empty state that explains key results and
/// says when earlier quarters have goals. Progress is derived from the key
/// results on each read.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show nextQuarter;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'goal_actions.dart';
import 'goal_card.dart';
import 'goal_detail_panel.dart';
import 'goal_forms.dart';
import 'goal_labels.dart';
import 'goals_model.dart';
import 'goals_providers.dart';

const double _maxWidth = 1400;

/// Columns of the card grid for a content width.
int goalColumns(double width) => width >= 1300
    ? 3
    : width >= 760
        ? 2
        : 1;

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  late final GoalActions _actions = GoalActions(context, ref);
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final current = ref.watch(currentQuarterProvider);
    final quarter = ref.watch(goalsQuarterProvider) ?? current;
    final board = ref.watch(goalsBoardProvider(quarter));
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    ref.listen(goalsBoardProvider(quarter), (_, next) {
      if (next.hasValue) ref.read(pendingKeyResultsProvider.notifier).settle();
    });
    final options = board.value?.selectorQuarters(current) ??
        quarterOptions(current, {quarter});
    void goTo(String q) =>
        ref.read(goalsQuarterProvider.notifier).goTo(q == current ? null : q);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('goals'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s3,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.goalsTitle,
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
                Wrap(
                  spacing: TfSpacing.s3,
                  runSpacing: TfSpacing.s3,
                  children: [
                    TfButton.tertiary(
                      label: l10n.wellHabitsLink,
                      onPressed: () => const HabitsRoute().go(context),
                    ),
                    TfButton.primary(
                      label: l10n.goalsAdd,
                      onPressed: () => openGoalForm(context, quarter: quarter),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s2,
              runSpacing: TfSpacing.s2,
              children: [
                TfIconButton(
                  icon: TfIcons.previous,
                  semanticLabel: l10n.goalsPrevQuarter,
                  onPressed: () => goTo(previousQuarter(quarter)),
                ),
                SizedBox(
                  width: 200,
                  child: TfSelect<String>(
                    options: [
                      for (final q in options)
                        TfSelectOption(value: q, label: quarterLabel(l10n, q)),
                    ],
                    value: quarter,
                    semanticLabel: l10n.goalsQuarterField,
                    sheetTitle: l10n.goalsQuarterField,
                    emptyMessage: l10n.goalsQuarterField,
                    reserveErrorSpace: false,
                    onChanged: goTo,
                  ),
                ),
                TfIconButton(
                  icon: TfIcons.next,
                  semanticLabel: l10n.goalsNextQuarter,
                  onPressed: () => goTo(nextQuarter(quarter)),
                ),
                if (quarter != current)
                  TfButton.tertiary(
                    label: l10n.goalsThisQuarter,
                    onPressed: () => goTo(current),
                  ),
              ],
            ),
            const SizedBox(height: TfSpacing.s5),
            board.when(
              skipLoadingOnReload: true,
              loading: () => TfSkeletonList(
                semanticLabel: l10n.commonLoading,
                rows: 3,
                twoLines: true,
              ),
              error: (e, _) => TfErrorState.component(
                title: l10n.goalsLoadErrorTitle,
                message: l10n.goalsLoadError,
                retryLabel: l10n.goalsRetry,
                onRetry: () => ref.invalidate(goalsBoardProvider(quarter)),
              ),
              data: (data) => data.isEmpty
                  ? _Empty(board: data, onGo: goTo)
                  : _Body(
                      board: data,
                      today: today,
                      isCurrent: quarter == current,
                      actions: _actions,
                      selected: _selected,
                      onOpen: (id) {
                        setState(() => _selected = id);
                        openGoalDetail(context, id).then((_) {
                          if (mounted) setState(() => _selected = null);
                        });
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.board,
    required this.today,
    required this.isCurrent,
    required this.actions,
    required this.selected,
    required this.onOpen,
  });

  final GoalsBoard board;
  final LocalDate today;
  final bool isCurrent;
  final GoalActions actions;
  final String? selected;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lastCheckIn = ref.watch(goalCheckInProvider).value;
    final due = checkInDue(
      today: today,
      lastCheckIn: lastCheckIn,
      isCurrentQuarter: isCurrent,
      goals: board.goals,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (due) ...[
          TfBanner(
            key: const ValueKey('goals-check-in'),
            message: l10n.goalsCheckInMessage,
            title: l10n.goalsCheckInTitle,
            actionLabel: l10n.goalsCheckInDone,
            onAction: () => actions.checkInDone(today),
          ),
          const SizedBox(height: TfSpacing.s5),
        ],
        LayoutBuilder(
          builder: (context, box) {
            final cols = goalColumns(box.maxWidth);
            const gap = TfSpacing.s5;
            final w = (box.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final m in board.goals)
                  SizedBox(
                    width: w,
                    child: GoalCard(
                      key: ValueKey('goal-${m.goal.id}'),
                      model: m,
                      actions: actions,
                      selected: selected == m.goal.id,
                      onOpen: () => onOpen(m.goal.id),
                      onEdit: () => openGoalForm(
                        context,
                        quarter: m.goal.quarter,
                        goal: m.goal,
                      ),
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

/// No goals in this quarter: what goals and key results are, an action, and
/// the quarters that do have goals.
class _Empty extends ConsumerWidget {
  const _Empty({required this.board, required this.onGo});

  final GoalsBoard board;
  final ValueChanged<String> onGo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final others = board.otherQuarters.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    return Column(
      key: const ValueKey('goals-empty'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfEmptyState.firstUse(
          icon: TfIcons.priorityFlag,
          title: l10n.goalsEmptyTitle(quarterLabel(l10n, board.quarter)),
          message: l10n.goalsEmptyBody,
          actionLabel: l10n.goalsEmptyAction,
          onAction: () => openGoalForm(context, quarter: board.quarter),
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s5),
          Text(
            key: const ValueKey('goals-other-quarters'),
            l10n.goalsEmptyOthers,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s2),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              for (final e in others)
                TfButton.secondary(
                  label: l10n.goalsGoToQuarter(
                    quarterLabel(l10n, e.key),
                    e.value,
                  ),
                  onPressed: () => onGo(e.key),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
