import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as raw;
import 'package:taskflow/src/di/database_connection.dart';
import 'package:taskflow/src/di/pre_update_backup.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// Final audit: the pre-update copy is taken BEFORE the real migration runs
/// (the copy still holds the old schema and the old index text), the migrated
/// working file is v10 with the index rewritten, and a second launch makes no
/// second copy.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('tf_preupdate_mig_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('the copy holds the v9 bytes; the file then migrates to v10', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final file = File(p.join(dir.path, databaseFileName));

    // Build a database, then make it look like a v9 install: header 9 and an
    // index holding the text as typed.
    final seed = TaskFlowDatabase(NativeDatabase(file));
    final clock = SyncContext(
      deviceId: DeviceId.generate(),
      wallClock: () => 1700000000000,
    );
    await seed.into(seed.device).insert(
          DeviceCompanion.insert(
            id: clock.deviceId.toString(),
            label: 'd',
            platform: 'windows',
            createdAt: 1,
          ),
        );
    final notes = NoteRepository(seed, clock, TombstoneService(seed, clock));
    await notes.create(
      title: 'كِتَابٌ Canción',
      body: deltaFromPlainText('مَرْحَباً'),
    );
    await seed.customStatement(
      "UPDATE notes_fts SET title = 'كِتَابٌ Canción', body = 'مَرْحَباً'",
    );
    await seed.close();
    final h = raw.sqlite3.open(file.path);
    h.execute('PRAGMA wal_checkpoint(TRUNCATE)');
    h.execute('PRAGMA user_version = 9');
    h.close();
    final notesBefore = _rows(file, 'SELECT * FROM notes');

    final db = TaskFlowDatabase(
      openAppConnection(() async => dir, () => 10),
    );
    addTearDown(db.close);
    final idx =
        await db.customSelect('SELECT title, body FROM notes_fts').getSingle();
    expect(idx.read<String>('title'), foldText('كِتَابٌ Canción'));
    expect(idx.read<String>('body'), foldText('مَرْحَباً'));
    await db.close();

    final copies = Directory(p.join(dir.path, preUpdateBackupDirName))
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.sqlite'))
        .toList();
    expect(copies, hasLength(1));
    expect(p.basename(copies.single.path), startsWith('taskflow-v9-to-v10-'));
    final copy =
        raw.sqlite3.open(copies.single.path, mode: raw.OpenMode.readOnly);
    addTearDown(copy.close);
    expect(copy.select('PRAGMA user_version').single.values.single, 9);
    expect(copy.select('SELECT title FROM notes_fts').single['title'],
        'كِتَابٌ Canción',
        reason: 'the copy was taken before the index was rewritten');
    expect(copy.select('PRAGMA integrity_check').single.values.single, 'ok');
    expect(_rows(copies.single, 'SELECT * FROM notes'), notesBefore);

    expect(await readUserVersion(file), 10);

    // A second launch: no second copy, nothing changes.
    final again =
        TaskFlowDatabase(openAppConnection(() async => dir, () => 10));
    addTearDown(again.close);
    await again.customSelect('SELECT 1').get();
    expect(
      Directory(p.join(dir.path, preUpdateBackupDirName))
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.sqlite')),
      hasLength(1),
    );
  });
}

List<Map<String, Object?>> _rows(File f, String sql) {
  final db = raw.sqlite3.open(f.path, mode: raw.OpenMode.readOnly);
  try {
    return [for (final r in db.select(sql)) Map<String, Object?>.of(r)];
  } finally {
    db.close();
  }
}
