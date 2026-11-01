/// Back up now, export, restore (with its confirmation) and failure handling,
/// driven through the Data and backup screen.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/providers.dart' show databaseProvider;
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import 'harness.dart';

void main() {
  /// A real backup of whatever the harness database holds right now.
  Future<Uint8List> backupBytes(DataHarness h) async {
    final service = await h.tester.runAsync(
      () => h.container.read(backupServiceProvider.future),
    );
    return (await h.tester.runAsync(service!.createBackup))!;
  }

  group('back up now', () {
    testWidgets('empty state, then a verified backup appears', (tester) async {
      final h = DataHarness(tester);
      await h.start();
      await h.seedTask('Alpha');

      expect(find.text('No backups yet'), findsOneWidget);
      expect(find.text('No backup yet.'), findsOneWidget);
      // The app-managed location and retention are stated, never browsed to.
      expect(
          find.textContaining('Backups are kept on this device'), findsNothing,
          reason: 'memory storage has no folder to show');
      expect(find.text('TaskFlow keeps the newest 4 backups.'), findsOneWidget);

      await h.tapText('Back up now');
      await h.settleUntil(find.text('Backup saved.'));

      expect(h.backupNames, hasLength(1));
      expect(find.text('No backups yet'), findsNothing);
      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('Last backup: Nov 1, 2026'), findsOneWidget);
      expect(find.text('Restore'), findsOneWidget);
    });

    testWidgets('a failing disk is reported and nothing is half-written', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      h.storage.failWrites = true;
      await h.tapText('Back up now');
      await h.settleUntil(
        find.text('The backup could not be saved. Your data is unchanged.'),
      );
      expect(h.backupNames, isEmpty);
      expect(find.text('No backups yet'), findsOneWidget);
    });

    testWidgets('the automatic setting defaults on and can be turned off', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      expect(
        find.text('Back up automatically every 7 days'),
        findsOneWidget,
      );
      bool isOn() => tester.widget<TfToggle>(find.byType(TfToggle)).value;
      expect(isOn(), isTrue);

      await tester.tap(find.byType(TfToggle));
      await h.settle(4);
      expect(isOn(), isFalse);
      final auto = await tester
          .runAsync(() => h.container.read(autoBackupProvider.future));
      expect(await tester.runAsync(auto!.isEnabled), isFalse);
    });
  });

  group('restore', () {
    testWidgets('from the list: strong confirmation, safety backup, replaced', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await h.seedTask('Alpha');
      await h.tapText('Back up now');
      await h.settleUntil(find.text('Backup saved.'));
      expect(h.backupNames, hasLength(1));

      // Work done after the backup, which the restore will discard.
      await h.seedTask('Beta, added after the backup');
      expect(await h.taskTitles(), hasLength(2));
      h.advance(const Duration(minutes: 5));

      await h.tapText('Restore');
      expect(find.text('Replace all data on this device?'), findsOneWidget);
      expect(
        find.textContaining('Everything in TaskFlow on this device will be '
            'replaced with the backup from Nov 1, 2026'),
        findsOneWidget,
      );
      expect(find.textContaining('saves a backup of your current data'),
          findsOneWidget);
      // Nothing happens until the word is typed.
      expect(h.buttonEnabled('Replace all data'), isFalse);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(EditableText),
        ),
        'restor',
      );
      await tester.pump();
      expect(h.buttonEnabled('Replace all data'), isFalse,
          reason: 'a partial word is not enough');
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(EditableText),
        ),
        'Restore',
      );
      await tester.pump();
      expect(h.buttonEnabled('Replace all data'), isTrue);
      expect(await h.taskTitles(), hasLength(2), reason: 'not yet replaced');

      await h.tapInDialog('Replace all data');
      await h.settleUntil(find.textContaining('Restored '));

      expect(await h.taskTitles(), ['Alpha']);
      expect(find.textContaining('from the backup of Nov 1, 2026'),
          findsOneWidget);
      // The current data was backed up first: now two files in the vault.
      expect(h.backupNames, hasLength(2));
    });

    testWidgets('cancelling the confirmation changes nothing', (tester) async {
      final h = DataHarness(tester);
      await h.start();
      await h.seedTask('Alpha');
      await h.tapText('Back up now');
      await h.settleUntil(find.text('Backup saved.'));
      await h.seedTask('Beta');
      h.advance(const Duration(minutes: 5));

      await h.tapText('Restore');
      await h.tapInDialog('Cancel');
      await h.settle();
      expect(await h.taskTitles(), ['Alpha', 'Beta']);
      expect(h.backupNames, hasLength(1), reason: 'no safety backup either');
    });

    testWidgets('a restore that fails leaves the data intact', (tester) async {
      final h = DataHarness(tester);
      await h.start(
        overrides: [
          // The real service, rigged to fail partway through writing tables,
          // after the transaction has deleted and started refilling.
          backupServiceProvider.overrideWith((ref) async {
            final db = await ref.watch(databaseProvider.future);
            return BackupService(
              db,
              appVersion: 'test',
              now: () => h.now,
              onTableRestored: (table) {
                if (table == 'tasks') throw StateError('injected failure');
              },
            );
          }),
        ],
      );
      await h.seedTask('Alpha');
      await h.tapText('Back up now');
      await h.settleUntil(find.text('Backup saved.'));
      await h.seedTask('Beta');
      h.advance(const Duration(minutes: 5));

      await h.tapText('Restore');
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(EditableText),
        ),
        'restore',
      );
      await tester.pump();
      await h.tapInDialog('Replace all data');
      await h.settleUntil(
        find.text('The restore did not finish. Your data was not changed.'),
      );

      expect(await h.taskTitles(), ['Alpha', 'Beta'],
          reason: 'rolled back: exactly what was there before');
    });

    testWidgets('stops if the safety backup cannot be made', (tester) async {
      final h = DataHarness(tester);
      await h.start();
      await h.seedTask('Alpha');
      await h.tapText('Back up now');
      await h.settleUntil(find.text('Backup saved.'));
      await h.seedTask('Beta');
      h.advance(const Duration(minutes: 5));

      await h.tapText('Restore');
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(EditableText),
        ),
        'restore',
      );
      await tester.pump();
      h.storage.failWrites = true;
      await h.tapInDialog('Replace all data');
      await h.settleUntil(find.textContaining('Restore stopped'));
      expect(await h.taskTitles(), ['Alpha', 'Beta']);
    });

    testWidgets('from a chosen file: manifest shown, then replaced', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await h.seedTask('Alpha');
      final file = await backupBytes(h);
      await h.seedTask('Beta');
      h.advance(const Duration(minutes: 5));

      h.gateway.picks.add(PickedFile(name: 'my.tfbackup', bytes: file));
      await h.tapText('Restore from file');
      await h.settleUntil(find.text('Replace all data on this device?'));
      expect(find.textContaining('which holds'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(EditableText),
        ),
        'restore',
      );
      await tester.pump();
      await h.tapInDialog('Replace all data');
      await h.settleUntil(find.textContaining('Restored '));
      expect(await h.taskTitles(), ['Alpha']);
    });

    testWidgets('a damaged or foreign file is refused before any prompt', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      await h.seedTask('Alpha');

      h.gateway.picks
          .add(PickedFile(name: 'x.tfbackup', bytes: utf8Bytes('hi')));
      await h.tapText('Restore from file');
      await h.settleUntil(find.textContaining('This file is damaged'));
      expect(find.textContaining('Nothing was changed.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);

      // A real, intact backup with one flipped byte fails its check.
      final good = await backupBytes(h);
      final bad = Uint8List.fromList(good)..[good.length ~/ 2] ^= 0xFF;
      h.gateway.picks.add(PickedFile(name: 'bad.tfbackup', bytes: bad));
      await h.tapText('Restore from file');
      await h.settleUntil(find.textContaining('Nothing was changed.'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(await h.taskTitles(), ['Alpha']);
    });

    testWidgets('a damaged vault file shows Damaged and cannot be restored', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();
      h.storage.files['taskflow-backup-20261030T090000Z.tfbackup'] =
          utf8Bytes('garbage');
      await h.tapText('Back up now');
      await h.settleUntil(find.text('Backup saved.'));

      expect(find.text('Damaged'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      final damaged = tester.widgetList<TfButton>(
        find.widgetWithText(TfButton, 'Restore'),
      );
      expect(damaged.where((b) => b.onPressed == null), hasLength(1));
      expect(damaged.where((b) => b.disabledReason != null), hasLength(1));
    });
  });

  group('export', () {
    testWidgets('saves a valid backup to the chosen place', (tester) async {
      final h = DataHarness(tester);
      await h.start();
      await h.seedTask('Alpha');

      await h.tapText('Export to file');
      await h.settleUntil(find.text('Backup exported.'));

      expect(h.gateway.saved, hasLength(1));
      expect(
          h.gateway.saved.single.name, 'taskflow-backup-2026-11-01.tfbackup');
      final service = await tester.runAsync(
        () => h.container.read(backupServiceProvider.future),
      );
      final manifest = await tester.runAsync(
        () => service!.inspect(h.gateway.saved.single.bytes),
      );
      expect(manifest!.counts['tasks'], 1);
      expect(h.backupNames, isEmpty, reason: 'export is not a vault backup');
    });

    testWidgets('cancelling the save dialog is silent; a failure is shown', (
      tester,
    ) async {
      final h = DataHarness(tester);
      await h.start();

      h.gateway.saveSucceeds = false;
      await h.tapText('Export to file');
      await h.settle();
      expect(find.text('Backup exported.'), findsNothing);
      expect(find.textContaining('could not be saved'), findsNothing);

      h.gateway
        ..saveSucceeds = true
        ..saveThrows = true;
      await h.tapText('Export to file');
      await h.settleUntil(find.textContaining('The file could not be saved'));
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
            'shows backup, list and restore dialog without overflow',
            (tester) async {
              final h = DataHarness(tester);
              await h.start(
                size: size.value,
                textScale: scale,
                brightness: dark ? Brightness.dark : Brightness.light,
              );
              await h.seedTask('Alpha');
              h.storage.files['taskflow-backup-20261030T090000Z.tfbackup'] =
                  utf8Bytes('garbage');
              await h.tapText('Back up now');
              await h.settleUntil(find.text('Backup saved.'));
              expect(tester.takeException(), isNull);

              await h.tapText('Restore');
              await h.settle(2);
              expect(find.text('Replace all data on this device?'),
                  findsOneWidget);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  });
}
