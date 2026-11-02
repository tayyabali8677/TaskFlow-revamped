import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

Segment snap({Map<String, String> acked = const {}}) => Segment(
      protocolVersion: syncProtocolVersion,
      schemaVersion: 1,
      deviceId: devA,
      seq: 3,
      kind: SegmentKind.snapshot,
      createdWallMs: 9,
      rows: [
        row(id: 'r', values: {'title': 'x'}, at: hlc(1))
      ],
      acked: acked,
    );

void main() {
  const codec = SegmentCodec();

  test('a snapshot carries what its writer had seen of each log', () {
    final s = snap(acked: {devA: hlc(5), devB: hlc(4, dev: devB)});
    final enc = codec.encode(s);
    final back = codec.decode(enc.bytes, expect: enc.ref);
    expect(back, s);
    expect(back.acked[devB], hlc(4, dev: devB));
  });

  test('segments without it decode to an empty map and keep their name', () {
    final plain = snap();
    final enc = codec.encode(plain);
    expect(codec.decode(enc.bytes, expect: enc.ref).acked, isEmpty);
    expect(codec.encode(snap(acked: {devA: hlc(5)})).ref, isNot(enc.ref));
  });

  test('the same acknowledgements always give the same bytes', () {
    final a =
        codec.encode(snap(acked: {devA: hlc(5), devB: hlc(4, dev: devB)}));
    final b =
        codec.encode(snap(acked: {devB: hlc(4, dev: devB), devA: hlc(5)}));
    expect(a.ref, b.ref);
  });

  test('acknowledgements must be safe ids and canonical clocks', () {
    expect(() => snap(acked: {'../x': hlc(1)}), throwsArgumentError);
    expect(() => snap(acked: {devA: 'nope'}), throwsArgumentError);
  });

  test('segments differing only in acknowledgements are not equal', () {
    expect(snap(acked: {devA: hlc(1)}), isNot(snap()));
  });
}
