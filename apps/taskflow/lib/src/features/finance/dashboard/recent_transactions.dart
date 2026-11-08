/// The latest transactions, a few lines with a way into the full list. Only
/// what counts is listed (voided and corrected rows are left out by the
/// repository's live read).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../tasks/form/form_labels.dart';
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../transaction_form/transaction_form_providers.dart';
import '../transactions/tx_labels.dart';

/// Most rows the card shows.
const int dashboardRecentShown = 5;

class RecentTransactionsCard extends ConsumerWidget {
  const RecentTransactionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final recent = ref.watch(recentTransactionsProvider);
    final names = {
      for (final c in ref.watch(financeCategoriesProvider).value ??
          const <FinanceCategoryRow>[])
        c.id: c.name,
    };
    return FinanceCard(
      key: const ValueKey('dash-recent'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(
            title: l10n.fdashRecentTitle,
            trailing: TfButton.tertiary(
              label: l10n.fdashViewTransactions,
              onPressed: () => const FinanceTransactionsRoute().go(context),
            ),
          ),
          if (recent.hasError)
            CardError(
              message: l10n.fdashRecentUnavailable,
              onRetry: () => ref.invalidate(recentTransactionsProvider),
            )
          else if (recent.value == null)
            const CardSkeleton()
          else if (recent.value!.isEmpty)
            Text(l10n.fdashRecentNone, style: theme.textTheme.bodyMedium)
          else
            for (final t in recent.value!.take(dashboardRecentShown))
              _Line(row: t, title: txTitle(l10n, t, names[t.categoryId])),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.row, required this.title});

  final TransactionRow row;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final money = Money(row.amountMinor, row.currency);
    final isExpense = row.entryType == EntryType.expense.dbValue;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  dateText(context, row.date),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: TfSpacing.s3),
          Flexible(child: MoneyText(isExpense ? -money : money)),
        ],
      ),
    );
  }
}
