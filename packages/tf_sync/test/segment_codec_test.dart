import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

/// Test-only cipher: reversible, and detects tampering with a checksum. It
/// stands in for AES-GCM (P2-T14) to prove where the codec calls the hook.
final class TaggingCipher implements SegmentCipher {
  TaggingCipher(this.key);
  final int key;
  final List<String> contexts = [];

  @override
  Uint8List seal(Uint8List plain, {required String context}) {
    contexts.add(context);
    final tag = _tag(plain, context);
    final out = BytesBuilder()
      ..add(plain.map((b) => b ^ key).toList())
      ..add([tag]);
    return out.toBytes();
  }

  @override
  Uint8List open(Uint8List sealed, {required String context}) {
    if (sealed.isEmpty) throw const CipherException('empty');
    final body = Uint8List.fromList(
      sealed.sublist(0, sealed.length - 1).map((b) => b ^ key).toList(),
    );
    if (sealed.last != _tag(body, context)) {
      throw const CipherException('bad tag');
    }
    return body;
  }

  int _tag(List<int> plain, String context) {
    var x = 0x5a;
    for (final b in plain) {
      x = (x * 31 + b) & 0xff;
    }
    for (final b in utf8.encode(context)) {
      x = (x * 31 + b) & 0xff;
    }
    return x;
  }
}

Segment sample({
  int seq = 3,
  SegmentKind kind = SegmentKind.delta,
  int rows = 4,
  String deviceId = 'dev-pc-1',
}) {
  return Segment(
    protocolVersion: syncProtocolVersion,
    schemaVersion: 2,
    deviceId: deviceId,
    seq: seq,
    kind: kind,
    createdWallMs: 1700000000000,
    rows: [
      for (var i = 0; i < rows; i++)
        row(
          id: 't$i',
          at: hlc(10 + i),
          values: {'title': 'Task اردو $i', 'notes': 'n' * 50},
        ),
    ],
  );
}

