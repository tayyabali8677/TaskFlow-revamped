/// Runs one export (P7-T38): build in memory with progress, then one save.
///
/// **Never a partial file.** The exporter returns bytes; only a finished,
/// non-empty build reaches the save dialog, and the save is a single call. A
/// cancel or a failure while building has written nothing, because nothing
/// was opened yet. A cancel is a flag the exporter polls between units of
/// work; once the save dialog is open there is no cancel (the person has the
/// dialog's own Cancel).
library;

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/data_busy.dart';
import '../../../di/data_providers.dart' show preferenceStoreProvider;
import '../../../di/export_providers.dart';
import '../../../di/providers.dart' show clockProvider;
import '../data_backup/file_gateway.dart';

/// Device preference holding the ISO time of the last saved export.
const exportLastKey = 'export.last_at';

/// When this device last saved an export; null if never.
final lastExportProvider = FutureProvider<DateTime?>((ref) async {
  try {
    final prefs = await ref.watch(preferenceStoreProvider.future);
    final text = await prefs.get(exportLastKey);
    return text == null ? null : DateTime.tryParse(text)?.toLocal();
  } on Object {
    return null; // a missing date must never block an export
  }
});

/// What the person chose beside the export they ran.
final class ExportChoices {
  const ExportChoices({this.includeDeleted = false, this.csvUtf8Bom = false});

  final bool includeDeleted;
  final bool csvUtf8Bom;

  ExportChoices copyWith({bool? includeDeleted, bool? csvUtf8Bom}) =>
      ExportChoices(
        includeDeleted: includeDeleted ?? this.includeDeleted,
        csvUtf8Bom: csvUtf8Bom ?? this.csvUtf8Bom,
      );
}

class ExportChoicesNotifier extends Notifier<ExportChoices> {
  @override
  ExportChoices build() => const ExportChoices();

  void setIncludeDeleted(bool v) => state = state.copyWith(includeDeleted: v);
  void setCsvUtf8Bom(bool v) => state = state.copyWith(csvUtf8Bom: v);
}

final exportChoicesProvider =
    NotifierProvider<ExportChoicesNotifier, ExportChoices>(
  ExportChoicesNotifier.new,
);

/// A result to show. Data, not text: the widget localises it.
sealed class ExportNotice {
  const ExportNotice();
}

final class ExportSaved extends ExportNotice {
  const ExportSaved({
    required this.fileName,
    required this.count,
    this.warnings = const [],
  });
  final String fileName;
  final int count;

  /// Codes from the artifact, such as `script-arabic`; the widget maps them
  /// to words.
  final List<String> warnings;
}

/// The text was put on the clipboard instead of in a file.
final class ExportCopiedNotice extends ExportNotice {
  const ExportCopiedNotice();
}

/// The person stopped it. Nothing was written.
final class ExportCancelledNotice extends ExportNotice {
  const ExportCancelledNotice();
}

/// There was nothing to export, so no file was offered.
final class ExportNothingNotice extends ExportNotice {
  const ExportNothingNotice();
}

/// It failed. Nothing was written.
final class ExportFailedNotice extends ExportNotice {
  const ExportFailedNotice();
}

enum ExportStage { building, saving }

final class ExportRunState {
  const ExportRunState({
    this.runningId,
    this.stage,
    this.progress,
    this.notice,
  });

  /// The exporter running now, or null.
  final String? runningId;
  final ExportStage? stage;
  final ExportProgress? progress;
  final ExportNotice? notice;

  bool get isRunning => runningId != null;

  /// Cancel is offered while building only.
  bool get canCancel => stage == ExportStage.building;
}

class ExportController extends Notifier<ExportRunState> {
  ExportCancellation? _cancellation;

  @override
  ExportRunState build() => const ExportRunState();

  /// Stops a build at its next boundary. Nothing is saved. No effect once the
  /// save dialog is open.
  void cancel() {
    if (state.canCancel) _cancellation?.cancel();
  }

