/// Accounts (S-61): a card per account with its balance, the totals per
/// currency, and create, edit, reconcile, reorder, archive and delete.
///
/// A balance is derived from the ledger on every read; a card whose balance
/// cannot be computed says so (unavailable), never zero. With no accounts the
/// module cannot be used, so the empty state is a strong call to add one.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../projects/entity_menu.dart';
import '../../projects/entity_style.dart';
import '../balance_view.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import 'account_actions.dart';
import 'account_form.dart';
import 'accounts_model.dart';

/// Narrowest a card gets before the grid drops a column.
const double _cardMinWidth = 320;

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  late final AccountActions _actions = AccountActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accounts = ref.watch(financeAccountsProvider);
    return FinanceScaffold(
      section: FinanceSection.accounts,
      actions: [
        TfButton.primary(
          label: l10n.facctAdd,
          onPressed: () => _actions.create(
            currency: ref.read(selectedCurrencyProvider),
          ),
        ),
      ],
      body: accounts.when(
        skipLoadingOnReload: true,
        loading: () => const FinanceLoading(rows: 3),
        error: (error, _) => TfErrorState.component(
          title: l10n.facctLoadErrorTitle,
          message: l10n.facctLoadError,
          retryLabel: l10n.facctRetry,
          onRetry: () => ref.invalidate(financeAccountsProvider),
        ),
        data: (rows) => rows.isEmpty
            ? Center(
                child: TfEmptyState.firstUse(
                  title: l10n.facctEmptyTitle,
                  message: l10n.facctEmptyBody,
                  actionLabel: l10n.facctEmptyAction,
                  onAction: () => _actions.create(
                    currency: ref.read(selectedCurrencyProvider),
                  ),
                ),
              )
            : _Body(accounts: rows, actions: _actions),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.accounts, required this.actions});

  final List<AccountRow> accounts;
  final AccountActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final active = [
      for (final a in accounts)
        if (!a.archived) a,
    ];
    final archived = [
      for (final a in accounts)
        if (a.archived) a,
    ];
    final snapshot = ref.watch(ledgerSnapshotProvider);
    final worth = ref.watch(netWorthByCurrencyProvider);

    AccountStats? statsOf(String id) {
      final ledger = snapshot.hasError ? null : snapshot.value?.ledger;
      if (ledger == null) return null;
      try {
        return AccountStats.of(ledger, id);
      } on Object {
        return null;
      }
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: TfSpacing.s8),
      children: [
        _Totals(worth: worth),
        const SizedBox(height: TfSpacing.s5),
        _Grid(
          children: [
            for (var i = 0; i < active.length; i++)
              _AccountCard(
                key: ValueKey('account-${active[i].id}'),
                account: active[i],
                balance: ref.watch(accountBalanceProvider(active[i].id)),
                stats: statsOf(active[i].id),
                menu: [
                  ..._menu(context, active[i]),
                  TfMenuItem(
                    label: l10n.facctMenuMoveUp,
                    icon: TfIcons.moveUp,
                    onSelected:
                        i == 0 ? null : () => actions.move(active, i, -1),
                  ),
                  TfMenuItem(
                    label: l10n.facctMenuMoveDown,
                    icon: TfIcons.moveDown,
                    onSelected: i == active.length - 1
                        ? null
                        : () => actions.move(active, i, 1),
                  ),
                  const TfMenuDivider(),
                  TfMenuItem(
                    label: l10n.facctMenuArchive,
                    icon: TfIcons.archive,
                    onSelected: () => actions.archive(active[i]),
                  ),
                  TfMenuItem(
                    label: l10n.facctMenuDelete,
                    icon: TfIcons.delete,
                    destructive: true,
                    onSelected: () => actions.delete(active[i]),
                  ),
                ],
                onReconcile: () => actions.reconcile(active[i]),
                onTransactions: () =>
                    FinanceTransactionsRoute(accountId: active[i].id)
                        .go(context),
                onStatement: () =>
                    FinanceStatementsRoute(accountId: active[i].id).go(context),
              ),
          ],
        ),
        if (archived.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s6),
          Semantics(
            header: true,
            child: Text(
              l10n.facctArchivedTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: TfSpacing.s3),
          _Grid(
            children: [
              for (final a in archived)
                _AccountCard(
                  key: ValueKey('account-${a.id}'),
                  account: a,
                  balance: ref.watch(accountBalanceProvider(a.id)),
                  stats: statsOf(a.id),
                  archived: true,
                  menu: [
                    TfMenuItem(
                      label: l10n.facctMenuUnarchive,
                      icon: TfIcons.restore,
                      onSelected: () => actions.unarchive(a),
                    ),
                    ..._menu(context, a),
                    const TfMenuDivider(),
                    TfMenuItem(
                      label: l10n.facctMenuDelete,
                      icon: TfIcons.delete,
                      destructive: true,
                      onSelected: () => actions.delete(a),
                    ),
                  ],
                  onReconcile: () => actions.reconcile(a),
                  onTransactions: () =>
                      FinanceTransactionsRoute(accountId: a.id).go(context),
                  onStatement: () =>
                      FinanceStatementsRoute(accountId: a.id).go(context),
                ),
            ],
          ),
        ],
      ],
    );
  }

  List<TfMenuEntry> _menu(BuildContext context, AccountRow a) {
    final l10n = context.l10n;
    return [
      TfMenuItem(
        label: l10n.facctMenuEdit,
        icon: TfIcons.edit,
        onSelected: () => actions.edit(a),
      ),
      TfMenuItem(
        label: l10n.facctMenuReconcile,
        icon: TfIcons.check,
        onSelected: () => actions.reconcile(a),
      ),
      TfMenuItem(
        label: l10n.facctViewTransactions,
        icon: TfIcons.chevronRight,
        onSelected: () => FinanceTransactionsRoute(accountId: a.id).go(context),
      ),
      TfMenuItem(
        label: l10n.stmtOpenForAccount,
        icon: TfIcons.chevronRight,
        onSelected: () => FinanceStatementsRoute(accountId: a.id).go(context),
      ),
    ];
  }
}

