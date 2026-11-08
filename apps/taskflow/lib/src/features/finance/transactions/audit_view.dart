/// The audit view: every transaction that no longer counts, with why.
///
/// The default list leaves out corrected and voided rows (they are not in your
/// balance). They are not gone: they are listed here with the reason and the
/// time, and a voided one can be restored. A balance that disagrees with a
/// bank statement is traced by looking here.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../finance_shell_scaffold.dart';
import '../../tasks/form/form_labels.dart' show dateText;
import '../currency_context.dart';
import '../finance_providers.dart';
import 'history_sheet.dart';
import 'row_actions.dart';
import 'transactions_providers.dart';
import 'tx_labels.dart';

/// Opens the audit view.
Future<void> showAuditView(BuildContext context) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: l10n.ftxAuditTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.ftxAuditResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => const AuditView(),
  );
}

class AuditView extends ConsumerStatefulWidget {
  const AuditView({super.key});

  @override
  ConsumerState<AuditView> createState() => _AuditViewState();
}

class _AuditViewState extends ConsumerState<AuditView> {
  late final TransactionActions _actions = TransactionActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final audit = ref.watch(auditTransactionsProvider);
    final accounts = ref.watch(financeAccountsProvider).value ?? const [];
    final categories = ref.watch(financeCategoriesProvider).value ?? const [];
    final accountNames = {for (final a in accounts) a.id: a.name};
    final categoryNames = {for (final c in categories) c.id: c.name};

    return audit.when(
      skipLoadingOnReload: true,
      loading: () => const FinanceLoading(rows: 4),
      error: (error, _) => TfErrorState.component(
        title: l10n.ftxAuditErrorTitle,
        message: l10n.ftxLoadError,
        retryLabel: l10n.ftxRetry,
        onRetry: () => ref.invalidate(auditTransactionsProvider),
      ),
      data: (rows) {
        if (rows.isEmpty) {
          return Center(
            child: TfEmptyState.allDone(
              title: l10n.ftxAuditEmptyTitle,
              message: l10n.ftxAuditEmptyBody,
            ),
          );
        }
        // Newest first: what was just undone is at the top.
        final ordered = rows.reversed.toList();
        return ListView(
          padding: const EdgeInsets.all(TfSpacing.s5),
          children: [
            Text(l10n.ftxAuditIntro, style: theme.textTheme.bodyMedium),
            const SizedBox(height: TfSpacing.s4),
            for (final row in ordered)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                child: _AuditCard(
                  key: ValueKey('audit-${row.id}'),
                  row: row,
                  accountName: accountNames[row.accountId] ?? '',
                  categoryName: categoryNames[row.categoryId],
                  onRestore:
                      row.voidedAt == null ? null : () => _actions.unvoid(row),
                  onHistory: () => showTransactionHistory(context, row.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AuditCard extends StatelessWidget {
  const _AuditCard({
    super.key,
    required this.row,
    required this.accountName,
    required this.categoryName,
    required this.onRestore,
    required this.onHistory,
  });

  final TransactionRow row;
  final String accountName;
  final String? categoryName;
  final VoidCallback? onRestore;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final voided = row.voidedAt != null;
    final status = voided
        ? l10n.ftxHistoryVoided
        : row.supersededById != null
            ? l10n.ftxHistoryReplaced
            : l10n.ftxHistoryNotCounted;
    final at =
        voided ? DateTime.fromMillisecondsSinceEpoch(row.voidedAt!) : null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.lg),
        border: Border.all(color: c.borderDivider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                MoneyText(
                  Money(row.amountMinor, row.currency),
                  style: theme.textTheme.titleMedium,
                  strike: true,
                  color: c.textSecondary,
                ),
                TfChip(label: status),
              ],
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.ftxHistoryLine(
                entryTypeLabel(l10n, row.entryType),
                accountName,
                dateText(context, row.date),
              ),
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              txTitle(l10n, row, categoryName),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            if (at != null) ...[
              const SizedBox(height: TfSpacing.s2),
              Text(l10n.ftxVoidedOn(at, at), style: theme.textTheme.bodyMedium),
              if ((row.voidReason ?? '').trim().isNotEmpty)
                Text(
                  l10n.ftxVoidReasonLine(row.voidReason!.trim()),
                  style: theme.textTheme.bodyMedium,
                ),
            ],
            const SizedBox(height: TfSpacing.s3),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s2,
              children: [
                if (onRestore != null)
                  TfButton.secondary(
                    label: l10n.ftxAuditRestore,
                    onPressed: onRestore,
                  ),
                TfButton.tertiary(
                  label: l10n.ftxAuditHistory,
                  onPressed: onHistory,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
