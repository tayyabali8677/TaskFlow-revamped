/// The behaviour every [ReplicaStore] must show, as one suite.
///
/// `InMemoryReplicaStore` (tf_sync) and the Drift store (tf_data) both run it,
/// so "the same contract" is a fact the tests enforce and not a comment. A
/// store supplies a [ReplicaStoreHarness]; the suite only uses tables and
/// columns every task-domain schema has: `areas.name`, `projects.area_id`,
/// `tasks.title/notes/project_id` and `subtasks.title/task_id`.
// package:test would pin the app's build_runner out of resolution, and the
// app's flutter_test already pins test_api, so this one file uses test_api.
// ignore_for_file: deprecated_member_use
library;

import 'package:matcher/expect.dart';
import 'package:test_api/test_api.dart';
import 'package:tf_domain/tf_domain.dart' show Hlc;

import '../core/derive.dart';
import '../core/field_value.dart';
import '../core/replica_store.dart';
import '../core/row_state.dart';
import '../core/schema_descriptor.dart' show DescriptorException;

/// Builds rows in the shape of the schema under test. Every field of the
/// table is written at [at]; the row is live.
abstract class ContractRows {
  RowState area(String id, String name, String at, {String dev});
  RowState project(String id, String at, {String? areaId});
  RowState task(String id, String at, {String? projectId});
  RowState subtask(String id, String taskId, String at);
}

/// One store under test, with the few things the suite cannot do through the
/// [ReplicaStore] interface.
abstract class ReplicaStoreHarness {
  ReplicaStore get store;
  ContractRows get rows;

  /// A fresh reading of the device clock (the next local stamp).
  String issueClock();

  /// Replaces rows with this device's own writes and queues them for
  /// publishing, the way a repository write does.
  Future<void> writeLocal(List<RowState> rows);

  /// Rows queued for publishing.
  Future<int> outboxLength();

  Future<void> dispose();
}

typedef ReplicaStoreHarnessFactory = Future<ReplicaStoreHarness> Function();

const String _devA = 'aaaaaaaaaaaaaaaa';
const String _devB = 'bbbbbbbbbbbbbbbb';

/// A canonical clock for a test.
String contractClock(int millis, {int counter = 0, String dev = _devA}) =>
    '${millis.toRadixString(16).padLeft(12, '0')}-'
    '${counter.toRadixString(16).padLeft(4, '0')}-$dev';

/// A row with one field replaced by a write at [clock].
RowState contractEdit(
  RowState r,
  String column,
  Object? value,
  String clock, {
  String? prev,
  String dev = _devA,
  int updatedAt = 2000,
}) =>
    RowState(
      table: r.table,
      id: r.id,
      fields: {...r.fields, column: FieldValue(value, clock, prev: prev)},
      deletedAt: r.deletedAt,
      updatedAt: updatedAt,
      lastDeviceId: dev,
    );

/// [r] tombstoned by a write at [clock].
RowState contractDelete(
  RowState r,
  String clock, {
  int when = 5000,
  String dev = _devA,
}) =>
    RowState(
      table: r.table,
      id: r.id,
      fields: r.fields,
      deletedAt: FieldValue(when, clock, prev: r.deletedAt.hlc),
      updatedAt: when,
      lastDeviceId: dev,
    );

RowState _foreign(String table, String id, {Map<String, FieldValue>? fields}) =>
    RowState(
      table: table,
      id: id,
      fields: fields ?? const {},
      deletedAt: FieldValue(null, contractClock(1)),
      updatedAt: 1,
      lastDeviceId: _devA,
    );

