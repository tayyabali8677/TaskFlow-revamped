/// The import flow as a state machine: pick, check, review, run, report.
///
/// ```text
/// idle -> reading -> planning -> review -> running -> finished
///           |           |                     |-> blocked -> running (override)
///           v           v
///        fileError    idle (cancelled)
/// ```
///
/// Nothing is written until the owner confirms from [ImportReview]; a blocked
/// reconciliation writes nothing either, and committing past it takes a second,
/// separate confirmation ([ImportController.runWithOverride]).
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_import/tf_import.dart';

import '../../../di/data_busy.dart';
import 'file_gateway.dart';
import 'import_engine.dart';

/// Everything the flow knows about the chosen file.
final class ImportSession {
  const ImportSession({
    required this.fileName,
    required this.bytes,
    required this.source,
    required this.preflight,
    required this.accountNames,
  });

  final String fileName;
  final Uint8List bytes;
  final LegacySource source;
  final ImportPreflight preflight;

  /// Legacy account id to name, so the reconciliation can say "Savings"
  /// rather than a UUID.
  final Map<String, String> accountNames;
}

sealed class ImportState {
  const ImportState();
}

final class ImportIdle extends ImportState {
  const ImportIdle();
}

/// Reading and decoding the chosen file.
final class ImportReading extends ImportState {
  const ImportReading();
}

/// The file was rejected before any write, with a specific reason.
final class ImportFileError extends ImportState {
  const ImportFileError(this.kind);

  /// Null for an unexpected failure that has no specific kind.
  final LegacyFormatKind? kind;
}

/// The dry run, with live progress.
final class ImportPlanning extends ImportState {
  const ImportPlanning(this.session, this.progress);

  final ImportSession session;
  final ImportProgress? progress;
}

/// The dry run's answer, waiting for the owner.
final class ImportReview extends ImportState {
  const ImportReview(this.session, this.plan);

  final ImportSession session;
  final ImportPlan plan;

  /// Nothing would be written: the file is already fully in TaskFlow (or every
  /// differing record was deliberately left alone).
  bool get nothingToWrite => !plan.writesAnything;

  /// Every planned row is already imported and unchanged.
  bool get allUnchanged =>
      plan.actions.every((a) => a.action == PlanAction.unchanged);
}

final class ImportRunning extends ImportState {
  const ImportRunning(this.session, this.progress, {this.override = false});

  final ImportSession session;
  final ImportProgress? progress;
  final bool override;
}

/// Reconciliation found a balance that does not match; nothing was saved.
///
/// Reached from the dry run (before the owner has confirmed anything) and,
/// as defence in depth, from a run that finds it late.
final class ImportBlocked extends ImportState {
  const ImportBlocked(this.session, this.finance);

  final ImportSession session;
  final FinanceReport finance;
}

/// The run could not even start (the importer itself failed to open). Nothing
/// was written.
final class ImportRunFailed extends ImportState {
  const ImportRunFailed(this.session);

  final ImportSession session;
}

/// Completed, failed or cancelled: the report screen.
final class ImportFinished extends ImportState {
  const ImportFinished(this.session, this.report);

  final ImportSession session;
  final ImportReport report;
}

final class ImportController extends Notifier<ImportState> {
  CancelToken? _token;

  @override
  ImportState build() => const ImportIdle();

  /// Opens the picker and, when a file is chosen, checks it and runs the dry
  /// run. Cancelling the picker changes nothing.
  Future<void> chooseFile({required String dialogTitle}) async {
    if (!_canStart || ref.read(dataBusyProvider) != null) return;
    final PickedFile? picked;
    try {
      picked = await ref
          .read(fileGatewayProvider)
          .pickFile(dialogTitle: dialogTitle, maxBytes: maxImportFileBytes);
    } on FileTooLargeException {
      state = const ImportFileError(LegacyFormatKind.tooLarge);
      return;
    } on Object {
      state = const ImportFileError(null);
      return;
    }
    if (picked == null) return;
    await openBytes(picked.name, picked.bytes);
  }

  bool get _canStart => switch (state) {
        ImportIdle() || ImportFileError() || ImportFinished() => true,
        _ => false,
      };

