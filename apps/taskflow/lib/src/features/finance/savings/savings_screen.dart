/// Savings goals (S-64): a card per goal with its progress, and the ways to
/// put money in or take it out.
///
/// A contribution is one record that moves the goal and the chosen account
/// together; the form and the confirmation name both sides. Progress is the sum
/// of the live records and is never stored. A ledger that cannot be read gives
/// an explicit error, not an empty or zero goal.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../common/finance_widgets.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import '../planning_providers.dart';
import 'contribution_history.dart';
import 'goal_actions.dart';
import 'savings_goal_card.dart';
import 'savings_model.dart';
import 'savings_providers.dart';
import 'package:taskflow/src/core/layout/capped_header.dart';

class SavingsScreen extends ConsumerStatefulWidget {
  const SavingsScreen({super.key});

  @override
  ConsumerState<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends ConsumerState<SavingsScreen> {
  late final GoalActions _actions = GoalActions(context, ref);

  List<TfMenuEntry> _menu(BuildContext context, GoalItem item) {
    final l10n = context.l10n;
    final goal = item.row;
    return [
      TfMenuItem(
        label: l10n.fsavMenuEdit,
        icon: TfIcons.edit,
        onSelected: () => _actions.edit(goal),
      ),
      TfMenuItem(
        label: l10n.fsavMenuHistory,
        icon: Icons.history,
        onSelected: () => showContributionHistory(context, goal: goal),
      ),
      TfMenuItem(
        label: item.markedAchieved
            ? l10n.fsavMenuReopen
            : l10n.fsavMenuMarkAchieved,
        icon: TfIcons.check,
        onSelected: () =>
            _actions.setAchieved(goal, achieved: !item.markedAchieved),
      ),
      TfMenuItem(
        label: item.archived ? l10n.fsavMenuUnarchive : l10n.fsavMenuArchive,
        icon: TfIcons.archive,
        onSelected: () => _actions.setArchived(goal, archived: !item.archived),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.fsavMenuDelete,
        icon: TfIcons.delete,
        destructive: true,
        onSelected: () => _actions.delete(goal),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final goals = ref.watch(goalItemsProvider);
    final filter = ref.watch(goalFilterProvider);
    final currency = ref.watch(financeCurrencyProvider);

    return FinanceScaffold(
      section: FinanceSection.savings,
      actions: [
        TfButton.primary(
          label: l10n.fsavAdd,
          onPressed: () => _actions.create(currency),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CappedHeader(
              child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfSegmentedControl<GoalFilter>(
              semanticLabel: l10n.fsavFilterLabel,
              value: filter,
              segments: [
                TfSegment(value: GoalFilter.open, label: l10n.fsavFilterOpen),
                TfSegment(
                  value: GoalFilter.achieved,
                  label: l10n.fsavFilterAchieved,
                ),
                TfSegment(
                  value: GoalFilter.archived,
                  label: l10n.fsavFilterArchived,
                ),
                TfSegment(value: GoalFilter.all, label: l10n.fsavFilterAll),
              ],
              onChanged: (f) => ref.read(goalFilterProvider.notifier).set(f),
            ),
          )),
          const SizedBox(height: TfSpacing.s4),
          Expanded(
            child: goals.when(
              skipLoadingOnReload: true,
              loading: () => const FinanceLoading(rows: 3),
              error: (error, _) => TfErrorState.component(
                title: l10n.fsavLoadErrorTitle,
                message: l10n.fsavLoadError,
                retryLabel: l10n.finRetry,
                onRetry: () {
                  ref.invalidate(ledgerSnapshotProvider);
                  ref.invalidate(savingsGoalRowsProvider);
                },
              ),
              data: (all) {
                if (all.isEmpty) {
                  return Center(
                    child: TfEmptyState.firstUse(
                      icon: TfIcons.projectIcons['savings']!,
                      title: l10n.fsavEmptyTitle,
                      message: l10n.fsavEmptyBody,
                      actionLabel: l10n.fsavAdd,
                      onAction: () => _actions.create(currency),
                    ),
                  );
                }
                final shown = filterGoals(all, filter);
                if (shown.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: TfSpacing.s4),
                    child: Text(
                      l10n.fsavFilterEmpty,
                      style: theme.textTheme.bodyMedium,
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.only(bottom: TfSpacing.s8),
                  children: [
                    CardGrid(
                      children: [
                        for (final item in shown)
                          SavingsGoalCard(
                            key: ValueKey('goal-${item.id}'),
                            item: item,
                            menu: _menu(context, item),
                            onContribute: () => _actions.contribute(item.row),
                            onWithdraw: () => _actions.withdraw(item.row),
                            onMarkAchieved: () =>
                                _actions.setAchieved(item.row, achieved: true),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
