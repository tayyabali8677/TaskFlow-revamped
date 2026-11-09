import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:taskflow/src/di/pre_update_backup.dart';

/// A v8 database fixture: real SQLite file, `user_version` 8, one row.
File _makeV8(Directory dir) {
  final file = File(p.join(dir.path, 'taskflow.sqlite'));
  final db = sqlite3.open(file.path);
  db.execute('CREATE TABLE tasks (id TEXT PRIMARY KEY, title TEXT)');
  db.execute("INSERT INTO tasks VALUES ('t1', 'written before the update')");
  db.execute('PRAGMA user_version = 8');
  db.close();
  return file;
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('tf_preupdate_'));
  tearDown(() => dir.deleteSync(recursive: true));

  Directory backups() => Directory(p.join(dir.path, preUpdateBackupDirName));

  test('reads user_version from the header', () async {
    expect(await readUserVersion(_makeV8(dir)), 8);
    expect(await readUserVersion(File(p.join(dir.path, 'nope'))), isNull);
    final junk = File(p.join(dir.path, 'junk'))
      ..writeAsBytesSync(List.filled(200, 7));
    expect(await readUserVersion(junk), isNull);
  });

  test('older schema: copy is written, readable, and still v8', () async {
    final db = _makeV8(dir);
    final outcome = await backupBeforeSchemaChange(
      supportDir: dir,
      database: db,
      targetSchemaVersion: 9,
      now: () => DateTime.utc(2026, 11, 9, 8, 30, 15),
    );
    expect(outcome, PreUpdateBackupOutcome.backedUp);
    final copies = backups().listSync().whereType<File>().toList();
    expect(copies, hasLength(1));
    expect(p.basename(copies.single.path),
        'taskflow-v8-to-v9-20261109T083015Z.sqlite');

    final copy = sqlite3.open(copies.single.path, mode: OpenMode.readOnly);
    expect(copy.select('PRAGMA user_version').single.values.single, 8);
    expect(copy.select('SELECT title FROM tasks').single['title'],
        'written before the update');
    copy.close();
    // The working file is untouched.
    expect(await readUserVersion(db), 8);
  });

  test('same launch twice, and a current schema, make no second copy',
      () async {
    final db = _makeV8(dir);
    await backupBeforeSchemaChange(
        supportDir: dir, database: db, targetSchemaVersion: 9);
    // The app then migrates the file to 9.
    final raw = sqlite3.open(db.path)..execute('PRAGMA user_version = 9');
    raw.close();
    final again = await backupBeforeSchemaChange(
        supportDir: dir, database: db, targetSchemaVersion: 9);
    expect(again, PreUpdateBackupOutcome.notNeeded);
    expect(backups().listSync(), hasLength(1));
  });

  test('a stale header does not repeat the backup: the marker wins', () async {
    final db = _makeV8(dir); // header still says 8, as with an unflushed WAL
    await backupBeforeSchemaChange(
        supportDir: dir, database: db, targetSchemaVersion: 9);
    final outcome = await backupBeforeSchemaChange(
        supportDir: dir, database: db, targetSchemaVersion: 9);
    expect(outcome, PreUpdateBackupOutcome.notNeeded);
    expect(backups().listSync(), hasLength(1));
  });

  test('fresh install: no copy, marker recorded', () async {
    final outcome = await backupBeforeSchemaChange(
      supportDir: dir,
      database: File(p.join(dir.path, 'taskflow.sqlite')),
      targetSchemaVersion: 9,
    );
    expect(outcome, PreUpdateBackupOutcome.freshInstall);
    expect(backups().existsSync(), isFalse);
    expect(
        File(p.join(dir.path, schemaMarkerFileName)).readAsStringSync(), '9\n');
  });

  test('newer stored schema (downgrade) is left alone', () async {
    final db = _makeV8(dir);
    final outcome = await backupBeforeSchemaChange(
        supportDir: dir, database: db, targetSchemaVersion: 7);
    expect(outcome, PreUpdateBackupOutcome.notNeeded);
    expect(backups().existsSync(), isFalse);
  });

  test('a successive schema bump copies the -wal file and keeps only 3',
      () async {
    final db = _makeV8(dir);
    File('${db.path}-wal').writeAsBytesSync([1, 2, 3]);
    for (var v = 9; v <= 13; v++) {
      final r = await backupBeforeSchemaChange(
        supportDir: dir,
        database: db,
        targetSchemaVersion: v,
        now: () => DateTime.utc(2026, 11, v),
      );
      expect(r, PreUpdateBackupOutcome.backedUp, reason: 'v$v');
    }
    final mains = backups()
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.sqlite'))
        .map((f) => p.basename(f.path))
        .toList()
      ..sort();
    expect(mains, hasLength(3));
    expect(mains.first, contains('-to-v11-'));
    expect(File(p.join(backups().path, '${mains.first}-wal')).existsSync(),
        isTrue);
    expect(backups().listSync(), hasLength(6)); // 3 db + 3 wal, none orphaned
  });

  test('failure never throws', () async {
    final db = _makeV8(dir);
    // A file where the backup folder should be makes the copy fail.
    File(p.join(dir.path, preUpdateBackupDirName)).writeAsStringSync('x');
    final outcome = await backupBeforeSchemaChange(
        supportDir: dir, database: db, targetSchemaVersion: 9);
    expect(outcome, PreUpdateBackupOutcome.failed);
    // Marker not advanced, so the next launch retries.
    expect(File(p.join(dir.path, schemaMarkerFileName)).existsSync(), isFalse);
  });
}
