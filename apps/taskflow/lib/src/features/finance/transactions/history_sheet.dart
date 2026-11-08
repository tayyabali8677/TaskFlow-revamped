/// The history of one transaction: every version, what each correction
/// changed, a voided record's reason, and the refund it is linked to.
///
/// This is where "the original is kept" becomes visible. A person who
/// corrected an amount can open this and see the first value, the new one and
/// when it changed; nothing is hidden and nothing counts twice.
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
import '../transaction_form/transaction_draft.dart' show DraftField;
import 'transactions_model.dart';
import 'transactions_providers.dart';
import 'tx_labels.dart';

/// Opens the history of the record that [rowId] belongs to.
Future<void> showTransactionHistory(BuildContext context, String rowId) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: l10n.ftxHistoryTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.ftxHistoryResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => HistoryView(rowId: rowId),
  );
}

class HistoryView extends ConsumerWidget {
  const HistoryView({super.key, required this.rowId});

  final String rowId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final history = ref.watch(transactionHistoryProvider(rowId));
    final accounts = ref.watch(financeAccountsProvider).value ?? const [];
    final categories = ref.watch(financeCategoriesProvider).value ?? const [];
    final live = ref.watch(liveTransactionsProvider).value ?? const [];
    final accountNames = {for (final a in accounts) a.id: a.name};
    final categoryNames = {for (final c in categories) c.id: c.name};
    final liveIds = {for (final r in live) r.id};
    final refunds = reversalIndex(live);

    return history.when(
      skipLoadingOnReload: true,
      loading: () => const FinanceLoading(rows: 3),
      error: (error, _) => TfErrorState.component(
        title: l10n.ftxHistoryErrorTitle,
        message: l10n.ftxLoadError,
        retryLabel: l10n.ftxRetry,
        onRetry: () => ref.invalidate(transactionHistoryProvider(rowId)),
      ),
      data: (versions) {
        if (versions.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: Text(l10n.ftxHistoryGone),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(TfSpacing.s5),
          children: [
            for (var i = 0; i < versions.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                child: _VersionCard(
                  index: i,
                  version: versions[i],
                  previous: i == 0 ? null : versions[i - 1],
                  counts: liveIds.contains(versions[i].id),
                  accountNames: accountNames,
                  categoryNames: categoryNames,
                  refundId: refunds[versions[i].id],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _VersionCard extends ConsumerWidget {
  const _VersionCard({
    required this.index,
    required this.version,
    required this.previous,
    required this.counts,
    required this.accountNames,
    required this.categoryNames,
    required this.refundId,
  });

  final int index;
  final TransactionRow version;
  final TransactionRow? previous;
  final bool counts;
  final Map<String, String> accountNames;
  final Map<String, String> categoryNames;
  final String? refundId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final money = Money(version.amountMinor, version.currency);
    final voided = version.voidedAt != null;
    final replaced = version.supersededById != null;

    final status = counts
        ? l10n.ftxHistoryCurrent
        : voided
            ? l10n.ftxHistoryVoided
            : replaced
                ? l10n.ftxHistoryReplaced
                : l10n.ftxHistoryNotCounted;
    final changes = previous == null
        ? const <DraftField>[]
        : versionChanges(previous!, version);

    String fmt(LocalDate d) => dateText(context, d);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: counts ? c.surface : c.surfaceSubtle,
        borderRadius: BorderRadius.circular(TfRadius.lg),
        border: Border.all(color: counts ? c.borderStrong : c.borderDivider),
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
                Text(
                  index == 0
                      ? l10n.ftxHistoryOriginal
                      : l10n.ftxHistoryCorrection(index),
                  style: theme.textTheme.titleMedium,
                ),
                TfChip(label: status),
              ],
            ),
            const SizedBox(height: TfSpacing.s3),
            MoneyText(
              money,
              style: theme.textTheme.titleLarge,
              strike: !counts,
              color: counts ? null : c.textSecondary,
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.ftxHistoryLine(
                entryTypeLabel(l10n, version.entryType),
                accountNames[version.accountId] ?? '',
                fmt(version.date),
              ),
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              txTitle(l10n, version, categoryNames[version.categoryId]),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            if (changes.isNotEmpty) ...[
              const SizedBox(height: TfSpacing.s3),
              Text(
                l10n.ftxHistoryChanged,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
              for (final f in changes)
                Text(
                  l10n.ftxHistoryChange(
                    draftFieldLabel(l10n, f),
                    draftFieldValue(
                      l10n,
                      f,
                      previous!,
                      accountNames: accountNames,
                      categoryNames: categoryNames,
                      formatDate: fmt,
                    ),
                    draftFieldValue(
                      l10n,
                      f,
                      version,
                      accountNames: accountNames,
                      categoryNames: categoryNames,
                      formatDate: fmt,
                    ),
                  ),
                  style: theme.textTheme.bodyMedium,
                ),
            ],
            if (voided) ...[
              const SizedBox(height: TfSpacing.s3),
              Text(
                () {
                  final at = DateTime.fromMillisecondsSinceEpoch(
                    version.voidedAt!,
                  );
                  return l10n.ftxVoidedOn(at, at);
                }(),
                style: theme.textTheme.bodyMedium,
              ),
              if ((version.voidReason ?? '').trim().isNotEmpty)
                Text(
                  l10n.ftxVoidReasonLine(version.voidReason!.trim()),
                  style: theme.textTheme.bodyMedium,
                ),
            ],
            if (version.reversesId != null)
              _Linked(
                id: version.reversesId!,
                template: (summary) => l10n.ftxHistoryRefundOf(summary),
              ),
            if (refundId != null)
              _Linked(
                id: refundId!,
                template: (summary) => l10n.ftxHistoryRefundedBy(summary),
              ),
          ],
        ),
      ),
    );
  }
}

/// A line that names the other side of a refund and opens its history.
class _Linked extends ConsumerWidget {
  const _Linked({required this.id, required this.template});

  final String id;
  final String Function(String summary) template;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final other = ref.watch(transactionByIdProvider(id)).value;
    if (other == null) return const SizedBox.shrink();
    final categories = ref.watch(financeCategoriesProvider).value ?? const [];
    final names = {for (final c in categories) c.id: c.name};
    final summary = txSummary(l10n, other, names[other.categoryId]);
    return Padding(
      padding: const EdgeInsets.only(top: TfSpacing.s3),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TfButton.tertiary(
          label: template(summary),
          onPressed: () => showTransactionHistory(context, other.id),
        ),
      ),
    );
  }
}
