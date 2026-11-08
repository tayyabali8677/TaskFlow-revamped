/// What the receipt vault does with files, in one place.
///
/// Files come in from the file picker only (no camera dependency) and are
/// copied into app storage by the receipt repository; nothing here shows a
/// path. A photo or PDF over 10 MB is refused with a plain message before
/// anything is stored. Removing detaches the receipt from its transaction (the
/// file stays until cleanup, so Undo can attach it again). Repair puts the
/// right bytes back and accepts only the original file (its hash is checked).
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/undo/undo_service.dart';
import '../../../core/errors/error_reporter.dart';
import '../../../di/finance_providers.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/undo_toaster.dart';
import '../../settings/data_backup/file_gateway.dart' as gateway;
import '../common/record_dialogs.dart';
import '../transactions/tx_labels.dart';
import 'receipt_zip.dart';
import 'receipts_model.dart';
import 'receipts_providers.dart';
import 'transaction_chooser.dart';

class ReceiptActions {
  ReceiptActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  /// True while an export is being built, so the button can say so.
  final ValueNotifier<bool> exporting = ValueNotifier<bool>(false);

  void _toast(String message, {TfToastKind kind = TfToastKind.info}) {
    if (!context.mounted) return;
    TfOverlayScope.maybeOf(context)?.showToast(
      TfToastData(
        message: message,
        dismissLabel: context.l10n.commonDismiss,
        kind: kind,
      ),
    );
  }

