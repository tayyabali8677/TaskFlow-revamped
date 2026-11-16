/// Transfers (S-62): money moved between two accounts, with an optional fee.
///
/// A transfer is one record that moves two balances, so a failed write leaves
/// every account as it was. Edit is a correction (a new version, the original
/// kept), Reverse brings the principal back, Delete voids; each says what it
/// does first and offers a guarded Undo. The fee is shown apart from the
/// amount, with the account that bears it. Only what counts is listed; what
/// was corrected or voided is in the audit view.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import 'transfer_actions.dart';
import 'transfer_audit.dart';
import 'transfers_filters.dart';
import 'transfers_list.dart';
import 'transfers_model.dart';
import 'transfers_providers.dart';

class TransfersScreen extends ConsumerStatefulWidget {
  const TransfersScreen({super.key});

  @override
  ConsumerState<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends ConsumerState<TransfersScreen> {
  late final TransferActions _actions = TransferActions(context, ref);

  String _summary(AppLocalizations l10n, TransferItem item) =>
      l10n.fxferSummary(
        item.fromName,
        item.toName,
        item.amount.format(),
      );

  List<TfMenuEntry> _menu(BuildContext context, TransferItem item) {
    final l10n = context.l10n;
    final summary = _summary(l10n, item);
    return [
      TfMenuItem(
        label: l10n.fxferMenuEdit,
        icon: TfIcons.edit,
        onSelected: () => _actions.edit(item.row),
      ),
      TfMenuItem(
        label: l10n.fxferMenuReverse,
        icon: Icons.undo,
        disabledReason: item.isReversal
            ? l10n.fxferReverseOfReversal
            : item.isReversed
                ? l10n.fxferReverseAlready
                : null,
        onSelected: item.isReversal || item.isReversed
            ? null
            : () => _actions.reverse(item.row, summary),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.fxferMenuDelete,
        icon: TfIcons.delete,
        destructive: true,
        disabledReason: item.isReversed ? l10n.fxferDeleteHasReversal : null,
        onSelected:
            item.isReversed ? null : () => _actions.voidRow(item.row, summary),
      ),
    ];
  }

  void _setFilter(TransferFilter f) =>
      ref.read(transferFilterProvider.notifier).set(f);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final list = ref.watch(transferListProvider);
    final filter = ref.watch(transferFilterProvider);
    final accounts = ref.watch(financeAccountsProvider).value ?? const [];
    final wide = MediaQuery.sizeOf(context).width >= tfPanelBreakpoint;
    final noTransfersYet = list.asData?.value.total == 0 && !filter.isActive;
    final usable = [
      for (final a in accounts)
        if (!a.archived) a,
    ];

    return FinanceScaffold(
      section: FinanceSection.transfers,
      actions: [
        TfButton.primary(
          label: l10n.fxferAdd,
          disabledReason: usable.length < 2 ? l10n.fxferNeedTwo : null,
          onPressed: usable.length < 2 ? null : _actions.add,
        ),
        TfButton.secondary(
          label: l10n.fxferAudit,
          onPressed: () => showTransferAudit(context),
        ),
      ],
      body: LayoutBuilder(
          builder: (context, box) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Filtering nothing is not offered: with no transfer yet the
                  // filter block was only a capped, scrolling box above the
                  // empty state, with the "To" date cut off.
                  if (!noTransfersYet) ...[
                    ConstrainedBox(
                        constraints:
                            BoxConstraints(maxHeight: box.maxHeight * 0.4),
                        child: SingleChildScrollView(
                            child: Filters(
                          filter: filter,
                          accounts: accounts,
                          today: ref.read(todayProvider),
                          onChanged: _setFilter,
                        ))),
                    const SizedBox(height: TfSpacing.s4),
                  ],
                  Expanded(
                    child: list.when(
                      skipLoadingOnReload: true,
                      loading: () => const FinanceLoading(rows: 5),
                      error: (error, _) => TfErrorState.component(
                        title: l10n.fxferLoadErrorTitle,
                        message: l10n.fxferLoadError,
                        retryLabel: l10n.fxferRetry,
                        onRetry: () => ref.invalidate(liveTransfersProvider),
                      ),
                      data: (data) {
                        if (data.total == 0) {
                          return Center(
                            child: usable.length < 2
                                ? TfEmptyState.firstUse(
                                    title: l10n.fxferEmptyNeedTitle,
                                    message: l10n.fxferEmptyNeedBody,
                                    actionLabel: l10n.fxferEmptyNeedAction,
                                    onAction: () => const FinanceAccountsRoute()
                                        .go(context),
                                  )
                                : TfEmptyState.firstUse(
                                    title: l10n.fxferEmptyTitle,
                                    message: l10n.fxferEmptyBody,
                                    actionLabel: l10n.fxferAdd,
                                    onAction: _actions.add,
                                  ),
                          );
                        }
                        if (data.items.isEmpty) {
                          return Center(
                            child: TfEmptyState.noResults(
                              title: l10n.fxferNoMatchTitle,
                              message: l10n.fxferNoMatchBody,
                              totalLabel: l10n.fxferNoMatchTotal(data.total),
                              clearLabel: l10n.fxferFilterClear,
                              onClear: () => _setFilter(const TransferFilter()),
                            ),
                          );
                        }
                        return wide
                            ? TransfersTable(
                                items: data.items,
                                menuFor: _menu,
                                onOpen: (i) => _actions.edit(i.row),
                                onAudit: () => showTransferAudit(context),
                              )
                            : TransfersCardList(
                                items: data.items,
                                menuFor: _menu,
                                onOpen: (i) => _actions.edit(i.row),
                                onAudit: () => showTransferAudit(context),
                              );
                      },
                    ),
                  ),
                ],
              )),
    );
  }
}
