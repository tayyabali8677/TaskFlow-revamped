/// Debts and loans (S-65): money you lent and money you borrowed, with what is
/// left of each.
///
/// What is left is derived from the live repayments and never goes below zero.
/// The two groups are always shown, empty or not. A ledger that cannot be read
/// gives an explicit error instead of a zero owed.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../common/currency_switcher.dart';
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import '../planning_providers.dart';
import 'debt_actions.dart';
import 'debt_card.dart';
import 'debt_menu.dart';
import 'debts_model.dart';
import 'debts_providers.dart';

/// Window width from which the two groups sit side by side.
const double debtsTwoColumnWidth = 900;

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  late final DebtActions _actions = DebtActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = ref.watch(debtItemsProvider);
    final currency = ref.watch(financeCurrencyProvider);
    final filter = ref.watch(debtFilterProvider);
    final sort = ref.watch(debtSortProvider);

    return FinanceScaffold(
      section: FinanceSection.debts,
      actions: [
        TfButton.primary(
          label: l10n.fdebtAdd,
          onPressed: () => _actions.create(currency),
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
              CurrencySwitcher(semanticLabel: l10n.fdebtCurrencyLabel),
              TfSegmentedControl<DebtFilter>(
                semanticLabel: l10n.fdebtFilterLabel,
                value: filter,
                segments: [
                  TfSegment(value: DebtFilter.all, label: l10n.fdebtFilterAll),
                  TfSegment(
                    value: DebtFilter.open,
                    label: l10n.fdebtFilterOpen,
                  ),
                  TfSegment(
                    value: DebtFilter.settled,
                    label: l10n.fdebtFilterSettled,
                  ),
                ],
                onChanged: (f) => ref.read(debtFilterProvider.notifier).set(f),
              ),
              TfSegmentedControl<DebtSort>(
                semanticLabel: l10n.fdebtSortLabel,
                value: sort,
                segments: [
                  TfSegment(
                      value: DebtSort.newest, label: l10n.fdebtSortNewest),
                  TfSegment(
                      value: DebtSort.oldest, label: l10n.fdebtSortOldest),
                  TfSegment(
                    value: DebtSort.largest,
                    label: l10n.fdebtSortLargest,
                  ),
                ],
                onChanged: (s) => ref.read(debtSortProvider.notifier).set(s),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
          Expanded(
            child: items.when(
              skipLoadingOnReload: true,
              loading: () => const FinanceLoading(rows: 4),
              error: (error, _) => TfErrorState.component(
                title: l10n.fdebtLoadErrorTitle,
                message: l10n.fdebtLoadError,
                retryLabel: l10n.finRetry,
                onRetry: () {
                  ref.invalidate(ledgerSnapshotProvider);
                  ref.invalidate(debtRowsProvider);
                },
              ),
              data: (all) => _Body(
                all: all,
                currency: currency,
                filter: filter,
                sort: sort,
                actions: _actions,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.all,
    required this.currency,
    required this.filter,
    required this.sort,
    required this.actions,
  });

  final List<DebtItem> all;
  final Currency currency;
  final DebtFilter filter;
  final DebtSort sort;
  final DebtActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final inCurrency = [
      for (final i in all)
        if (i.currency == currency) i,
    ];
    final totals = totalsOf(inCurrency)[currency] ??
        DebtTotals(
          owedToMe: Money.zero(currency),
          iOwe: Money.zero(currency),
        );
    final shown = arrangeDebts(inCurrency, filter: filter, sort: sort);
    final lent = [
      for (final i in shown)
        if (i.isLent) i,
    ];
    final borrowed = [
      for (final i in shown)
        if (!i.isLent) i,
    ];

    Widget group(String title, List<DebtItem> list, String empty) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: TfSpacing.s3),
            if (list.isEmpty)
              FinanceCard(
                child: Text(empty, style: theme.textTheme.bodyMedium),
              )
            else
              for (final item in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                  child: DebtCard(
                    key: ValueKey('debt-${item.id}'),
                    item: item,
                    menu: debtMenu(context, actions, item),
                    onRecord: () => actions.addRepayment(item.row),
                    onOpen: () => FinanceDebtRoute(item.id).go(context),
                  ),
                ),
          ],
        );

    final lentGroup = group(
      l10n.fdebtGroupLent,
      lent,
      all.isEmpty ? l10n.fdebtEmptyLent : l10n.fdebtNoneShownLent,
    );
    final borrowedGroup = group(
      l10n.fdebtGroupBorrowed,
      borrowed,
      all.isEmpty ? l10n.fdebtEmptyBorrowed : l10n.fdebtNoneShownBorrowed,
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: TfSpacing.s8),
      children: [
        _TotalsCard(totals: totals, currency: currency),
        if (all.isEmpty) ...[
          const SizedBox(height: TfSpacing.s4),
          Text(l10n.fdebtEmptyHint, style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: TfSpacing.s5),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= debtsTwoColumnWidth) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: lentGroup),
                  const SizedBox(width: TfSpacing.s6),
                  Expanded(child: borrowedGroup),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                lentGroup,
                const SizedBox(height: TfSpacing.s5),
                borrowedGroup,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.totals, required this.currency});

  final DebtTotals totals;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    Widget figure(String label, Money money, {bool signed = false}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
            MoneyText(money, style: theme.textTheme.titleLarge, signed: signed),
          ],
        );
    return FinanceCard(
      key: const ValueKey('debt-totals'),
      semanticLabel: l10n.fdebtTotalsSpoken(
        totals.owedToMe.format(),
        totals.iOwe.format(),
        totals.net.format(),
      ),
      child: Wrap(
        spacing: TfSpacing.s6,
        runSpacing: TfSpacing.s3,
        children: [
          figure(l10n.fdebtTotalOwedToYou, totals.owedToMe),
          figure(l10n.fdebtTotalYouOwe, totals.iOwe),
          figure(l10n.fdebtTotalNet, totals.net, signed: true),
        ],
      ),
    );
  }
}