  void clearNotice() {
    if (!state.isRunning) state = const ExportRunState();
  }

  /// Builds exporter [id] and offers the file. [dueLabel] is the word for
  /// "Due" written into calendar events.
  ///
  /// [printLabels] are the words of the print outputs. The statement outputs
  /// (S-68) take the account and month to print and their words. With [copy] the text
  /// of a text output goes to the clipboard instead of a file.
  Future<void> run(
    String id, {
    required String dialogTitle,
    required String dueLabel,
    PrintLabels? printLabels,
    String? statementAccountId,
    LocalMonth? statementMonth,
    StatementLabels? statementLabels,
    bool statementAsRecorded = false,
    Map<String, int>? statementRecordedAt,
    int Function(LocalMonth month)? statementMonthEnd,
    Currency? trendCurrency,
    FinanceTrendPeriod? trendPeriod,
    LocalMonth? trendCompareMonth,
    bool copy = false,
  }) async {
    final busy = ref.read(dataBusyProvider.notifier);
    if (state.isRunning || !busy.tryBegin(DataOperation.exporting)) return;
    final cancellation = _cancellation = ExportCancellation();
    state = ExportRunState(runningId: id, stage: ExportStage.building);
    ExportNotice? notice;
    try {
      final registry = await ref.read(exporterRegistryProvider.future);
      final spec = registry[id];
      if (spec == null) throw StateError('unknown exporter $id');
      final choices = ref.read(exportChoicesProvider);
      final clock = ref.read(clockProvider);
      final artifact = await spec.build(
        ExportContext(
          now: clock(),
          cancellation: cancellation,
          options: ExportOptions(
            includeDeleted: choices.includeDeleted,
            csvUtf8Bom: choices.csvUtf8Bom,
            dueLabel: dueLabel,
            printLabels: printLabels,
            statementAccountId: statementAccountId,
            statementMonth: statementMonth,
            statementLabels: statementLabels,
            statementAsRecorded: statementAsRecorded,
            statementRecordedAt: statementRecordedAt,
            statementMonthEnd: statementMonthEnd,
            trendCurrency: trendCurrency,
            trendPeriod: trendPeriod,
            trendCompareMonth: trendCompareMonth,
          ),
          onProgress: (p) {
            if (state.runningId == id) {
              state = ExportRunState(
                runningId: id,
                stage: ExportStage.building,
                progress: p,
              );
            }
          },
        ),
      );
      cancellation.throwIfCancelled();
      if (artifact.isEmpty) {
        notice = const ExportNothingNotice();
      } else if (copy) {
        await Clipboard.setData(
          ClipboardData(text: utf8.decode(artifact.bytes)),
        );
        notice = const ExportCopiedNotice();
      } else {
        state = ExportRunState(runningId: id, stage: ExportStage.saving);
        final saved = await ref.read(fileGatewayProvider).saveFile(
              dialogTitle: dialogTitle,
              fileName: artifact.fileName,
              bytes: artifact.bytes,
              mimeType: artifact.mimeType,
            );
        // Closing the save dialog is not a failure and not news.
        if (saved) {
          notice = ExportSaved(
            fileName: artifact.fileName,
            count: artifact.recordCount,
            warnings: artifact.warnings,
          );
          await _remember(clock());
        }
      }
    } on ExportCancelled {
      notice = const ExportCancelledNotice();
    } on Object {
      notice = const ExportFailedNotice();
    } finally {
      busy.end(DataOperation.exporting);
      _cancellation = null;
    }
    state = ExportRunState(notice: notice);
  }

  Future<void> _remember(DateTime at) async {
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      await prefs.set(exportLastKey, at.toUtc().toIso8601String());
      ref.invalidate(lastExportProvider);
    } on Object {
      // The date is a courtesy; the file is already saved.
    }
  }
}

final exportControllerProvider =
    NotifierProvider<ExportController, ExportRunState>(ExportController.new);
