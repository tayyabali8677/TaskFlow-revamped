/// The engine on three simulated devices: the named conflict scenarios of the
/// plan (E2), schema refusal (E4), the skew guard, crash safety and damaged
/// segments.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:test/test.dart';
import 'package:tf_sync/testing.dart';

SimWorld world({int devices = 3, SimDriverFactory? driver}) => SimWorld(
      SimConfig(
        deviceCount: devices,
        driver: driver ?? EngineDriver.factory(),
        resolvesDuplicates: true,
        maxClockOffsetMs: 0,
        maxDriftPpm: 0,
      ),
      seed: 1,
    );

EngineDriver drv(SimWorld w, int i) => w.devices[i].driver as EngineDriver;
SimDevice dev(SimWorld w, int i) => w.devices[i];

Future<void> syncAll(SimWorld w, {int rounds = 3}) async {
  for (var r = 0; r < rounds; r++) {
    w.time.advance(1000);
    for (final d in w.devices) {
      await d.sync();
    }
  }
}

void offline(SimWorld w, Iterable<int> ds) {
  for (final i in ds) {
    w.network.offline.add(dev(w, i).id);
  }
}

void online(SimWorld w) => w.network.offline.clear();

Future<RowState?> rowOf(SimWorld w, int i, String table, String id) =>
    dev(w, i).store.read(table, id);

Future<void> expectConverged(SimWorld w) async {
  expect(await checkConvergence(w), isEmpty);
  expect(await checkNoOrphans(w), isEmpty);
}

