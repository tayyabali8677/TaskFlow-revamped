/// The finance dashboard (S-58): net worth per currency, the month's income and
/// spending, where it went, how the budgets stand, savings goals and debts at
/// a glance, and the latest transactions.
///
/// Every card reads and fails on its own: one that cannot be loaded says so and
/// the rest carry on. A balance or total that cannot be computed reads as
/// unavailable, never as zero, and while it loads there is a skeleton. A
/// person with no account gets a setup prompt, since nothing else works without
/// one. All figures are derived from the ledger with the domain calculators.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'common/currency_switcher.dart';
import 'common/finance_widgets.dart';
import 'currency_context.dart';
import 'dashboard/budget_alerts.dart';
import 'dashboard/category_donut.dart';
import 'dashboard/glance_cards.dart';
import 'dashboard/month_summary.dart';
import 'dashboard/net_worth_card.dart';
import 'dashboard/recent_transactions.dart';
import 'finance_providers.dart';
import 'finance_shell_scaffold.dart';
import 'planning_providers.dart';
import 'transactions/row_actions.dart';

/// Window width from which the dashboard has two columns.
const double dashboardTwoColumnWidth = 960;

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  late final TransactionActions _actions = TransactionActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accounts = ref.watch(financeAccountsProvider);
    final hasAccount = (accounts.value ?? const []).any((a) => !a.archived);
    return FinanceScaffold(
      section: FinanceSection.overview,
      actions: [
        if (hasAccount)
          TfButton.primary(
            label: l10n.fdashAddTransaction,
            onPressed: _actions.add,
          ),
      ],
      body: accounts.when(
        skipLoadingOnReload: true,
        loading: () => const FinanceLoading(rows: 3),
        error: (error, _) => TfErrorState.component(
          title: l10n.finLoadErrorTitle,
          message: l10n.finLoadError,
          retryLabel: l10n.finRetry,
          onRetry: () => ref.invalidate(financeAccountsProvider),
        ),
        data: (rows) => rows.isEmpty
            ? Center(
                child: TfEmptyState.firstUse(
                  icon: TfIcons.destination[TfDestination.finance]!,
                  title: l10n.finOverviewEmptyTitle,
                  message: l10n.finOverviewEmptyBody,
                  actionLabel: l10n.finOverviewEmptyAction,
                  onAction: () => const FinanceAccountsRoute().go(context),
                ),
              )
            : _Dashboard(accounts: rows),
      ),
    );
  }
}

class _Dashboard extends ConsumerWidget {
  const _Dashboard({required this.accounts});

  final List<AccountRow> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final month = ref.watch(financeMonthProvider);
    final currency = ref.watch(financeCurrencyProvider);

    final controls = Wrap(
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        MonthBar(
          month: month,
          onChanged: (m) =>
              ref.read(selectedMonthProvider.notifier).select(m.start),
        ),
        CurrencySwitcher(semanticLabel: l10n.fdashCurrencyLabel),
      ],
    );

    final netWorth = NetWorthCard(accounts: accounts);
    final summary = MonthSummaryCard(month: month, currency: currency);
    final spending = CategoryDonutCard(month: month, currency: currency);
    final budgets = BudgetHealthCard(month: month, currency: currency);
    const goals = GoalsGlanceCard();
    final debts = DebtsGlanceCard(currency: currency);
    const recent = RecentTransactionsCard();

    return LayoutBuilder(
      builder: (context, constraints) {
        final two = constraints.maxWidth >= dashboardTwoColumnWidth;
        const gap = SizedBox(height: TfSpacing.s4);
        Widget column(List<Widget> cards) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) gap,
                  cards[i],
                ],
              ],
            );
        return ListView(
          padding: const EdgeInsets.only(bottom: TfSpacing.s8),
          children: [
            controls,
            const SizedBox(height: TfSpacing.s4),
            if (two)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: column([netWorth, summary, spending, recent]),
                  ),
                  const SizedBox(width: TfSpacing.s4),
                  Expanded(
                    flex: 2,
                    child: column([budgets, goals, debts]),
                  ),
                ],
              )
            else
              column([
                netWorth,
                summary,
                spending,
                budgets,
                goals,
                debts,
                recent,
              ]),
            const SizedBox(height: TfSpacing.s6),
            for (final s in FinanceSection.values)
              if (s != FinanceSection.overview)
                _SectionLink(
                  label: financeSectionLabel(context, s),
                  onTap: () => s.route.go(context),
                ),
          ],
        );
      },
    );
  }
}

class _SectionLink extends StatelessWidget {
  const _SectionLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              Icon(TfIcons.chevronRight, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
