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
import '../../../di/data_providers.dart' show preferenceStoreProvider;
import '../../../di/providers.dart' show clockProvider, databaseProvider;
import 'file_gateway.dart';

/// Device preference holding the ISO time of the last saved export.
const legacyExportLastKey = 'legacy_export.last_at';

/// When this device last saved an export for the old app; null if never.
final lastLegacyExportProvider = FutureProvider<DateTime?>((ref) async {
  try {
    final prefs = await ref.watch(preferenceStoreProvider.future);
    final text = await prefs.get(legacyExportLastKey);
    return text == null ? null : DateTime.tryParse(text)?.toLocal();
  } on Object {
    return null; // a missing date must never block an export
  }
});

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

  /// True while the file is being built or saved.
  final bool busy;
  final LegacyExportNotice? notice;
}

class LegacyExportController extends Notifier<LegacyExportState> {
  bool _cancelled = false;

  @override
  LegacyExportState build() => const LegacyExportState();

  /// Stops an export in progress: whatever was built is thrown away and
  /// nothing is saved.
  void cancel() => _cancelled = true;

  /// Builds and saves the export. [compressed] writes `.taskflow.gz`.
  Future<void> export({
    required bool compressed,
    required String dialogTitle,
  }) async {
    final busy = ref.read(dataBusyProvider.notifier);
    if (state.busy || !busy.tryBegin(DataOperation.exporting)) return;
    _cancelled = false;
    state = const LegacyExportState(busy: true);
    LegacyExportNotice? notice;
    try {
      final db = await ref.read(databaseProvider.future);
      final clock = ref.read(clockProvider);
      final export = await LegacyExporter(db, clock: clock).build();
      if (_cancelled) throw const _Cancelled();
      final saved = await ref.read(fileGatewayProvider).saveFile(
            dialogTitle: dialogTitle,
            fileName: compressed ? export.gzipFileName : export.fileName,
            bytes: compressed ? export.toGzipBytes() : export.toJsonBytes(),
            mimeType: compressed ? 'application/gzip' : 'application/json',
          );
      // Cancelling the dialog is not a failure and not news.
      if (saved) {
        notice = LegacyExportNotice.saved(export.report);
        await _rememberExport(clock());
      }
    } on _Cancelled {
      notice = null;
    } on Object {
      notice = const LegacyExportNotice.failed();
    } finally {
      busy.end(DataOperation.exporting);
    }
    state = LegacyExportState(notice: notice);
  }

  Future<void> _rememberExport(DateTime at) async {
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      await prefs.set(legacyExportLastKey, at.toUtc().toIso8601String());
      ref.invalidate(lastLegacyExportProvider);
    } on Object {
      // The date is a courtesy; the file is already saved.
    }
  }

  void clearNotice() => state = const LegacyExportState();
}

final class _Cancelled implements Exception {
  const _Cancelled();
}

final legacyExportControllerProvider =
    NotifierProvider<LegacyExportController, LegacyExportState>(
  LegacyExportController.new,
);