  /// Picks a photo or PDF. Null when cancelled or refused (the refusal is
  /// said).
  Future<gateway.PickedFile?> _pick(String dialogTitle) async {
    final l10n = context.l10n;
    try {
      final file = await ref.read(gateway.fileGatewayProvider).pickFile(
            dialogTitle: dialogTitle,
            maxBytes: receiptMaxBytes,
          );
      if (file == null) return null;
      if (receiptMimeOf(file.name) == null) {
        _toast(l10n.frcptWrongType, kind: TfToastKind.error);
        return null;
      }
      return file;
    } on gateway.FileTooLargeException {
      _toast(l10n.frcptTooLarge, kind: TfToastKind.error);
      return null;
    } on Object catch (error, stack) {
      ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'receipt.pick');
      _toast(l10n.errorWriteFailed, kind: TfToastKind.error);
      return null;
    }
  }

  /// Adds a receipt: a file, then the transaction it belongs to.
  Future<void> add() async {
    final l10n = context.l10n;
    final file = await _pick(l10n.frcptAddPickTitle);
    if (file == null || !context.mounted) return;
    final tx = await chooseTransaction(context);
    if (tx == null || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    try {
      final repo = await ref.read(receiptRepositoryProvider.future);
      final link = await repo.attach(
        tx.id,
        bytes: file.bytes,
        mimeType: receiptMimeOf(file.name)!,
      );
      toaster.show(
        message: l10n.frcptToastAdded,
        debugLabel: 'receipt.add',
        undo: UndoGuard.ifUnchanged(
          // Only while the link is the one this action wrote.
          stillMatches: () async => (await repo.receiptsOf(link.transactionId))
              .any((e) => e.link.id == link.id && e.link.hlc == link.hlc),
          undo: () async {
            try {
              await repo.detach(link.transactionId, link.fileId);
            } on LedgerRuleViolation {
              throw const UndoRefused();
            }
          },
        ),
      );
    } on FileTooLargeException {
      _toast(l10n.frcptTooLarge, kind: TfToastKind.error);
    } on LedgerRuleViolation catch (e) {
      // The transaction was voided or corrected while the dialog was open.
      _toast(
        e.rule == LedgerRule.notCurrent ||
                e.rule == LedgerRule.voided ||
                e.rule == LedgerRule.superseded
            ? l10n.frcptTransactionChanged
            : l10n.errorWriteFailed,
        kind: TfToastKind.error,
      );
    } on Object catch (error, stack) {
      ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'receipt.add');
      _toast(l10n.errorWriteFailed, kind: TfToastKind.error);
    }
  }

  /// Puts the right bytes back for a missing or damaged file.
  Future<void> repair(ReceiptEntry entry) async {
    final l10n = context.l10n;
    final file = await _pick(l10n.frcptRepairPickTitle);
    if (file == null || !context.mounted) return;
    try {
      final files = await ref.read(fileRepositoryProvider.future);
      final status = await files.repair(entry.file.id, file.bytes);
      ref.invalidate(receiptContentProvider);
      _toast(
        status == FileStatus.ok
            ? l10n.frcptToastRepaired
            : l10n.frcptRepairFailed,
        kind: status == FileStatus.ok ? TfToastKind.info : TfToastKind.error,
      );
    } on FileHashMismatch {
      _toast(l10n.frcptRepairWrongFile, kind: TfToastKind.error);
    } on FileTooLargeException {
      _toast(l10n.frcptTooLarge, kind: TfToastKind.error);
    } on Object catch (error, stack) {
      ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'receipt.repair');
      _toast(l10n.errorWriteFailed, kind: TfToastKind.error);
    }
  }

  /// Detaches the receipt from its transaction, after saying what that does.
  Future<void> remove(ReceiptEntry entry, String title) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l10n.frcptRemoveTitle,
      message: l10n.frcptRemoveBody(title),
      confirmLabel: l10n.frcptRemoveConfirm,
      cancelLabel: l10n.frcptCancel,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final toaster = UndoToaster(context, ref);
    try {
      final repo = await ref.read(receiptRepositoryProvider.future);
      final txId = entry.link.transactionId;
      final fileId = entry.link.fileId;
      await repo.detach(txId, fileId);
      toaster.show(
        message: l10n.frcptToastRemoved,
        debugLabel: 'receipt.remove',
        undo: UndoGuard.ifUnchanged(
          // Only while the receipt is still detached.
          stillMatches: () async => !(await repo.receiptsOf(txId))
              .any((e) => e.link.fileId == fileId),
          undo: () async {
            try {
              await repo.attachExisting(txId, fileId);
            } on LedgerRuleViolation {
              throw const UndoRefused();
            }
          },
        ),
      );
    } on Object catch (error, stack) {
      ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'receipt.remove');
      _toast(l10n.errorWriteFailed, kind: TfToastKind.error);
    }
  }

  /// Saves one receipt's file where the person chooses.
  Future<void> saveCopy(ReceiptEntry entry) async {
    final l10n = context.l10n;
    try {
      final files = await ref.read(fileRepositoryProvider.future);
      final bytes = await files.read(entry.file.id);
      if (bytes == null) {
        _toast(l10n.frcptMissing, kind: TfToastKind.error);
        return;
      }
      final tx = entry.transaction;
      final name = '${exportStem(tx.date, tx.description)}.'
          '${extensionOf(entry.file.mimeType)}';
      final saved = await ref.read(gateway.fileGatewayProvider).saveFile(
            dialogTitle: l10n.frcptSaveCopy,
            fileName: name,
            bytes: bytes,
            mimeType: entry.file.mimeType,
          );
      if (saved) _toast(l10n.frcptToastCopied);
    } on CorruptFileException {
      _toast(l10n.frcptDamaged, kind: TfToastKind.error);
    } on Object catch (error, stack) {
      ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'receipt.copy');
      _toast(l10n.errorWriteFailed, kind: TfToastKind.error);
    }
  }

  /// Exports every receipt (not only the filtered ones) as one zip, files named
  /// by transaction date and description. Receipts whose file is missing or
  /// damaged are left out and counted.
  Future<void> exportAll() async {
    if (exporting.value) return;
    final l10n = context.l10n;
    exporting.value = true;
    try {
      final files = await ref.read(fileRepositoryProvider.future);
      final repo = await ref.read(receiptRepositoryProvider.future);
      final totals = await files.totals();
      if (totals.bytes > receiptExportMaxBytes) {
        _toast(l10n.frcptExportTooBig, kind: TfToastKind.error);
        return;
      }
      final entries = await repo.list();
      if (entries.isEmpty) {
        _toast(l10n.frcptExportNone, kind: TfToastKind.error);
        return;
      }
      var wanted = 0;
      for (final e in entries) {
        wanted += e.file.sizeBytes;
      }
      if (!exportFits(count: entries.length, totalBytes: wanted)) {
        _toast(l10n.frcptExportTooBig, kind: TfToastKind.error);
        return;
      }
      final stems = <String>[];
      final bodies = <Uint8List>[];
      final extensions = <String>[];
      var skipped = 0;
      for (final e in entries) {
        Uint8List? bytes;
        try {
          bytes = await files.read(e.file.id);
        } on CorruptFileException {
          bytes = null;
        }
        if (bytes == null) {
          skipped++;
          continue;
        }
        stems.add(exportStem(e.transaction.date, e.transaction.description));
        extensions.add(extensionOf(e.file.mimeType));
        bodies.add(bytes);
      }
      if (bodies.isEmpty) {
        _toast(l10n.frcptExportNone, kind: TfToastKind.error);
        return;
      }
      final names = uniqueNames([
        for (var i = 0; i < stems.length; i++) '${stems[i]}.${extensions[i]}',
      ]);
      final today = ref.read(todayProvider);
      final zip = writeZip(
        [
          for (var i = 0; i < names.length; i++) ZipEntry(names[i], bodies[i]),
        ],
        year: today.year,
        month: today.month,
        day: today.day,
      );
      final saved = await ref.read(gateway.fileGatewayProvider).saveFile(
            dialogTitle: l10n.frcptExport,
            fileName: l10n.frcptExportFileName(
              DateTime(today.year, today.month, today.day),
            ),
            bytes: zip,
            mimeType: 'application/zip',
          );
      if (!saved) return;
      _toast(
        skipped == 0
            ? l10n.frcptToastExported(names.length)
            : l10n.frcptToastExportedSkipped(names.length, skipped),
      );
    } on Object catch (error, stack) {
      ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'receipt.export');
      _toast(l10n.errorWriteFailed, kind: TfToastKind.error);
    } finally {
      exporting.value = false;
    }
  }

  void dispose() => exporting.dispose();
}

/// The title of a receipt's transaction for dialogs.
String receiptTransactionTitle(
  AppLocalizations l10n,
  ReceiptEntry entry,
  Map<String, String> categories,
) =>
    txTitle(l10n, entry.transaction, categories[entry.transaction.categoryId]);