void main() {
  const codec = SegmentCodec();

  group('round trip', () {
    test('delta and snapshot segments decode to what was encoded', () {
      for (final kind in SegmentKind.values) {
        final seg = sample(kind: kind);
        final enc = codec.encode(seg);
        final back = codec.decode(enc.bytes, expect: enc.ref);
        expect(back, seg);
      }
    });

    test('an empty segment is legal', () {
      final seg = sample(rows: 0);
      final enc = codec.encode(seg);
      expect(codec.decode(enc.bytes, expect: enc.ref).rows, isEmpty);
    });

    test('bytes are gzip', () {
      final enc = codec.encode(sample());
      expect(enc.bytes[0], 0x1f);
      expect(enc.bytes[1], 0x8b);
    });

    test('the name is the sha-256 of the stored bytes, lowercase hex', () {
      final enc = codec.encode(sample());
      expect(enc.ref.sha256, sha256.convert(enc.bytes).toString());
      expect(enc.ref.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(enc.ref.fileName, '3-${enc.ref.sha256}.seg');
      expect(enc.ref.path, 'dev-pc-1/3-${enc.ref.sha256}.seg');
    });

    test('encoding is deterministic, so a retry republishes the same name', () {
      final a = codec.encode(sample());
      final b = codec.encode(sample());
      expect(a.ref, b.ref);
      expect(a.bytes, b.bytes);
    });

    test('row order inside a segment is preserved', () {
      final seg = sample(rows: 10);
      final back = codec.decode(codec.encode(seg).bytes);
      expect(
          [for (final r in back.rows) r.id], [for (final r in seg.rows) r.id]);
    });

    test('plain text inside the gzip is one json line per row', () {
      final seg = sample(rows: 2);
      final text = utf8.decode(gzip.decode(codec.encode(seg).bytes));
      final lines = text.trimRight().split('\n');
      expect(lines, hasLength(3));
      expect(jsonDecode(lines.first), containsPair('rows', 2));
      expect(lines[1], seg.rows[0].toCanonicalJson());
    });
  });

  group('rejection', () {
    test('a flipped byte fails the hash', () {
      final enc = codec.encode(sample());
      final bad = Uint8List.fromList(enc.bytes)..[enc.bytes.length ~/ 2] ^= 1;
      expect(
        () => codec.decode(bad, expect: enc.ref),
        throwsA(
          isA<SegmentFormatException>().having(
            (e) => e.reason,
            'reason',
            SegmentFailure.hashMismatch,
          ),
        ),
      );
    });

    test('a truncated upload fails the hash when a ref is known', () {
      final enc = codec.encode(sample());
      final cut = enc.bytes.sublist(0, enc.bytes.length - 9);
      expect(
        () => codec.decode(Uint8List.fromList(cut), expect: enc.ref),
        throwsA(
          isA<SegmentFormatException>().having(
            (e) => e.reason,
            'reason',
            SegmentFailure.hashMismatch,
          ),
        ),
      );
    });

    test('a truncated segment is rejected even without a ref', () {
      final enc = codec.encode(sample(rows: 40));
      for (final keep in [
        0,
        1,
        10,
        enc.bytes.length ~/ 2,
        enc.bytes.length - 8,
        enc.bytes.length - 1
      ]) {
        final cut = Uint8List.fromList(enc.bytes.sublist(0, keep));
        expect(
          () => codec.decode(cut),
          throwsA(isA<SegmentFormatException>()),
          reason: 'kept $keep of ${enc.bytes.length}',
        );
      }
    });

    test('a row count that disagrees with the header is rejected', () {
      final seg = sample(rows: 3);
      final lines = [
        canonicalJson({
          'protocol': syncProtocolVersion,
          'schema': 2,
          'device': 'dev-pc-1',
          'seq': 3,
          'kind': 'delta',
          'created': 1700000000000,
          'rows': 5,
        }),
        for (final r in seg.rows) r.toCanonicalJson(),
      ];
      final bytes = Uint8List.fromList(
        gzip.encode(utf8.encode('${lines.join('\n')}\n')),
      );
      expect(
        () => codec.decode(bytes),
        throwsA(
          isA<SegmentFormatException>().having(
            (e) => e.reason,
            'reason',
            SegmentFailure.malformed,
          ),
        ),
      );
    });

    test('a segment filed under the wrong device or seq is rejected', () {
      final enc = codec.encode(sample());
      final wrongSeq = SegmentRef(
        deviceId: enc.ref.deviceId,
        seq: 4,
        sha256: enc.ref.sha256,
      );
      expect(
        () => codec.decode(enc.bytes, expect: wrongSeq),
        throwsA(isA<SegmentFormatException>()),
      );
      final wrongDevice = SegmentRef(
        deviceId: 'dev-other',
        seq: 3,
        sha256: enc.ref.sha256,
      );
      expect(
        () => codec.decode(enc.bytes, expect: wrongDevice),
        throwsA(isA<SegmentFormatException>()),
      );
    });

    test('garbage that is not gzip is rejected', () {
      expect(
        () => codec.decode(Uint8List.fromList(utf8.encode('hello'))),
        throwsA(isA<SegmentFormatException>()),
      );
    });

    test('a newer protocol is reported as such, not as corruption', () {
      final bytes = Uint8List.fromList(
        gzip.encode(
          utf8.encode('${canonicalJson({'protocol': 99, 'future': true})}\n'),
        ),
      );
      expect(
        () => codec.decode(bytes),
        throwsA(
          isA<SegmentFormatException>().having(
            (e) => e.reason,
            'reason',
            SegmentFailure.unsupportedProtocol,
          ),
        ),
      );
    });

    test('a decompression bomb is refused at the cap', () {
      const small = SegmentCodec(maxDecodedBytes: 1000);
      final enc = codec.encode(sample(rows: 50));
      expect(
        () => small.decode(enc.bytes),
        throwsA(
          isA<SegmentFormatException>().having(
            (e) => e.reason,
            'reason',
            SegmentFailure.tooLarge,
          ),
        ),
      );
    });

    test('an invalid row inside a valid segment is malformed', () {
      final header = canonicalJson({
        'protocol': syncProtocolVersion,
        'schema': 2,
        'device': 'dev-pc-1',
        'seq': 3,
        'kind': 'delta',
        'created': 1,
        'rows': 1,
      });
      final bytes = Uint8List.fromList(
        gzip.encode(utf8.encode('$header\n{"t":"tasks"}\n')),
      );
      expect(
        () => codec.decode(bytes),
        throwsA(
          isA<SegmentFormatException>().having(
            (e) => e.reason,
            'reason',
            SegmentFailure.malformed,
          ),
        ),
      );
    });
  });

  group('refs', () {
    test('parse accepts what fileName produces and nothing else', () {
      final enc = codec.encode(sample());
      final parsed = SegmentRef.tryParseFileName('dev-pc-1', enc.ref.fileName);
      expect(parsed, enc.ref);
      for (final bad in [
        'x.seg',
        '3-abc.seg',
        '3-${'A' * 64}.seg',
        '03x-${'a' * 64}.seg',
        '3-${'a' * 64}.seg.tmp',
        '3-${'a' * 64}.sync-conflict-20260101.seg',
        '-1-${'a' * 64}.seg',
        '0-${'a' * 64}.seg',
      ]) {
        expect(SegmentRef.tryParseFileName('dev-pc-1', bad), isNull,
            reason: bad);
      }
    });

    test('rejects unsafe device ids and bad hashes', () {
      expect(
        () => SegmentRef(deviceId: '../x', seq: 1, sha256: 'a' * 64),
        throwsArgumentError,
      );
      expect(
        () => SegmentRef(deviceId: 'd', seq: 1, sha256: 'A' * 64),
        throwsArgumentError,
      );
      expect(
        () => SegmentRef(deviceId: 'd', seq: 0, sha256: 'a' * 64),
        throwsArgumentError,
      );
    });
  });

  group('cipher hook', () {
    test('seals after compression and the name hashes the ciphertext', () {
      final cipher = TaggingCipher(0x42);
      final sealing = SegmentCodec(cipher: cipher);
      final seg = sample();
      final enc = sealing.encode(seg);
      // Not gzip on the outside any more.
      expect(enc.bytes[0] == 0x1f && enc.bytes[1] == 0x8b, isFalse);
      expect(enc.ref.sha256, sha256.convert(enc.bytes).toString());
      expect(cipher.contexts, ['dev-pc-1/3']);
      expect(sealing.decode(enc.bytes, expect: enc.ref), seg);
    });

    test('plain text is not readable in the stored bytes', () {
      final enc = SegmentCodec(cipher: TaggingCipher(0x42)).encode(sample());
      expect(latin1.decode(enc.bytes, allowInvalid: true),
          isNot(contains('Task')));
    });

    test('tampering is detected by the cipher', () {
      final sealing = SegmentCodec(cipher: TaggingCipher(0x42));
      final enc = sealing.encode(sample());
      final bad = Uint8List.fromList(enc.bytes)..[5] ^= 0x10;
      // Re-name the damaged bytes so the hash check passes and the cipher is
      // the thing that has to notice.
      final renamed = SegmentRef(
        deviceId: enc.ref.deviceId,
        seq: enc.ref.seq,
        sha256: sha256.convert(bad).toString(),
      );
      expect(
        () => sealing.decode(bad, expect: renamed),
        throwsA(
          isA<SegmentFormatException>().having(
            (e) => e.reason,
            'reason',
            SegmentFailure.cipher,
          ),
        ),
      );
    });

    test('a segment sealed for another seq fails (context is bound)', () {
      final sealing = SegmentCodec(cipher: TaggingCipher(0x42));
      final a = sealing.encode(sample(seq: 3));
      final b = sealing.encode(sample(seq: 4));
      expect(a.bytes, isNot(b.bytes));
      // Re-filing a's bytes under b's identity is caught by the header check
      // and by the cipher context; either way it must not decode.
      expect(
        () => sealing.decode(a.bytes, expect: b.ref),
        throwsA(isA<SegmentFormatException>()),
      );
    });

    test('the wrong key is rejected', () {
      final enc = SegmentCodec(cipher: TaggingCipher(0x42)).encode(sample());
      expect(
        () => SegmentCodec(
          cipher: TaggingCipher(0x43),
        ).decode(enc.bytes, expect: enc.ref),
        throwsA(
          isA<SegmentFormatException>().having(
            (e) => e.reason,
            'reason',
            SegmentFailure.cipher,
          ),
        ),
      );
    });

    test('NoCipher is the identity', () {
      const c = NoCipher();
      final data = Uint8List.fromList([1, 2, 3]);
      expect(c.open(c.seal(data, context: 'x'), context: 'x'), data);
    });
  });
}
