/// End to end, headless: provision, import, view, back up, mutate, restore,
/// refuse bad backups, re-import, restart. Plain `flutter test`, REAL zone.
///
/// What is real here, on purpose, because it is what a device runs:
/// - the database is a FILE opened through `openAppConnection`, i.e.
///   `NativeDatabase.createInBackground` (a background isolate), exactly as the
///   app does; only the directory differs (a temp dir instead of path_provider);
/// - the services come from the app's own providers and the controller under
///   test is the app's `BackupController`, so the order "verify, safety backup,
///   one restore transaction, refresh" is the shipped one;
/// - backups go through `AppBackupStorage` (temp file, flush, rename) into a
///   temp vault folder.
///
/// Nothing here uses `tester`, `pumpWidget` or `runAsync`: see
/// `docs/handoff/DECISIONS.md` ("restore hang") for why that matters.
///
/// Run: `cd apps/taskflow && flutter test test/e2e/data_lifecycle_test.dart`
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:taskflow/src/di/data_busy.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/database_connection.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/settings/data_backup/backup_controller.dart';
import 'package:taskflow/src/features/today/today_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_import/tf_import.dart';

/// The pinned "today": the day most of the synthetic fixture's tasks fall due.
final _today = LocalDate(2026, 11, 10);

/// Tables a re-import must not change. `import_runs` legitimately gains a row
/// (the attempt is recorded); everything else must stay byte for byte.
const _runHistory = {'import_runs'};

Map<String, Object?> _fixture(String name) => jsonDecode(
      File('../../packages/tf_import/test/fixtures/synthetic/$name.json')
          .readAsStringSync(),
    ) as Map<String, Object?>;

/// The rich fixture with the money records that cannot reconcile on purpose
/// (negative, sub-minor, orphaned, float noise) replaced by one clean account,
/// so the whole file reconciles to MATCH and an import is not blocked.
Map<String, Object?> _cleanRich() {
  final json = _fixture('rich');
  json['financeAccounts'] = [
    {
      'id': '00000000-0000-4000-8000-000000000501',
      'name': 'Fixture Wallet',
      'type': 'cash',
      'balance': 1500.5,
      'baseBalance': 1000,
      'createdAt': '2026-10-01T08:00:00.000Z',
      'updatedAt': '2026-10-15T12:30:00.000Z',
    },
  ];
  json['financeTransactions'] = [
    {
      'id': '00000000-0000-4000-8000-000000000523',
      'accountId': '00000000-0000-4000-8000-000000000501',
      'amount': 500.5,
      'type': 'income',
      'date': '2026-10-10',
      'createdAt': '2026-10-10T08:00:00.000Z',
      'updatedAt': '2026-10-10T08:00:00.000Z',
    },
  ];
  json['financeTransfers'] = <Object?>[];
  return json;
}

Uint8List _bytes(Map<String, Object?> json) =>
    Uint8List.fromList(utf8.encode(jsonEncode(json)));

/// One "install": a temp app-support dir, and a provider container wired like
/// the app's, with only the directory and the clock replaced.
final class Install {
  Install(this.root);

  final Directory root;
  DateTime now = DateTime.utc(2026, 11, 1, 9);
  late ProviderContainer c;

  Directory get support => Directory(p.join(root.path, 'support'));
  File get dbFile => File(p.join(support.path, databaseFileName));

  /// (Re)starts the app: a fresh container, i.e. a fresh background isolate
  /// and a fresh sync clock, over the same files.
  Future<void> start() async {
    c = ProviderContainer(
      // Fail at once like the app does (main.dart), no retry spinner.
      retry: (a, b) => null,
      overrides: [
        appSupportDirectoryProvider.overrideWithValue(() async => support),
        backupStorageProvider.overrideWithValue(
          AppBackupStorage(
            () async => Directory(p.join(support.path, 'backups')),
          ),
        ),
        sourceArchiveProvider.overrideWithValue(
          AppSourceArchive(
            () async => Directory(p.join(support.path, 'import-source')),
          ),
        ),
        appVersionProvider.overrideWith((ref) async => 'e2e'),
        platformKindProvider.overrideWithValue(TfPlatformKind.desktop),
        clockProvider.overrideWithValue(() => now),
        todayProvider.overrideWithValue(_today),
      ],
    );
    await c.read(syncContextProvider.future);
  }

