/// The receipt vault (S-67): every receipt picture or PDF attached to a
/// transaction, with that transaction's amount, date, category and
/// description.
///
/// Files live in app storage and the person never browses to them: Add copies
/// a chosen file in, and Export is the way out, so it is prominent. A receipt
/// whose file is missing or damaged says so on its tile, with Repair and
/// Remove. The filters, the search and the storage total apply to the
/// receipts, not to money, so nothing here can show a false zero.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../tasks/form/form_labels.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import 'receipt_actions.dart';
import 'receipt_tile.dart';
import 'receipt_viewer.dart';
import 'receipts_model.dart';
import 'receipts_providers.dart';

/// Narrowest a tile is allowed to be before the grid drops a column.
const double receiptTileMinWidth = 220;

class ReceiptVaultScreen extends ConsumerStatefulWidget {
  const ReceiptVaultScreen({super.key});

  @override
  ConsumerState<ReceiptVaultScreen> createState() => _ReceiptVaultScreenState();
}

class _ReceiptVaultScreenState extends ConsumerState<ReceiptVaultScreen> {
  late final ReceiptActions _actions = ReceiptActions(context, ref);
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    _actions.dispose();
    super.dispose();
  }

  List<TfMenuEntry> _menu(
    BuildContext context,
    List<ReceiptEntry> all,
    ReceiptEntry entry,
    String title,
  ) {
    final l10n = context.l10n;
    return [
      TfMenuItem(
        label: l10n.frcptMenuOpen,
        icon: Icons.open_in_full,
        onSelected: () => _open(all, entry),
      ),
      TfMenuItem(
        label: l10n.frcptSaveCopy,
        icon: Icons.download_outlined,
        onSelected: () => _actions.saveCopy(entry),
      ),
      TfMenuItem(
        label: l10n.frcptRepair,
        icon: Icons.build_outlined,
        onSelected: () => _actions.repair(entry),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.frcptRemove,
        icon: TfIcons.delete,
        destructive: true,
        onSelected: () => _actions.remove(entry, title),
      ),
    ];
  }

  void _open(List<ReceiptEntry> all, ReceiptEntry entry) {
    final categories = {
      for (final c in ref.read(financeCategoriesProvider).value ??
          const <FinanceCategoryRow>[])
        c.id: c.name,
    };
    showReceiptViewer(
      context,
      entries: all,
      index: all.indexWhere((e) => e.link.id == entry.link.id),
      titleOf: (e) => receiptTransactionTitle(context.l10n, e, categories),
      onSaveCopy: _actions.saveCopy,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final entries = ref.watch(receiptEntriesProvider);
    final totals = ref.watch(receiptTotalsProvider);
    final filter = ref.watch(receiptFilterProvider);
    final categories = ref.watch(financeCategoriesProvider).value ?? const [];
    final names = {for (final cat in categories) cat.id: cat.name};
    final today = ref.read(todayProvider);

    void setFilter(ReceiptFilter f) =>
        ref.read(receiptFilterProvider.notifier).set(f);

    return FinanceScaffold(
      section: FinanceSection.receipts,
      actions: [
        TfButton.primary(label: l10n.frcptAdd, onPressed: _actions.add),
        ValueListenableBuilder<bool>(
          valueListenable: _actions.exporting,
          builder: (context, busy, _) => TfButton.secondary(
            label: busy ? l10n.frcptExporting : l10n.frcptExport,
            disabledReason: busy ? l10n.frcptExportingReason : null,
            onPressed: busy ? null : _actions.exportAll,
          ),
        ),
      ],
      body: LayoutBuilder(
          builder: (context, box) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The storage line and the filters scroll together when
                  // large text leaves the receipts little room.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: box.maxHeight * 0.5),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Storage used: the files, not money.
                          totals.when(
                            skipLoadingOnReload: true,
                            loading: () => const SizedBox(height: 20),
                            error: (_, __) => Text(
                              l10n.frcptStorageError,
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: c.dangerText),
                            ),
                            data: (t) => Text(
                              l10n.frcptStorage(
                                  t.count, receiptSizeText(l10n, t.bytes)),
                              key: const ValueKey('receipt-storage'),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: TfSpacing.s3),
                          Wrap(
                            spacing: TfSpacing.s4,
                            runSpacing: TfSpacing.s3,
                            crossAxisAlignment: WrapCrossAlignment.end,
                            children: [
                              SizedBox(
                                width: 260,
                                child: TfSearchField(
                                  controller: _search,
                                  semanticLabel: l10n.frcptSearch,
                                  hintText: l10n.frcptSearch,
                                  clearLabel: l10n.frcptSearchClear,
                                  onChanged: (v) =>
                                      setFilter(filter.withText(v)),
                                  onCleared: () =>
                                      setFilter(filter.withText('')),
                                ),
                              ),
                              SizedBox(
                                width: 200,
                                child: TfSelect<String>(
                                  options: [
                                    TfSelectOption(
                                        value: '',
                                        label: l10n.frcptAllCategories),
                                    for (final cat in categories)
                                      TfSelectOption(
                                          value: cat.id, label: cat.name),
                                  ],
                                  value: filter.categoryId ?? '',
                                  semanticLabel: l10n.frcptFilterCategory,
                                  sheetTitle: l10n.frcptFilterCategory,
                                  emptyMessage: l10n.frcptAllCategories,
                                  reserveErrorSpace: false,
                                  onChanged: (id) => setFilter(filter
                                      .withCategory(id.isEmpty ? null : id)),
                                ),
                              ),
                              SizedBox(
                                width: 180,
                                child: TfDateField(
                                  value: toTfDate(filter.from),
                                  displayText: filter.from == null
                                      ? null
                                      : dateText(context, filter.from!),
                                  hintText: l10n.frcptFilterFrom,
                                  semanticLabel: l10n.frcptFilterFrom,
                                  labels: datePickerLabels(context),
                                  today: tfToday(today),
                                  reserveErrorSpace: false,
                                  onChanged: (d) =>
                                      setFilter(filter.withFrom(fromTfDate(d))),
                                ),
                              ),
                              SizedBox(
                                width: 180,
                                child: TfDateField(
                                  value: toTfDate(filter.to),
                                  displayText: filter.to == null
                                      ? null
                                      : dateText(context, filter.to!),
                                  hintText: l10n.frcptFilterTo,
                                  semanticLabel: l10n.frcptFilterTo,
                                  labels: datePickerLabels(context),
                                  today: tfToday(today),
                                  reserveErrorSpace: false,
                                  onChanged: (d) =>
                                      setFilter(filter.withTo(fromTfDate(d))),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s4),
                  Expanded(
                    child: entries.when(
                      skipLoadingOnReload: true,
                      loading: () => const _GridSkeleton(),
                      error: (error, _) => TfErrorState.component(
                        title: l10n.frcptLoadErrorTitle,
                        message: l10n.frcptLoadError,
                        retryLabel: l10n.finRetry,
                        onRetry: () => ref.invalidate(receiptEntriesProvider),
                      ),
                      data: (all) {
                        if (all.isEmpty) {
                          return Center(
                            child: filter.isActive
                                ? TfEmptyState.noResults(
                                    title: l10n.frcptNoMatchTitle,
                                    message: l10n.frcptNoMatchBody,
                                    clearLabel: l10n.frcptFilterClear,
                                    onClear: () {
                                      _search.clear();
                                      setFilter(const ReceiptFilter());
                                    },
                                  )
                                : TfEmptyState.firstUse(
                                    title: l10n.frcptEmptyTitle,
                                    message: l10n.frcptEmptyBody,
                                    actionLabel: l10n.frcptAdd,
                                    onAction: _actions.add,
                                  ),
                          );
                        }
                        return _Grid(
                          entries: all,
                          names: names,
                          onOpen: (e) => _open(all, e),
                          onRepair: _actions.repair,
                          onRemove: (e, title) => _actions.remove(e, title),
                          menuFor: (e, title) => _menu(context, all, e, title),
                          titleFor: (e) =>
                              receiptTransactionTitle(context.l10n, e, names),
                        );
                      },
                    ),
                  ),
                ],
              )),
    );
  }
}

/// The tiles, as many per row as fit, each a fixed-shape card.
class _Grid extends StatelessWidget {
  const _Grid({
    required this.entries,
    required this.names,
    required this.onOpen,
    required this.onRepair,
    required this.onRemove,
    required this.menuFor,
    required this.titleFor,
  });

  final List<ReceiptEntry> entries;
  final Map<String, String> names;
  final void Function(ReceiptEntry) onOpen;
  final void Function(ReceiptEntry) onRepair;
  final void Function(ReceiptEntry, String title) onRemove;
  final List<TfMenuEntry> Function(ReceiptEntry, String title) menuFor;
  final String Function(ReceiptEntry) titleFor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          const gap = TfSpacing.s4;
          final columns =
              ((constraints.maxWidth + gap) ~/ (receiptTileMinWidth + gap))
                  .clamp(1, 6);
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return ListView(
            padding: const EdgeInsets.only(bottom: TfSpacing.s8),
            children: [
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final e in entries)
                    SizedBox(
                      width: width,
                      child: ReceiptTile(
                        key: ValueKey('receipt-${e.link.id}'),
                        entry: e,
                        categoryName: names[e.transaction.categoryId],
                        onOpen: () => onOpen(e),
                        onRepair: () => onRepair(e),
                        onRemove: () => onRemove(e, titleFor(e)),
                        menu: menuFor(e, titleFor(e)),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      );
}

/// Placeholders with the shape of a tile, so the grid does not jump when the
/// receipts arrive.
class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          const gap = TfSpacing.s4;
          final columns =
              ((constraints.maxWidth + gap) ~/ (receiptTileMinWidth + gap))
                  .clamp(1, 6);
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: TfSkeleton(
              semanticLabel: context.l10n.commonLoading,
              child: Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < columns; i++)
                    SizedBox(
                      width: width,
                      child: const AspectRatio(
                        aspectRatio: receiptAspect,
                        child: TfSkeletonBlock(height: 120),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
}
