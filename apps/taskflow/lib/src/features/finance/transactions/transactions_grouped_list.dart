/// The transactions as a grouped list (below the expanded width, and on
/// Android): a heading per day, week, month or category with its net, then the
/// rows. Swipe a row right to edit, left to delete (void); the same actions
/// are in each row's menu for anyone who cannot swipe.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/selection/selection_controller.dart';
import '../../../l10n/l10n.dart';
import '../../projects/entity_menu.dart';
import '../currency_context.dart';
import '../finance_category_style.dart';
import 'transactions_model.dart';
import 'tx_indicators.dart';

/// Text of the heading of a block.
String blockHeading(
  AppLocalizations l10n,
  TxBlock block,
  TxGroup group,
  Map<String, String> categoryNames,
) {
  DateTime dt(LocalDate d) => DateTime(d.year, d.month, d.day);
  return switch (group) {
    TxGroup.day => l10n.ftxHeadingDay(dt(block.start!)),
    TxGroup.week => l10n.ftxHeadingWeek(dt(block.start!)),
    TxGroup.month => l10n.ftxHeadingMonth(dt(block.start!)),
    TxGroup.category => block.categoryId == null
        ? l10n.ftxHeadingUncategorised
        : categoryNames[block.categoryId] ?? l10n.ftxHeadingUncategorised,
    TxGroup.none => '',
  };
}

sealed class _Entry {
  const _Entry();
}

final class _HeadingEntry extends _Entry {
  const _HeadingEntry(this.block);
  final TxBlock block;
}

final class _RowEntry extends _Entry {
  const _RowEntry(this.item);
  final TxItem item;
}

class TransactionsGroupedList extends StatelessWidget {
  const TransactionsGroupedList({
    super.key,
    this.header,
    required this.blocks,
    required this.group,
    required this.categoryNames,
    required this.selection,
    required this.onOpen,
    required this.onHistory,
    required this.menuFor,
    required this.onSwipeEdit,
    required this.onSwipeVoid,
  });

  /// Scrolls with the rows, above the first one (the controls of a narrow
  /// window).
  final Widget? header;
  final List<TxBlock> blocks;
  final TxGroup group;
  final Map<String, String> categoryNames;
  final SelectionController selection;
  final void Function(TxItem item) onOpen;
  final void Function(TxItem item) onHistory;
  final List<TfMenuEntry> Function(BuildContext context, TxItem item) menuFor;
  final void Function(TxItem item) onSwipeEdit;
  final void Function(TxItem item) onSwipeVoid;

