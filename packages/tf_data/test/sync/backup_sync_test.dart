/// Backup and restore with the sync bookkeeping in place (schema v4): the
/// bookkeeping never travels, a restore rebuilds it from the restored rows,
/// and a pre-v4 backup gets the deterministic membership ids.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:test/test.dart';
import 'package:tf_data/src/sync/membership_ids.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../support/fixture.dart';
import '../support/random_db.dart';

BackupService serviceFor(TaskFlowDatabase db) => BackupService(
      db,
      appVersion: '0.1.0+1',
      now: () => DateTime.utc(2026, 11, 2, 12),
    );

Uint8List tamper(Uint8List bytes, void Function(Map<String, Object?>) edit) {
  final doc =
      jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>;
  edit(doc);
  doc['sha256'] = crypto.sha256
      .convert(utf8.encode(canonicalJson(doc['tables'])))
      .toString();
  return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));
}

void main() {
  late TaskFlowDatabase source;
  late TaskFlowDatabase target;

  setUp(() async {
    source = openTestDatabase();
    target = openTestDatabase();
    await Fixture(source).installDevice();
    await Fixture(target).installDevice();
    await fillRandomly(source, Random(11));
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  Future<int> count(TaskFlowDatabase db, String sql) async =>
      (await db.customSelect(sql).getSingle()).read<int>('n');

  test('the bookkeeping tables are not in a backup', () async {
    // Make sure there is bookkeeping to leave out.
    expect(await count(source, 'SELECT COUNT(*) AS n FROM sync_field_clock'),
        greaterThan(0));
    await source.customStatement(
      "INSERT INTO sync_peer (peer_id) VALUES ('other-device')",
    );
    final m = await serviceFor(source)
        .inspect(await serviceFor(source).createBackup());
    expect(m.counts.keys.where((k) => k.startsWith('sync_')), isEmpty);
    expect(backupTablesInInsertOrder().where((t) => t.startsWith('sync_')),
        isEmpty);
  });

  test('restore rebuilds field clocks and the outbox from the restored rows',
      () async {
    // The target has its own history and its own peers.
    await fillRandomly(target, Random(5));
    await target.customStatement(
      "INSERT INTO sync_peer (peer_id, label) VALUES ('p1', 'Phone')",
    );
    await target.customStatement(
      "INSERT INTO sync_state (key, value) VALUES ('cursor.p1', '42')",
    );

    await serviceFor(target).restore(await serviceFor(source).createBackup());

    // Exactly the restored rows are queued, once each; clocks = row hlc.
    for (final spec in syncEnabledTables) {
      final tracked = await target.trackedColumns(spec.name);
      final rows = await target
          .customSelect('SELECT id, hlc FROM ${spec.name} ORDER BY id')
          .get();
      final queued = (await target.customSelect(
        'SELECT row_id FROM sync_outbox WHERE entity_table = ? '
        'ORDER BY row_id',
        variables: [Variable<String>(spec.name)],
      ).get())
          .map((r) => r.read<String>('row_id'))
          .toList();
      expect(queued, [for (final r in rows) r.read<String>('id')],
          reason: '${spec.name} outbox');
      final stale = await count(
        target,
        "SELECT COUNT(*) AS n FROM sync_field_clock c WHERE c.entity_table = "
        "'${spec.name}' AND (NOT EXISTS (SELECT 1 FROM ${spec.name} t WHERE "
        't.id = c.row_id AND t.hlc = c.hlc))',
      );
      expect(stale, 0, reason: '${spec.name}: no clock outlives its row');
      expect(
        await count(
          target,
          "SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = "
          "'${spec.name}'",
        ),
        rows.length * tracked.length,
        reason: '${spec.name}: a clock per column per row',
      );
    }

    // The relationship with the peers is this device's own.
    expect(await count(target, 'SELECT COUNT(*) AS n FROM sync_peer'), 1);
    expect(
        await count(target,
            "SELECT COUNT(*) AS n FROM sync_state WHERE key = 'cursor.p1'"),
        1);

    // The switches are back where they were: capture on, guards on.
    expect(
        await count(target, 'SELECT applying AS n FROM sync_apply_state'), 0);
    expect(
        await count(target,
            "SELECT COUNT(*) AS n FROM sync_state WHERE key = 'gc_running'"),
        0);
    final fixture = Fixture(target);
    await expectLater(
      target.customStatement('DELETE FROM areas'),
      throwsA(isA<SqliteException>()),
    );
    final before = await count(target, 'SELECT COUNT(*) AS n FROM sync_outbox');
    await AreaRepository(
      target,
      fixture.sync,
      TombstoneService(target, fixture.sync),
    ).create(name: 'after restore');
    expect(await count(target, 'SELECT COUNT(*) AS n FROM sync_outbox'),
        before + 1);
  });

  test('a restore clears the read positions and leaves the reconcile marker',
      () async {
    await target.customStatement(
      "INSERT INTO sync_state (key, value) VALUES ('sync.peer.p1', 'x'), "
      "('sync.peer.p2', 'y'), ('sync.seq', '7')",
    );
    await serviceFor(target).restore(await serviceFor(source).createBackup());

    // Every peer's log is read again; our own sequence number stays.
    expect(
        await count(target,
            "SELECT COUNT(*) AS n FROM sync_state WHERE key LIKE 'sync.peer.%'"),
        0);
    expect(
        await count(target,
            "SELECT COUNT(*) AS n FROM sync_state WHERE key = 'sync.seq'"),
        1);
    // The marker names the newest restored clock.
    final marker = jsonDecode((await target
            .customSelect(
                "SELECT value FROM sync_state WHERE key = '$restoreReconcileKey'")
            .getSingle())
        .read<String>('value')) as Map<String, Object?>;
    expect(marker['horizon'], (await target.maxHlc())!.toString());
    expect(marker['at'], DateTime.utc(2026, 11, 2, 12).millisecondsSinceEpoch);
  });

  test('restoring an empty database sets no marker', () async {
    final empty = openTestDatabase();
    addTearDown(empty.close);
    await Fixture(empty).installDevice();
    await serviceFor(target).restore(await serviceFor(empty).createBackup());
    expect(
        await count(target,
            "SELECT COUNT(*) AS n FROM sync_state WHERE key = '$restoreReconcileKey'"),
        0);
  });

  test('a restore that fails leaves the bookkeeping and the guards untouched',
      () async {
    await fillRandomly(target, Random(3));
    final clocksBefore =
        await count(target, 'SELECT COUNT(*) AS n FROM sync_field_clock');
    final bytes = await serviceFor(source).createBackup();
    // A backup pointing at rows it does not contain is rejected at the end of
    // the transaction, after the deletes and the rebuild.
    final broken = tamper(bytes, (doc) {
      final tables = doc['tables']! as Map<String, Object?>;
      final counts = doc['counts']! as Map<String, Object?>;
      final tasks =
          (tables['tasks']! as List<Object?>).cast<Map<String, Object?>>();
      tasks.first['project_id'] = 'no-such-project';
      expect(counts['tasks'], tasks.length);
    });
    await expectLater(serviceFor(target).restore(broken), throwsA(anything));
    expect(await count(target, 'SELECT COUNT(*) AS n FROM sync_field_clock'),
        clocksBefore);
    expect(
        await count(target,
            "SELECT COUNT(*) AS n FROM sync_state WHERE key = 'gc_running'"),
        0);
    expect(
        await count(target, 'SELECT applying AS n FROM sync_apply_state'), 0);
    await expectLater(
      target.customStatement('DELETE FROM areas'),
      throwsA(isA<SqliteException>()),
    );
  });

  test('a v3 backup restores with deterministic task_tags ids', () async {
    final f = Fixture(source);
    final tree = await f.seedTree();
    await source.customInsert(
      'INSERT INTO import_runs (id, started_at, source_sha256, '
      'mapping_version, status, report_json) '
      "VALUES ('run', 1, 's', 4, 'completed', '{}')",
    );
    await source.customInsert(
      'INSERT INTO import_records (legacy_collection, legacy_id, '
      'target_table, target_id, content_hash, target_hlc, run_id, '
      'mapping_version) '
      "VALUES ('tasks.tags', 'x', 'task_tags', '${tree.taskTagId}', 'h', "
      "'x', 'run', 4)",
    );
    final bytes = tamper(await serviceFor(source).createBackup(),
        (doc) => doc['schemaVersion'] = 3);

    await serviceFor(target).restore(bytes);

    final want = taskTagId(tree.taskId, tree.tagId).toString();
    expect(want, isNot(tree.taskTagId));
    expect(
        await target
            .customSelect(
                'SELECT id FROM task_tags WHERE '
                'task_id = ? AND tag_id = ? AND deleted_at IS NULL',
                variables: [
                  Variable<String>(tree.taskId),
                  Variable<String>(tree.tagId),
                ])
            .getSingle()
            .then((r) => r.read<String>('id')),
        want);
    expect(
      await target
          .customSelect(
              "SELECT target_id FROM import_records WHERE legacy_id = 'x'")
          .getSingle()
          .then((r) => r.read<String>('target_id')),
      want,
    );
    expect(await target.foreignKeyViolations(), isEmpty);
  });

  test('a current backup leaves membership ids alone', () async {
    final f = Fixture(source);
    final tree = await f.seedTree();
    await serviceFor(target).restore(await serviceFor(source).createBackup());
    expect(await Fixture(target).exists('task_tags', tree.taskTagId), isTrue);
  });

  group('membershipIdRewrites', () {
    MembershipRow row(String id, {bool live = false, String hlc = 'a'}) =>
        MembershipRow(id: id, taskId: 't', tagId: 'g', isLive: live, hlc: hlc);
    final det = taskTagId('t', 'g').toString();

    test('the live row wins, tombstones keep their ids', () {
      expect(
        membershipIdRewrites([
          row('x', hlc: 'z'),
          row('y', live: true, hlc: 'a'),
        ]),
        {'y': det},
      );
    });

    test('with no live row the newest tombstone wins, id breaks a tie', () {
      expect(membershipIdRewrites([row('x', hlc: 'a'), row('y', hlc: 'b')]),
          {'y': det});
      expect(membershipIdRewrites([row('q', hlc: 'a'), row('p', hlc: 'a')]),
          {'p': det});
    });

    test('an already deterministic pair is left alone', () {
      expect(membershipIdRewrites([row(det), row('x', hlc: 'z')]), isEmpty);
    });

    test('different pairs are independent', () {
      final out = membershipIdRewrites([
        row('a', live: true),
        const MembershipRow(
            id: 'b', taskId: 't2', tagId: 'g', isLive: true, hlc: 'a'),
      ]);
      expect(out, {'a': det, 'b': taskTagId('t2', 'g').toString()});
    });
  });
}
