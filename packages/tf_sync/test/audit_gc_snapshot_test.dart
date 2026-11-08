/// Audit: a GC epoch bump whose snapshot could not be published must still
/// produce that snapshot later, or every device behind the epoch is
/// quarantined for good.
library;

import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_sync/testing.dart';

const day = 86400000;

final class _FlakyMailbox implements Mailbox {
  _FlakyMailbox(this.inner);
  final Mailbox inner;
  bool failPuts = false;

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
  Future<Uint8List> getSegment(SegmentRef ref) => inner.getSegment(ref);
  @override
  Future<void> putOwnSegment(SegmentRef ref, Uint8List bytes) {
    if (failPuts) throw const MailboxException('injected');
    return inner.putOwnSegment(ref, bytes);
  }

  @override
  Future<void> deleteOwnSegmentsBefore(int seq) =>
      inner.deleteOwnSegmentsBefore(seq);
}

void main() {
  test('a failed GC snapshot is published by a later sync', () async {
    final w = SimWorld(
      SimConfig(
        deviceCount: 3,
        driver: EngineDriver.factory(),
        resolvesDuplicates: true,
        maxClockOffsetMs: 0,
        maxDriftPpm: 0,
      ),
      seed: 1,
    );
    SimDevice dev(int i) => w.device(i);
    Future<void> sync(Iterable<int> ds, int rounds) async {
      for (var r = 0; r < rounds; r++) {
        w.time.advance(1000);
        for (final i in ds) {
          await dev(i).sync();
        }
      }
    }

    await dev(0).exec(const CreateOp(0, 'tasks', 't1', {
      'title': 'a',
      'notes': 'n',
      'due': 1,
      'status': 'open',
      'project_id': null,
    }));
    await sync([0, 1, 2], 3);
    w.network.offline.add(dev(2).id);
    w.time.advance(day);
    await dev(0).exec(const DeleteOp(0, 'tasks', 't1'));
    await sync([0, 1], 3);
    for (var d = 0; d < 10; d++) {
      w.time.advance(10 * day);
      await sync([0, 1], 1);
    }
    await sync([0, 1], 2);

    final e0 = (dev(0).driver as EngineDriver).engine;
    final flaky = _FlakyMailbox(dev(0).mailbox);
    final gcEngine = SyncEngine(
      config: e0.config,
      store: dev(0).store,
      mailbox: flaky,
      wallMs: dev(0).wall.now,
    );
    flaky.failPuts = true;
    final gc = await gcEngine.runGc();
    expect(gc.epoch, 1);
    flaky.failPuts = false;

    // The network recovers. Everyone syncs for a while.
    w.network.offline.clear();
    await sync([0, 1, 2], 4);
    for (var i = 0; i < 3; i++) {
      final last = (dev(i).driver as EngineDriver).last!;
      expect(last.status, SyncStatus.ok, reason: 'device $i stays behind');
    }
    // And an edit made afterwards still reaches everyone.
    await dev(1).exec(const CreateOp(1, 'areas', 'a9', {'name': 'new'}));
    await sync([0, 1, 2], 3);
    for (var i = 0; i < 3; i++) {
      expect(await dev(i).store.read('areas', 'a9'), isNotNull,
          reason: 'device $i');
    }
  });
}
