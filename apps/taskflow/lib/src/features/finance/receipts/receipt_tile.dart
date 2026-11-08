/// One receipt in the vault grid: the picture (or a stand-in for a PDF), and the
/// amount, date, category and description of the transaction it belongs to.
///
/// The picture area has a fixed shape, so the grid does not jump while files
/// load. A file whose bytes are missing or damaged says so in that area, with
/// a repair and a remove action: the row exists, the file is gone, and that is
/// a real case now that files live outside the database.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../projects/entity_menu.dart';
import '../../tasks/form/form_labels.dart';
import '../currency_context.dart';
import '../transactions/tx_labels.dart';
import 'receipts_model.dart';
import 'receipts_providers.dart';

/// Width over height of the picture area.
const double receiptAspect = 4 / 3;

class ReceiptTile extends ConsumerWidget {
  const ReceiptTile({
    super.key,
    required this.entry,
    required this.categoryName,
    required this.onOpen,
    required this.onRepair,
    required this.onRemove,
    required this.menu,
  });

  final ReceiptEntry entry;
  final String? categoryName;
  final VoidCallback onOpen;
  final VoidCallback onRepair;
  final VoidCallback onRemove;
  final List<TfMenuEntry> menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final tx = entry.transaction;
    final file = entry.file;
    final money = Money(tx.amountMinor, tx.currency);
    final isExpense = tx.entryType == EntryType.expense.dbValue;
    final title = txTitle(l10n, tx, categoryName);
    final date = dateText(context, tx.date);
    final content = ref.watch(
      receiptContentProvider((
        fileId: file.id,
        preview: canPreview(file.mimeType),
      )),
    );

    Widget picture;
    var openable = false;
    if (content.hasError) {
      picture = _Stand(
        icon: Icons.error_outline,
        text: l10n.frcptTileError,
        actions: [
          TfButton.tertiary(
            label: l10n.finRetry,
            onPressed: () => ref.invalidate(receiptContentProvider),
          ),
        ],
      );
    } else if (content.value == null) {
      picture = TfSkeleton(
        semanticLabel: l10n.commonLoading,
        child: const SizedBox.expand(child: TfSkeletonBlock(height: 120)),
      );
    } else {
      switch (content.value!) {
        case ReceiptMissing():
          picture = _Stand(
            icon: Icons.broken_image_outlined,
            text: l10n.frcptMissing,
            detail: l10n.frcptMissingHelp,
            actions: [
              TfButton.secondary(
                label: l10n.frcptRepair,
                onPressed: onRepair,
              ),
              TfButton.tertiary(
                label: l10n.frcptRemove,
                onPressed: onRemove,
              ),
            ],
          );
        case ReceiptDamaged():
          picture = _Stand(
            icon: Icons.broken_image_outlined,
            text: l10n.frcptDamaged,
            detail: l10n.frcptDamagedHelp,
            actions: [
              TfButton.secondary(
                label: l10n.frcptRepair,
                onPressed: onRepair,
              ),
              TfButton.tertiary(
                label: l10n.frcptRemove,
                onPressed: onRemove,
              ),
            ],
          );
        case ReceiptPresent(:final bytes):
          openable = true;
          picture = bytes == null
              ? _Stand(
                  icon: file.mimeType == 'application/pdf'
                      ? Icons.picture_as_pdf_outlined
                      : Icons.image_outlined,
                  text: file.mimeType == 'application/pdf'
                      ? l10n.frcptPdf
                      : l10n.frcptNoPreview,
                )
              : Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  cacheWidth: 480,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                  errorBuilder: (_, __, ___) => _Stand(
                    icon: Icons.image_not_supported_outlined,
                    text: l10n.frcptNoPreview,
                  ),
                );
      }
    }

    final spoken = l10n.frcptTileSpoken(
      title,
      date,
      (isExpense ? -money : money).format(),
    );
    final size = sizeText(file.sizeBytes);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(TfRadius.lg),
        border: Border.all(color: c.borderDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(TfRadius.lg),
            ),
            child: AspectRatio(
              aspectRatio: receiptAspect,
              child: openable
                  ? Semantics(
                      button: true,
                      label: l10n.frcptOpen(spoken),
                      excludeSemantics: true,
                      child: InkWell(onTap: onOpen, child: picture),
                    )
                  : ColoredBox(color: c.surfaceSubtle, child: picture),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(TfSpacing.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    label: spoken,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MoneyText(
                          isExpense ? -money : money,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                        Text(
                          date,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                        if (categoryName != null)
                          Text(
                            categoryName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        Text(
                          l10n.frcptFileLine(
                            _unitText(l10n, size.value, size.unit),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                EntityMenuButton(
                  label: l10n.frcptTileActions(title),
                  sheetTitle: title,
                  entriesBuilder: () => menu,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A size with its unit, in words the language reads.
String _unitText(AppLocalizations l10n, String value, SizeUnit unit) =>
    switch (unit) {
      SizeUnit.bytes => l10n.frcptSizeBytes(value),
      SizeUnit.kilobytes => l10n.frcptSizeKb(value),
      SizeUnit.megabytes => l10n.frcptSizeMb(value),
      SizeUnit.gigabytes => l10n.frcptSizeGb(value),
    };

/// The size text, for the vault's own storage line.
String receiptSizeText(AppLocalizations l10n, int bytes) {
  final s = sizeText(bytes);
  return _unitText(l10n, s.value, s.unit);
}

/// What fills the picture area when there is no picture.
class _Stand extends StatelessWidget {
  const _Stand({
    required this.icon,
    required this.text,
    this.detail,
    this.actions = const [],
  });

  final IconData icon;
  final String text;
  final String? detail;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(TfSpacing.s3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 28, color: c.textSecondary),
                const SizedBox(height: TfSpacing.s1),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge,
                ),
                if (detail != null)
                  Text(
                    detail!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                if (actions.isNotEmpty)
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: TfSpacing.s2,
                    children: actions,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