  /// Checks [bytes] and runs the dry run. Public so tests (and a future
  /// drag-and-drop) can enter the flow without a dialog.
  Future<void> openBytes(String fileName, Uint8List bytes) async {
    final busy = ref.read(dataBusyProvider.notifier);
    if (!busy.tryBegin(DataOperation.importing)) return;
    try {
      await _open(fileName, bytes);
    } finally {
      busy.end(DataOperation.importing);
    }
  }

  Future<void> _open(String fileName, Uint8List bytes) async {
    state = const ImportReading();
    final ImportEngine engine;
    final ImportSession session;
    try {
      engine = await ref.read(importEngineProvider.future);
      final source = await engine.parse(bytes);
      session = ImportSession(
        fileName: fileName,
        bytes: bytes,
        source: source,
        preflight: engine.preflight(source),
        accountNames: _accountNames(source),
      );
    } on LegacyFormatException catch (e) {
      state = ImportFileError(e.kind);
      return;
    } on Object {
      state = const ImportFileError(null);
      return;
    }

    final token = _token = CancelToken();
    state = ImportPlanning(session, null);
    try {
      final plan = await engine.dryRun(
        session.source,
        cancel: token,
        progress: (p) {
          if (!token.isCancelled) state = ImportPlanning(session, p);
        },
      );
      if (token.isCancelled) {
        state = const ImportIdle();
        return;
      }
      final finance = plan.finance;
      state = plan.blocksRun && plan.writesAnything && finance != null
          ? ImportBlocked(session, finance)
          : ImportReview(session, plan);
    } on ImportCancelled {
      state = const ImportIdle();
    } on Object {
      // The dry run reads only. Say the file could not be checked.
      state = const ImportFileError(null);
    } finally {
      if (identical(_token, token)) _token = null;
    }
  }

  /// Stops whatever is running. During the dry run it returns to the start;
  /// during a run the pipeline rolls back and reports "cancelled".
  void cancel() => _token?.cancel();

  /// Confirmed from the review screen.
  Future<void> run() async {
    final current = state;
    if (current is! ImportReview || current.nothingToWrite) return;
    await _run(current.session, ownerOverride: false);
  }

  /// The deliberate second confirmation after a blocked reconciliation.
  Future<void> runWithOverride() async {
    final current = state;
    if (current is! ImportBlocked) return;
    await _run(current.session, ownerOverride: true);
  }

  Future<void> _run(ImportSession session,
      {required bool ownerOverride}) async {
    final busy = ref.read(dataBusyProvider.notifier);
    if (!busy.tryBegin(DataOperation.importing)) return;
    try {
      await _runGuarded(session, ownerOverride: ownerOverride);
    } finally {
      busy.end(DataOperation.importing);
    }
  }

  Future<void> _runGuarded(
    ImportSession session, {
    required bool ownerOverride,
  }) async {
    final token = _token = CancelToken();
    state = ImportRunning(session, null, override: ownerOverride);
    ImportReport report;
    try {
      final engine = await ref.read(importEngineProvider.future);
      report = await engine.run(
        session.source,
        originalBytes: session.bytes,
        cancel: token,
        ownerOverride: ownerOverride,
        progress: (p) {
          state = ImportRunning(session, p, override: ownerOverride);
        },
      );
    } on Object {
      // The pipeline reports its own failures; this is the engine itself
      // failing to start. Nothing was written.
      state = ImportRunFailed(session);
      return;
    } finally {
      if (identical(_token, token)) _token = null;
    }
    state = report.status == ImportRunStatus.blocked
        ? ImportBlocked(session, report.finance!)
        : ImportFinished(session, report);
  }

  /// Back to the start (Done, Close, or leaving a rejected file).
  void reset() {
    if (state is ImportPlanning || state is ImportRunning) return;
    state = const ImportIdle();
  }

  static Map<String, String> _accountNames(LegacySource source) {
    final out = <String, String>{};
    for (final row in source.collection('financeAccounts')) {
      if (row is Map<String, Object?>) {
        final id = row['id'];
        final name = row['name'];
        if (id is String && name is String && name.trim().isNotEmpty) {
          out[id] = name;
        }
      }
    }
    return out;
  }
}

final importControllerProvider =
    NotifierProvider<ImportController, ImportState>(ImportController.new);