void main() {
  group('basic sync', () {
    test('a row created on one device reaches the others, with metas',
        () async {
      final w = world();
      await dev(w, 0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'x'}));
      await syncAll(w);
      for (var i = 0; i < 3; i++) {
        expect((await rowOf(w, i, 'areas', 'a1'))!.fields['name']!.value, 'x');
      }
      final metas = await dev(w, 1).mailbox.listPeers();
      expect(metas.length, 3);
      expect(metas.map((m) => m.stateDigest).toSet().length, 1);
      expect(metas.any((m) => m.acked.isNotEmpty), isTrue);
      await expectConverged(w);
    });

    test('sync with nothing to do pushes nothing', () async {
      final w = world(devices: 2);
      await syncAll(w);
      expect(drv(w, 0).last!.pushedSeq, isNull);
      expect(w.hub.allRefs(), isEmpty);
    });

    test('an unreachable mailbox is reported, not thrown', () async {
      final w = world(devices: 2);
      offline(w, [0]);
      await dev(w, 0).sync();
      expect(drv(w, 0).last!.status, SyncStatus.unreachable);
    });

    test('a peer that fails mid-way does not stop the others', () async {
      final w = world();
      await dev(w, 1).exec(const CreateOp(1, 'areas', 'a1', {'name': 'x'}));
      await dev(w, 2).exec(const CreateOp(2, 'areas', 'a2', {'name': 'y'}));
      await syncAll(w);
      w.network.cut(dev(w, 0).id, dev(w, 1).id, cut: true);
      await dev(w, 1).exec(const EditOp(1, 'areas', 'a1', {'name': 'x2'}));
      await syncAll(w, rounds: 2);
      // Device 0 cannot see device 1 but still follows device 2.
      expect((await rowOf(w, 0, 'areas', 'a2'))!.fields['name']!.value, 'y');
      expect((await rowOf(w, 0, 'areas', 'a1'))!.fields['name']!.value, 'x');
      w.network.cut(dev(w, 0).id, dev(w, 1).id, cut: false);
      await syncAll(w);
      expect((await rowOf(w, 0, 'areas', 'a1'))!.fields['name']!.value, 'x2');
    });
  });

  group('named conflict scenarios', () {
    test('title edited on one device and due date on another: both survive',
        () async {
      final w = world();
      await dev(w, 0).exec(const CreateOp(0, 'tasks', 't1', {
        'title': 'a',
        'notes': 'n',
        'due': 1,
        'status': 'open',
        'project_id': null,
      }));
      await syncAll(w);
      offline(w, [0, 1]);
      await dev(w, 0).exec(const EditOp(0, 'tasks', 't1', {'title': 'T'}));
      await dev(w, 1).exec(const EditOp(1, 'tasks', 't1', {'due': 9}));
      online(w);
      await syncAll(w);
      for (var i = 0; i < 3; i++) {
        final r = (await rowOf(w, i, 'tasks', 't1'))!;
        expect(r.fields['title']!.value, 'T');
        expect(r.fields['due']!.value, 9);
      }
      await expectConverged(w);
    });

    test(
        'edit against delete: the delete wins, the edit stays in the tombstone',
        () async {
      final w = world();
      await dev(w, 0).exec(const CreateOp(0, 'tasks', 't1', {
        'title': 'a',
        'notes': 'n',
        'due': 1,
        'status': 'open',
        'project_id': null,
      }));
      await dev(w, 0).exec(const CreateOp(
          0, 'subtasks', 's1', {'title': 's', 'done': false, 'task_id': 't1'}));
      await syncAll(w);
      offline(w, [0, 1]);
      await dev(w, 0).exec(const DeleteOp(0, 'tasks', 't1'));
      w.time.advance(5000);
      await dev(w, 1).exec(const EditOp(1, 'tasks', 't1', {'title': 'late'}));
      await dev(w, 1).exec(const EditOp(1, 'subtasks', 's1', {'title': 's2'}));
      online(w);
      await syncAll(w);
      for (var i = 0; i < 3; i++) {
        final t = (await rowOf(w, i, 'tasks', 't1'))!;
        final s = (await rowOf(w, i, 'subtasks', 's1'))!;
        expect(t.isDeleted, isTrue, reason: 'device $i');
        expect(s.isDeleted, isTrue);
        expect(t.fields['title']!.value, 'late');
        expect(s.fields['title']!.value, 's2');
      }
      await expectConverged(w);
    });

    test('a tag removed on one device and re-added later on another stays',
        () async {
      final w = world();
      await dev(w, 0).exec(const CreateOp(0, 'tags', 'g1', {'name': 'work'}));
      await dev(w, 0).exec(const CreateOp(0, 'tasks', 't1', {
        'title': 'a',
        'notes': 'n',
        'due': 1,
        'status': 'open',
        'project_id': null,
      }));
      await dev(w, 0).exec(const MemberAddOp(0, 't1', 'g1'));
      await syncAll(w);
      offline(w, [0, 1]);
      await dev(w, 0).exec(const MemberRemoveOp(0, 't1', 'g1'));
      w.time.advance(10000);
      await dev(w, 1).exec(const MemberRemoveOp(1, 't1', 'g1'));
      w.time.advance(10000);
      await dev(w, 1).exec(const MemberAddOp(1, 't1', 'g1'));
      online(w);
      await syncAll(w);
      for (var i = 0; i < 3; i++) {
        final m = (await rowOf(w, i, 'task_tags', membershipId('t1', 'g1')))!;
        expect(m.isDeleted, isFalse, reason: 'device $i');
      }
      await expectConverged(w);
    });

    test('a tag added on one device and removed later on another is removed',
        () async {
      final w = world();
      await dev(w, 0).exec(const CreateOp(0, 'tags', 'g1', {'name': 'work'}));
      await dev(w, 0).exec(const CreateOp(0, 'tasks', 't1', {
        'title': 'a',
        'notes': 'n',
        'due': 1,
        'status': 'open',
        'project_id': null,
      }));
      await dev(w, 0).exec(const MemberAddOp(0, 't1', 'g1'));
      await dev(w, 0).exec(const MemberRemoveOp(0, 't1', 'g1'));
      await syncAll(w);
      offline(w, [0, 1]);
      await dev(w, 0).exec(const MemberAddOp(0, 't1', 'g1'));
      w.time.advance(10000);
      await dev(w, 1).exec(const MemberAddOp(1, 't1', 'g1'));
      w.time.advance(10000);
      await dev(w, 1).exec(const MemberRemoveOp(1, 't1', 'g1'));
      online(w);
      await syncAll(w);
      for (var i = 0; i < 3; i++) {
        final m = (await rowOf(w, i, 'task_tags', membershipId('t1', 'g1')))!;
        expect(m.isDeleted, isTrue, reason: 'device $i');
      }
    });

    test('notes edited on two devices: the later wins, the other is kept',
        () async {
      final w = world();
      await dev(w, 0).exec(const CreateOp(0, 'tasks', 't1', {
        'title': 'a',
        'notes': 'start',
        'due': 1,
        'status': 'open',
        'project_id': null,
      }));
      await syncAll(w);
      offline(w, [0, 1]);
      await dev(w, 0).exec(const EditOp(0, 'tasks', 't1', {'notes': 'zero'}));
      w.time.advance(5000);
      await dev(w, 1).exec(const EditOp(1, 'tasks', 't1', {'notes': 'one'}));
      online(w);
      await syncAll(w);
      for (var i = 0; i < 3; i++) {
        expect(
            (await rowOf(w, i, 'tasks', 't1'))!.fields['notes']!.value, 'one');
      }
      final lost = [
        for (var i = 0; i < 3; i++) ...await dev(w, i).store.readConflicts(),
      ];
      expect(lost.map((c) => c.lostValue), contains('zero'));
      expect(lost.every((c) => c.column == 'notes'), isTrue);
    });

    test('the same tag created on two devices becomes one, memberships kept',
        () async {
      final w = world();
      offline(w, [0, 1]);
      await dev(w, 0).exec(const CreateOp(0, 'tags', 'g2', {'name': 'work'}));
      await dev(w, 0).exec(const CreateOp(0, 'tasks', 't1', {
        'title': 'a',
        'notes': 'n',
        'due': 1,
        'status': 'open',
        'project_id': null,
      }));
      await dev(w, 0).exec(const MemberAddOp(0, 't1', 'g2'));
      await dev(w, 1).exec(const CreateOp(1, 'tags', 'g1', {'name': 'work'}));
      await dev(w, 1).exec(const CreateOp(1, 'tasks', 't2', {
        'title': 'b',
        'notes': 'n',
        'due': 1,
        'status': 'open',
        'project_id': null,
      }));
      await dev(w, 1).exec(const MemberAddOp(1, 't2', 'g1'));
      online(w);
      await syncAll(w, rounds: 4);
      for (var i = 0; i < 3; i++) {
        final live = [
          for (final r in await dev(w, i).store.readAll())
            if (r.table == 'tags' && !r.isDeleted) r.id,
        ];
        expect(live, ['g1'], reason: 'device $i');
        expect(
          (await rowOf(w, i, 'task_tags', membershipId('t1', 'g1')))!.isDeleted,
          isFalse,
        );
        expect(
          (await rowOf(w, i, 'task_tags', membershipId('t2', 'g1')))!.isDeleted,
          isFalse,
        );
      }
      expect(await checkAllInvariants(w), isEmpty);
    });

    test('subtree delete against a concurrent child edit and a new child',
        () async {
      final w = world();
      await dev(w, 0).exec(const CreateOp(0, 'projects', 'p1',
          {'name': 'p', 'description': 'd', 'area_id': null}));
      await dev(w, 0).exec(const CreateOp(0, 'tasks', 't1', {
        'title': 'a',
        'notes': 'n',
        'due': 1,
        'status': 'open',
        'project_id': 'p1',
      }));
      await dev(w, 0).exec(const CreateOp(
          0, 'subtasks', 's1', {'title': 's', 'done': false, 'task_id': 't1'}));
      await syncAll(w);
      offline(w, [0, 1]);
      await dev(w, 0).exec(const DeleteOp(0, 'projects', 'p1'));
      w.time.advance(5000);
      await dev(w, 1)
          .exec(const EditOp(1, 'subtasks', 's1', {'title': 'edited'}));
      await dev(w, 1).exec(const CreateOp(1, 'subtasks', 's2',
          {'title': 'new', 'done': false, 'task_id': 't1'}));
      online(w);
      await syncAll(w);
      for (var i = 0; i < 3; i++) {
        for (final id in ['s1', 's2']) {
          expect((await rowOf(w, i, 'subtasks', id))!.isDeleted, isTrue,
              reason: '$id on device $i');
        }
        expect((await rowOf(w, i, 'subtasks', 's1'))!.fields['title']!.value,
            'edited');
        expect((await rowOf(w, i, 'subtasks', 's2'))!.fields['title']!.value,
            'new');
      }
      await expectConverged(w);
    });
  });

  group('schema refusal', () {
    test('an older device is blocked, pushes nothing, and loses nothing',
        () async {
      final w = world(devices: 2);
      await dev(w, 0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'x'}));
      await syncAll(w, rounds: 2);

      w.setSchemaVersion(1, 2);
      await dev(w, 1).sync();
      expect((await dev(w, 0).mailbox.listPeers()).map((m) => m.schemaVersion),
          containsAll([1, 2]));

      final before = w.hub.events.length;
      await dev(w, 0).exec(const EditOp(0, 'areas', 'a1', {'name': 'edited'}));
      await dev(w, 0).sync();
      final r = drv(w, 0).last!;
      expect(r.status, SyncStatus.blocked);
      expect(r.block, SyncBlock.schemaBehind);
      expect(r.updateRequiredSchema, 2);
      expect(r.pushedSeq, isNull);
      // No publish of any kind from the blocked device.
      expect(w.hub.events.length, before);
      expect(dev(w, 0).store.outboxLength, 1);

      // Update it: the held edit goes out, as a full snapshot of the new shape.
      w.setSchemaVersion(0, 2);
      await dev(w, 0).sync();
      expect(drv(w, 0).last!.status, SyncStatus.ok);
      expect(drv(w, 0).last!.pushedSeq, isNotNull);
      await dev(w, 1).sync();
      expect(
          (await rowOf(w, 1, 'areas', 'a1'))!.fields['name']!.value, 'edited');
      expect(checkOlderSchemaNeverPushed(w), isEmpty);
    });

    test('older-shape segments are held, not dropped, until the writer updates',
        () async {
      final w = world(devices: 2);
      await dev(w, 0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'x'}));
      await syncAll(w, rounds: 2);
      final ackBefore = (await dev(w, 1).mailbox.listPeers())
          .firstWhere((m) => m.deviceId == dev(w, 1).id)
          .acked[dev(w, 0).id];
      expect(ackBefore, isNotNull);
      w.setSchemaVersion(1, 2);
      // Device 0 publishes a v1 segment before it has seen the v2 meta.
      await dev(w, 0).exec(const EditOp(0, 'areas', 'a1', {'name': 'B'}));
      await dev(w, 0).sync();
      await dev(w, 1).sync();
      expect(drv(w, 1).last!.heldSegments, 1);
      expect((await rowOf(w, 1, 'areas', 'a1'))!.fields['name']!.value, 'x');

      // Held segments are never acknowledged: the ack is where it was.
      final ackNow = (await dev(w, 1).mailbox.listPeers())
          .firstWhere((m) => m.deviceId == dev(w, 1).id)
          .acked[dev(w, 0).id];
      expect(ackNow, ackBefore);

      w.setSchemaVersion(0, 2);
      await dev(w, 0).sync();
      await dev(w, 1).sync();
      expect((await rowOf(w, 1, 'areas', 'a1'))!.fields['name']!.value, 'B');
      // The snapshot supersedes the held segment, so the log is no longer
      // stuck behind it.
      await dev(w, 1).sync();
      final meta = (await dev(w, 0).mailbox.listPeers())
          .firstWhere((m) => m.deviceId == dev(w, 1).id);
      expect(meta.acked[dev(w, 0).id], isNotNull);
      expect(drv(w, 1).last!.heldSegments, 0);
    });

    test('a registered shim upgrades older-shape segments on ingest', () async {
      List<RowState> shim(List<RowState> rows) => [
            for (final r in rows)
              RowState(
                table: r.table,
                id: r.id,
                fields: {
                  for (final e in r.fields.entries)
                    e.key: e.key == 'name'
                        ? FieldValue('shim:${e.value.value}', e.value.hlc,
                            prev: e.value.prev)
                        : e.value,
                },
                deletedAt: r.deletedAt,
                updatedAt: r.updatedAt,
                lastDeviceId: r.lastDeviceId,
              ),
          ];
      final w = world(
        devices: 2,
        driver: EngineDriver.factory(shims: {1: shim}),
      );
      w.setSchemaVersion(1, 2);
      await dev(w, 0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'x'}));
      await dev(w, 0).sync();
      await dev(w, 1).sync();
      expect(
          (await rowOf(w, 1, 'areas', 'a1'))!.fields['name']!.value, 'shim:x');
    });

    test('a newer protocol anywhere blocks too', () async {
      final w = world(devices: 2);
      await dev(w, 1).mailbox.putOwnMeta(PeerMeta(
            deviceId: dev(w, 1).id,
            label: 'future',
            platform: 'test',
            schemaVersion: 1,
            protocolVersion: syncProtocolVersion + 1,
            gcEpoch: 0,
            headSeq: 0,
            acked: const {},
            publishedWallMs: 1,
          ));
      await dev(w, 0).sync();
      expect(drv(w, 0).last!.status, SyncStatus.blocked);
      expect(drv(w, 0).last!.block, SyncBlock.protocolBehind);
    });
  });

  group('clock skew', () {
    test('rows from a clock days ahead are parked, not absorbed', () async {
      final w = world(devices: 2);
      dev(w, 0).wall.jump(3 * 86400000);
      await dev(w, 0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'x'}));
      await dev(w, 0).sync();
      await dev(w, 1).sync();
      final r = drv(w, 1).last!;
      expect(r.parkedSkew, 1);
      expect(await rowOf(w, 1, 'areas', 'a1'), isNull);
      expect(
          (await dev(w, 1).store.readParked(reason: ParkReason.clockSkew))
              .length,
          1);
      // The wrong clock did not drag this device forward.
      final mine = dev(w, 1).clock.issue();
      expect(mine.millis, lessThan(w.time.nowMs + 86400000));

      // Three days later the rows are no longer from the future.
      w.time.advance(3 * 86400000);
      await dev(w, 1).sync();
      expect((await rowOf(w, 1, 'areas', 'a1'))!.fields['name']!.value, 'x');
      expect(await dev(w, 1).store.readParked(), isEmpty);
    });

    test('fixing the sender\'s clock does not help already published rows',
        () async {
      final w = world(devices: 2);
      dev(w, 0).wall.jump(3 * 86400000);
      await dev(w, 0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'x'}));
      await syncAll(w, rounds: 1);
      dev(w, 0).wall.setRight();
      await syncAll(w, rounds: 2);
      expect(await rowOf(w, 1, 'areas', 'a1'), isNull);
    });
  });

  group('crash safety', () {
    test('a crash between publishing and dequeuing republishes harmlessly',
        () async {
      final w = world(devices: 2, driver: DirectSyncDriver.new);
      final flaky = _FlakyStore(dev(w, 0).store)..failClearOnce = true;
      final e0 = _engine(w, 0, flaky);
      final e1 = _engine(w, 1, dev(w, 1).store);
      await dev(w, 0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'x'}));
      await expectLater(e0.sync(), throwsA(isA<StateError>()));
      expect(dev(w, 0).store.outboxLength, 1);

      final again = await e0.sync();
      expect(again.pushedSeq, 2); // the first publish kept seq 1
      expect(dev(w, 0).store.outboxLength, 0);

      final r = await e1.sync();
      expect(r.pulledSegments, 2);
      expect((await rowOf(w, 1, 'areas', 'a1'))!.fields['name']!.value, 'x');
      expect(r.conflicts, isEmpty);
      expect(await checkConvergence(w), isEmpty);
    });

    test(
        'a crash after applying but before saving the cursor re-applies '
        'without change', () async {
      final w = world(devices: 2, driver: DirectSyncDriver.new);
      final e0 = _engine(w, 0, dev(w, 0).store);
      final flaky = _FlakyStore(dev(w, 1).store)..failPeerStateOnce = true;
      final e1 = _engine(w, 1, flaky);
      await dev(w, 0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'x'}));
      await e0.sync();
      await expectLater(e1.sync(), throwsA(isA<StateError>()));
      expect(await rowOf(w, 1, 'areas', 'a1'), isNotNull);

      final r = await e1.sync();
      expect(r.pulledSegments, 1);
      expect(r.changedRows, 0);
      expect(await checkConvergence(w), isEmpty);
    });
  });

  group('damaged segments', () {
    test('a half-synced read is retried and counted', () async {
      final w = world(devices: 2, driver: DirectSyncDriver.new);
      final e0 = _engine(w, 0, dev(w, 0).store);
      final flaky = _TruncatingMailbox(dev(w, 1).mailbox)..truncateNext = 1;
      final e1 = SyncEngine(
        config: EngineConfig(deviceId: dev(w, 1).id, schemaVersion: 1),
        store: dev(w, 1).store,
        mailbox: flaky,
        wallMs: dev(w, 1).wall.now,
      );
      await dev(w, 0).exec(const CreateOp(0, 'areas', 'a1', {'name': 'x'}));
      await e0.sync();
      final first = await e1.sync();
      expect(first.incompleteReads, 1);
      expect(await rowOf(w, 1, 'areas', 'a1'), isNull);
      final second = await e1.sync();
      expect(second.pulledSegments, 1);
      expect(await rowOf(w, 1, 'areas', 'a1'), isNotNull);
    });

    test(
        'a segment that can never be read is rejected without stalling the log',
        () async {
      final w = world(devices: 2, driver: DirectSyncDriver.new);
      final junk = Uint8List.fromList(utf8.encode('not a segment'));
      final ref = SegmentRef(
        deviceId: dev(w, 0).id,
        seq: 1,
        sha256: crypto.sha256.convert(junk).toString(),
      );
      await dev(w, 0).mailbox.putOwnSegment(ref, junk);
      await dev(w, 0).mailbox.putOwnMeta(PeerMeta(
            deviceId: dev(w, 0).id,
            label: 'x',
            platform: 'test',
            schemaVersion: 1,
            protocolVersion: syncProtocolVersion,
            gcEpoch: 0,
            headSeq: 1,
            acked: const {},
            publishedWallMs: 1,
          ));
      final e1 = _engine(w, 1, dev(w, 1).store);
      final r = await e1.sync();
      expect(r.rejectedSegments, 1);

      // A good segment after it is applied and acknowledged.
      final enc = const SegmentCodec().encode(Segment(
        protocolVersion: syncProtocolVersion,
        schemaVersion: 1,
        deviceId: dev(w, 0).id,
        seq: 2,
        kind: SegmentKind.delta,
        createdWallMs: 1,
        rows: [
          RowState(
            table: 'areas',
            id: 'a1',
            fields: {
              'name': FieldValue(
                  'x', '${'1'.padLeft(12, '0')}-0000-${dev(w, 0).id}'),
            },
            deletedAt: FieldValue(
                null, '${'1'.padLeft(12, '0')}-0000-${dev(w, 0).id}'),
            updatedAt: 1,
            lastDeviceId: dev(w, 0).id,
          ),
        ],
      ));
      await dev(w, 0).mailbox.putOwnSegment(enc.ref, enc.bytes);
      final r2 = await e1.sync();
      expect(r2.pulledSegments, 1);
      expect(await rowOf(w, 1, 'areas', 'a1'), isNotNull);
      final meta = (await dev(w, 1).mailbox.listPeers())
          .firstWhere((m) => m.deviceId == dev(w, 1).id);
      expect(meta.acked[dev(w, 0).id], isNotNull);
    });
  });

  group('forgetting a device', () {
    test('a forgotten peer is no longer read', () async {
      final w = world();
      await dev(w, 2).exec(const CreateOp(2, 'areas', 'a1', {'name': 'x'}));
      await dev(w, 2).sync();
      await drv(w, 0).engine.forgetPeer(dev(w, 2).id);
      await dev(w, 0).sync();
      expect(await rowOf(w, 0, 'areas', 'a1'), isNull);
    });
  });
}

