/// The transactions as a table (expanded windows): sortable columns, a running
/// net after each row, a checkbox column for bulk actions and a menu per row.
///
/// Keyboard: arrows move between cells, Enter or Space opens the row to edit
/// (a correction), Space on the checkbox column selects. Headers sort.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/selection/selection_controller.dart';
import '../../../l10n/l10n.dart';
import '../../projects/entity_menu.dart';
import '../../tasks/form/form_labels.dart' show dateText;
import '../currency_context.dart';
import 'transactions_model.dart';
import 'transactions_providers.dart';
import 'tx_indicators.dart';

const _date = 'date';
const _description = 'description';
const _account = 'account';
const _category = 'category';
const _amount = 'amount';
const _running = 'running';
const _actions = 'actions';

TxSortColumn? _sortOf(String id) => switch (id) {
      _date => TxSortColumn.date,
      _description => TxSortColumn.description,
      _account => TxSortColumn.account,
      _category => TxSortColumn.category,
      _amount => TxSortColumn.amount,
      _ => null,
    };

class TransactionsTable extends StatelessWidget {
  const TransactionsTable({
    super.key,
    required this.view,
    required this.sort,
    required this.selection,
    required this.onSort,
    required this.onOpen,
    required this.onHistory,
    required this.menuFor,
  });

  final TxView view;
  final TxSort sort;
  final SelectionController selection;
  final ValueChanged<TxSortColumn> onSort;
  final void Function(TxItem item) onOpen;
  final void Function(TxItem item) onHistory;
  final List<TfMenuEntry> Function(BuildContext context, TxItem item) menuFor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final items = view.items;

    final columns = [
      TfTableColumn(
        id: _date,
        label: l10n.ftxColDate,
        width: 130,
        resizable: false,
      ),
      TfTableColumn(
        id: _description,
        label: l10n.ftxColDescription,
        width: 340,
        resizable: false,
      ),
      TfTableColumn(
        id: _account,
        label: l10n.ftxColAccount,
        width: 160,
        resizable: false,
      ),
      TfTableColumn(
        id: _category,
        label: l10n.ftxColCategory,
        width: 170,
        resizable: false,
      ),
      TfTableColumn(
        id: _amount,
        label: l10n.ftxColAmount,
        width: 160,
        numeric: true,
        resizable: false,
      ),
      TfTableColumn(
        id: _running,
        label: l10n.ftxColRunning,
        width: 140,
        numeric: true,
        sortable: false,
        resizable: false,
      ),
      TfTableColumn(
        id: _actions,
        label: l10n.ftxColActions,
        width: 64,
        sortable: false,
        resizable: false,
      ),
    ];
    final labels = TfDataTableLabels(
      tableLabel: l10n.ftxTableLabel,
      selectAll: l10n.ftxSelectAll,
      selectRow: l10n.ftxSelectRow,
      headerLabel: (column, direction) => switch (direction) {
        TfSortDirection.ascending => l10n.ftxHeaderAsc(column),
        TfSortDirection.descending => l10n.ftxHeaderDesc(column),
        TfSortDirection.none => column,
      },
      widenColumn: l10n.ftxWiden,
      narrowColumn: l10n.ftxNarrow,
    );

    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) => TfDataTable(
        key: const ValueKey('transactions-table'),
        columns: columns,
        rowCount: items.length,
        rowId: (i) => items[i].id,
        rowLabel: (i) => _title(l10n, items[i]),
        labels: labels,
        sortColumnId: sort.column.name,
        sortDirection: sort.ascending
            ? TfSortDirection.ascending
            : TfSortDirection.descending,
        onSort: (id) {
          final column = _sortOf(id);
          if (column != null) onSort(column);
        },
        selectedRowIds: selection.selected,
        onRowSelectionChanged: (id, on) {
          if (on != selection.contains(id)) selection.toggle(id);
        },
        onSelectAll: (all) {
          if (all) {
            selection.selectAll([for (final i in items) i.id]);
          } else {
            selection.clear();
          }
        },
        onCellActivated: (rowId, columnId) {
          if (columnId == _actions) return;
          final item = items.firstWhere((i) => i.id == rowId);
          onOpen(item);
        },
        cellBuilder: (context, row, col, editing) {
          final item = items[row];
          final c = TfColorSet.of(context);
          switch (columns[col].id) {
            case _date:
              return _cell(
                Text(dateText(context, item.row.date), maxLines: 1),
              );
            case _description:
              return _cell(
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _title(l10n, item),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: TfSpacing.s3),
                    TxIndicators(item: item, onHistory: () => onHistory(item)),
                  ],
                ),
              );
            case _account:
              return _cell(
                Text(
                  item.accountName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            case _category:
              return _cell(
                Text(
                  item.categoryName ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            case _amount:
              return _cell(
                MoneyText(
                  item.signed,
                  signed: true,
                  style: theme.textTheme.bodyMedium,
                  color: item.entry.type.dbValue == 'income'
                      ? c.successText
                      : null,
                ),
                alignEnd: true,
              );
            case _running:
              final running = view.running[item.id];
              return _cell(
                running == null
                    ? const SizedBox.shrink()
                    : MoneyText(
                        running,
                        compact: true,
                        style: theme.textTheme.bodyMedium,
                        color: c.textSecondary,
                      ),
                alignEnd: true,
              );
            default:
              return _cell(
                EntityMenuButton(
                  label: l10n.ftxRowActions(_title(l10n, item)),
                  sheetTitle: _title(l10n, item),
                  entriesBuilder: () => menuFor(context, item),
                ),
              );
          }
        },
      ),
    );
  }

  Widget _cell(Widget child, {bool alignEnd = false}) => Align(
        alignment: alignEnd
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: child,
      );
}

String _title(AppLocalizations l10n, TxItem item) {
  final d = item.row.description?.trim();
  if (d != null && d.isNotEmpty) return d;
  return item.categoryName ?? l10n.ftxNoDescription;
}