  /// Stops the app: disposing the container closes the database and with it
  /// the background isolate.
  Future<void> stop() async {
    c.dispose();
    // Let the isolate shut down and release the file.
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }

  Future<TaskFlowDatabase> get db => c.read(databaseProvider.future);
  Future<SyncContext> get sync => c.read(syncContextProvider.future);
  TaskRepository get tasks => c.read(taskRepositoryProvider);
  BackupController get backups => c.read(backupControllerProvider.notifier);

  Future<BackupService> get service => c.read(backupServiceProvider.future);
  Future<BackupVault> get vault => c.read(backupVaultProvider.future);

  /// Every backed-up table, row by row (device-local tables excluded by
  /// `dumpAll` itself).
  Future<Map<String, List<Map<String, Object?>>>> dump() async =>
      (await db).dumpAll();

  Future<List<String>> openTodayTitles() async => [
        for (final t in await tasks.listDueOrOverdue(_today)) t.title,
      ]..sort();

  Future<List<String>> allTitles() async {
    final all = await (await db).select((await db).tasks).get();
    return [
      for (final t in all)
        if (t.deletedAt == null && !t.isTemplate) t.title,
    ]..sort();
  }

  /// Advances the app clock, so two backups never share a file name.
  void tick() => now = now.add(const Duration(minutes: 1));

  Future<PendingRestore> pendingFromVault(String name) async {
    final bytes = await (await vault).storage.read(name);
    final manifest = (await service).inspect(bytes);
    return PendingRestore(bytes, await manifest);
  }

  /// Waits (real time) until [test] is true; fails with [what] otherwise.
  Future<void> eventually(
    FutureOr<bool> Function() test,
    String what,
  ) async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(deadline)) {
      if (await test()) return;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    fail('Timed out waiting for: $what');
  }
}

Uint8List _regzip(Map<String, Object?> doc) =>
    Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));

Map<String, Object?> _unzip(Uint8List bytes) =>
    jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>;