SyncEngine _engine(SimWorld w, int i, ReplicaStore store) => SyncEngine(
      config: EngineConfig(
        deviceId: dev(w, i).id,
        schemaVersion: 1,
        resolvers: simResolvers(),
      ),
      store: store,
      mailbox: dev(w, i).mailbox,
      wallMs: dev(w, i).wall.now,
    );

/// A store that fails once, on request, to model a crash at one step.
final class _FlakyStore implements ReplicaStore {
  _FlakyStore(this.inner);
  final ReplicaStore inner;
  bool failClearOnce = false;
  bool failPeerStateOnce = false;

  @override
  SyncSchemaDescriptor get schema => inner.schema;
  @override
  Future<OutboxBatch> readOutbox() => inner.readOutbox();
  @override
  Future<void> clearOutbox(OutboxBatch batch) async {
    if (failClearOnce) {
      failClearOnce = false;
      throw StateError('crash before the outbox was cleared');
    }
    return inner.clearOutbox(batch);
  }

  @override
  Future<ApplyReport> applyBatch(
    List<RowState> rows, {
    ApplyOptions options = const ApplyOptions(),
    required int nowMs,
  }) =>
      inner.applyBatch(rows, options: options, nowMs: nowMs);
  @override
  Future<RowState?> read(String table, String id) => inner.read(table, id);
  @override
  Future<List<RowState>> readAll() => inner.readAll();
  @override
  Future<List<RowState>> findLive(String t, String c, Object? v) =>
      inner.findLive(t, c, v);
  @override
  Future<List<RowState>> findRows(String t, String c, Object? v) =>
      inner.findRows(t, c, v);
  @override
  Future<void> park(List<ParkedRow> rows) => inner.park(rows);
  @override
  Future<List<ParkedRow>> readParked({ParkReason? reason}) =>
      inner.readParked(reason: reason);
  @override
  Future<void> unpark(Iterable<ParkedRow> rows) => inner.unpark(rows);
  @override
  Future<List<ConflictRecord>> readConflicts() => inner.readConflicts();
  @override
  Future<String?> getState(String key) => inner.getState(key);
  @override
  Future<void> setState(String key, String? value) async {
    if (failPeerStateOnce && key.startsWith('sync.peer.')) {
      failPeerStateOnce = false;
      throw StateError('crash before the cursor was saved');
    }
    return inner.setState(key, value);
  }

