import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';
import 'package:tf_sync/testing.dart';

import 'support/builders.dart';

InMemoryReplicaStore newStore({String dev = devA}) => InMemoryReplicaStore(
      schema: buildSimSchema(),
      clock: HlcClock(deviceId: dev, wallClock: () => 1),
    );

RowState area(String id, String name, String at, {String dev = devA}) => row(
      table: 'areas',
      id: id,
      values: {'name': name},
      at: at,
      lastDeviceId: dev,
    );

RowState task(String id, String at, {String? project}) => row(
      table: 'tasks',
      id: id,
      values: {
        'title': 't',
        'notes': 'n',
        'due': null,
        'status': 'open',
        'project_id': project,
      },
      at: at,
    );

RowState subtask(String id, String taskId, String at) => row(
      table: 'subtasks',
      id: id,
      values: {'title': 's', 'done': false, 'task_id': taskId},
      at: at,
    );

void main() {
  group('applyBatch', () {
    test('inserts unknown rows, merges known ones, reports what changed',
        () async {
      final s = newStore();
      final r1 = await s.applyBatch([area('a1', 'x', hlc(1))], nowMs: 5);
      expect(r1.changed.map((r) => r.id), ['a1']);
      final r2 = await s.applyBatch(
        [edited(area('a1', 'x', hlc(1)), 'name', 'y', hlc(2))],
        nowMs: 5,
      );
      expect(r2.changed.single.fields['name']!.value, 'y');
      final r3 = await s.applyBatch([area('a1', 'old', hlc(1))], nowMs: 5);
      expect(r3.changed, isEmpty);
      expect((await s.read('areas', 'a1'))!.fields['name']!.value, 'y');
    });

    test('applying the same rows again changes nothing and queues nothing',
        () async {
      final s = newStore();
      final rows = [area('a1', 'x', hlc(1)), task('t1', hlc(2))];
      await s.applyBatch(rows, nowMs: 5);
      final again = await s.applyBatch(rows, nowMs: 5);
      expect(again.changed, isEmpty);
      expect(s.outboxLength, 0);
    });

    test('remote rows never enter the outbox; captured rows do', () async {
      final s = newStore();
      await s.applyBatch([area('a1', 'x', hlc(1))], nowMs: 5);
      expect((await s.readOutbox()).isEmpty, isTrue);
      await s.applyBatch(
        [area('a2', 'y', hlc(2))],
        options: const ApplyOptions(capture: true),
        nowMs: 5,
      );
      expect((await s.readOutbox()).rows.map((r) => r.id), ['a2']);
    });

    test('feeds remote clocks into the device clock', () async {
      final s = newStore();
      await s.applyBatch([area('a1', 'x', hlc(900, dev: devB))], nowMs: 5);
      expect(s.clock.issue().toString().compareTo(hlc(900, dev: devB)),
          greaterThan(0));
    });

    test('rejects rows outside the schema', () async {
      final s = newStore();
      await expectLater(
        s.applyBatch([row(table: 'nope', at: hlc(1))], nowMs: 5),
        throwsA(isA<DescriptorException>()),
      );
      await expectLater(
        s.applyBatch(
          [
            row(table: 'areas', values: {'secret': 1}, at: hlc(1))
          ],
          nowMs: 5,
        ),
        throwsA(isA<DescriptorException>()),
      );
    });

    test('a long text loser is reported once', () async {
      final s = newStore();
      final base = task('t1', hlc(1));
      await s.applyBatch([base], nowMs: 5);
      final a = edited(base, 'notes', 'from a', hlc(5), prev: hlc(1));
      final b = edited(base, 'notes', 'from b', hlc(6, dev: devB),
          prev: hlc(1), dev: devB);
      final r1 = await s.applyBatch([a, b], nowMs: 5);
      expect(r1.conflicts.map((c) => c.lostValue), ['from a']);
      final r2 = await s.applyBatch([a, b], nowMs: 5);
      expect(r2.conflicts, isEmpty);
      expect((await s.readConflicts()).length, 1);
    });
  });

  group('missing parents', () {
    test('a child waits for its parent and is applied when it arrives',
        () async {
      final s = newStore();
      final r1 = await s.applyBatch([subtask('s1', 't1', hlc(2))], nowMs: 9);
      expect(r1.changed, isEmpty);
      expect(r1.parked.single.reason, ParkReason.missingParent);
      expect(await s.read('subtasks', 's1'), isNull);

      final r2 = await s.applyBatch([task('t1', hlc(1))], nowMs: 9);
      expect(r2.changed.map((r) => r.id).toSet(), {'t1', 's1'});
      expect(await s.readParked(), isEmpty);
    });

    test('order inside one batch does not matter', () async {
      final s = newStore();
      await s.applyBatch(
        [subtask('s1', 't1', hlc(2)), task('t1', hlc(1))],
        nowMs: 9,
      );
      expect(await s.read('subtasks', 's1'), isNotNull);
    });

    test('two parked states of one row are merged', () async {
      final s = newStore();
      final s1 = subtask('s1', 't1', hlc(2));
      await s.applyBatch([s1], nowMs: 9);
      await s.applyBatch([edited(s1, 'title', 'newer', hlc(3))], nowMs: 9);
      await s.applyBatch([task('t1', hlc(1))], nowMs: 9);
      expect((await s.read('subtasks', 's1'))!.fields['title']!.value, 'newer');
    });
  });

  group('orphan guard', () {
    test('a live child arriving under a deleted parent is tombstoned',
        () async {
      final s = newStore();
      final t = task('t1', hlc(1));
      await s.applyBatch([deleted(t, hlc(5), dev: devB)], nowMs: 9);
      await s.applyBatch([subtask('s1', 't1', hlc(2))], nowMs: 9);
      final sub = (await s.read('subtasks', 's1'))!;
      expect(sub.isDeleted, isTrue);
      // The derived tombstone copies the parent's, and is queued to publish.
      expect(sub.deletedAt.hlc, hlc(5));
      expect((await s.readOutbox()).rows.map((r) => r.id), ['s1']);
    });

    test('deleting a parent tombstones its live children, to a fixpoint',
        () async {
      final s = newStore();
      final t = task('t1', hlc(1));
      await s.applyBatch([
        row(
            table: 'projects',
            id: 'p1',
            values: {
              'name': 'p',
              'description': 'd',
              'area_id': null,
            },
            at: hlc(1)),
        task('t1', hlc(1), project: 'p1'),
        subtask('s1', 't1', hlc(1)),
      ], nowMs: 9);
      expect(t, isNotNull);
      final p = (await s.read('projects', 'p1'))!;
      await s.applyBatch([deleted(p, hlc(7))], nowMs: 9);
      expect((await s.read('tasks', 't1'))!.isDeleted, isTrue);
      expect((await s.read('subtasks', 's1'))!.isDeleted, isTrue);
    });

    test(
        'a child revived after the parent was deleted is tombstoned again '
        'with a clock above its revival', () async {
      final s = newStore();
      final t = task('t1', hlc(1));
      final sub = subtask('s1', 't1', hlc(1));
      final subDead = deleted(sub, hlc(5));
      final subRevived = RowState(
        table: 'subtasks',
        id: 's1',
        fields: sub.fields,
        deletedAt: fv(null, hlc(9), prev: hlc(5)),
        updatedAt: 9,
        lastDeviceId: devA,
      );
      await s.applyBatch([deleted(t, hlc(6)), subDead], nowMs: 9);
      await s.applyBatch([subRevived], nowMs: 9);
      final got = (await s.read('subtasks', 's1'))!;
      expect(got.isDeleted, isTrue);
      expect(got.deletedAt.hlc.compareTo(hlc(9)), greaterThan(0));
    });
  });

  group('parking', () {
    test('parkUnknown parks unknown rows and merges known ones', () async {
      final s = newStore();
      await s.applyBatch([area('a1', 'x', hlc(1))], nowMs: 5);
      final r = await s.applyBatch(
        [area('a1', 'y', hlc(2)), area('a2', 'new', hlc(3))],
        options: const ApplyOptions(parkUnknown: true),
        nowMs: 7,
      );
      expect(r.changed.map((x) => x.id), ['a1']);
      expect(r.parked.map((p) => p.ref.id), ['a2']);
      expect(await s.read('areas', 'a2'), isNull);
      final parked = await s.readParked(reason: ParkReason.quarantine);
      expect(parked.single.parkedAtMs, 7);
      await s.unpark(parked);
      expect(await s.readParked(), isEmpty);
    });

    test('park() stores rows for a reason', () async {
      final s = newStore();
      await s
          .park([ParkedRow(area('a1', 'x', hlc(1)), ParkReason.clockSkew, 3)]);
      expect((await s.readParked(reason: ParkReason.clockSkew)).length, 1);
      expect(await s.readParked(reason: ParkReason.quarantine), isEmpty);
    });
  });

  group('outbox', () {
    test('clearOutbox keeps rows written after the read', () async {
      final s = newStore()..writeLocal([area('a1', 'x', hlc(1))]);
      final batch = await s.readOutbox();
      s.writeLocal([area('a2', 'y', hlc(2))]);
      await s.clearOutbox(batch);
      expect((await s.readOutbox()).rows.map((r) => r.id), ['a2']);
    });

    test('a row written again after the read stays queued', () async {
      final s = newStore()..writeLocal([area('a1', 'x', hlc(1))]);
      final batch = await s.readOutbox();
      s.writeLocal([area('a1', 'z', hlc(3))]);
      await s.clearOutbox(batch);
      final left = await s.readOutbox();
      expect(left.rows.single.fields['name']!.value, 'z');
    });

    test('rows come out in the order they were written', () async {
      final s = newStore()
        ..writeLocal([area('b', 'x', hlc(1))])
        ..writeLocal([area('a', 'x', hlc(2))]);
      expect((await s.readOutbox()).rows.map((r) => r.id), ['b', 'a']);
    });
  });

  group('purge and drop', () {
    test('purges tombstones children first and never a parent with a child',
        () async {
      final s = newStore();
      final t = task('t1', hlc(1));
      final sub = subtask('s1', 't1', hlc(1));
      await s.applyBatch([t, sub], nowMs: 5);
      await s.applyBatch([
        deleted(t, hlc(5)),
        deleted(sub, hlc(5)),
      ], nowMs: 5);
      // Only the parent is purgeable: it must stay while the child exists.
      var n = await s.purgeTombstones((r) => r.table == 'tasks');
      expect(n, 0);
      n = await s.purgeTombstones((_) => true);
      expect(n, 2);
      expect(await s.readAll(), isEmpty);
    });

    test('live rows are never purged', () async {
      final s = newStore();
      await s.applyBatch([area('a1', 'x', hlc(1))], nowMs: 5);
      expect(await s.purgeTombstones((_) => true), 0);
    });

    test('dropRows removes rows and their outbox entries', () async {
      final s = newStore()..writeLocal([area('a1', 'x', hlc(1))]);
      expect(await s.dropRows(const [RowRef('areas', 'a1')]), 1);
      expect(await s.read('areas', 'a1'), isNull);
      expect(s.outboxLength, 0);
    });
  });

  group('misc', () {
    test('state is a key value store', () async {
      final s = newStore();
      expect(await s.getState('k'), isNull);
      await s.setState('k', 'v');
      expect(await s.getState('k'), 'v');
      await s.setState('k', null);
      expect(await s.getState('k'), isNull);
    });

    test('findLive skips tombstones and matches the value', () async {
      final s = newStore();
      final a = area('a1', 'x', hlc(1));
      await s.applyBatch([a, area('a2', 'x', hlc(1)), area('a3', 'y', hlc(1))],
          nowMs: 5);
      await s.applyBatch([deleted(a, hlc(4))], nowMs: 5);
      expect((await s.findLive('areas', 'name', 'x')).map((r) => r.id), ['a2']);
    });

    test('digest ignores clocks and tombstones, sees values', () async {
      final s1 = newStore();
      final s2 = newStore();
      await s1.applyBatch([area('a1', 'x', hlc(1)), area('a2', 'z', hlc(1))],
          nowMs: 5);
      await s2.applyBatch([area('a1', 'x', hlc(7, dev: devB))], nowMs: 5);
      expect(await s1.digest(), isNot(await s2.digest()));
      await s1.applyBatch([deleted(area('a2', 'z', hlc(1)), hlc(2))], nowMs: 5);
      expect(await s1.digest(), await s2.digest());
    });

    test('stateDigest is order independent', () {
      final a = area('a1', 'x', hlc(1));
      final b = area('a2', 'y', hlc(1));
      expect(stateDigest([a, b]), stateDigest([b, a]));
    });
  });

  group('derived tombstones', () {
    test('succClock carries the counter into the millisecond', () {
      expect(succClock(hlc(5, counter: 1)), hlc(5, counter: 2));
      expect(succClock(hlc(5, counter: 0xFFFF)), hlc(6));
    });

    test('a tombstone with no parent is the clock after the row\'s own', () {
      final r = area('a1', 'x', hlc(5));
      final d = derivedTombstone(r);
      expect(d.isDeleted, isTrue);
      expect(d.deletedAt.hlc, hlc(5, counter: 1));
      expect(d.fields, r.fields);
      expect(derivedTombstone(r), d);
    });
  });
}
