/// The full import flow, driven through the widgets with fixture bytes:
/// pick -> check -> review -> confirm -> run -> report.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/features/settings/data_backup/import_controller.dart';
import 'package:taskflow/src/features/settings/data_backup/import_engine.dart';
import 'package:tf_import/tf_import.dart';
import 'package:tf_ui/tf_ui.dart';

import 'harness.dart';

/// An engine whose dry run and run wait until the test lets them finish, so a
/// test can press Cancel while work is in flight.
final class GatedEngine implements ImportEngine {
  GatedEngine(this.inner);

  final ImportEngine inner;
  final Completer<void> release = Completer<void>();
  bool dryRunStarted = false;
  bool runStarted = false;
  bool gateRun = false;

  @override
  Future<LegacySource> parse(Uint8List bytes) => inner.parse(bytes);

  @override
  ImportPreflight preflight(LegacySource source) => inner.preflight(source);

  @override
  Future<ImportPlan> dryRun(
    LegacySource source, {
    ProgressSink? progress,
    CancelToken? cancel,
  }) async {
    dryRunStarted = true;
    progress?.call(const ImportProgress(ImportPhase.planning, 40, 100));
    if (gateRun) {
      return inner.dryRun(source, progress: progress, cancel: cancel);
    }
    await release.future;
    if (cancel != null && cancel.isCancelled) throw const ImportCancelled();
    return inner.dryRun(source, progress: progress, cancel: cancel);
  }

  @override
  Future<ImportReport> run(
    LegacySource source, {
    required Uint8List originalBytes,
    ProgressSink? progress,
    CancelToken? cancel,
    bool ownerOverride = false,
  }) async {
    runStarted = true;
    progress?.call(const ImportProgress(ImportPhase.writing, 50, 200));
    await release.future;
    // Like the real pipeline: a fired token rolls back and reports cancelled,
    // and nothing reaches the database because the inner run never starts.
    return _cancelledReport(source);
  }

  ImportReport _cancelledReport(LegacySource source) => ImportReport(
        runId: 'run-cancelled',
        status: ImportRunStatus.cancelled,
        applied: false,
        startedAtMillis: 0,
        finishedAtMillis: 0,
        sourceSha256: source.sha256,
        sourceBytes: source.byteLength,
        sourceWasGzip: false,
        sourceVersion: 2,
        sourceExportedAt: null,
        mappingVersion: 1,
        collections: const [],
        derived: const [],
        tables: const [],
        finance: null,
        habits: const [],
        warnings: const [],
        warningTotals: const {},
        missingFromSource: const {},
        gaps: const {},
        quirks: const {},
        notes: const [],
        failure: const ImportFailure('cancelled', 'The import was cancelled.'),
      );
}

/// Starts fine, then fails to run, like an importer that cannot open.
final class _FailingRunEngine implements ImportEngine {
  _FailingRunEngine(this.inner);

  final ImportEngine inner;

  @override
  Future<LegacySource> parse(Uint8List bytes) => inner.parse(bytes);

  @override
  ImportPreflight preflight(LegacySource source) => inner.preflight(source);

  @override
  Future<ImportPlan> dryRun(
    LegacySource source, {
    ProgressSink? progress,
    CancelToken? cancel,
  }) =>
      inner.dryRun(source, progress: progress, cancel: cancel);

  @override
  Future<ImportReport> run(
    LegacySource source, {
    required Uint8List originalBytes,
    ProgressSink? progress,
    CancelToken? cancel,
    bool ownerOverride = false,
  }) =>
      throw StateError('cannot open');
}

