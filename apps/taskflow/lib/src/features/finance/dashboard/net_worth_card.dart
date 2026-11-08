/// Net worth per currency and the accounts with their balances.
///
/// Every figure is read from the ledger. A balance that could not be computed
/// reads as unavailable, never as zero, and while it loads there is a
/// skeleton. Currencies are never added together (decision D-17).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../balance_view.dart';
import '../common/finance_widgets.dart';
import '../finance_providers.dart';

/// How many accounts the card lists before the rest is "see all".
const int dashboardAccountsShown = 6;

class NetWorthCard extends ConsumerWidget {
  const NetWorthCard({super.key, required this.accounts});

  final List<AccountRow> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final worth = ref.watch(netWorthByCurrencyProvider);
    final shown = [
      for (final a in accounts)
        if (!a.archived) a,
    ].take(dashboardAccountsShown).toList();
    return FinanceCard(
      key: const ValueKey('dash-net-worth'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(
            title: l10n.finNetWorthTitle,
            trailing: TfButton.tertiary(
              label: l10n.fdashAllAccounts,
              onPressed: () => const FinanceAccountsRoute().go(context),
            ),
          ),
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
          const SizedBox(height: TfSpacing.s4),
          Semantics(
            header: true,
            child: Text(
              l10n.finSectionAccounts,
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          for (final a in shown)
            _AccountLine(
              account: a,
              balance: ref.watch(accountBalanceProvider(a.id)),
            ),
        ],
      ),
    );
  }
}

class _AccountLine extends StatelessWidget {
  const _AccountLine({required this.account, required this.balance});

  final AccountRow account;
  final AsyncValue<Money> balance;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          children: [
            Expanded(
              child: Text(
                account.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            const SizedBox(width: TfSpacing.s4),
            Flexible(child: BalanceView(balance: balance)),
          ],
        ),
      );
}
