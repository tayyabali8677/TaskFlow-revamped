/// What only a real database shows about the Drift store: the row envelope,
/// foreign keys, the repositories reading merged data, constraints and the
/// merge-away marker.
library;

import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import 'support/drift_store_harness.dart';

const String _devB = 'bbbbbbbbbbbbbbbb';

String c(int ms, {int counter = 0, String dev = devA}) =>
    contractClock(ms, counter: counter, dev: dev);

void main() {
  late DriftHarness h;
  late RealRows k;
  late DriftReplicaStore s;

  setUp(() async {
    h = await DriftHarness.open();
    k = h.realRows;
    s = h.store;
  });
  tearDown(() => h.dispose());

  Future<String> dumpAll() async {
    final out = <String>[];
    for (final t in [
      ...syncEnabledTables.map((x) => x.name),
      'sync_field_clock',
      'sync_outbox',
      'sync_parked',
      'sync_conflict',
    ]) {
      for (final r in await h.db.customSelect('SELECT * FROM $t').get()) {
        out.add('$t ${jsonEncode(r.data)}');
      }
    }
    return (out..sort()).join('\n');
  }

  test('the row hlc is the newest field clock after a merge', () async {
    final base = k.task('t1', c(1));
    await s.applyBatch([base], nowMs: 5);
    final edited = contractEdit(base, 'title', 'new', c(9), prev: c(1));
    await s.applyBatch([edited], nowMs: 5);
    final row = (await h.db.customSelect('SELECT hlc FROM tasks WHERE id = ?',
            variables: [const Variable<String>('t1')]).getSingle())
        .read<String>('hlc');
    expect(row, c(9));
    expect((await s.read('tasks', 't1'))!.hlc, c(9));
    expect(await h.db.foreignKeyViolations(), isEmpty);
  });

  test('the row hlc never goes down when only an older field arrives',
      () async {
    final base = k.task('t1', c(5));
    await s.applyBatch([base], nowMs: 5);
    // A local write that changed no replicated column but advanced the row.
    await h.db
        .customStatement("UPDATE tasks SET hlc = '${c(50)}' WHERE id = 't1'");
    await s.applyBatch(
      [contractEdit(base, 'title', 'x', c(7), prev: c(5))],
      nowMs: 5,
    );
    final row = await h.db.customSelect('SELECT hlc FROM tasks').getSingle();
    expect(row.read<String>('hlc'), c(50));
  });

  test('foreign keys stay clean through a messy batch', () async {
    await s.applyBatch([
      k.subtask('s1', 't1', c(3)),
      k.task('t1', c(2), projectId: 'p1'),
      k.project('p1', c(1), areaId: 'a1'),
      k.area('a1', 'A', c(1)),
    ], nowMs: 5);
    expect(await h.db.foreignKeyViolations(), isEmpty);
    expect(await s.readParked(), isEmpty);
    expect(await s.read('subtasks', 's1'), isNotNull);
  });

  test('applying the same batch twice leaves every table as it was', () async {
    final rows = [
      k.area('a1', 'A', c(1)),
      k.project('p1', c(2), areaId: 'a1'),
      k.task('t1', c(3), projectId: 'p1'),
      contractDelete(k.subtask('s1', 't1', c(3)), c(8)),
      k.tag('g1', 'work', c(4)),
      k.membership('t1', 'g1', c(5)),
    ];
    await s.applyBatch(rows, nowMs: 5);
    final once = await dumpAll();
    await s.applyBatch(rows, nowMs: 5);
    await s.applyBatch(rows.reversed.toList(), nowMs: 5);
    expect(await dumpAll(), once);
  });

  test('repositories read merged data and keep the tombstone filter', () async {
    final peer = h.db;
    final tasks = TaskRepository(
      peer,
      h.sync,
      TombstoneService(peer, h.sync),
    );
    final t = k.task('t1', c(1));
    await s.applyBatch([t, k.task('t2', c(1))], nowMs: 5);
    expect((await tasks.find('t1'))!.title, 't');
    await s.applyBatch(
      [contractEdit(t, 'title', 'merged', c(4), prev: c(1))],
      nowMs: 5,
    );
    expect((await tasks.find('t1'))!.title, 'merged');
    await s.applyBatch([contractDelete(t, c(6))], nowMs: 5);
    expect(await tasks.find('t1'), isNull);
    expect((await tasks.listForProject(null)).map((x) => x.id), ['t2']);
  });

  test('a remote change is not captured, a local one afterwards is', () async {
    await s.applyBatch([k.area('a1', 'A', c(1))], nowMs: 5);
    expect(await h.outboxLength(), 0);
    expect(
      (await h.db
              .customSelect('SELECT applying AS a FROM sync_apply_state')
              .getSingle())
          .read<int>('a'),
      0,
    );
    final areas = AreaRepository(h.db, h.sync, TombstoneService(h.db, h.sync));
    await areas.create(name: 'mine');
    expect(await h.outboxLength(), 1);
  });

  test('field clocks and prev are stored exactly as received', () async {
    final t = contractEdit(
      k.task('t1', c(1)),
      'notes',
      'x',
      c(6, dev: _devB),
      prev: c(1),
      dev: _devB,
    );
    await s.applyBatch([t], nowMs: 5);
    final r = await h.db
        .customSelect(
          "SELECT hlc, prev_hlc FROM sync_field_clock WHERE entity_table = "
          "'tasks' AND row_id = 't1' AND column_name = 'notes'",
        )
        .getSingle();
    expect(r.read<String>('hlc'), c(6, dev: _devB));
    expect(r.read<String>('prev_hlc'), c(1));
    final all = await h.db
        .customSelect(
          "SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = "
          "'tasks' AND row_id = 't1'",
        )
        .getSingle();
    // One per replicated column plus deleted_at. The contract's task row is the
    // base task shape, so columns added by later phases (milestone_id, P4;
    // assignee_id and story_points, P7) are not in it and get no clock until a
    // row carries them.
    final carried = s.adapter
        .dataColumns('tasks')
        .where((col) =>
            col != 'milestone_id' &&
            col != 'assignee_id' &&
            col != 'story_points')
        .length;
    expect(all.read<int>('n'), carried + 1);
  });

  group('merge-away marker (deleted_at = 0)', () {
    test('repositories hide the row and a delete does nothing to it', () async {
      final tags = TagRepository(h.db, h.sync, TombstoneService(h.db, h.sync));
      final g = k.tag('g1', 'dup', c(1));
      await s.applyBatch([g], nowMs: 5);
      await s.applyBatch([derivedTombstone(g, mergedAway: true)], nowMs: 5);
      expect(await tags.find('g1'), isNull);
      expect(await tags.list(), isEmpty);
      // The name is free again.
      await tags.create(name: 'dup');
      // A delete finds nothing live and does not move the marker's clock.
      final before = await s.read('tags', 'g1');
      final counts =
          await TombstoneService(h.db, h.sync).softDelete('tags', 'g1');
      expect(counts.isEmpty, isTrue);
      expect(await s.read('tags', 'g1'), before);
      expect(before!.deletedAt.value, 0);
    });

    test('the collector purges it once it is old enough, retention aside',
        () async {
      final g = k.tag('g1', 'dup', c(1));
      await s.applyBatch([derivedTombstone(g, mergedAway: true)], nowMs: 5);
      // 0 is epoch zero: older than any retention window.
      final removed = await TombstoneCollector(h.db).purge(now: DateTime.now());
      expect(removed['tags'], 1);
    });

    test('tombstoneCounts counts it', () async {
      final g = k.tag('g1', 'dup', c(1));
      await s.applyBatch([derivedTombstone(g, mergedAway: true)], nowMs: 5);
      expect((await TombstoneCollector(h.db).tombstoneCounts())['tags'], 1);
    });
  });

  group('constraints', () {
    test('a live task number that is taken parks the row, not the batch',
        () async {
      final first = k.task('t1', c(1));
      final clash = contractEdit(
        k.task('t2', c(2)),
        'task_number',
        'T-t1',
        c(2),
      );
      final r = await s.applyBatch(
        [first, clash, k.area('a1', 'A', c(3))],
        nowMs: 5,
      );
      expect(r.parked.single.reason, ParkReason.constraint);
      expect(r.parked.single.ref.id, 't2');
      expect(await s.read('tasks', 't2'), isNull);
      expect(await s.read('areas', 'a1'), isNotNull);
      expect(await s.read('tasks', 't1'), isNotNull);
      expect((await s.readParked(reason: ParkReason.constraint)).length, 1);
      expect(await h.db.foreignKeyViolations(), isEmpty);
    });

    test('a tag that takes a live name is resolved, not parked', () async {
      await s.applyBatch([k.tag('g5', 'work', c(1))], nowMs: 5);
      final r = await s.applyBatch([k.tag('g2', 'work', c(2))], nowMs: 5);
      expect(r.parked, isEmpty);
      final live = await s.findLive('tags', 'name', 'work');
      expect(live.map((t) => t.id), ['g2']);
      final loser = (await s.read('tags', 'g5'))!;
      expect(loser.deletedAt.value, mergedAwayMarker);
      // The loser's tombstone is this device's own write: it will be sent.
      expect((await s.readOutbox()).rows.map((x) => x.id), ['g5']);
    });

    test('a tag that loses is stored as a tombstone and its rows follow',
        () async {
      await s.applyBatch([k.tag('g1', 'work', c(1))], nowMs: 5);
      final r = await s.applyBatch([k.tag('g9', 'work', c(2))], nowMs: 5);
      expect(r.parked, isEmpty);
      expect((await s.read('tags', 'g9'))!.deletedAt.value, mergedAwayMarker);
      expect((await s.findLive('tags', 'name', 'work')).single.id, 'g1');
    });
  });

  group('after a restore', () {
    Future<void> markRestore(String horizon) => s.setState(
          restoreReconcileKey,
          jsonEncode({'horizon': horizon, 'at': 1}),
        );

    test('a remote value that replaces a restored one is recorded', () async {
      final t = k.task('t1', c(1));
      await s.applyBatch([t], nowMs: 5);
      await markRestore(c(10));
      final edit = contractEdit(t, 'title', 'newer', c(20, dev: _devB),
          prev: c(1), dev: _devB);
      await s.applyBatch([edit], nowMs: 7);
      final held = await s.readConflicts();
      expect(held.map((x) => '${x.column}=${x.lostValue}'), ['title=t']);
      expect(held.single.lostHlc, c(1));
      expect(held.single.keptHlc, c(20, dev: _devB));
      // And the newer value is live: a restore never wins over a peer.
      expect((await s.read('tasks', 't1'))!.fields['title']!.value, 'newer');
    });

    test('a delete from a peer is recorded as a lost "live"', () async {
      final t = k.task('t1', c(1));
      await s.applyBatch([t], nowMs: 5);
      await markRestore(c(10));
      await s.applyBatch([contractDelete(t, c(20, dev: _devB), dev: _devB)],
          nowMs: 7);
      final held = await s.readConflicts();
      expect(held.single.column, 'deleted_at');
      expect(held.single.lostValue, isNull);
    });

    test(
        'older peer history is quiet; only the restored value is recorded once',
        () async {
      final t = k.task('t1', c(1));
      await s.applyBatch([t], nowMs: 5);
      await markRestore(c(10));
      // History older than the restored value loses quietly.
      await s.applyBatch([contractEdit(t, 'title', 'old', c(0, counter: 1))],
          nowMs: 7);
      // A value written after the restore is above the horizon.
      final fresh = contractEdit(t, 'title', 'after', c(30), prev: c(1));
      await s.applyBatch([fresh], nowMs: 7);
      await s.applyBatch([
        contractEdit(fresh, 'title', 'later', c(40, dev: _devB),
            prev: c(30), dev: _devB)
      ], nowMs: 7);
      // 'old' lost quietly; 'after' replaced the restored 't' (recorded);
      // 'later' replaced 'after', which was written after the restore.
      expect((await s.readConflicts()).map((x) => x.lostValue), ['t']);
    });

    test('without the marker nothing is recorded', () async {
      final t = k.task('t1', c(1));
      await s.applyBatch([t], nowMs: 5);
      await s.applyBatch([contractEdit(t, 'title', 'newer', c(20), prev: c(1))],
          nowMs: 7);
      expect(await s.readConflicts(), isEmpty);
    });
  });
}
