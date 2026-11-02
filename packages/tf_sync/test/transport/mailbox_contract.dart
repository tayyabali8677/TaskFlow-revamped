/// The behaviour every [Mailbox] must have, run against each implementation.
library;

import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import '../support/builders.dart';

/// Two views of one shared store, for devices [devA] and [devB].
typedef MailboxPair = ({Mailbox a, Mailbox b});

Segment _segment(String dev, int seq, {int rows = 1}) => Segment(
      protocolVersion: syncProtocolVersion,
      schemaVersion: 1,
      deviceId: dev,
      seq: seq,
      kind: SegmentKind.delta,
      createdWallMs: 1,
      rows: [
        for (var i = 0; i < rows; i++)
          row(
            id: 'r$seq-$i',
            values: {'title': 't$seq'},
            at: hlc(seq + 1, dev: dev),
            lastDeviceId: dev,
          ),
      ],
    );

PeerMeta _meta(String dev, {int head = 0}) => PeerMeta(
      deviceId: dev,
      label: dev,
      platform: 'test',
      schemaVersion: 1,
      protocolVersion: syncProtocolVersion,
      gcEpoch: 0,
      headSeq: head,
      acked: const {},
      publishedWallMs: 10,
    );

void runMailboxContract(String name, Future<MailboxPair> Function() create) {
  group('Mailbox contract: $name', () {
    const codec = SegmentCodec();
    late Mailbox a;
    late Mailbox b;

    setUp(() async {
      final p = await create();
      a = p.a;
      b = p.b;
    });

    test('binds to its own device id', () {
      expect(a.ownDeviceId, devA);
      expect(b.ownDeviceId, devB);
    });

    test('a segment put by one device is listed and readable by the other',
        () async {
      final enc = codec.encode(_segment(devA, 1));
      await a.putOwnSegment(enc.ref, enc.bytes);
      final refs = await b.listSegments(devA);
      expect(refs, [enc.ref]);
      final bytes = await b.getSegment(refs.single);
      expect(codec.decode(bytes, expect: enc.ref), _segment(devA, 1));
    });

    test('listSegments is ascending and honours afterSeq', () async {
      for (final seq in [3, 1, 2]) {
        final enc = codec.encode(_segment(devA, seq));
        await a.putOwnSegment(enc.ref, enc.bytes);
      }
      expect((await b.listSegments(devA)).map((r) => r.seq), [1, 2, 3]);
      expect(
        (await b.listSegments(devA, afterSeq: 1)).map((r) => r.seq),
        [2, 3],
      );
      expect(await b.listSegments(devA, afterSeq: 3), isEmpty);
      expect(await b.listSegments(devC), isEmpty);
    });

    test('putting the same segment twice is harmless', () async {
      final enc = codec.encode(_segment(devA, 1));
      await a.putOwnSegment(enc.ref, enc.bytes);
      await a.putOwnSegment(enc.ref, enc.bytes);
      expect(await b.listSegments(devA), [enc.ref]);
    });

    test('two different segments under one seq are both listed', () async {
      final x = codec.encode(_segment(devA, 1));
      final y = codec.encode(_segment(devA, 1, rows: 2));
      await a.putOwnSegment(x.ref, x.bytes);
      await a.putOwnSegment(y.ref, y.bytes);
      expect((await b.listSegments(devA)).toSet(), {x.ref, y.ref});
    });

    test('a device cannot write another device\'s log or meta', () async {
      final enc = codec.encode(_segment(devB, 1));
      await expectLater(
        a.putOwnSegment(enc.ref, enc.bytes),
        throwsA(anything),
      );
      await expectLater(a.putOwnMeta(_meta(devB)), throwsA(anything));
    });

    test('reading a missing segment fails with MailboxException', () async {
      final enc = codec.encode(_segment(devA, 1));
      await expectLater(
        b.getSegment(enc.ref),
        throwsA(isA<MailboxException>()),
      );
    });

    test('returned bytes are a copy: changing them does not change the store',
        () async {
      final enc = codec.encode(_segment(devA, 1));
      await a.putOwnSegment(enc.ref, enc.bytes);
      final got = await b.getSegment(enc.ref);
      got[0] ^= 0xff;
      final again = await b.getSegment(enc.ref);
      expect(again, enc.bytes);
    });

    test('meta documents are replaced, listed for everyone, sorted by device',
        () async {
      await b.putOwnMeta(_meta(devB));
      await a.putOwnMeta(_meta(devA, head: 1));
      await a.putOwnMeta(_meta(devA, head: 2));
      final peers = await b.listPeers();
      expect(peers.map((m) => m.deviceId), [devA, devB]);
      expect(peers.first.headSeq, 2);
    });

    test('deleteOwnSegmentsBefore removes only older segments of this device',
        () async {
      for (final seq in [1, 2, 3]) {
        final enc = codec.encode(_segment(devA, seq));
        await a.putOwnSegment(enc.ref, enc.bytes);
      }
      final other = codec.encode(_segment(devB, 1));
      await b.putOwnSegment(other.ref, other.bytes);
      await a.deleteOwnSegmentsBefore(3);
      expect((await b.listSegments(devA)).map((r) => r.seq), [3]);
      expect((await a.listSegments(devB)).map((r) => r.seq), [1]);
    });

    test('a truncated copy is caught by the hash, not by the mailbox',
        () async {
      final enc = codec.encode(_segment(devA, 1, rows: 5));
      await a.putOwnSegment(enc.ref, enc.bytes);
      final cut = Uint8List.sublistView(enc.bytes, 0, enc.bytes.length ~/ 2);
      expect(
        () => codec.decode(cut, expect: enc.ref),
        throwsA(
          isA<SegmentFormatException>().having(
            (e) => e.reason,
            'reason',
            SegmentFailure.hashMismatch,
          ),
        ),
      );
    });
  });
}
