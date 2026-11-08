/// The finance destination: net worth per currency, the accounts with their
/// balances, and the way into every finance section.
///
/// The full dashboard (S-58: month totals, categories, budgets, debts) is a
/// later task; this overview is what the module needs now. A screen that has
/// no accounts says so and leads to creating one, since nothing else works
/// without an account. Each block fails on its own, and a balance that cannot
/// be computed reads as unavailable, never as zero.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'balance_view.dart';
import 'finance_providers.dart';
import 'finance_shell_scaffold.dart';

class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final accounts = ref.watch(financeAccountsProvider);
    return FinanceScaffold(
      section: FinanceSection.overview,
      body: accounts.when(
        skipLoadingOnReload: true,
        loading: () => TfSkeletonList(
          semanticLabel: l10n.commonLoading,
          rows: 3,
          twoLines: true,
        ),
        error: (error, _) => TfErrorState.component(
          title: l10n.finLoadErrorTitle,
          message: l10n.finLoadError,
          retryLabel: l10n.finRetry,
          onRetry: () => ref.invalidate(financeAccountsProvider),
        ),
        data: (rows) => rows.isEmpty
            ? Center(
                child: TfEmptyState.firstUse(
                  title: l10n.finOverviewEmptyTitle,
                  message: l10n.finOverviewEmptyBody,
                  actionLabel: l10n.finOverviewEmptyAction,
                  onAction: () => const FinanceAccountsRoute().go(context),
                ),
              )
            : _Overview(accounts: rows),
      ),
    );
  }
}

class _Overview extends ConsumerWidget {
  const _Overview({required this.accounts});

  final List<AccountRow> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final worth = ref.watch(netWorthByCurrencyProvider);
    final shown = [
      for (final a in accounts)
        if (!a.archived) a,
    ].take(6).toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: TfSpacing.s8),
      children: [
        Text(l10n.finNetWorthTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: TfSpacing.s3),
        if (worth.hasError)
          BalanceView(
            key: const ValueKey('net-worth-unavailable'),
            balance: AsyncError<Money>(worth.error!, StackTrace.empty),
          )
        else if (worth.value == null)
          const BalanceView(balance: AsyncLoading<Money>())
        else
          for (final entry in worth.value!.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.finNetWorthIn(entry.key.code),
                    style: theme.textTheme.bodyMedium,
                  ),
                  BalanceView(
                    balance: AsyncData(entry.value),
                    style: theme.textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
        const SizedBox(height: TfSpacing.s6),
        Text(l10n.finSectionAccounts, style: theme.textTheme.titleMedium),
        const SizedBox(height: TfSpacing.s3),
        for (final a in shown)
          _AccountLine(
            account: a,
            balance: ref.watch(accountBalanceProvider(a.id)),
          ),
        const SizedBox(height: TfSpacing.s6),
        for (final s in FinanceSection.values)
          if (s != FinanceSection.overview)
            _SectionLink(
              label: financeSectionLabel(context, s),
              onTap: () => s.route.go(context),
            ),
      ],
    );
  }
}

class _AccountLine extends StatelessWidget {
  const _AccountLine({required this.account, required this.balance});

  final AccountRow account;
  final AsyncValue<Money> balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        children: [
          Expanded(
            child: Text(
              account.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge,
            ),
          ),
          const SizedBox(width: TfSpacing.s4),
          Flexible(child: BalanceView(balance: balance)),
        ],
      ),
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
