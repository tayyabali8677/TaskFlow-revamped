/// Whole-database operations never overlap, restore refreshes the app, and
/// unusable backup files are refused before any prompt.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_busy.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/providers.dart'
    show databaseProvider, todayProvider;
import 'package:taskflow/src/features/settings/data_backup/auto_backup_lifecycle.dart';
import 'package:taskflow/src/features/settings/data_backup/backup_controller.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/features/settings/data_backup/import_controller.dart';
import 'package:taskflow/src/features/settings/data_backup/import_engine.dart';
import 'package:taskflow/src/features/today/today_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import 'harness.dart';
import 'import_flow_test.dart' show GatedEngine;

void main() {
  Future<PendingRestore> pendingOf(DataHarness h) async {
    final service = await h.tester.runAsync(
      () => h.container.read(backupServiceProvider.future),
    );
    final bytes = (await h.tester.runAsync(service!.createBackup))!;
    final manifest = (await h.tester.runAsync(() => service.inspect(bytes)))!;
    return PendingRestore(bytes, manifest);
  }

  group('import running blocks the backup actions', () {
    testWidgets('buttons are disabled and the controllers refuse', (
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
      await h.seedTask('Alpha');
      await h.tapText('Back up now');
      await h.settleUntil(find.text('Backup saved.'));
      h.advance(const Duration(minutes: 5));
      final filesBefore = h.backupNames;

      h.gateway.picks.add(
        PickedFile(name: 'old.taskflow', bytes: cleanExport()),
      );
      await h.tapText('Choose file');
      await h.settleUntil(find.text('Checking what would change'));
      expect(h.container.read(dataBusyProvider), DataOperation.importing);

      for (final label in [
        'Back up now',
        'Export to file',
        'Restore from file',
        'Restore',
      ]) {
        expect(h.buttonEnabled(label), isFalse, reason: '$label while import');
      }
      expect(tester.widget<TfToggle>(find.byType(TfToggle)).onChanged, isNull);

      // The guard is in the controllers, not just the buttons.
      final backups = h.container.read(backupControllerProvider.notifier);
      final pending = await pendingOf(h);
      await tester.runAsync(() => backups.restore(pending));
      await tester.runAsync(backups.backUpNow);
      await tester.runAsync(() => backups.exportBackup(dialogTitle: 't'));
      expect(h.backupNames, filesBefore);
      expect(h.gateway.saved, isEmpty);
      expect(await h.taskTitles(), ['Alpha']);

      engine.release.complete();
      await h.settle(8);
      expect(h.container.read(dataBusyProvider), isNull);
    });
  });

  group('restore running blocks the import', () {
    testWidgets('choose file is disabled and the controller refuses', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      final busy = h.container.read(dataBusyProvider.notifier);
      expect(busy.tryBegin(DataOperation.restoring), isTrue);
      await h.settle(2);
      expect(h.buttonEnabled('Choose file'), isFalse);

      final imports = h.container.read(importControllerProvider.notifier);
      h.gateway.picks.add(
        PickedFile(name: 'old.taskflow', bytes: cleanExport()),
      );
      await tester.runAsync(() async {
        await imports.chooseFile(dialogTitle: 't');
        await imports.openBytes('old.taskflow', cleanExport());
        await imports.run();
      });
      expect(h.container.read(importControllerProvider), isA<ImportIdle>());
      expect(h.gateway.pickCalls, 0, reason: 'did not even open the picker');
      expect(await h.taskTitles(), isEmpty);

      busy.end(DataOperation.restoring);
      await h.settle(2);
      expect(h.buttonEnabled('Choose file'), isTrue);
    });

    testWidgets('a real restore holds the flag, then releases it', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      final seen = <DataOperation?>[];
      h.container.listen(dataBusyProvider, (_, next) => seen.add(next));
      await h.seedTask('Alpha');
      final pending = await pendingOf(h);
      await h.seedTask('Beta');
      h.advance(const Duration(minutes: 5));
      unawaited(
        h.container.read(backupControllerProvider.notifier).restore(pending),
      );
      await h.settle(12);
      await h.settle(4);
      expect(seen, [DataOperation.restoring, null]);
      expect(await h.taskTitles(), ['Alpha']);
    });
  });

  group('auto-backup stays out of the way', () {
    testWidgets('skips while an import or restore holds the flag', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start(
        screen: const AutoBackupLifecycle(
          startupDelay: Duration(days: 1),
          child: SizedBox.expand(),
        ),
      );
      final busy = h.container.read(dataBusyProvider.notifier);
      expect(busy.tryBegin(DataOperation.importing), isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.settle(6);
      expect(h.backupNames, isEmpty, reason: 'import running');

      busy.end(DataOperation.importing);
      expect(busy.tryBegin(DataOperation.restoring), isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.settle(6);
      expect(h.backupNames, isEmpty, reason: 'restore running');

      busy.end(DataOperation.restoring);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.settle(6);
      expect(h.backupNames, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a start and a resume at once make a single backup', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start(
        screen: const AutoBackupLifecycle(
          startupDelay: Duration.zero,
          child: SizedBox.expand(),
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await h.settle(10);
      expect(h.backupNames, hasLength(1));
    });
  });

  group('after a restore', () {
    testWidgets('Today shows the restored data', (tester) async {
      final h = DataHarness(tester);
      await h.start(
        screen: const TodayScreen(),
        overrides: [todayProvider.overrideWithValue(LocalDate(2026, 11, 1))],
      );
      Future<void> seedDue(String title) => tester.runAsync(
            () => h.tasks.create(title: title, dueDate: LocalDate(2026, 11, 1)),
          );
      await seedDue('Alpha');
      await h.settle(4);
      final pending = await pendingOf(h);
      await seedDue('Beta');
      await h.settle(4);
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('Beta'), findsOneWidget);

      h.advance(const Duration(minutes: 5));
      unawaited(
        h.container.read(backupControllerProvider.notifier).restore(pending),
      );
      await h.settle(12);
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('Beta'), findsNothing);
    });

    testWidgets('last-backup bookkeeping is rewritten, no immediate re-run', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await h.seedTask('Alpha');
      final pending = await pendingOf(h);
      final prefs = (await tester.runAsync(
        () => h.container.read(preferenceStoreProvider.future),
      ))!;
      // As if the restore had put back an old install state.
      await tester.runAsync(() async {
        await prefs.set(BackupPrefKeys.lastSuccess, '2026-01-01');
        await prefs.set(BackupPrefKeys.lastFailure, '2026-10-30');
      });

      unawaited(
        h.container.read(backupControllerProvider.notifier).restore(pending),
      );
      await h.settle(12);

      final auto = (await tester.runAsync(
        () => h.container.read(autoBackupProvider.future),
      ))!;
      expect(
        await tester.runAsync(auto.lastSuccessDate),
        LocalDate(2026, 11, 1),
      );
      expect(await tester.runAsync(auto.lastFailureDate), isNull);
      expect(
        await tester.runAsync(auto.runIfDue),
        AutoBackupOutcome.skipped,
      );
    });
  });

  group('files that cannot be restored', () {
    testWidgets('a backup from a newer schema is refused before any prompt', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await h.seedTask('Alpha');
      final doc = jsonEncode({
        'format': backupFormatName,
        'formatVersion': backupFormatVersion,
        'schemaVersion': 999,
      });
      final newer = Uint8List.fromList(gzip.encode(utf8.encode(doc)));
      h.gateway.picks.add(PickedFile(name: 'new.tfbackup', bytes: newer));

      await h.tapText('Restore from file');
      await h.settleUntil(find.textContaining('newer version of TaskFlow'));
      expect(find.textContaining('Nothing was changed.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(await h.taskTitles(), ['Alpha']);
      expect(h.backupNames, isEmpty, reason: 'no safety backup either');
    });

    testWidgets('a file over the size cap is refused without reading it', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      h.gateway.tooLargeNext = true;
      await h.tapText('Restore from file');
      await h.settleUntil(find.textContaining('too large'));
      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
