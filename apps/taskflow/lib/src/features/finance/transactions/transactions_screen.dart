/// Transactions (S-59): the ledger as a person reads it.
///
/// Only what counts is listed: corrected and voided rows are not in your
/// balance, so they are not here; they live in the history of the row and in
/// the audit view, one tap away. A corrected row carries an "edited" mark, a
/// refund is a second visible row linked to its original. Edit, Reverse and
/// Delete are three different verbs and look it (a correction, a refund, a
/// void); each says what it does before it does it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/selection/selection_controller.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import 'audit_view.dart';
import 'category_dialog.dart';
import 'filter_panel.dart';
import 'history_sheet.dart';
import 'row_actions.dart';
import 'transactions_grouped_list.dart';
import 'transactions_model.dart';
import 'transactions_providers.dart';
import 'transactions_table.dart';
import 'tx_labels.dart';
import 'package:taskflow/src/core/layout/capped_header.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key, this.link});

  /// The deep link that opened the screen (an account filter), if any.
  final FinanceTransactionsRoute? link;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  late final TransactionActions _actions = TransactionActions(context, ref);
  final SelectionController _selection = SelectionController();
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _applyLink();
  }

  @override
  void didUpdateWidget(TransactionsScreen old) {
    super.didUpdateWidget(old);
    if (old.link?.location != widget.link?.location) _applyLink();
  }

  /// A provider is not changed while the tree builds: do it after the frame.
  /// A drill-down (a category over a period, from Trends) replaces the whole
  /// filter; an account link only sets the account.
  void _applyLink() {
    final link = widget.link;
    final account = link?.accountId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(txFilterProvider.notifier);
      if (link != null && link.isDrillDown) {
        notifier.set(
          TxFilter(
            accountId: account,
            categoryId: link.categoryId,
            // Spending with no category: only expenses, as the Trends figure
            // counts (income with no category is not "spending").
            uncategorised: link.uncategorised && link.categoryId == null,
            type: link.uncategorised && link.categoryId == null
                ? EntryType.expense
                : null,
            from: link.from,
            to: link.to,
            currency: link.currency,
          ),
        );
      } else {
        notifier.setAccount(account);
      }
    });
  }

  @override
  void dispose() {
    _selection.dispose();
    _search.dispose();
    super.dispose();
  }

  void _setFilter(TxFilter f) => ref.read(txFilterProvider.notifier).set(f);

  List<TfMenuEntry> _menu(BuildContext context, TxItem item) {
    final l10n = context.l10n;
    final summary = txSummary(l10n, item.row, item.categoryName);
    return [
      TfMenuItem(
        label: l10n.ftxMenuEdit,
        icon: TfIcons.edit,
        onSelected: () => _actions.edit(item.row),
      ),
      TfMenuItem(
        label: l10n.ftxMenuDuplicate,
        icon: Icons.copy_outlined,
        onSelected: () => _actions.duplicate(item.row),
      ),
      if (item.edited || item.isReversal || item.isReversed)
        TfMenuItem(
          label: l10n.ftxMenuHistory,
          icon: TfIcons.restore,
          onSelected: () => showTransactionHistory(this.context, item.id),
        ),
      TfMenuItem(
        label: l10n.ftxMenuReverse,
        icon: Icons.undo,
        disabledReason: item.isReversal
            ? l10n.ftxReverseOfReversal
            : item.isReversed
                ? l10n.ftxReverseAlready
                : null,
        onSelected: item.isReversal || item.isReversed
            ? null
            : () => _actions.reverse(item.row, summary),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.ftxMenuDelete,
        icon: TfIcons.delete,
        destructive: true,
        disabledReason: item.isReversed ? l10n.ftxDeleteHasRefund : null,
        onSelected:
            item.isReversed ? null : () => _actions.voidRow(item.row, summary),
      ),
    ];
  }

  Future<void> _openFilters() {
    final l10n = context.l10n;
    return showTfSheet<void>(
      context,
      title: l10n.ftxFilters,
      dismissLabel: l10n.commonClose,
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final accounts = ref.watch(financeAccountsProvider).value ?? const [];
          final categories =
              ref.watch(financeCategoriesProvider).value ?? const [];
          // The sheet scrolls its content itself.
          return Padding(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: FilterPanel(
              filter: ref.watch(txFilterProvider),
              currency: ref.watch(txCurrencyProvider),
              accounts: accounts,
              categories: categories,
              today: ref.read(todayProvider),
              searchController: _search,
              showSearch: false,
              stacked: true,
              group: ref.watch(txGroupProvider),
              onGroup: ref.read(txGroupProvider.notifier).set,
              onChanged: _setFilter,
            ),
          );
        },
      ),
    );
  }

  List<TransactionRow> _selectedRows(TxView view) => [
        for (final i in view.items)
          if (_selection.contains(i.id)) i.row,
      ];

  Future<void> _bulkRecategorise(
    TxView view,
    List<FinanceCategoryRow> categories,
  ) async {
    final rows = _selectedRows(view);
    final types = {for (final r in rows) r.entryType};
    final kind = types.length == 1 ? types.single : null;
    final pick = await showCategoryDialog(
      context,
      count: rows.length,
      categories: [
        for (final c in categories)
          if (kind == null || c.kind == kind) c,
      ],
    );
    if (pick == null || !mounted) return;
    if (await _actions.bulkRecategorise(rows, pick)) _selection.clear();
  }

  Future<void> _bulkVoid(TxView view) async {
    final rows = _selectedRows(view);
    if (await _actions.bulkVoid(rows)) _selection.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final view = ref.watch(txViewProvider);
    final filter = ref.watch(txFilterProvider);
    final group = ref.watch(txGroupProvider);
    final sort = ref.watch(txSortProvider);
    final currency = ref.watch(txCurrencyProvider);
    final accounts = ref.watch(financeAccountsProvider).value ?? const [];
    final categories = ref.watch(financeCategoriesProvider).value ?? const [];
    final categoryNames = {for (final c in categories) c.id: c.name};
    final wide = MediaQuery.sizeOf(context).width >= tfPanelBreakpoint;

    ref.listen(txViewProvider, (_, next) {
      final v = next.value;
      if (v != null) _selection.prune([for (final i in v.items) i.id]);
    });

    final data = view.value;
    final activeFilters = filter.isActive;

    final top = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide)
          FilterPanel(
            filter: filter,
            currency: currency,
            accounts: accounts,
            categories: categories,
            today: ref.read(todayProvider),
            searchController: _search,
            onChanged: _setFilter,
          )
        else
          TfSearchField(
            controller: _search,
            clearLabel: l10n.ftxSearchClear,
            hintText: l10n.ftxSearchHint,
            semanticLabel: l10n.ftxSearchLabel,
            onChanged: (v) => _setFilter(filter.withText(v)),
            onCleared: () => _setFilter(filter.withText('')),
          ),
        const SizedBox(height: TfSpacing.s4),
        if (data != null && !data.hasNone) _Totals(view: data),
        ListenableBuilder(
          listenable: _selection,
          builder: (context, _) => !_selection.isActive || data == null
              ? const SizedBox.shrink()
              : _BulkBar(
                  count: _selection.count,
                  mixedTypes: {
                        for (final r in _selectedRows(data)) r.entryType,
                      }.length >
                      1,
                  onRecategorise: () => _bulkRecategorise(data, categories),
                  onVoid: () => _bulkVoid(data),
                  onClear: _selection.clear,
                ),
        ),
      ],
    );

    /// What fills the rest of the screen. With a [top], the window is narrow
    /// and the controls scroll with the content.
    Widget content({required Widget? top}) {
      Widget scrolled(Widget child) =>
          top == null ? child : ListView(children: [top, child]);
      return view.when(
        skipLoadingOnReload: true,
        loading: () => top == null
            ? const FinanceLoading(rows: 6)
            : scrolled(
                TfSkeletonList(
                  semanticLabel: l10n.commonLoading,
                  rows: 6,
                  twoLines: true,
                ),
              ),
        error: (error, _) => scrolled(
          TfErrorState.component(
            title: l10n.ftxLoadErrorTitle,
            message: l10n.ftxLoadError,
            retryLabel: l10n.ftxRetry,
            onRetry: () => ref.invalidate(liveTransactionsProvider),
          ),
        ),
        data: (v) {
          if (v.hasNone) {
            return scrolled(
              accounts.isEmpty
                  ? TfEmptyState.firstUse(
                      title: l10n.ftxEmptyNoAccountTitle,
                      message: l10n.ftxEmptyNoAccountBody,
                      actionLabel: l10n.ftxEmptyNoAccountAction,
                      onAction: () => const FinanceAccountsRoute().go(context),
                    )
                  : TfEmptyState.firstUse(
                      title: l10n.ftxEmptyTitle,
                      message: l10n.ftxEmptyBody,
                      actionLabel: l10n.ftxAdd,
                      onAction: () => _actions.add(accountId: filter.accountId),
                    ),
            );
          }
          if (v.hasNoMatches) {
            return scrolled(
              TfEmptyState.noResults(
                title: l10n.ftxNoMatchTitle,
                message: l10n.ftxNoMatchBody,
                totalLabel: l10n.ftxNoMatchTotal(v.totalBeforeFilter),
                clearLabel: l10n.ftxFilterClear,
                onClear: () {
                  _search.clear();
                  _setFilter(filter.cleared());
                },
              ),
            );
          }
          if (wide) {
            return TransactionsTable(
              view: v,
              sort: sort,
              selection: _selection,
              onSort: ref.read(txSortProvider.notifier).click,
              onOpen: (i) => _actions.edit(i.row),
              onHistory: (i) => showTransactionHistory(context, i.id),
              menuFor: _menu,
            );
          }
          return TransactionsGroupedList(
            header: top,
            blocks: groupTxItems(v.items, group, currency),
            group: group,
            categoryNames: categoryNames,
            selection: _selection,
            onOpen: (i) => _actions.edit(i.row),
            onHistory: (i) => showTransactionHistory(context, i.id),
            menuFor: _menu,
            onSwipeEdit: (i) => _actions.edit(i.row),
            onSwipeVoid: (i) => _actions.voidRow(
              i.row,
              txSummary(l10n, i.row, i.categoryName),
            ),
          );
        },
      );
    }

    return FinanceScaffold(
      section: FinanceSection.transactions,
      actions: [
        TfButton.primary(
          label: l10n.ftxAdd,
          onPressed: () => _actions.add(accountId: filter.accountId),
        ),
        TfButton.secondary(
          label: l10n.ftxAudit,
          onPressed: () => showAuditView(context),
        ),
        if (!wide)
          TfButton.secondary(
            label: activeFilters ? l10n.ftxFiltersOn : l10n.ftxFilters,
            onPressed: _openFilters,
          ),
      ],
      body: wide
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CappedHeader(child: top),
                Expanded(child: content(top: null)),
              ],
            )
          // On a narrow window the controls scroll away with the list: at a
          // large text size they would otherwise leave no room for it.
          : content(top: top),
    );
  }
}