  @override
  Widget build(BuildContext context) {
    final entries = <_Entry>[
      for (final b in blocks) ...[
        if (group != TxGroup.none) _HeadingEntry(b),
        for (final i in b.items) _RowEntry(i),
      ],
    ];
    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) => ListView.builder(
        padding: const EdgeInsets.only(bottom: TfSpacing.s8),
        itemCount: entries.length + (header == null ? 0 : 1),
        itemBuilder: (context, position) {
          if (header != null && position == 0) return header;
          final index = header == null ? position : position - 1;
          final entry = entries[index];
          switch (entry) {
            case _HeadingEntry(:final block):
              return _Heading(
                text: blockHeading(
                  context.l10n,
                  block,
                  group,
                  categoryNames,
                ),
                net: block.net,
              );
            case _RowEntry(:final item):
              return _Tile(
                key: ValueKey('tx-${item.id}'),
                item: item,
                selecting: selection.isActive,
                selected: selection.contains(item.id),
                onToggle: () => selection.toggle(item.id),
                onOpen: () => onOpen(item),
                onHistory: () => onHistory(item),
                menu: menuFor(context, item),
                onSwipeEdit: () => onSwipeEdit(item),
                onSwipeVoid: () => onSwipeVoid(item),
              );
          }
        },
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.text, required this.net});

  final String text;
  final Money net;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TfSpacing.s2,
        TfSpacing.s5,
        TfSpacing.s2,
        TfSpacing.s2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: TfSpacing.s3),
          Flexible(
            child: Semantics(
              label: l10n.ftxHeadingNet(net.format()),
              excludeSemantics: true,
              child: MoneyText(
                net,
                compact: true,
                signed: true,
                style: theme.textTheme.bodyMedium,
                color: c.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.item,
    required this.selecting,
    required this.selected,
    required this.onToggle,
    required this.onOpen,
    required this.onHistory,
    required this.menu,
    required this.onSwipeEdit,
    required this.onSwipeVoid,
  });

  final TxItem item;
  final bool selecting;
  final bool selected;
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final VoidCallback onHistory;
  final List<TfMenuEntry> menu;
  final VoidCallback onSwipeEdit;
  final VoidCallback onSwipeVoid;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final income = item.entry.type == EntryType.income;
    final title = _title(l10n, item);
    final meta = item.categoryName == null
        ? item.accountName
        : l10n.ftxRowMeta(item.accountName, item.categoryName!);
    final narrow = MediaQuery.sizeOf(context).width < 420 ||
        MediaQuery.textScalerOf(context).scale(14) > 21;
    final amount = MoneyText(
      item.signed,
      signed: true,
      style: theme.textTheme.bodyLarge,
      color: income ? c.successText : null,
    );

    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TfSpacing.s2,
        vertical: TfSpacing.s3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (selecting)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: TfSpacing.s3),
              child: Semantics(
                label: l10n.ftxSelectRow(title),
                checked: selected,
                child: ExcludeSemantics(
                  child: Checkbox(
                    value: selected,
                    onChanged: (_) => onToggle(),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding:
                  const EdgeInsetsDirectional.only(end: TfSpacing.s4, top: 2),
              child: ExcludeSemantics(
                child: Icon(
                  financeCategoryIcon(item.categoryIcon),
                  size: 22,
                  color: c.textSecondary,
                ),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (narrow) ...[
                  TfBidiText(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                  amount,
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: TfBidiText(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      const SizedBox(width: TfSpacing.s4),
                      Flexible(child: amount),
                    ],
                  ),
                Text(
                  meta,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                TxIndicators(item: item, onHistory: onHistory),
              ],
            ),
          ),
          if (!selecting)
            EntityMenuButton(
              label: l10n.ftxRowActions(title),
              sheetTitle: title,
              entriesBuilder: () => menu,
            ),
        ],
      ),
    );

    final tile = InkWell(
      onTap: selecting ? onToggle : onOpen,
      onLongPress: onToggle,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: content,
      ),
    );
    if (selecting) return tile;
    return Dismissible(
      key: ValueKey('swipe-${item.id}'),
      background: _SwipeBackground(
        icon: TfIcons.edit,
        label: l10n.ftxMenuEdit,
        alignment: AlignmentDirectional.centerStart,
        color: c.infoSoft,
      ),
      secondaryBackground: _SwipeBackground(
        icon: TfIcons.delete,
        label: l10n.ftxMenuDelete,
        alignment: AlignmentDirectional.centerEnd,
        color: c.dangerSoft,
      ),
      // The row never leaves by itself: the swipe asks (edit form, delete
      // dialog) and the list changes only if the write happens.
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onSwipeEdit();
        } else {
          onSwipeVoid();
        }
        return false;
      },
      child: tile,
    );
  }
}

String _title(AppLocalizations l10n, TxItem item) {
  final d = item.row.description?.trim();
  if (d != null && d.isNotEmpty) return d;
  return item.categoryName ?? l10n.ftxNoDescription;
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.icon,
    required this.label,
    required this.alignment,
    required this.color,
  });

  final IconData icon;
  final String label;
  final AlignmentGeometry alignment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon),
          const SizedBox(width: TfSpacing.s3),
          Text(label),
        ],
      ),
    );
  }
}