/// Registers the suite under [name].
void runReplicaStoreContract(String name, ReplicaStoreHarnessFactory create) {
  group('ReplicaStore contract: $name', () {
    late ReplicaStoreHarness h;
    late ContractRows k;
    late ReplicaStore s;

    setUp(() async {
      h = await create();
      k = h.rows;
      s = h.store;
    });
    tearDown(() => h.dispose());

    String c(int ms, {int counter = 0, String dev = _devA}) =>
        contractClock(ms, counter: counter, dev: dev);

    group('applyBatch', () {
      test('inserts unknown rows, merges known ones, reports what changed',
          () async {
        final r1 = await s.applyBatch([k.area('a1', 'x', c(1))], nowMs: 5);
        expect(r1.changed.map((r) => r.id), ['a1']);
        final r2 = await s.applyBatch(
          [contractEdit(k.area('a1', 'x', c(1)), 'name', 'y', c(2))],
          nowMs: 5,
        );
        expect(r2.changed.single.fields['name']!.value, 'y');
        final r3 = await s.applyBatch([k.area('a1', 'old', c(1))], nowMs: 5);
        expect(r3.changed, isEmpty);
        expect((await s.read('areas', 'a1'))!.fields['name']!.value, 'y');
      });

      test('what is stored reads back exactly, clocks included', () async {
        final a = contractEdit(
          k.area('a1', 'x', c(1)),
          'name',
          'y',
          c(7),
          prev: c(1),
        );
        await s.applyBatch([a], nowMs: 5);
        final got = (await s.read('areas', 'a1'))!;
        expect(got.fields['name'], FieldValue('y', c(7), prev: c(1)));
        expect(got.deletedAt, FieldValue(null, c(1)));
        expect(got.lastDeviceId, a.lastDeviceId);
        expect(got.updatedAt, a.updatedAt);
      });

      test('applying the same rows again changes nothing and queues nothing',
          () async {
        final rows = [k.area('a1', 'x', c(1)), k.task('t1', c(2))];
        await s.applyBatch(rows, nowMs: 5);
        final again = await s.applyBatch(rows, nowMs: 5);
        expect(again.changed, isEmpty);
        expect(await h.outboxLength(), 0);
      });

      test('remote rows never enter the outbox; captured rows do', () async {
        await s.applyBatch([k.area('a1', 'x', c(1))], nowMs: 5);
        expect((await s.readOutbox()).isEmpty, isTrue);
        await s.applyBatch(
          [k.area('a2', 'y', c(2))],
          options: const ApplyOptions(capture: true),
          nowMs: 5,
        );
        expect((await s.readOutbox()).rows.map((r) => r.id), ['a2']);
      });

      test('feeds remote clocks into the device clock', () async {
        await s.applyBatch([k.area('a1', 'x', c(900, dev: _devB))], nowMs: 5);
        expect(h.issueClock().compareTo(c(900, dev: _devB)), greaterThan(0));
      });

      test('rejects rows outside the schema', () async {
        await expectLater(
          s.applyBatch([_foreign('nope', 'x')], nowMs: 5),
          throwsA(isA<DescriptorException>()),
        );
        final a = k.area('a1', 'x', c(1));
        await expectLater(
          s.applyBatch([
            _foreign(
              'areas',
              'a1',
              fields: {...a.fields, 'secret': FieldValue(1, c(1))},
            ),
          ], nowMs: 5),
          throwsA(isA<DescriptorException>()),
        );
      });

      test('a long text loser is reported once', () async {
        final base = k.task('t1', c(1));
        await s.applyBatch([base], nowMs: 5);
        final a = contractEdit(base, 'notes', 'from a', c(5), prev: c(1));
        final b = contractEdit(
          base,
          'notes',
          'from b',
          c(6, dev: _devB),
          prev: c(1),
          dev: _devB,
        );
        final r1 = await s.applyBatch([a, b], nowMs: 5);
        expect(r1.conflicts.map((x) => x.lostValue), ['from a']);
        final r2 = await s.applyBatch([a, b], nowMs: 5);
        expect(r2.conflicts, isEmpty);
        final held = await s.readConflicts();
        expect(held.length, 1);
        expect(held.single.lostValue, 'from a');
        expect(held.single.lostHlc, c(5));
        expect(held.single.keptHlc, c(6, dev: _devB));
      });

      test('a failed batch changes nothing', () async {
        await expectLater(
          s.applyBatch(
            [k.area('a1', 'x', c(1)), _foreign('nope', 'x')],
            nowMs: 5,
          ),
          throwsA(isA<Object>()),
        );
        expect(await s.read('areas', 'a1'), isNull);
      });
    });

    group('missing parents', () {
      test('a child waits for its parent and is applied when it arrives',
          () async {
        final r1 = await s.applyBatch([k.subtask('s1', 't1', c(2))], nowMs: 9);
        expect(r1.changed, isEmpty);
        expect(r1.parked.single.reason, ParkReason.missingParent);
        expect(await s.read('subtasks', 's1'), isNull);

        final r2 = await s.applyBatch([k.task('t1', c(1))], nowMs: 9);
        expect(r2.changed.map((r) => r.id).toSet(), {'t1', 's1'});
        expect(await s.readParked(), isEmpty);
      });

      test('order inside one batch does not matter', () async {
        await s.applyBatch(
          [k.subtask('s1', 't1', c(2)), k.task('t1', c(1))],
          nowMs: 9,
        );
        expect(await s.read('subtasks', 's1'), isNotNull);
      });

      test('two parked states of one row are merged', () async {
        final s1 = k.subtask('s1', 't1', c(2));
        await s.applyBatch([s1], nowMs: 9);
        await s.applyBatch(
          [contractEdit(s1, 'title', 'newer', c(3))],
          nowMs: 9,
        );
        await s.applyBatch([k.task('t1', c(1))], nowMs: 9);
        expect(
          (await s.read('subtasks', 's1'))!.fields['title']!.value,
          'newer',
        );
      });
    });

    group('orphan guard', () {
      test('a live child arriving under a deleted parent is tombstoned',
          () async {
        final t = k.task('t1', c(1));
        await s.applyBatch([contractDelete(t, c(5), dev: _devB)], nowMs: 9);
        await s.applyBatch([k.subtask('s1', 't1', c(2))], nowMs: 9);
        final sub = (await s.read('subtasks', 's1'))!;
        expect(sub.isDeleted, isTrue);
        // The derived tombstone copies the parent's, and is queued to publish.
        expect(sub.deletedAt.hlc, c(5));
        expect((await s.readOutbox()).rows.map((r) => r.id), ['s1']);
      });

      test('deleting a parent tombstones its live children, to a fixpoint',
          () async {
        await s.applyBatch([
          k.project('p1', c(1)),
          k.task('t1', c(1), projectId: 'p1'),
          k.subtask('s1', 't1', c(1)),
        ], nowMs: 9);
        final p = (await s.read('projects', 'p1'))!;
        await s.applyBatch([contractDelete(p, c(7))], nowMs: 9);
        expect((await s.read('tasks', 't1'))!.isDeleted, isTrue);
        expect((await s.read('subtasks', 's1'))!.isDeleted, isTrue);
      });

      test(
          'a child revived after the parent was deleted is tombstoned again '
          'with a clock above its revival', () async {
        final t = k.task('t1', c(1));
        final sub = k.subtask('s1', 't1', c(1));
        final subDead = contractDelete(sub, c(5));
        final subRevived = RowState(
          table: 'subtasks',
          id: 's1',
          fields: sub.fields,
          deletedAt: FieldValue(null, c(9), prev: c(5)),
          updatedAt: 9,
          lastDeviceId: _devA,
        );
        await s.applyBatch([contractDelete(t, c(6)), subDead], nowMs: 9);
        await s.applyBatch([subRevived], nowMs: 9);
        final got = (await s.read('subtasks', 's1'))!;
        expect(got.isDeleted, isTrue);
        expect(got.deletedAt.hlc.compareTo(c(9)), greaterThan(0));
      });

      test('a merge-away marker (deleted_at 0) is a tombstone like any other',
          () async {
        final a = k.area('a1', 'x', c(1));
        final lost = derivedTombstone(a, mergedAway: true);
        expect(lost.deletedAt.value, mergedAwayMarker);
        await s.applyBatch([a], nowMs: 5);
        final r = await s.applyBatch([lost], nowMs: 5);
        expect(r.changed.single.isDeleted, isTrue);
        final got = (await s.read('areas', 'a1'))!;
        expect(got.isDeleted, isTrue);
        expect(got.deletedAt.value, 0);
        expect(await s.findLive('areas', 'name', 'x'), isEmpty);
        // And it is as purgeable as any tombstone.
        expect(await s.purgeTombstones((t) => t.deletedAt.value == 0), 1);
      });
    });

    group('parking', () {
      test('parkUnknown parks unknown rows and merges known ones', () async {
        await s.applyBatch([k.area('a1', 'x', c(1))], nowMs: 5);
        final r = await s.applyBatch(
          [k.area('a1', 'y', c(2)), k.area('a2', 'new', c(3))],
          options: const ApplyOptions(parkUnknown: true),
          nowMs: 7,
        );
        expect(r.changed.map((x) => x.id), ['a1']);
        expect(r.parked.map((p) => p.ref.id), ['a2']);
        expect(await s.read('areas', 'a2'), isNull);
        final parked = await s.readParked(reason: ParkReason.quarantine);
        expect(parked.single.parkedAtMs, 7);
        expect(parked.single.row, k.area('a2', 'new', c(3)));
        await s.unpark(parked);
        expect(await s.readParked(), isEmpty);
      });

      test('park() stores rows for a reason', () async {
        await s.park(
          [ParkedRow(k.area('a1', 'x', c(1)), ParkReason.clockSkew, 3)],
        );
        expect((await s.readParked(reason: ParkReason.clockSkew)).length, 1);
        expect(await s.readParked(reason: ParkReason.quarantine), isEmpty);
      });
    });

    group('outbox', () {
      test('clearOutbox keeps rows written after the read', () async {
        await h.writeLocal([k.area('a1', 'x', c(1))]);
        final batch = await s.readOutbox();
        await h.writeLocal([k.area('a2', 'y', c(2))]);
        await s.clearOutbox(batch);
        expect((await s.readOutbox()).rows.map((r) => r.id), ['a2']);
      });

      test('a row written again after the read stays queued', () async {
        await h.writeLocal([k.area('a1', 'x', c(1))]);
        final batch = await s.readOutbox();
        await h.writeLocal([k.area('a1', 'z', c(3))]);
        await s.clearOutbox(batch);
        final left = await s.readOutbox();
        expect(left.rows.single.fields['name']!.value, 'z');
      });

      test('rows come out in the order they were written', () async {
        await h.writeLocal([k.area('b', 'x', c(1))]);
        await h.writeLocal([k.area('a', 'x', c(2))]);
        expect((await s.readOutbox()).rows.map((r) => r.id), ['b', 'a']);
      });

      test('a row written twice before the read comes out once', () async {
        await h.writeLocal([k.area('a1', 'x', c(1))]);
        await h.writeLocal([k.area('a1', 'y', c(2))]);
        final out = (await s.readOutbox()).rows;
        expect(out.length, 1);
        expect(out.single.fields['name']!.value, 'y');
      });

      test('clearing leaves nothing behind', () async {
        await h.writeLocal([k.area('a1', 'x', c(1))]);
        await s.clearOutbox(await s.readOutbox());
        expect(await h.outboxLength(), 0);
        expect((await s.readOutbox()).isEmpty, isTrue);
      });
    });

    group('purge and drop', () {
      test('purges tombstones children first and never a parent with a child',
          () async {
        final t = k.task('t1', c(1));
        final sub = k.subtask('s1', 't1', c(1));
        await s.applyBatch([t, sub], nowMs: 5);
        await s.applyBatch(
          [contractDelete(t, c(5)), contractDelete(sub, c(5))],
          nowMs: 5,
        );
        // Only the parent is purgeable: it must stay while the child exists.
        var n = await s.purgeTombstones((r) => r.table == 'tasks');
        expect(n, 0);
        n = await s.purgeTombstones((_) => true);
        expect(n, 2);
        expect(await s.readAll(), isEmpty);
      });

      test('live rows are never purged', () async {
        await s.applyBatch([k.area('a1', 'x', c(1))], nowMs: 5);
        expect(await s.purgeTombstones((_) => true), 0);
      });

      test('a purged row leaves no queue entry behind', () async {
        final a = k.area('a1', 'x', c(1));
        await h.writeLocal([contractDelete(a, c(2))]);
        expect(await s.purgeTombstones((_) => true), 1);
        expect(await h.outboxLength(), 0);
        expect((await s.readOutbox()).isEmpty, isTrue);
      });

      test('dropRows removes rows and their outbox entries', () async {
        await h.writeLocal([k.area('a1', 'x', c(1))]);
        expect(await s.dropRows(const [RowRef('areas', 'a1')]), 1);
        expect(await s.read('areas', 'a1'), isNull);
        expect(await h.outboxLength(), 0);
      });
    });

    group('misc', () {
      test('state is a key value store', () async {
        expect(await s.getState('k'), isNull);
        await s.setState('k', 'v');
        expect(await s.getState('k'), 'v');
        await s.setState('k', 'w');
        expect(await s.getState('k'), 'w');
        await s.setState('k', null);
        expect(await s.getState('k'), isNull);
      });

      test('findLive skips tombstones and matches the value', () async {
        final a = k.area('a1', 'x', c(1));
        await s.applyBatch(
          [a, k.area('a2', 'x', c(1)), k.area('a3', 'y', c(1))],
          nowMs: 5,
        );
        await s.applyBatch([contractDelete(a, c(4))], nowMs: 5);
        expect(
          (await s.findLive('areas', 'name', 'x')).map((r) => r.id),
          ['a2'],
        );
        expect(
          (await s.findRows('areas', 'name', 'x')).map((r) => r.id),
          ['a1', 'a2'],
        );
      });

      test('readAll lists every row, tombstones included, parents first',
          () async {
        await s.applyBatch([
          k.subtask('s1', 't1', c(1)),
          k.task('t1', c(1)),
          k.area('a1', 'x', c(1)),
          contractDelete(k.area('a2', 'z', c(1)), c(2)),
        ], nowMs: 5);
        final all = await s.readAll();
        expect(
          all.map((r) => '${r.table}/${r.id}').toSet(),
          {'areas/a1', 'areas/a2', 'tasks/t1', 'subtasks/s1'},
        );
        final order = s.schema.topologicalOrder;
        final positions = all.map((r) => order.indexOf(r.table)).toList();
        expect(positions, [...positions]..sort());
      });

      test('digest ignores clocks and tombstones, sees values', () async {
        final other = await create();
        addTearDown(other.dispose);
        final s2 = other.store;
        await s.applyBatch(
          [k.area('a1', 'x', c(1)), k.area('a2', 'z', c(1))],
          nowMs: 5,
        );
        await s2.applyBatch(
          [other.rows.area('a1', 'x', c(7, dev: _devB))],
          nowMs: 5,
        );
        expect(await s.digest(), isNot(await s2.digest()));
        await s.applyBatch(
          [contractDelete(k.area('a2', 'z', c(1)), c(2))],
          nowMs: 5,
        );
        expect(await s.digest(), await s2.digest());
      });

      test('clocks used here are canonical', () {
        expect(Hlc.tryParse(c(5, counter: 3)), isNotNull);
      });
    });
  });
}
