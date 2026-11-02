/// Garbage collection through the engine, and the stale-device rejoin (E3).
library;

import 'package:test/test.dart';
import 'package:tf_sync/testing.dart';

const day = 86400000;

SimWorld world({int devices = 3}) => SimWorld(
      SimConfig(
        deviceCount: devices,
        driver: EngineDriver.factory(),
        resolvesDuplicates: true,
        maxClockOffsetMs: 0,
        maxDriftPpm: 0,
      ),
      seed: 1,
    );

SimDevice dev(SimWorld w, int i) => w.devices[i];
SyncEngine engine(SimWorld w, int i) =>
    (dev(w, i).driver as EngineDriver).engine;

Future<void> syncSome(SimWorld w, Iterable<int> ds, {int rounds = 2}) async {
  for (var r = 0; r < rounds; r++) {
    w.time.advance(1000);
    for (final i in ds) {
      await dev(w, i).sync();
    }
  }
}

Future<void> seedTask(SimWorld w) async {
  await dev(w, 0).exec(const CreateOp(0, 'tasks', 't1', {
    'title': 'a',
    'notes': 'n',
    'due': 1,
    'status': 'open',
    'project_id': null,
  }));
  await dev(w, 0).exec(const CreateOp(
      0, 'subtasks', 's1', {'title': 's', 'done': false, 'task_id': 't1'}));
}

Future<bool> has(SimWorld w, int i, String table, String id) async =>
    await dev(w, i).store.read(table, id) != null;

Future<bool> live(SimWorld w, int i, String table, String id) async {
  final r = await dev(w, i).store.read(table, id);
  return r != null && !r.isDeleted;
}