void main() {
  late Directory tmp;
  late Install app;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('taskflow-e2e-');
    app = Install(tmp);
    await app.start();
  });

  tearDown(() async {
    try {
      await app.stop();
    } on Object {
      // Already stopped by the test.
    }
    if (tmp.existsSync()) await tmp.delete(recursive: true);
  });

  /// Imports the clean fixture through the pipeline, the way the screen does:
  /// preflight, dry run, run.
  Future<ImportReport> importClean() async {
    final pipeline = await app.c.read(importPipelineProvider.future);
    final bytes = _bytes(_cleanRich());
    final source = LegacySource.fromBytes(bytes);
    pipeline.preflight(source);
    await pipeline.dryRun(source);
    return pipeline.run(source, originalBytes: bytes, today: _today);
  }

  group('provision and import', () {
    test('first launch: file-backed db, one device row, FKs on, WAL', () async {
      final db = await app.db;
      expect(app.dbFile.existsSync(), isTrue, reason: 'a real file on disk');
      expect(await db.foreignKeysEnabled(), isTrue);
      final mode = await db.customSelect('PRAGMA journal_mode').getSingle();
      expect(mode.data.values.first, 'wal');
      final device = await db.select(db.device).get();
      expect(device, hasLength(1));
      expect((await app.c.read(deviceProvider.future)).toString(),
          device.single.id);
    });

    test('preflight, dry run and run agree; reconciliation is MATCH', () async {
      final pipeline = await app.c.read(importPipelineProvider.future);
      final bytes = _bytes(_cleanRich());
      final source = LegacySource.fromBytes(bytes);

      final pre = pipeline.preflight(source);
      expect(pre.counts['tasks'], 9);
      expect(pre.counts['financeAccounts'], 1);

      final before = await app.dump();
      final plan = await pipeline.dryRun(source);
      expect(plan.blocksRun, isFalse);
      expect(plan.finance!.accounts.single.status,
          AccountReconciliationStatus.match);
      expect(await app.dump(), before, reason: 'a dry run writes nothing');

      final report = await pipeline.run(
        source,
        originalBytes: bytes,
        today: _today,
      );
      expect(report.status, ImportRunStatus.completed);
      expect(report.applied, isTrue);
      expect(report.finance!.accounts.single.status,
          AccountReconciliationStatus.match);
      for (final col in report.collections) {
        expect(col.balanced, isTrue,
            reason: '${col.key} accounts for its rows');
      }
      // Counts landed in the database.
      final db = await app.db;
      final tasksReport = report.tables.singleWhere((t) => t.table == 'tasks');
      final stored =
          await db.customSelect('SELECT COUNT(*) n FROM tasks').getSingle();
      expect(stored.read<int>('n'), tasksReport.live,
          reason: 'the report and the database agree on the task count');
      expect(tasksReport.counts.created, tasksReport.planned);
      expect(await app.allTitles(), contains('Fixture task one'));
      final accounts =
          await db.customSelect('SELECT COUNT(*) n FROM accounts').getSingle();
      expect(accounts.read<int>('n'), 1);
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('Today and the smart views show the imported tasks', () async {
      await importClean();
      expect(
          await app.openTodayTitles(),
          containsAll([
            'Fixture task one',
            'Fixture tag collisions',
            'Fixture offset schedule',
          ]));
      expect(await app.openTodayTitles(),
          isNot(contains('Fixture completed task')),
          reason: 'completed is not open');
      expect(await app.openTodayTitles(), isNot(contains('Fixture no number')),
          reason: 'cancelled is not open');

      final todayView =
          await app.tasks.watchSmartView(SmartView.today, today: _today).first;
      expect(todayView.map((t) => t.title), contains('Fixture task one'));
      final counts = await app.tasks.countsBySmartView(_today);
      expect(counts[SmartView.all], greaterThanOrEqualTo(6));

      // The Today screen's own provider folds the same streams.
      final sub = app.c.listen(todayDataProvider, (a, b) {});
      addTearDown(sub.close);
      await app.eventually(
        () => sub.read().hasValue,
        'todayDataProvider has data',
      );
      final data = sub.read().requireValue;
      expect(data.hasAnyTask, isTrue);
      expect(
        [...data.overdue, ...data.dueToday].map((t) => t.title),
        contains('Fixture task one'),
      );
    });

    test('a second import of the same file creates zero new rows', () async {
      await importClean();
      final before = await app.dump();

      final second = await importClean();
      expect(second.status, ImportRunStatus.completed);
      final after = await app.dump();

      for (final t in before.keys.where((t) => !_runHistory.contains(t))) {
        expect(after[t], before[t], reason: 'table $t unchanged');
      }
      expect(after['import_runs']!.length, before['import_runs']!.length + 1,
          reason: 'only the attempt itself is recorded');
      for (final table in second.tables) {
        expect(table.counts.created, 0, reason: '${table.table} created');
        expect(table.counts.updated, 0, reason: '${table.table} updated');
      }
    });
  });

  group('back up, mutate, restore', () {
    test('restore returns the exact pre-mutation state', () async {
      await importClean();
      final snapshot = await app.dump();
      final snapshotMaxHlc = (await (await app.db).maxHlc())!;

      // (c) back up now, through the controller the screen uses.
      app.tick();
      await app.backups.backUpNow();
      expect(app.c.read(backupControllerProvider).notice?.kind,
          BackupNoticeKind.backedUp);
      final names = await (await app.vault).listBackups();
      expect(names, hasLength(1));
      final backupName = names.single;

      // Mutate: create, complete, delete.
      final created = await app.tasks.create(
        title: 'Created after backup',
        dueDate: _today,
      );
      final one = (await app.tasks.listDueOrOverdue(_today))
          .firstWhere((t) => t.title == 'Fixture task one');
      await app.tasks.complete(one.id);
      final victim = (await app.tasks.listDueOrOverdue(_today))
          .firstWhere((t) => t.title == 'Fixture tag collisions');
      await app.tasks.delete(victim.id);
      expect(await app.allTitles(), contains('Created after backup'));
      expect(await app.allTitles(), isNot(contains('Fixture tag collisions')));
      expect(await app.dump(), isNot(snapshot));
      expect(created.id, isNotEmpty);

      // A live Today stream, as the screen holds one, must follow the restore.
      final sub = app.c.listen(todayDataProvider, (a, b) {});
      addTearDown(sub.close);
      List<String> shown() => sub.read().hasValue
          ? [
              ...sub.read().requireValue.overdue,
              ...sub.read().requireValue.dueToday,
            ].map((t) => t.title).toList()
          : const [];
      await app.eventually(
        () => shown().contains('Created after backup'),
        'Today shows the new task',
      );
      expect(shown(), isNot(contains('Fixture task one')),
          reason: 'completed before the restore');

      // (d) restore, as the confirmed screen does.
      app.tick();
      final pending = await app.pendingFromVault(backupName);
      await app.backups.restore(pending).timeout(
            const Duration(seconds: 30),
            onTimeout: () => fail('restore hung in the real zone'),
          );
      final notice = app.c.read(backupControllerProvider).notice;
      expect(notice?.kind, BackupNoticeKind.restored);
      expect(app.c.read(dataBusyProvider), isNull, reason: 'flag released');

      // Row-level equality across every backed-up table.
      expect(await app.dump(), snapshot);
      expect(await app.allTitles(), isNot(contains('Created after backup')));
      expect(await app.allTitles(), contains('Fixture tag collisions'));
      expect(await (await app.db).foreignKeyViolations(), isEmpty);

      // The safety backup of the mutated state is in the vault too.
      expect(await (await app.vault).listBackups(), hasLength(2));

      // Today follows: through the stream re-query and the provider refresh.
      await app.eventually(
        () =>
            shown().contains('Fixture task one') &&
            !shown().contains('Created after backup'),
        'Today shows the restored state',
      );

      // The clock: a new write sorts after every restored row.
      final fresh = await app.tasks.create(title: 'After restore');
      expect(fresh.hlc.compareTo(snapshotMaxHlc.toString()), greaterThan(0));
      expect(
        (await app.sync).lastIssued.compareTo(snapshotMaxHlc),
        greaterThanOrEqualTo(0),
      );
    });

    test('restoring a backup from a clock far ahead moves this clock past it',
        () async {
      await importClean();
      final deviceId = (await app.sync).deviceId;
      final db = await app.db;

      // Another "device" whose wall clock runs a year ahead writes a row.
      final aheadMillis = DateTime.utc(2027, 11, 1).millisecondsSinceEpoch;
      final ahead =
          SyncContext(deviceId: deviceId, wallClock: () => aheadMillis);
      final aheadTasks = TaskRepository(db, ahead, TombstoneService(db, ahead));
      await aheadTasks.create(title: 'From the future');
      final futureMax = (await db.maxHlc())!;
      expect(futureMax.millis, greaterThanOrEqualTo(aheadMillis));

      app.tick();
      await app.backups.backUpNow();
      final name = (await (await app.vault).listBackups()).single;

      // Wipe the future row so only the restore can reintroduce it.
      final row = (await app.tasks.listForProject(null))
          .firstWhere((t) => t.title == 'From the future');
      await app.stop();
      await app.start();
      // After a restart the clock is seeded from the stored max (future row
      // included), so remove it physically to get a clock that is behind.
      final rawDb = await app.db;
      await rawDb.withPhysicalDeleteAllowed(
        () => rawDb.withCaptureSuspended(
          () =>
              rawDb.customStatement('DELETE FROM tasks WHERE id = ?', [row.id]),
        ),
      );
      await app.stop();
      await app.start();
      final behind = await app.sync;
      expect(behind.lastIssued.compareTo(futureMax), lessThan(0),
          reason: 'precondition: this clock has not seen the future row');

      app.tick();
      await app.backups.restore(await app.pendingFromVault(name));
      expect(app.c.read(backupControllerProvider).notice?.kind,
          BackupNoticeKind.restored);

      final fresh = await app.tasks.create(title: 'After far-ahead restore');
      expect(fresh.hlc.compareTo(futureMax.toString()), greaterThan(0),
          reason: 'a new write must sort after every restored row');
    });
  });

  group('bad backups are refused and change nothing', () {
    Future<Uint8List> goodBackup() async {
      await importClean();
      return (await app.service).createBackup();
    }

    Future<void> expectRefused(
      Uint8List bytes,
      BackupErrorKind kind,
      String vaultName,
    ) async {
      final before = await app.dump();
      final hlcBefore = await (await app.db).maxHlc();
      final backupsBefore = await (await app.vault).listBackups();

      // The service refuses it.
      await expectLater(
        (await app.service).restore(bytes),
        throwsA(isA<BackupException>().having((e) => e.kind, 'kind', kind)),
      );
      // So does the screen's path: opening it from the vault yields no
      // confirm dialog, only a notice.
      await (await app.vault).storage.write(vaultName, bytes);
      final pending = await app.backups.openVaultBackup(vaultName);
      expect(pending, isNull);
      expect(app.c.read(backupControllerProvider).notice?.kind,
          BackupNoticeKind.rejected);
      expect(app.c.read(backupControllerProvider).notice?.rejection, kind);

      expect(await app.dump(), before, reason: 'data untouched');
      expect(await (await app.db).maxHlc(), hlcBefore);
      expect(app.c.read(dataBusyProvider), isNull);
      expect(
        (await (await app.vault).listBackups())
            .where((n) => !backupsBefore.contains(n)),
        [vaultName],
        reason: 'no safety backup or other file was made',
      );
    }

    test('a damaged file (truncated gzip) is refused as corrupt', () async {
      final good = await goodBackup();
      final truncated = Uint8List.sublistView(good, 0, good.length ~/ 2);
      await expectRefused(
        truncated,
        BackupErrorKind.corrupt,
        'taskflow-backup-20261101T100000Z.tfbackup',
      );
    });

    test('an edited file fails its checksum', () async {
      final good = await goodBackup();
      final doc = _unzip(good);
      final tasks =
          (doc['tables']! as Map<String, Object?>)['tasks']! as List<Object?>;
      (tasks.first! as Map<String, Object?>)['title'] = 'Tampered';
      await expectRefused(
        _regzip(doc),
        BackupErrorKind.checksumMismatch,
        'taskflow-backup-20261101T100100Z.tfbackup',
      );
    });

    test('a newer-schema backup is refused with an update message', () async {
      final good = await goodBackup();
      final doc = _unzip(good)
        ..['schemaVersion'] = (await app.db).schemaVersion + 1;
      await expectRefused(
        _regzip(doc),
        BackupErrorKind.newerVersion,
        'taskflow-backup-20261101T100200Z.tfbackup',
      );
    });

    test('a newer file-format backup is refused too', () async {
      final good = await goodBackup();
      final doc = _unzip(good)..['formatVersion'] = backupFormatVersion + 1;
      await expectRefused(
        _regzip(doc),
        BackupErrorKind.newerVersion,
        'taskflow-backup-20261101T100300Z.tfbackup',
      );
    });
  });

  group('restart', () {
    test('close, reopen the file: data intact, same device, clock seeded',
        () async {
      await importClean();
      app.tick();
      await app.backups.backUpNow();
      final deviceBefore = (await app.c.read(deviceProvider.future)).toString();
      final snapshot = await app.dump();
      final hlcBefore = (await (await app.db).maxHlc())!;
      final titles = await app.allTitles();
      final backupNames = await (await app.vault).listBackups();

      await app.stop();
      await app.start(); // a new container and a new background isolate

      expect(app.dbFile.existsSync(), isTrue);
      expect(
          (await app.c.read(deviceProvider.future)).toString(), deviceBefore);
      expect(await (await app.db).select((await app.db).device).get(),
          hasLength(1));
      expect(await app.dump(), snapshot);
      expect(await app.allTitles(), titles);
      expect(await (await app.db).foreignKeyViolations(), isEmpty);
      expect(await (await app.vault).listBackups(), backupNames);

      // The clock restarts at the stored max, never behind its own data.
      expect((await app.sync).lastIssued.compareTo(hlcBefore),
          greaterThanOrEqualTo(0));
      final next = await app.tasks.create(title: 'After restart');
      expect(next.hlc.compareTo(hlcBefore.toString()), greaterThan(0));
    });

    test('a restored database survives a restart', () async {
      await importClean();
      app.tick();
      await app.backups.backUpNow();
      final name = (await (await app.vault).listBackups()).single;
      final snapshot = await app.dump();
      await app.tasks.create(title: 'Doomed');

      app.tick();
      await app.backups.restore(await app.pendingFromVault(name));
      expect(app.c.read(backupControllerProvider).notice?.kind,
          BackupNoticeKind.restored);

      await app.stop();
      await app.start();
      expect(await app.dump(), snapshot);
      expect(await app.allTitles(), isNot(contains('Doomed')));
    });
  });
}