  @override
  Future<int> purgeTombstones(bool Function(RowState) canPurge) =>
      inner.purgeTombstones(canPurge);
  @override
  Future<int> dropRows(Iterable<RowRef> refs) => inner.dropRows(refs);
  @override
  Future<String> digest() => inner.digest();
}

/// A mailbox whose next reads come back cut in half.
final class _TruncatingMailbox implements Mailbox {
  _TruncatingMailbox(this.inner);
  final Mailbox inner;
  int truncateNext = 0;

  @override
  String get ownDeviceId => inner.ownDeviceId;
  @override
  Future<List<PeerMeta>> listPeers() => inner.listPeers();
  @override
  Future<void> putOwnMeta(PeerMeta meta) => inner.putOwnMeta(meta);
  @override
  Future<List<SegmentRef>> listSegments(String peerId, {int afterSeq = 0}) =>
      inner.listSegments(peerId, afterSeq: afterSeq);
  @override
  Future<Uint8List> getSegment(SegmentRef ref) async {
    final b = await inner.getSegment(ref);
    if (truncateNext > 0) {
      truncateNext--;
      return Uint8List.sublistView(b, 0, b.length ~/ 2);
    }
    return b;
  }

  @override
  Future<void> putOwnSegment(SegmentRef ref, Uint8List bytes) =>
      inner.putOwnSegment(ref, bytes);
  @override
  Future<void> deleteOwnSegmentsBefore(int seq) =>
      inner.deleteOwnSegmentsBefore(seq);
}