/// Income, expense and net of the rows shown, and how many there are.
class _Totals extends StatelessWidget {
  const _Totals({required this.view});

  final TxView view;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);

    Widget figure(String label, Money money, {Color? color}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style:
                  theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
            ),
            MoneyText(
              money,
              compact: true,
              style: theme.textTheme.titleMedium,
              color: color,
            ),
          ],
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Wrap(
        spacing: TfSpacing.s6,
        runSpacing: TfSpacing.s3,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          figure(l10n.ftxTotalIncome, view.income, color: c.successText),
          figure(l10n.ftxTotalExpense, view.expense),
          figure(l10n.ftxTotalNet, view.net),
          Text(
            l10n.ftxCount(view.items.length),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _BulkBar extends StatelessWidget {
  const _BulkBar({
    required this.count,
    required this.mixedTypes,
    required this.onRecategorise,
    required this.onVoid,
    required this.onClear,
  });

  final int count;
  final bool mixedTypes;
  final VoidCallback onRecategorise;
  final VoidCallback onVoid;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surfaceSubtle,
          borderRadius: BorderRadius.circular(TfRadius.lg),
          border: Border.all(color: c.borderDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s4),
          child: Wrap(
            spacing: TfSpacing.s4,
            runSpacing: TfSpacing.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(l10n.ftxSelected(count)),
              ),
              TfButton.secondary(
                label: l10n.ftxBulkRecategorise,
                disabledReason: mixedTypes ? l10n.ftxBulkMixedTypes : null,
                onPressed: mixedTypes ? null : onRecategorise,
              ),
              TfButton.destructive(
                label: l10n.ftxBulkDelete,
                onPressed: onVoid,
              ),
              TfButton.tertiary(label: l10n.ftxBulkClear, onPressed: onClear),
            ],
          ),
        ),
      ),
    );
  }
}
