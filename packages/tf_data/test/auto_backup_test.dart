/// Auto-backup scheduling (P0-T26): the pure policy, then the runner with a
/// fake clock and a real temp directory.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

/// Fails every write while [failing] is true.
final class _FlakyStorage extends DirectoryBackupStorage {
  _FlakyStorage(super.directory);

  bool failing = false;

  @override
  Future<void> write(String name, Uint8List bytes) {
    if (failing) throw const FileSystemException('disk full');
    return super.write(name, bytes);
  }
}

void main() {
  group('AutoBackupPolicy', () {
    final last = LocalDate(2026, 10, 25);

    bool run(LocalDate? lastDate, LocalDate today, {bool enabled = true}) =>
        AutoBackupPolicy.shouldRun(
          lastBackupDate: lastDate,
          today: today,
          enabled: enabled,
        );

    test('never runs when disabled', () {
      expect(run(null, LocalDate(2026, 11, 1), enabled: false), isFalse);
      expect(run(last, LocalDate(2027, 1, 1), enabled: false), isFalse);
    });

    test('runs when nothing was ever backed up', () {
      expect(run(null, LocalDate(2026, 11, 1)), isTrue);
    });

    test('runs at exactly 7 days, not at 6', () {
      expect(run(last, LocalDate(2026, 10, 31)), isFalse);
      expect(run(last, LocalDate(2026, 11, 1)), isTrue);
      expect(run(last, LocalDate(2026, 11, 2)), isTrue);
    });

    test('counts calendar days across a month and year end', () {
      expect(run(LocalDate(2026, 12, 28), LocalDate(2027, 1, 3)), isFalse);
      expect(run(LocalDate(2026, 12, 28), LocalDate(2027, 1, 4)), isTrue);
      expect(run(LocalDate(2028, 2, 24), LocalDate(2028, 3, 2)), isTrue);
    });

    test('a clock that went backwards does not run', () {
      expect(run(LocalDate(2026, 11, 20), LocalDate(2026, 11, 1)), isFalse);
    });
  });

  group('AutoBackup', () {
    late Directory dir;
    late TaskFlowDatabase db;
    late _FlakyStorage storage;
    late MemoryPreferenceStore prefs;
    late AutoBackup auto;
    var now = DateTime(2026, 11, 1, 9);

    setUp(() async {
      now = DateTime(2026, 11, 1, 9);
      dir = Directory.systemTemp.createTempSync('tf_auto_backup');
      db = openTestDatabase();
      await Fixture(db).installDevice();
      await Fixture(db).seedTree();
      storage = _FlakyStorage(dir);
      prefs = MemoryPreferenceStore();
      final service = BackupService(db, appVersion: 't', now: () => now);
      auto = AutoBackup(
        vault: BackupVault(storage, service),
        prefs: prefs,
        now: () => now,
      );
    });

    tearDown(() async {
      await db.close();
      dir.deleteSync(recursive: true);
    });

    Future<int> files() async => (await storage.list()).length;

    test(
      'on by default; first run writes, the same day does not repeat',
      () async {
        expect(await auto.isEnabled(), isTrue);
        expect(await auto.runIfDue(), AutoBackupOutcome.completed);
        expect(await files(), 1);
        expect(await auto.lastSuccessDate(), LocalDate(2026, 11, 1));

        now = DateTime(2026, 11, 1, 23);
        expect(await auto.runIfDue(), AutoBackupOutcome.skipped);
        now = DateTime(2026, 11, 7, 9);
        expect(await auto.runIfDue(), AutoBackupOutcome.skipped);
        expect(await files(), 1);
      },
    );

    test('runs again at day 7 and keeps only the newest four', () async {
      for (var d = 0; d < 6; d++) {
        now = DateTime(2026, 11, 1 + 7 * d, 9);
        expect(await auto.runIfDue(), AutoBackupOutcome.completed);
      }
      final names = await BackupVault(
        storage,
        BackupService(db, appVersion: 't'),
      ).listBackups();
      expect(names, hasLength(4));
      expect(names.first, contains('20261206'));
      expect(names.last, contains('20261115'));
    });

    test('switched off never runs', () async {
      await auto.setEnabled(false);
      expect(await auto.isEnabled(), isFalse);
      expect(await auto.runIfDue(), AutoBackupOutcome.skipped);
      expect(await files(), 0);
      await auto.setEnabled(true);
      expect(await auto.runIfDue(), AutoBackupOutcome.completed);
    });

    test(
      'a failure is recorded quietly, not thrown, and retried next day',
      () async {
        storage.failing = true;
        expect(await auto.runIfDue(), AutoBackupOutcome.failed);
        expect(await auto.lastFailureDate(), LocalDate(2026, 11, 1));
        expect(await auto.lastSuccessDate(), isNull);

        // Same day: no hammering the failing disk.
        storage.failing = false;
        expect(await auto.runIfDue(), AutoBackupOutcome.skipped);

        now = DateTime(2026, 11, 2, 9);
        expect(await auto.runIfDue(), AutoBackupOutcome.completed);
        expect(await auto.lastFailureDate(), isNull);
      },
    );

    test('a manual backup counts as the last backup', () async {
      await auto.backupNow();
      expect(await auto.lastSuccessDate(), LocalDate(2026, 11, 1));
      now = DateTime(2026, 11, 5, 9);
      expect(await auto.runIfDue(), AutoBackupOutcome.skipped);
    });

    test('skips while another data operation is busy, runs after', () async {
      var busy = true;
      final service = BackupService(db, appVersion: 't', now: () => now);
      final guarded = AutoBackup(
        vault: BackupVault(storage, service),
        prefs: prefs,
        now: () => now,
        isBusy: () => busy,
      );
      expect(await guarded.runIfDue(), AutoBackupOutcome.skipped);
      expect(await files(), 0);
      busy = false;
      expect(await guarded.runIfDue(), AutoBackupOutcome.completed);
    });

    test('simultaneous start and resume checks make one backup', () async {
      final results = await Future.wait([auto.runIfDue(), auto.runIfDue()]);
      expect(results, contains(AutoBackupOutcome.completed));
      expect(await files(), 1);
    });

    test('damaged files do not count toward the newest four', () async {
      final service = BackupService(db, appVersion: 't');
      final vault = BackupVault(storage, service);
      for (var d = 1; d <= 4; d++) {
        await vault.backupNow(DateTime.utc(2026, 11, d, 9));
      }
      // Newer than all of them, but garbage.
      await storage.write(
        BackupVault.nameFor(DateTime.utc(2026, 11, 20, 9)),
        Uint8List.fromList([9, 9, 9]),
      );
      await vault.backupNow(DateTime.utc(2026, 11, 5, 9));
      final names = await vault.listBackups();
      // 4 good ones kept (Nov 2..5), the oldest good one pruned, garbage left.
      expect(names.where((n) => n.contains('20261101')), isEmpty);
      expect(
          names.where((n) => n.contains('202611') && !n.contains('20261120')),
          hasLength(4));
      expect(names.any((n) => n.contains('20261120')), isTrue);
    });

    test('concurrent calls share one backup', () async {
      final a = auto.backupNow();
      final b = auto.backupNow();
      expect(await a, await b);
      expect(await files(), 1);
    });

    test('describeVault verifies each file and flags a damaged one', () async {
      final service = BackupService(db, appVersion: 't', now: () => now);
      final vault = BackupVault(storage, service);
      await vault.backupNow(DateTime.utc(2026, 11, 1, 9));
      await storage.write(
        BackupVault.nameFor(DateTime.utc(2026, 11, 2, 9)),
        Uint8List.fromList([1, 2, 3]),
      );
      final entries = await describeVault(vault, service);
      expect(entries, hasLength(2));
      expect(entries.first.verified, isFalse);
      expect(entries.first.problem, BackupErrorKind.corrupt);
      expect(entries.first.createdAt, DateTime.utc(2026, 11, 2, 9));
      expect(entries.last.verified, isTrue);
      expect(entries.last.sizeBytes, greaterThan(100));
    });
  });

  test('DevicePreferencesStore round-trips and survives a restore', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    final fx = Fixture(db);
    await fx.installDevice();
    await fx.seedTree();
    final store = DevicePreferencesStore(db, fx.device);
    expect(await store.get('k'), isNull);
    await store.set('k', 'a');
    await store.set('k', 'b');
    expect(await store.get('k'), 'b');

    final service = BackupService(db, appVersion: 't');
    final bytes = await service.createBackup();
    await service.restore(bytes);
    expect(await store.get('k'), 'b', reason: 'device preferences are kept');
    await store.remove('k');
    expect(await store.get('k'), isNull);
  });
}
