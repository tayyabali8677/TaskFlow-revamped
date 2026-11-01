/// Export for the old app (P1-T23): builds the merge-safe `AppData` file and
/// hands it to the save dialog.
///
/// Read-only for the database. The file is built entirely in memory and only
/// then offered to the save dialog, so cancelling or failing leaves no partial
/// file behind.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_import/tf_import.dart';

import '../../../di/data_busy.dart';
import '../../../di/providers.dart' show clockProvider, databaseProvider;
import 'file_gateway.dart';

enum LegacyExportKind { saved, failed }

/// A result to show. Data, not text: the widget localises it.
final class LegacyExportNotice {
  const LegacyExportNotice.saved(this.report) : kind = LegacyExportKind.saved;
  const LegacyExportNotice.failed()
      : kind = LegacyExportKind.failed,
        report = null;

  final LegacyExportKind kind;
  final LegacyExportReport? report;

  bool get isError => kind == LegacyExportKind.failed;
}

final class LegacyExportState {
  const LegacyExportState({this.busy = false, this.notice});

  final bool busy;
  final LegacyExportNotice? notice;
}

class LegacyExportController extends Notifier<LegacyExportState> {
  @override
  LegacyExportState build() => const LegacyExportState();

  /// Builds and saves the export. [compressed] writes `.taskflow.gz`.
  Future<void> export({
    required bool compressed,
    required String dialogTitle,
  }) async {
    final busy = ref.read(dataBusyProvider.notifier);
    if (state.busy || !busy.tryBegin(DataOperation.exporting)) return;
    state = const LegacyExportState(busy: true);
    LegacyExportNotice? notice;
    try {
      final db = await ref.read(databaseProvider.future);
      final clock = ref.read(clockProvider);
      final export = await LegacyExporter(db, clock: clock).build();
      final saved = await ref.read(fileGatewayProvider).saveFile(
            dialogTitle: dialogTitle,
            fileName: compressed ? export.gzipFileName : export.fileName,
            bytes: compressed ? export.toGzipBytes() : export.toJsonBytes(),
            mimeType: compressed ? 'application/gzip' : 'application/json',
          );
      // Cancelling the dialog is not a failure and not news.
      if (saved) notice = LegacyExportNotice.saved(export.report);
    } on Object {
      notice = const LegacyExportNotice.failed();
    } finally {
      busy.end(DataOperation.exporting);
    }
    state = LegacyExportState(notice: notice);
  }

  void clearNotice() => state = const LegacyExportState();
}

final legacyExportControllerProvider =
    NotifierProvider<LegacyExportController, LegacyExportState>(
  LegacyExportController.new,
);