void main() {
  group('purging', () {
    test('a tombstone inside the retention window is kept', () async {
      final w = world(devices: 2);
      await seedTask(w);
      await syncSome(w, [0, 1], rounds: 3);
      await dev(w, 0).exec(const DeleteOp(0, 'tasks', 't1'));
      await syncSome(w, [0, 1], rounds: 3);
      w.time.advance(10 * day);
      await syncSome(w, [0, 1], rounds: 2);
      final r = await engine(w, 0).runGc();
      expect(r.purged, 0);
      expect(await has(w, 0, 'tasks', 't1'), isTrue);
    });

    test(
        'an old tombstone every active peer has seen is purged, children first',
        () async {
      final w = world(devices: 2);
      await seedTask(w);
      await syncSome(w, [0, 1], rounds: 3);
      await dev(w, 0).exec(const DeleteOp(0, 'tasks', 't1'));
      await syncSome(w, [0, 1], rounds: 3);
      w.time.advance(100 * day);
      await syncSome(w, [0, 1], rounds: 2);
      final r = await engine(w, 0).runGc();
      expect(r.purged, 2);
      expect(r.excludedStale, isEmpty);
      expect(r.epoch, 0); // nobody was left out, so no epoch bump
      expect(await has(w, 0, 'tasks', 't1'), isFalse);
      expect(await has(w, 0, 'subtasks', 's1'), isFalse);
      expect(await checkNoOrphans(w), isEmpty);
    });

    test('an unreachable peer still counts until it has been silent too long',
        () async {
      final w = SimWorld(
        SimConfig(
          deviceCount: 2,
          driver: EngineDriver.factory(
            gc: const GcPolicy(staleAfter: Duration(days: 300)),
          ),
          resolvesDuplicates: true,
          maxClockOffsetMs: 0,
          maxDriftPpm: 0,
        ),
        seed: 1,
      );
      await seedTask(w);
      await syncSome(w, [0, 1], rounds: 3);
      await dev(w, 0).exec(const DeleteOp(0, 'tasks', 't1'));
      await dev(w, 0).sync();
      // Device 1 has not pulled the delete, and now cannot be seen at all.
      w.network.cut(dev(w, 0).id, dev(w, 1).id, cut: true);
      w.time.advance(120 * day);
      await dev(w, 0).sync();
      final held = await engine(w, 0).runGc();
      expect(held.purged, 0);
      expect(await has(w, 0, 'tasks', 't1'), isTrue);

      // Once it has pulled the delete, collection goes ahead.
      w.network.cut(dev(w, 0).id, dev(w, 1).id, cut: false);
      await syncSome(w, [1, 0], rounds: 2);
      final done = await engine(w, 0).runGc();
      expect(done.purged, 2);
      expect(done.epoch, 0);
    });

    test('with no peers an old tombstone is purged', () async {
      final w = world(devices: 1);
      await seedTask(w);
      await dev(w, 0).exec(const DeleteOp(0, 'tasks', 't1'));
      w.time.advance(100 * day);
      final r = await engine(w, 0).runGc();
      expect(r.purged, 2);
    });

    test('a blocked device does not collect', () async {
      final w = world(devices: 2);
      await dev(w, 1).mailbox.putOwnMeta(_metaAtShape(dev(w, 1).id, 5));
      final r = await engine(w, 0).runGc();
      expect(r.skippedReason, 'blocked');
    });
  });

  group('a stale device returns (E3)', () {
    /// Three devices; device 2 goes dark after everyone has t1; device 0
    /// deletes it; 100 days pass with devices 0 and 1 syncing; device 0
    /// collects; the group then drops its old segments.
    Future<(SimWorld, GcResult)> setUp() async {
      final w = world();
      await seedTask(w);
      await syncSome(w, [0, 1, 2], rounds: 3);
      w.network.offline.add(dev(w, 2).id);
      w.time.advance(day);
      await dev(w, 0).exec(const DeleteOp(0, 'tasks', 't1'));
      await syncSome(w, [0, 1], rounds: 3);
      for (var d = 0; d < 10; d++) {
        w.time.advance(10 * day);
        await syncSome(w, [0, 1], rounds: 1);
      }
      await syncSome(w, [0, 1], rounds: 2);
      final gc = await engine(w, 0).runGc();
      return (w, gc);
    }

    test('the stale peer is left out and the epoch advances', () async {
      final (w, gc) = await setUp();
      expect(gc.purged, 2);
      expect(gc.excludedStale, [dev(w, 2).id]);
      expect(gc.epoch, 1);
      expect(await has(w, 0, 'tasks', 't1'), isFalse);
      final meta = (await dev(w, 1).mailbox.listPeers())
          .firstWhere((m) => m.deviceId == dev(w, 0).id);
      expect(meta.gcEpoch, 1);
    });

    test('the live peer catches up from the snapshot and drops the same rows',
        () async {
      final (w, _) = await setUp();
      await dev(w, 1).sync();
      expect(drv(w, 1).last!.resynced, isTrue);
      expect(await has(w, 1, 'tasks', 't1'), isFalse);
      expect(await has(w, 1, 'subtasks', 's1'), isFalse);
      await dev(w, 1).sync();
      expect(drv(w, 1).last!.status, SyncStatus.ok);
    });

    test('unchanged rows the group purged do not come back', () async {
      final (w, _) = await setUp();
      // The group no longer holds the old segments that carried the delete.
      await dev(w, 0).mailbox.deleteOwnSegmentsBefore(
            (await dev(w, 0).mailbox.listSegments(dev(w, 0).id)).last.seq,
          );
      await dev(w, 1).sync();
      expect(await live(w, 2, 'tasks', 't1'), isTrue); // it never heard

      w.network.offline.clear();
      await syncSome(w, [2, 0, 1], rounds: 3);
      for (var i = 0; i < 3; i++) {
        expect(await live(w, i, 'tasks', 't1'), isFalse, reason: 'device $i');
        expect(await live(w, i, 'subtasks', 's1'), isFalse);
      }
      expect(drv(w, 2).last!.status, SyncStatus.ok);
      expect(await dev(w, 2).store.readParked(), isEmpty);
      expect(
        await checkNoResurrection(
          w,
          const [RowRef('tasks', 't1'), RowRef('subtasks', 's1')],
        ),
        isEmpty,
      );
    });

    test('an edit made offline to a purged row is kept aside, not pushed',
        () async {
      final (w, _) = await setUp();
      await dev(w, 0).mailbox.deleteOwnSegmentsBefore(
            (await dev(w, 0).mailbox.listSegments(dev(w, 0).id)).last.seq,
          );
      await dev(w, 1).sync();
      await dev(w, 2).exec(const EditOp(2, 'tasks', 't1', {'title': 'mine'}));
      // And a row it made while away, which is just new.
      await dev(w, 2).exec(const CreateOp(2, 'areas', 'a9', {'name': 'new'}));

      w.network.offline.clear();
      await syncSome(w, [2, 0, 1], rounds: 3);
      for (var i = 0; i < 3; i++) {
        expect(await live(w, i, 'tasks', 't1'), isFalse, reason: 'device $i');
        expect(await live(w, i, 'areas', 'a9'), isTrue, reason: 'device $i');
      }
      // The edit is not lost: it sits in the device's parked rows.
      final parked = await dev(w, 2).store.readParked(
            reason: ParkReason.quarantine,
          );
      expect(parked.map((p) => p.ref.toString()), contains('tasks/t1'));
      expect(
        parked.firstWhere((p) => p.ref.id == 't1').row.fields['title']!.value,
        'mine',
      );
    });

    test('a device behind the epoch with no snapshot to read does not push',
        () async {
      final (w, _) = await setUp();
      // Everything device 0 published is gone, the snapshot included.
      await dev(w, 0).mailbox.deleteOwnSegmentsBefore(1 << 30);
      w.network.offline.clear();
      await dev(w, 2).exec(const CreateOp(2, 'areas', 'a9', {'name': 'new'}));
      await dev(w, 2).sync();
      expect(drv(w, 2).last!.status, SyncStatus.quarantined);
      expect(drv(w, 2).last!.pushedSeq, isNull);
      expect(dev(w, 2).store.outboxLength, 1); // nothing lost, still queued
    });
  });
}

PeerMeta _metaAtShape(String id, int shape) => PeerMeta(
      deviceId: id,
      label: 'x',
      platform: 'test',
      schemaVersion: shape,
      protocolVersion: syncProtocolVersion,
      gcEpoch: 0,
      headSeq: 0,
      acked: const {},
      publishedWallMs: 1,
    );

EngineDriver drv(SimWorld w, int i) => w.devices[i].driver as EngineDriver;
