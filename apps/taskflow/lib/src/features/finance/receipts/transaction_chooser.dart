/// Choose the transaction a receipt belongs to: the latest ones, with a search.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../tasks/form/form_labels.dart';
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../transactions/tx_labels.dart';
import 'receipts_providers.dart';

Future<TransactionRow?> chooseTransaction(BuildContext context) {
  final l10n = context.l10n;
  return showTfPanel<TransactionRow>(
    context,
    title: l10n.frcptChooseTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.frcptPanelResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => const _Chooser(),
  );
}

class _Chooser extends ConsumerStatefulWidget {
  const _Chooser();

  @override
  ConsumerState<_Chooser> createState() => _ChooserState();
}

class _ChooserState extends ConsumerState<_Chooser> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final rows = ref.watch(chooserTransactionsProvider(_search.text));
    final categories = {
      for (final cat in ref.watch(financeCategoriesProvider).value ??
          const <FinanceCategoryRow>[])
        cat.id: cat.name,
    };
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(TfSpacing.s5),
          child: TfSearchField(
            controller: _search,
            semanticLabel: l10n.frcptChooseSearch,
            hintText: l10n.frcptChooseSearch,
            clearLabel: l10n.frcptSearchClear,
            onChanged: (_) => setState(() {}),
            onCleared: () => setState(() {}),
          ),
        ),
        Expanded(
          child: rows.when(
            skipLoadingOnReload: true,
            loading: () => const Padding(
              padding: EdgeInsets.all(TfSpacing.s5),
              child: CardSkeleton(lines: 3),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(TfSpacing.s5),
              child: CardError(
                message: l10n.frcptChooseError,
                onRetry: () => ref.invalidate(chooserTransactionsProvider),
              ),
            ),
            data: (list) {
              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(TfSpacing.s5),
                  child: Text(
                    _search.text.trim().isEmpty
                        ? l10n.frcptChooseNone
                        : l10n.frcptChooseNoMatch,
                    style: theme.textTheme.bodyMedium,
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  TfSpacing.s5,
                  0,
                  TfSpacing.s5,
                  TfSpacing.s5,
                ),
                children: [
                  for (final t in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                      child: _Option(
                        row: t,
                        title: txTitle(l10n, t, categories[t.categoryId]),
                        onTap: () => Navigator.of(context).pop(t),
                        color: c.textSecondary,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.row,
    required this.title,
    required this.onTap,
    required this.color,
  });

  final TransactionRow row;
  final String title;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final money = Money(row.amountMinor, row.currency);
    final isExpense = row.entryType == EntryType.expense.dbValue;
    final date = dateText(context, row.date);
    return Semantics(
      button: true,
      label: l10n.frcptChooseOption(title, date, money.format()),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TfRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge,
                      ),
                      Text(
                        date,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Flexible(
                  child: MoneyText(isExpense ? -money : money),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
