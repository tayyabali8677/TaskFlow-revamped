/// Budgets (S-63): a monthly limit per category, what was spent against it,
/// and where it stands.
///
/// A limit belongs to a month and carries on into later months until another is
/// set; a row says when it is inherited. Spent, remaining, the percentage and
/// the state are derived from the live records. Nothing is drawn as zero when
/// the ledger cannot be read: the screen says so instead.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../common/currency_switcher.dart';
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import '../planning_providers.dart';
import '../savings/savings_model.dart';
import 'budget_actions.dart';
import 'budget_history_dialog.dart';
import 'budget_labels.dart';
import 'budget_row.dart';
import 'budgets_model.dart';
import 'budgets_providers.dart';

/// Window width from which budget cards sit in two columns.
const double budgetsTwoColumnWidth = 760;

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  late final BudgetActions _actions = BudgetActions(context, ref);

  void _retry() {
    ref.invalidate(ledgerSnapshotProvider);
    ref.invalidate(budgetRowsProvider);
    ref.invalidate(financeCategoriesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final view = ref.watch(budgetsViewProvider);
    final month = ref.watch(financeMonthProvider);
    final currency = ref.watch(financeCurrencyProvider);
    final categories = ref.watch(financeCategoriesProvider).value ?? const [];
    final rows = ref.watch(budgetRowsProvider).value ?? const <BudgetRow>[];
    final byId = {for (final c in categories) c.id: c};
    String nameOf(String id) =>
        byId[id]?.name ??
        (id.isEmpty ? l10n.fbudUncategorised : l10n.fbudUnknownCategory);

    final limited = {
      for (final s in view.value?.lines ?? const <BudgetStatus>[]) s.categoryId,
    };
    final choices = [
      for (final c in categories)
        if (c.kind == EntryType.expense.dbValue && !limited.contains(c.id)) c,
    ];

    return FinanceScaffold(
      section: FinanceSection.budgets,
      actions: [
        TfButton.primary(
          label: l10n.fbudAdd,
          disabledReason: choices.isEmpty ? l10n.fbudAddNoCategory : null,
          onPressed: choices.isEmpty
              ? null
              : () => _actions.add(
                    currency: currency,
                    month: month,
                    choices: choices,
                  ),
        ),
        TfButton.secondary(
          label: l10n.fbudCopy,
          onPressed: () => _actions.copyForward(
            rows: rows,
            currency: currency,
            from: month.previous,
            to: month,
            nameOf: nameOf,
          ),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: TfSpacing.s4,
            runSpacing: TfSpacing.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              MonthBar(
                month: month,
                onChanged: (m) =>
                    ref.read(selectedMonthProvider.notifier).select(m.start),
              ),
              CurrencySwitcher(semanticLabel: l10n.fbudCurrencyLabel),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
          Expanded(
            child: view.when(
              skipLoadingOnReload: true,
              loading: () => const FinanceLoading(rows: 4),
              error: (error, _) => TfErrorState.component(
                title: l10n.fbudLoadErrorTitle,
                message: l10n.fbudLoadError,
                retryLabel: l10n.finRetry,
                onRetry: _retry,
              ),
              data: (data) => _Content(
                data: data,
                nameOf: nameOf,
                categories: categories,
                choices: choices,
                rows: rows,
                actions: _actions,
                onGoToMonth: (m) =>
                    ref.read(selectedMonthProvider.notifier).select(m.start),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({
    required this.data,
    required this.nameOf,
    required this.categories,
    required this.choices,
    required this.rows,
    required this.actions,
    required this.onGoToMonth,
  });

  final BudgetsView data;
  final String Function(String) nameOf;
  final List<FinanceCategoryRow> categories;
  final List<FinanceCategoryRow> choices;
  final List<BudgetRow> rows;
  final BudgetActions actions;
  final ValueChanged<LocalMonth> onGoToMonth;

  List<TfMenuEntry> _menu(BuildContext context, BudgetStatus line) {
    final l10n = context.l10n;
    final id = line.categoryId!;
    final inherited = line.inheritedFrom;
    final originName = inherited == null
        ? ''
        : l10n.fcomMonthName(DateTime(inherited.year, inherited.month));
    return [
      TfMenuItem(
        label: l10n.fbudMenuEdit,
        icon: TfIcons.edit,
        onSelected: () => actions.edit(
          line: line,
          currency: data.currency,
          month: data.month,
          categories: categories,
        ),
      ),
      TfMenuItem(
        label: l10n.fbudMenuHistory,
        icon: Icons.history,
        onSelected: () => showBudgetHistory(
          context,
          categoryId: id,
          categoryName: nameOf(id),
        ),
      ),
      if (inherited != null)
        TfMenuItem(
          label: l10n.fbudMenuGoToOrigin(originName),
          icon: TfIcons.dueDate,
          onSelected: () => onGoToMonth(inherited),
        ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.fbudMenuRemove,
        icon: TfIcons.delete,
        destructive: true,
        disabledReason:
            inherited == null ? null : l10n.fbudRemoveInherited(originName),
        onSelected: inherited != null
            ? null
            : () => actions.remove(categoryId: id, month: data.month),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final byId = {for (final cat in categories) cat.id: cat};
    final monthName = l10n.fcomMonthName(
      DateTime(data.month.year, data.month.month),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: TfSpacing.s8),
      children: [
        if (data.hasLines) ...[
          _SummaryCard(view: data, monthName: monthName),
          const SizedBox(height: TfSpacing.s5),
          _Grid(
            children: [
              for (final line in data.lines)
                BudgetRowCard(
                  key: ValueKey('budget-${line.categoryId}'),
                  status: line,
                  name: nameOf(line.categoryId!),
                  icon: byId[line.categoryId]?.icon,
                  colour: byId[line.categoryId]?.colour,
                  menu: _menu(context, line),
                ),
            ],
          ),
        ] else if (!data.hasAnyLimit)
          _EmptyNoLimits(
            data: data,
            nameOf: nameOf,
            actions: actions,
            choices: choices,
            categories: categories,
          )
        else
          FinanceCard(
            child: Text(
              l10n.fbudNoneThisMonth(monthName),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        if (data.unbudgeted.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s6),
          Semantics(
            header: true,
            child: Text(
              l10n.fbudUnbudgetedTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.fbudUnbudgetedHint,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s3),
          for (final u in data.unbudgeted)
            _UnbudgetedLine(
              spend: u,
              name: nameOf(u.categoryId),
              onSet: u.categoryId.isEmpty
                  ? null
                  : () => actions.setFor(
                        categoryId: u.categoryId,
                        currency: data.currency,
                        month: data.month,
                        categories: categories,
                      ),
            ),
        ],
        const SizedBox(height: TfSpacing.s6),
        _SavingsSection(currency: data.currency),
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final two = constraints.maxWidth >= budgetsTwoColumnWidth;
          const gap = TfSpacing.s4;
          final width =
              two ? (constraints.maxWidth - gap) / 2 : constraints.maxWidth;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final child in children)
                SizedBox(width: width, child: child),
            ],
          );
        },
      );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.view, required this.monthName});

  final BudgetsView view;
  final String monthName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final s = view.summary;
    final overall = s.overall;
    final state = budgetStateLabel(l10n, overall.state);
    return FinanceCard(
      key: const ValueKey('budget-summary'),
      semanticLabel: l10n.fbudSummarySpoken(
        monthName,
        s.totalSpent.format(),
        s.totalBudgeted.format(),
        state,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(title: l10n.fbudSummaryTitle(monthName)),
          Wrap(
            spacing: TfSpacing.s6,
            runSpacing: TfSpacing.s3,
            children: [
              _Figure(label: l10n.fbudTotalBudgeted, money: s.totalBudgeted),
              _Figure(label: l10n.fbudTotalSpent, money: s.totalSpent),
              _Figure(
                label: overall.isOver
                    ? l10n.fbudTotalOver
                    : l10n.fbudTotalRemaining,
                money: overall.isOver
                    ? overall.overage
                    : (overall.remaining ?? s.totalBudgeted),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s3),
          StatusBar(
            percent: overall.barPercent,
            tone: budgetTone(overall.state),
            semanticLabel: l10n.fbudBarSpoken(overall.percentUsed),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.fbudOverallLine(state, overall.percentUsed),
            style: theme.textTheme.bodyMedium,
          ),
          if (s.unbudgetedSpend.isPositive)
            Text(
              l10n.fbudUnbudgetedTotal(s.unbudgetedSpend.format()),
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.money});

  final String label;
  final Money money;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: TfColorSet.of(context).textSecondary,
          ),
        ),
        MoneyText(money, style: theme.textTheme.titleLarge),
      ],
    );
  }
}

class _UnbudgetedLine extends StatelessWidget {
  const _UnbudgetedLine({
    required this.spend,
    required this.name,
    required this.onSet,
  });

  final UnbudgetedSpend spend;
  final String name;
  final VoidCallback? onSet;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s2),
      child: Wrap(
        spacing: TfSpacing.s4,
        runSpacing: TfSpacing.s2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 140, maxWidth: 360),
            child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          MoneyText(spend.spent),
          if (onSet != null)
            TfButton.tertiary(
              label: l10n.fbudSetLimitFor(name),
              onPressed: onSet,
            ),
        ],
      ),
    );
  }
}

