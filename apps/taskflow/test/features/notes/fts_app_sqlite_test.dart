/// Note search on the app's own connection (P5-T14): the on-disk SQLite the
/// app opens, in a background isolate, must have FTS5 with the trigram
/// tokenizer, so a note is found by the middle of a word and by Chinese or
/// Japanese text. This runs on whatever platform the test runs on; the
/// Windows and Android builds are checked by hand (OWNER-CHECKLIST).
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/database_connection.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  late Directory dir;
  late TaskFlowDatabase db;
  late NoteRepository notes;
  late NoteSearchRepository search;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = await Directory.systemTemp.createTemp('tf-fts-');
    db = TaskFlowDatabase(openAppConnection(() async => dir));
    final device = DeviceId.generate();
    await db.into(db.device).insert(
          DeviceCompanion.insert(
            id: device.toString(),
            label: 'Test device',
            platform: 'test',
            createdAt: 1,
          ),
        );
    final sync = SyncContext(deviceId: device, wallClock: () => 1000);
    final tombstones = TombstoneService(db, sync);
    notes = NoteRepository(db, sync, tombstones);
    search = NoteSearchRepository(db, sync, tombstones);
  });

  tearDown(() async {
    await db.close();
    try {
      await dir.delete(recursive: true);
    } on FileSystemException {
      // A file lock on Windows is not the test's concern.
    }
  });

  test('the connection has FTS5 and the index is used', () async {
    expect(await NoteIndexer(db).ftsAvailable, isTrue);
  });

  test('a note is found by the middle of a word', () async {
    final n = await notes.create(
      title: 'Garden plans',
      body: deltaFromPlainText('Remember the rhododendrons by the fence'),
    );
    await notes.create(title: 'Other', body: deltaFromPlainText('nothing'));
    final hits = await search.search('dodend');
    expect(hits.map((h) => h.note.id), [n.id]);
    expect(hits.single.highlights, isNotEmpty);
  });

  test('Chinese and Japanese text is found', () async {
    final zh = await notes.create(
      title: '会议记录',
      body: deltaFromPlainText('我们讨论了预算和时间表'),
    );
    final ja = await notes.create(
      title: '読書メモ',
      body: deltaFromPlainText('この本は予算管理について書かれている'),
    );
    expect((await search.search('预算')).map((h) => h.note.id), [zh.id]);
    expect((await search.search('予算')).map((h) => h.note.id), [ja.id]);
  });

  test('a deleted note leaves the results, a restored one returns', () async {
    final n = await notes.create(
      title: 'Temporary',
      body: deltaFromPlainText('findable phrase'),
    );
    final deleted = await notes.delete(n.id);
    expect(await search.search('findable'), isEmpty);
    await notes.restore(n.id, expectedHlc: deleted.deleteHlc!);
    expect((await search.search('findable')).map((h) => h.note.id), [n.id]);
  });
}
