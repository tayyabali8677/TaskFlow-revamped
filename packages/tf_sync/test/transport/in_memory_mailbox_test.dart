import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_sync/testing.dart';

import '../support/builders.dart';
import 'mailbox_contract.dart';

void main() {
  runMailboxContract('InMemoryMailbox', () async {
    final hub = InMemoryMailboxHub();
    return (a: hub.mailbox(devA), b: hub.mailbox(devB));
  });

  group('hub bookkeeping', () {
    test('records publishes in order with the hub clock', () async {
      var now = 100;
      final hub = InMemoryMailboxHub(nowMs: () => now);
      final a = hub.mailbox(devA);
      const codec = SegmentCodec();
      final enc = codec.encode(
        Segment(
          protocolVersion: syncProtocolVersion,
          schemaVersion: 1,
          deviceId: devA,
          seq: 1,
          kind: SegmentKind.delta,
          createdWallMs: 1,
          rows: const [],
        ),
      );
      await a.putOwnSegment(enc.ref, enc.bytes);
      now = 250;
      await a.putOwnMeta(
        PeerMeta(
          deviceId: devA,
          label: 'a',
          platform: 'test',
          schemaVersion: 2,
          protocolVersion: syncProtocolVersion,
          gcEpoch: 0,
          headSeq: 1,
          acked: const {},
          publishedWallMs: 1,
        ),
      );
      expect(hub.events.map((e) => (e.kind, e.atMs)), [
        ('segment', 100),
        ('meta', 250),
      ]);
      expect(hub.publishedAt(enc.ref), 100);
      expect(hub.allRefs(), [enc.ref]);
    });
  });

  group('SimMailbox faults', () {
    test('offline devices fail every call; partitions hide peers', () async {
      final time = SimTime();
      final hub = InMemoryMailboxHub(nowMs: () => time.nowMs);
      final net = SimNetwork(time, _Rng());
      final a = SimMailbox(hub, hub.mailbox(devA), net);
      final b = SimMailbox(hub, hub.mailbox(devB), net);
      const codec = SegmentCodec();
      final enc = codec.encode(
        Segment(
          protocolVersion: syncProtocolVersion,
          schemaVersion: 1,
          deviceId: devA,
          seq: 1,
          kind: SegmentKind.delta,
          createdWallMs: 1,
          rows: const [],
        ),
      );
      await a.putOwnSegment(enc.ref, enc.bytes);
      expect(await b.listSegments(devA), [enc.ref]);

      net.cut(devA, devB, cut: true);
      expect(await b.listSegments(devA), isEmpty);
      await expectLater(
          b.getSegment(enc.ref), throwsA(isA<MailboxException>()));
      net.cut(devA, devB, cut: false);

      net.offline.add(devB);
      await expectLater(b.listPeers(), throwsA(isA<MailboxException>()));
      await expectLater(a.listSegments(devB), completion(isEmpty));
      net.heal();

      net.maxDelayMs = 1000000;
      // A reader other than the writer sees it only after its delay.
      final seen = await b.listSegments(devA);
      final delay = net.delayFor(enc.ref, devB);
      expect(seen.isEmpty, delay > 0);
      time.advance(delay);
      expect(await b.listSegments(devA), [enc.ref]);
    });
  });
}

/// A `Random` whose draws are all zero: every chance() fires if the rate > 0.
class _Rng implements Random {
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
  @override
  int nextInt(int max) => 0;
}
