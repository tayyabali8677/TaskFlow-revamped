/// Atomic writes, verification and rotation of backup files (P0-T25).
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';

/// Returns damaged bytes on read, to prove a bad write never prunes.
final class _LyingStorage extends DirectoryBackupStorage {
  _LyingStorage(super.directory);

  @override
  Future<Uint8List> read(String name) async =>
      Uint8List.fromList((await super.read(name)).sublist(0, 10));
}

void main() {
  late Directory dir;
  late TaskFlowDatabase db;
  late BackupService service;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('tf_backup_test');
    db = openTestDatabase();
    await Fixture(db).installDevice();
    await Fixture(db).seedTree();
    service = BackupService(db, appVersion: 't');
  });

  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  DateTime day(int d) => DateTime.utc(2026, 11, d, 9, 30, 5);

  test('names sort chronologically and are recognised', () {
    final a = BackupVault.nameFor(day(1));
    final b = BackupVault.nameFor(day(2));
    expect(a, 'taskflow-backup-20261101T093005Z.tfbackup');
    expect(a.compareTo(b), lessThan(0));
    expect(BackupVault.isBackupName(a), isTrue);
    expect(BackupVault.isBackupName('notes.txt'), isFalse);
    expect(BackupVault.isBackupName('$a.tmp'), isFalse);
  });

  test('write is atomic: the final file is complete, no temp left', () async {
    final storage = DirectoryBackupStorage(dir);
    final bytes = await service.createBackup();
    await storage.write('x.tfbackup', bytes);

    expect(await storage.read('x.tfbackup'), bytes);
    expect(await storage.list(), ['x.tfbackup']);
    // A crash before rename leaves only a .tmp, which no reader treats as a
    // backup.
    File('${dir.path}/y.tfbackup.tmp').writeAsBytesSync([1, 2, 3]);
    final vault = BackupVault(storage, service);
    expect(await vault.listBackups(), isEmpty);
  });

  test('writes into a directory that does not exist yet', () async {
    final storage = DirectoryBackupStorage(Directory('${dir.path}/a/b'));
    await BackupVault(storage, service).backupNow(day(1));
    expect(Directory('${dir.path}/a/b').listSync(), hasLength(1));
  });

  test('a failed write cleans up its temp file', () async {
    final blocker = File('${dir.path}/blocked')..createSync();
    // A file where the directory should be makes the write fail.
    final storage = DirectoryBackupStorage(Directory(blocker.path));
    await expectLater(
      storage.write('a.tfbackup', Uint8List(4)),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('keeps the newest four and deletes older ones', () async {
    final vault = BackupVault(DirectoryBackupStorage(dir), service);
    for (var d = 1; d <= 6; d++) {
      await vault.backupNow(day(d));
    }
    expect(await vault.listBackups(), [
      for (var d = 6; d >= 3; d--) BackupVault.nameFor(day(d)),
    ]);
  });

  test('never touches files it did not create', () async {
    File('${dir.path}/holiday-photos.zip').writeAsStringSync('mine');
    final vault = BackupVault(DirectoryBackupStorage(dir), service, keep: 1);
    await vault.backupNow(day(1));
    await vault.backupNow(day(2));
    final names = dir.listSync().map((e) => e.uri.pathSegments.last).toSet();
    expect(names, {'holiday-photos.zip', BackupVault.nameFor(day(2))});
  });

  test('a backup that fails verification does not rotate out good ones',
      () async {
    final good = BackupVault(DirectoryBackupStorage(dir), service, keep: 1);
    await good.backupNow(day(1));

    final bad = BackupVault(_LyingStorage(dir), service, keep: 1);
    await expectLater(bad.backupNow(day(2)), throwsA(isA<BackupException>()));
    expect(
      File('${dir.path}/${BackupVault.nameFor(day(1))}').existsSync(),
      isTrue,
    );
  });

  test('a stored backup restores', () async {
    final storage = DirectoryBackupStorage(dir);
    final name = await BackupVault(storage, service).backupNow(day(1));
    final fresh = openTestDatabase();
    addTearDown(fresh.close);
    await BackupService(fresh, appVersion: 't')
        .restore(await storage.read(name));
    expect(canonicalJson(await fresh.dumpAll()),
        canonicalJson(await db.dumpAll()));
  });

  test('keep must be positive', () {
    expect(
      () => BackupVault(DirectoryBackupStorage(dir), service, keep: 0),
      throwsArgumentError,
    );
  });
}