/// Total across accounts, one line per currency (never a mixed total).
class _Totals extends StatelessWidget {
  const _Totals({required this.worth});

  final AsyncValue<Map<Currency, Money>> worth;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (worth.hasError) {
      return BalanceView(
        key: const ValueKey('totals-unavailable'),
        balance: AsyncError<Money>(worth.error!, StackTrace.empty),
      );
    }
    final totals = worth.value;
    if (totals == null) {
      return const BalanceView(balance: AsyncLoading<Money>());
    }
    return Wrap(
      spacing: TfSpacing.s6,
      runSpacing: TfSpacing.s3,
      children: [
        for (final e in totals.entries)
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.facctTotalIn(e.key.code),
                style: theme.textTheme.bodyMedium,
              ),
              BalanceView(
                balance: AsyncData(e.value),
                style: theme.textTheme.titleLarge,
              ),
            ],
          ),
      ],
    );
  }
}

/// Lays cards out in as many columns as fit.
class _Grid extends StatelessWidget {
  const _Grid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const gap = TfSpacing.s5;
        final columns =
            ((box.maxWidth + gap) / (_cardMinWidth + gap)).floor().clamp(1, 4);
        final width = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final c in children) SizedBox(width: width, child: c),
          ],
        );
      },
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    super.key,
    required this.account,
    required this.balance,
    required this.stats,
    required this.menu,
    required this.onReconcile,
    required this.onTransactions,
    required this.onStatement,
    this.archived = false,
  });

  final AccountRow account;
  final AsyncValue<Money> balance;
  final AccountStats? stats;
  final List<TfMenuEntry> menu;
  final VoidCallback onReconcile;
  final VoidCallback onTransactions;
  final VoidCallback onStatement;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final colour = entityColour(account.colour);
    final opening = Money(account.openingBalanceMinor, account.currency);
    final s = stats;

    return Semantics(
      container: true,
      label: account.name,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: archived ? c.surfaceSubtle : c.surface,
          borderRadius: BorderRadius.circular(TfRadius.lg),
          border: Border.all(color: c.borderDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    accountKindIcon(account.kind),
                    size: 20,
                    color: colour ?? c.textSecondary,
                  ),
                  const SizedBox(width: TfSpacing.s3),
                  Expanded(
                    child: Text(
                      account.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  EntityMenuButton(
                    label: l10n.facctActions(account.name),
                    sheetTitle: account.name,
                    entriesBuilder: () => menu,
                  ),
                ],
              ),
              Text(
                l10n.facctKindAndCurrency(
                  accountKindLabel(l10n, account.kind),
                  account.currency.code,
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: TfSpacing.s4),
              BalanceView(
                balance: balance,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: TfSpacing.s3),
              Text(
                l10n.facctOpeningLine(opening.format()),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
              if (s != null)
                Text(
                  s.lastActivity == null
                      ? l10n.facctNoRecords
                      : l10n.facctActivityLine(
                          s.recordCount,
                          DateTime(
                            s.lastActivity!.year,
                            s.lastActivity!.month,
                            s.lastActivity!.day,
                          ),
                        ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              const SizedBox(height: TfSpacing.s3),
              Wrap(
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s2,
                children: [
                  TfButton.tertiary(
                    label: l10n.facctViewTransactions,
                    onPressed: onTransactions,
                  ),
                  TfButton.tertiary(
                    label: l10n.facctMenuReconcile,
                    onPressed: onReconcile,
                  ),
                  TfButton.tertiary(
                    key: ValueKey('account-statement-${account.id}'),
                    label: l10n.stmtOpenForAccount,
                    onPressed: onStatement,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