void main() {
  Future<void> chooseFile(DataHarness h, Uint8List bytes) async {
    h.gateway.picks.add(PickedFile(name: 'old-export.taskflow', bytes: bytes));
    await h.tapText('Choose file');
  }

  group('MATCH path', () {
    testWidgets('pick, review, confirm, run, report, save both reports', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();

      await chooseFile(h, cleanExport());
      await h.settleUntil(find.text('Ready to import'));

      // Review: facts about the file and per-table counts, no raw JSON.
      expect(find.textContaining('old-export.taskflow'), findsOneWidget);
      expect(find.textContaining('Exported'), findsOneWidget);
      expect(find.text('Tasks'), findsOneWidget);
      expect(find.textContaining('2 new'), findsWidgets);
      expect(find.text('Accounts'), findsOneWidget);
      expect(find.textContaining('{'), findsNothing);
      expect(await h.taskTitles(), isEmpty, reason: 'nothing written yet');

      // Confirm.
      await h.tapText('Import');
      expect(find.text('Import into TaskFlow?'), findsOneWidget);
      expect(await h.taskTitles(), isEmpty, reason: 'still nothing written');
      await h.tapInDialog('Import');
      await h.settleUntil(find.text('Import finished'));

      expect(find.text('Your data is saved.'), findsOneWidget);
      expect(find.text('Everyday'), findsOneWidget);
      expect(find.text('Matches the old app'), findsOneWidget);
      expect(find.text('No warnings'), findsOneWidget);
      expect(await h.taskTitles(), ['Imported task one', 'Imported two']);

      // Save report: JSON then text.
      await h.tapText('Save report (JSON)');
      await h.settleUntil(find.text('Report saved.'));
      await h.tapText('Save report (text)');
      await h.settle();
      expect(h.gateway.saved, hasLength(2));
      expect(h.gateway.saved[0].name, endsWith('.json'));
      final report = ImportReport.fromJsonString(
        utf8.decode(h.gateway.saved[0].bytes),
      );
      expect(report.status, ImportRunStatus.completed);
      expect(report.applied, isTrue);
      expect(report.archive, isNotNull, reason: 'original file is kept');
      expect(h.gateway.saved[1].name, endsWith('.txt'));
      expect(
        utf8.decode(h.gateway.saved[1].bytes),
        contains('Import finished'),
      );

      // Done returns to the start.
      await h.tapText('Done');
      expect(find.text('Choose file'), findsOneWidget);
    });

    testWidgets('a failed report save is reported, cancelling is silent', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await chooseFile(h, cleanExport());
      await h.settleUntil(find.text('Ready to import'));
      await h.tapText('Import');
      await h.tapInDialog('Import');
      await h.settleUntil(find.text('Import finished'));

      h.gateway.saveSucceeds = false;
      await h.tapText('Save report (JSON)');
      await h.settle();
      expect(find.text('Report saved.'), findsNothing);
      expect(find.text('The report could not be saved.'), findsNothing);

      h.gateway
        ..saveSucceeds = true
        ..saveThrows = true;
      await h.tapText('Save report (JSON)');
      await h.settleUntil(find.text('The report could not be saved.'));
    });
  });

  group('MISMATCH', () {
    testWidgets('blocks BEFORE the confirm button, writes nothing', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await chooseFile(h, mismatchExport());
      await h.settleUntil(
        find.text('Import stopped: balances do not match'),
      );
      expect(find.text('Ready to import'), findsNothing);
      expect(find.text('Import'), findsNothing,
          reason: 'there is no ordinary confirm for a blocked file');
      expect(await h.archiveCount(), 0, reason: 'a dry run keeps no copy');
      expect(
        find.textContaining('1 account has a balance that does not match'),
        findsOneWidget,
      );
      expect(find.text('Savings'), findsOneWidget);
      expect(find.text('Does not match the old app'), findsOneWidget);
      expect(
        find.textContaining('for this account could not be imported'),
        findsOneWidget,
      );
      expect(await h.taskTitles(), isEmpty,
          reason: 'blocked run saved nothing');

      // The safe action is the primary one; override is not a default.
      expect(find.text('Close'), findsOneWidget);
      expect(find.text('Import anyway'), findsOneWidget);
      await h.tapText('Close');
      expect(find.text('Choose file'), findsOneWidget);
      expect(await h.taskTitles(), isEmpty);
    });

    testWidgets('the override needs a second, explicit confirmation', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await chooseFile(h, mismatchExport());
      await h.settleUntil(find.text('Import stopped: balances do not match'));

      await h.tapText('Import anyway');
      expect(find.text('Import despite mismatched balances?'), findsOneWidget);
      expect(find.textContaining('not the recommended choice'), findsOneWidget);

      // Disabled until the box is ticked, and it says why.
      final confirm = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TfButton, 'Import anyway'),
      );
      expect(tester.widget<TfButton>(confirm).onPressed, isNull);
      expect(tester.widget<TfButton>(confirm).disabledReason, isNotNull);
      expect(await h.taskTitles(), isEmpty);

      // Cancel in the dialog changes nothing and keeps the blocked state.
      await h.tapInDialog('Cancel');
      expect(
          find.text('Import stopped: balances do not match'), findsOneWidget);
      expect(await h.taskTitles(), isEmpty);

      await h.tapText('Import anyway');
      await h.tickInDialog(
        'I understand the balances will not match the old app',
      );
      expect(tester.widget<TfButton>(confirm).onPressed, isNotNull);
      await h.tapInDialog('Import anyway');
      await h.settleUntil(find.text('Import finished'));

      expect(await h.taskTitles(), ['Imported task one']);
      expect(find.text('Does not match the old app'), findsOneWidget);
      final state = h.container.read(importControllerProvider);
      expect(state, isA<ImportFinished>());
      expect(
        (state as ImportFinished).report.finance!.overrideApplied,
        isTrue,
        reason: 'the report records that the owner overrode the gate',
      );
    });
  });

  group('cancel', () {
    testWidgets('during the dry run returns to the start, DB untouched', (
      tester,
    ) async {
      final h = DataHarness(tester);
      late GatedEngine engine;
      await h.start(
        overrides: [
          importEngineProvider.overrideWith((ref) async {
            engine = GatedEngine(
              PipelineImportEngine(
                await ref.watch(importPipelineProvider.future),
              ),
            );
            return engine;
          }),
        ],
      );

      await chooseFile(h, cleanExport());
      await h.settleUntil(find.text('Checking what would change'));
      expect(engine.dryRunStarted, isTrue);
      // Determinate: 40 of 100.
      expect(find.textContaining('40 of 100'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, closeTo(0.4, 0.001));

      await h.tapText('Cancel');
      engine.release.complete();
      await h.settleUntil(find.text('Choose file'));
      expect(find.text('Ready to import'), findsNothing);
      expect(await h.taskTitles(), isEmpty);
    });

    testWidgets('during the run reports cancelled and saves nothing', (
      tester,
    ) async {
      final h = DataHarness(tester);
      late GatedEngine engine;
      await h.start(
        overrides: [
          importEngineProvider.overrideWith((ref) async {
            engine = GatedEngine(
              PipelineImportEngine(
                await ref.watch(importPipelineProvider.future),
              ),
            )..gateRun = true;
            return engine;
          }),
        ],
      );
      await chooseFile(h, cleanExport());
      await h.settleUntil(find.text('Ready to import'));
      await h.tapText('Import');
      await h.tapInDialog('Import');
      await h.settleUntil(find.text('Importing'));
      expect(find.textContaining('50 of 200'), findsOneWidget);

      await h.tapText('Cancel');
      engine.release.complete();
      await h.settleUntil(find.text('Import cancelled'));
      expect(find.text('Nothing was saved. Your data is unchanged.'),
          findsOneWidget);
      expect(await h.taskTitles(), isEmpty);
    });
  });

  group('review shows reconciliation before confirm', () {
    testWidgets('a clean file shows MATCH on the review screen', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await chooseFile(h, cleanExport());
      await h.settleUntil(find.text('Ready to import'));
      expect(find.text('Account balances'), findsOneWidget);
      expect(find.text('Everyday'), findsOneWidget);
      expect(find.text('Matches the old app'), findsOneWidget);
      expect(await h.taskTitles(), isEmpty);
    });
  });

  group('failures', () {
    testWidgets('an engine that cannot start says so, not "bad file"', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start(
        overrides: [
          importEngineProvider.overrideWith((ref) async {
            return _FailingRunEngine(
              PipelineImportEngine(
                await ref.watch(importPipelineProvider.future),
              ),
            );
          }),
        ],
      );
      await chooseFile(h, cleanExport());
      await h.settleUntil(find.text('Ready to import'));
      await h.tapText('Import');
      await h.tapInDialog('Import');
      await h.settleUntil(find.text('The import could not start'));
      expect(find.textContaining('could not be checked'), findsNothing);
      expect(await h.taskTitles(), isEmpty);
      await h.tapText('Done');
      expect(find.text('Choose file'), findsOneWidget);
    });

    testWidgets('a file over the size cap is refused before it is read', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      h.gateway.tooLargeNext = true;
      await h.tapText('Choose file');
      await h.settleUntil(find.textContaining('far larger than any'));
      expect(find.textContaining('Nothing was changed.'), findsOneWidget);
    });
  });

  group('unchanged and errors', () {
    testWidgets('re-importing the same file says everything is imported', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await chooseFile(h, cleanExport());
      await h.settleUntil(find.text('Ready to import'));
      await h.tapText('Import');
      await h.tapInDialog('Import');
      await h.settleUntil(find.text('Import finished'));
      await h.tapText('Done');

      await chooseFile(h, cleanExport());
      await h.settleUntil(find.text('Everything is already imported'));
      expect(find.textContaining('already in TaskFlow and unchanged'),
          findsOneWidget);
      expect(find.text('Import'), findsNothing,
          reason: 'nothing to confirm when nothing would change');
      expect(await h.taskTitles(), hasLength(2), reason: 'no duplicates');

      await h.tapText('Done');
      expect(find.text('Choose file'), findsOneWidget);
    });

    testWidgets('a corrupt file names the reason and writes nothing', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await chooseFile(h, utf8Bytes('this is not json'));
      await h.settleUntil(find.textContaining('could not be read as JSON'));
      expect(find.textContaining('Nothing was changed.'), findsOneWidget);
      expect(await h.taskTitles(), isEmpty);

      // Another file can be chosen straight away.
      h.gateway.picks.add(PickedFile(
        name: 'v3.taskflow',
        bytes: utf8Bytes('{"version": 3, "tasks": []}'),
      ));
      await h.tapText('Choose another file');
      await h.settleUntil(find.textContaining('version this app cannot read'));

      h.gateway.picks.add(
        PickedFile(name: 'ok.taskflow', bytes: cleanExport()),
      );
      await h.tapText('Choose another file');
      await h.settleUntil(find.text('Ready to import'));
    });

    testWidgets('a picker failure is reported without crashing', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      h.gateway.pickThrows = true;
      await h.tapText('Choose file');
      await h.settleUntil(find.text('The file could not be opened. '
          'Nothing was changed.'));
    });

    testWidgets('cancelling the picker changes nothing', (tester) async {
      final h = DataHarness(tester);
      await h.start();
      await h.tapText('Choose file');
      await h.settle();
      expect(find.text('Choose file'), findsOneWidget);
      expect(h.gateway.pickCalls, 1);
    });
  });

  group('layout', () {
    final sizes = <String, Size>{
      'phone 360x640': const Size(360, 640),
      'desktop 1280x800': const Size(1280, 800),
    };
    for (final size in sizes.entries) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 2.0]) {
          testWidgets(
            '${size.key} ${dark ? 'dark' : 'light'} ${scale}x text '
            'shows every stage without overflow',
            (tester) async {
              final h = DataHarness(tester);
              await h.start(
                size: size.value,
                textScale: scale,
                brightness: dark ? Brightness.dark : Brightness.light,
              );
              Future<void> noOverflow() async {
                await h.settle(2);
                expect(tester.takeException(), isNull);
              }

              await noOverflow();
              await chooseFile(h, cleanExport());
              await h.settleUntil(find.text('Ready to import'));
              expect(find.text('Matches the old app'), findsOneWidget);
              await noOverflow();
              await h.tapText('Import');
              await noOverflow(); // confirm dialog
              await h.tapInDialog('Cancel');
              await h.tapText('Cancel');
              await chooseFile(h, mismatchExport());
              await h.settleUntil(
                find.text('Import stopped: balances do not match'),
              );
              await noOverflow();
              await h.tapText('Import anyway');
              await noOverflow(); // override dialog
              await h.tickInDialog(
                'I understand the balances will not match the old app',
              );
              await h.tapInDialog('Import anyway');
              await h.settleUntil(find.text('Import finished'));
              await noOverflow();
            },
          );
        }
      }
    }
  });
}
