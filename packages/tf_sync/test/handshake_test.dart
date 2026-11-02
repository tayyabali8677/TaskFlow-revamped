import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

PeerMeta meta(
  String dev, {
  int schema = 1,
  int protocol = 1,
  int epoch = 0,
}) =>
    PeerMeta(
      deviceId: dev,
      label: dev,
      platform: 'test',
      schemaVersion: schema,
      protocolVersion: protocol,
      gcEpoch: epoch,
      headSeq: 0,
      acked: const {},
      publishedWallMs: 0,
    );

Segment seg({int schema = 1, int protocol = 1}) => Segment(
      protocolVersion: protocol,
      schemaVersion: schema,
      deviceId: devB,
      seq: 1,
      kind: SegmentKind.delta,
      createdWallMs: 0,
      rows: const [],
    );

HandshakeResult hs({
  int schema = 1,
  int protocol = 1,
  int epoch = 0,
  List<PeerMeta> peers = const [],
}) =>
    evaluateHandshake(
      ownId: devA,
      ownSchema: schema,
      ownProtocol: protocol,
      ownEpoch: epoch,
      peers: peers,
    );

void main() {
  group('evaluateHandshake', () {
    test('a lone device is not blocked', () {
      final r = hs();
      expect(r.blocked, isFalse);
      expect(r.groupSchemaMax, 1);
      expect(r.groupEpoch, 0);
    });

    test('equal versions are fine', () {
      expect(hs(peers: [meta(devB), meta(devC)]).blocked, isFalse);
    });

    test('a newer shape anywhere blocks this device', () {
      final r = hs(peers: [meta(devB), meta(devC, schema: 3)]);
      expect(r.block, SyncBlock.schemaBehind);
      expect(r.groupSchemaMax, 3);
    });

    test('an older peer does not block this device', () {
      final r = hs(schema: 2, peers: [meta(devB, schema: 1)]);
      expect(r.blocked, isFalse);
      expect(r.groupSchemaMax, 2);
    });

    test('a newer protocol blocks, and wins over the shape reason', () {
      final r = hs(peers: [meta(devB, schema: 2, protocol: 2)]);
      expect(r.block, SyncBlock.protocolBehind);
    });

    test('own meta in the list is ignored', () {
      final r = hs(peers: [meta(devA, schema: 9, epoch: 9)]);
      expect(r.blocked, isFalse);
      expect(r.groupEpoch, 0);
    });

    test('the group epoch is the highest and lists peers behind it', () {
      final r = hs(
        epoch: 1,
        peers: [meta(devB, epoch: 2), meta(devC, epoch: 1)],
      );
      expect(r.groupEpoch, 2);
      expect(r.peersBehindEpoch, {devC});
    });
  });

  group('classifySegment', () {
    test('same shape and protocol is ingested', () {
      expect(
        classifySegment(seg(), ownSchema: 1, ownProtocol: 1),
        SegmentAction.ingest,
      );
    });

    test('a newer shape is held', () {
      expect(
        classifySegment(seg(schema: 2), ownSchema: 1, ownProtocol: 1),
        SegmentAction.hold,
      );
    });

    test('an older shape is held without a shim and upgraded with one', () {
      expect(
        classifySegment(seg(), ownSchema: 2, ownProtocol: 1),
        SegmentAction.hold,
      );
      expect(
        classifySegment(
          seg(),
          ownSchema: 2,
          ownProtocol: 1,
          shims: {1: (rows) => rows},
        ),
        SegmentAction.ingestWithShim,
      );
    });

    test('a shim for another version does not help', () {
      expect(
        classifySegment(
          seg(schema: 2),
          ownSchema: 3,
          ownProtocol: 1,
          shims: {1: (rows) => rows},
        ),
        SegmentAction.hold,
      );
    });

    test('a different protocol is held', () {
      expect(
        classifySegment(seg(protocol: 2), ownSchema: 1, ownProtocol: 1),
        SegmentAction.hold,
      );
    });
  });

  group('SkewGuard', () {
    const guard = SkewGuard(maxFuture: const Duration(hours: 1));
    final row0 = row(table: 'areas', values: {'name': 'x'}, at: hlc(10000));

    test('rows within the allowance are fine', () {
      expect(guard.isSkewed(row0, 10000), isFalse);
      expect(guard.isSkewed(row0, 10000 - 3600000), isFalse);
    });

    test('rows beyond it are skewed by their newest clock', () {
      expect(guard.isSkewed(row0, 10000 - 3600001), isTrue);
      final mixed = edited(row0, 'name', 'y', hlc(99999999));
      expect(guard.isSkewed(mixed, 50000), isTrue);
    });

    test('split separates the two', () {
      final far = row(
        table: 'areas',
        id: 'far',
        values: {'name': 'x'},
        at: hlc(99999999),
      );
      final s = guard.split([row0, far], 10000);
      expect(s.ok, [row0]);
      expect(s.skewed, [far]);
    });

    test('the default is 24 hours', () {
      expect(const SkewGuard().maxFuture, const Duration(hours: 24));
    });
  });
}
