/// One debt as a card: who, how much, what is left, how far along, and the
/// things to do with it. Everything derived (remaining, paid, progress) comes
/// from `DebtPosition`.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../projects/entity_menu.dart';
import '../../tasks/form/form_labels.dart';
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import 'debts_model.dart';

class DebtCard extends StatelessWidget {
  const DebtCard({
    super.key,
    required this.item,
    required this.menu,
    required this.onRecord,
    required this.onOpen,
  });

  final DebtItem item;
  final List<TfMenuEntry> menu;
  final VoidCallback onRecord;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final p = item.position;
    final row = item.row;
    final name = (row.person == null || row.person!.trim().isEmpty)
        ? l10n.fdebtNoPerson
        : row.person!;
    final status = item.settledWithBalance
        ? l10n.fdebtSettledForgiven(p.remaining.format())
        : item.settled
            ? l10n.fdebtSettled
            : null;
    return FinanceCard(
      muted: item.settled,
      semanticLabel: l10n.fdebtCardSpoken(
        name,
        item.original.format(),
        p.remaining.format(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              EntityMenuButton(
                label: l10n.fdebtCardActions(name),
                sheetTitle: name,
                entriesBuilder: () => menu,
              ),
            ],
          ),
          Text(
            l10n.fdebtOfOriginal(item.original.format()),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: MoneyText(
                  p.remaining,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(width: TfSpacing.s2),
              Text(l10n.fdebtLeft, style: theme.textTheme.bodyMedium),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          StatusBar(
            percent: p.percentPaid,
            tone: item.settled ? StatusTone.good : StatusTone.neutral,
            semanticLabel: l10n.fdebtBarSpoken(p.percentPaid),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.fdebtPaidLine(p.percentPaid, p.repaymentCount),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            l10n.fdebtDateLine(dateText(context, row.date)),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          if (row.description != null && row.description!.trim().isNotEmpty)
            Text(row.description!, style: theme.textTheme.bodySmall),
          if (status != null)
            Text(
              status,
              key: ValueKey('debt-status-${row.id}'),
              style: theme.textTheme.labelLarge?.copyWith(color: c.successText),
            ),
          if (p.hasOverpayment)
            Text(
              l10n.fdebtOverpaidNote(p.overpayment.format()),
              style: theme.textTheme.bodySmall?.copyWith(color: c.warningText),
            ),
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              if (!item.settled)
                TfButton.primary(
                  label: l10n.fdebtRecordPayment,
                  onPressed: onRecord,
                ),
              TfButton.secondary(label: l10n.fdebtOpen, onPressed: onOpen),
            ],
          ),
        ],
      ),
    );
  }
}