class _EmptyNoLimits extends StatelessWidget {
  const _EmptyNoLimits({
    required this.data,
    required this.nameOf,
    required this.actions,
    required this.choices,
    required this.categories,
  });

  final BudgetsView data;
  final String Function(String) nameOf;
  final BudgetActions actions;
  final List<FinanceCategoryRow> choices;
  final List<FinanceCategoryRow> categories;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfEmptyState.firstUse(
          title: l10n.fbudEmptyTitle,
          message: data.suggestions.isEmpty
              ? l10n.fbudEmptyBodyNoHistory
              : l10n.fbudEmptyBody,
          actionLabel: l10n.fbudAdd,
          onAction: () => actions.add(
            currency: data.currency,
            month: data.month,
            choices: choices,
          ),
        ),
        if (data.suggestions.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s5),
          Semantics(
            header: true,
            child: Text(
              l10n.fbudSuggestTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: TfSpacing.s3),
          for (final s in data.suggestions)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s2),
              child: Wrap(
                spacing: TfSpacing.s4,
                runSpacing: TfSpacing.s2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints:
                        const BoxConstraints(minWidth: 140, maxWidth: 320),
                    child: Text(
                      l10n.fbudSuggestLine(
                        nameOf(s.categoryId),
                        s.limit.format(),
                      ),
                    ),
                  ),
                  TfButton.secondary(
                    label: l10n.fbudSuggestUse(nameOf(s.categoryId)),
                    onPressed: () => actions.useSuggestion(
                      suggestion: s,
                      month: data.month,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// A compact glance at the open savings goals of the currency on screen.
class _SavingsSection extends ConsumerWidget {
  const _SavingsSection({required this.currency});

  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final goals = ref.watch(goalItemsProvider);
    return FinanceCard(
      key: const ValueKey('budgets-savings'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(title: l10n.fbudSavingsTitle),
          if (goals.hasError)
            CardError(
              message: l10n.fbudSavingsError,
              onRetry: () => ref.invalidate(ledgerSnapshotProvider),
            )
          else if (goals.value == null)
            const CardSkeleton()
          else ...[
            () {
              final open = [
                for (final g in goals.value!)
                  if (g.isActive && g.currency == currency) g,
              ].take(3).toList();
              if (open.isEmpty) {
                return Text(
                  l10n.fbudSavingsNone,
                  style: theme.textTheme.bodyMedium,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final g in open) _GoalLine(item: g),
                ],
              );
            }(),
          ],
        ],
      ),
    );
  }
}

class _GoalLine extends StatelessWidget {
  const _GoalLine({required this.item});

  final GoalItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final p = item.progress;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.fbudGoalLine(item.row.name, p.percent),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: TfSpacing.s1),
          StatusBar(
            percent: p.barPercent,
            tone: p.isAchieved ? StatusTone.good : StatusTone.neutral,
            semanticLabel: l10n.fbudGoalBarSpoken(item.row.name, p.percent),
          ),
          Text(
            l10n.fbudGoalAmounts(p.saved.format(), item.target.format()),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
