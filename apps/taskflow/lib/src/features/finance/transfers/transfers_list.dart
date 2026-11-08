/// The transfers as a table (expanded windows) or a list of cards.
///
/// Both show the same things: when, from where to where, the amount, the fee
/// apart from the amount with the account that bears it, the description, and
/// the marks (edited, refunded). Opening a row corrects it.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../projects/entity_menu.dart';
import '../../tasks/form/form_labels.dart' show dateText;
import '../currency_context.dart';
import '../transactions/tx_indicators.dart';
import 'transfers_model.dart';

/// Marks of a transfer row: edited, bounced (a reversal) and reversed.
class TransferMarks extends StatelessWidget {
  const TransferMarks({super.key, required this.item, required this.onAudit});

  final TransferItem item;
  final VoidCallback onAudit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final marks = <Widget>[
      if (item.edited)
        TxMark(
          key: ValueKey('edited-${item.id}'),
          label: l10n.fxferTagEdited,
          hint: l10n.fxferTagEditedHint,
          onTap: onAudit,
        ),
      if (item.isReversal)
        Semantics(
          label: l10n.fxferTagBounced,
          child: Text(
            l10n.fxferTagBounced,
            key: ValueKey('bounced-${item.id}'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      if (item.isReversed)
        Semantics(
          label: l10n.fxferTagReversed,
          child: Text(
            l10n.fxferTagReversed,
            key: ValueKey('reversed-${item.id}'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
    ];
    if (marks.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: marks,
    );
  }
}

class TransfersCardList extends StatelessWidget {
  const TransfersCardList({
    super.key,
    required this.items,
    required this.menuFor,
    required this.onOpen,
    required this.onAudit,
  });

  final List<TransferItem> items;
  final List<TfMenuEntry> Function(BuildContext context, TransferItem item)
      menuFor;
  final void Function(TransferItem item) onOpen;
  final VoidCallback onAudit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: TfSpacing.s8),
      itemCount: items.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: c.borderDivider),
      itemBuilder: (context, i) {
        final item = items[i];
        final title = l10n.fxferRoute(item.fromName, item.toName);
        return InkWell(
          key: ValueKey('transfer-${item.id}'),
          onTap: () => onOpen(item),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TfSpacing.s2,
                vertical: TfSpacing.s3,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge,
                        ),
                        MoneyText(item.amount,
                            style: theme.textTheme.bodyLarge),
                        Text(
                          dateText(context, item.row.date),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                        if (item.fee != null)
                          Text(
                            l10n.fxferFeeLine(
                              item.fee!.format(),
                              item.feeAccountName ?? '',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        if ((item.row.description ?? '').trim().isNotEmpty)
                          Text(
                            item.row.description!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        TransferMarks(item: item, onAudit: onAudit),
                      ],
                    ),
                  ),
                  EntityMenuButton(
                    label: l10n.fxferRowActions(title),
                    sheetTitle: title,
                    entriesBuilder: () => menuFor(context, item),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class TransfersTable extends StatelessWidget {
  const TransfersTable({
    super.key,
    required this.items,
    required this.menuFor,
    required this.onOpen,
    required this.onAudit,
  });

  final List<TransferItem> items;
  final List<TfMenuEntry> Function(BuildContext context, TransferItem item)
      menuFor;
  final void Function(TransferItem item) onOpen;
  final VoidCallback onAudit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    const date = 'date', from = 'from', to = 'to', amount = 'amount';
    const fee = 'fee', note = 'note', actions = 'actions';
    final columns = [
      TfTableColumn(
        id: date,
        label: l10n.fxferColDate,
        width: 130,
        sortable: false,
        resizable: false,
      ),
      TfTableColumn(
        id: from,
        label: l10n.fxferColFrom,
        width: 170,
        sortable: false,
        resizable: false,
      ),
      TfTableColumn(
        id: to,
        label: l10n.fxferColTo,
        width: 170,
        sortable: false,
        resizable: false,
      ),
      TfTableColumn(
        id: amount,
        label: l10n.fxferColAmount,
        width: 150,
        numeric: true,
        sortable: false,
        resizable: false,
      ),
      TfTableColumn(
        id: fee,
        label: l10n.fxferColFee,
        width: 220,
        sortable: false,
        resizable: false,
      ),
      TfTableColumn(
        id: note,
        label: l10n.fxferColDescription,
        width: 280,
        sortable: false,
        resizable: false,
      ),
      TfTableColumn(
        id: actions,
        label: l10n.fxferColActions,
        width: 64,
        sortable: false,
        resizable: false,
      ),
    ];
    final labels = TfDataTableLabels(
      tableLabel: l10n.fxferTableLabel,
      selectAll: l10n.fxferSelectAll,
      selectRow: l10n.fxferSelectRow,
      headerLabel: (column, direction) => column,
      widenColumn: l10n.fxferWiden,
      narrowColumn: l10n.fxferNarrow,
    );
    return TfDataTable(
      key: const ValueKey('transfers-table'),
      columns: columns,
      rowCount: items.length,
      rowId: (i) => items[i].id,
      rowLabel: (i) => l10n.fxferRoute(items[i].fromName, items[i].toName),
      labels: labels,
      onCellActivated: (rowId, columnId) {
        if (columnId == actions) return;
        onOpen(items.firstWhere((i) => i.id == rowId));
      },
      cellBuilder: (context, row, col, editing) {
        final item = items[row];
        Widget cell(Widget child, {bool end = false}) => Align(
              alignment: end
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              child: child,
            );
        switch (columns[col].id) {
          case date:
            return cell(Text(dateText(context, item.row.date), maxLines: 1));
          case from:
            return cell(
              Text(item.fromName, maxLines: 1, overflow: TextOverflow.ellipsis),
            );
          case to:
            return cell(
              Text(item.toName, maxLines: 1, overflow: TextOverflow.ellipsis),
            );
          case amount:
            return cell(
              MoneyText(item.amount, style: theme.textTheme.bodyMedium),
              end: true,
            );
          case fee:
            return cell(
              item.fee == null
                  ? const SizedBox.shrink()
                  : Text(
                      l10n.fxferFeeLine(
                        item.fee!.format(),
                        item.feeAccountName ?? '',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
            );
          case note:
            return cell(
              Row(
                children: [
                  Flexible(
                    child: Text(
                      item.row.description ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: TfSpacing.s3),
                  TransferMarks(item: item, onAudit: onAudit),
                ],
              ),
            );
          default:
            return cell(
              EntityMenuButton(
                label: l10n.fxferRowActions(
                  l10n.fxferRoute(item.fromName, item.toName),
                ),
                sheetTitle: l10n.fxferRoute(item.fromName, item.toName),
                entriesBuilder: () => menuFor(context, item),
              ),
            );
        }
      },
    );
  }
}
