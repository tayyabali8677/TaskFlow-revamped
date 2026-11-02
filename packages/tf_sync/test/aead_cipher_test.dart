import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_sync/tf_sync.dart';

import 'support/builders.dart';

Uint8List hex(String s) => Uint8List.fromList([
      for (var i = 0; i < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16),
    ]);

String toHex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

AesGcmCipher cipher([int fill = 7, int seed = 1]) => AesGcmCipher(
      Uint8List.fromList(List.filled(32, fill)),
      random: Random(seed),
    );

void main() {
  group('AES-256-GCM known answers', () {
    // NIST SP 800-38D / McGrew-Viega test case 16: 256-bit key, 96-bit IV,
    // 20 bytes of AAD, 60 bytes of plaintext.
    final key = hex(
      'feffe9928665731c6d6a8f9467308308feffe9928665731c6d6a8f9467308308',
    );
    final iv = hex('cafebabefacedbaddecaf888');
    final aad = hex('feedfacedeadbeeffeedfacedeadbeefabaddad2');
    final plain = hex(
      'd9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a72'
      '1c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39',
    );
    const ct =
        '522dc1f099567d07f47f37a32a84427d643a8cdcbfe5c0c97598a2bd2555d1aa'
        '8cb08e48590dbb3da7b08b1056828838c5f61e6393ba7a0abcc9f662';
    const tag = '76fc6ece0f4e1768cddf8853bb2d551b';

    test('seal matches the published ciphertext and tag', () {
      final out = aesGcmSeal(key: key, nonce: iv, plain: plain, aad: aad);
      expect(toHex(out), '$ct$tag');
    });

    test('open returns the published plaintext', () {
      final out = aesGcmOpen(
        key: key,
        nonce: iv,
        sealed: hex('$ct$tag'),
        aad: aad,
      );
      expect(out, plain);
    });

    test('empty plaintext, empty AAD (test case 13 tag)', () {
      final out = aesGcmSeal(
        key: Uint8List(32),
        nonce: Uint8List(12),
        plain: Uint8List(0),
        aad: Uint8List(0),
      );
      expect(toHex(out), '530f8afbc74536b9a963b4f1c4cb738b');
    });
  });

  group('HKDF-SHA256 (RFC 5869)', () {
    test('test case 1', () {
      final okm = hkdfSha256(
        ikm: Uint8List.fromList(List.filled(22, 0x0b)),
        salt: hex('000102030405060708090a0b0c'),
        info: hex('f0f1f2f3f4f5f6f7f8f9'),
        length: 42,
      );
      expect(
        toHex(okm),
        '3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf'
        '34007208d5b887185865',
      );
    });

    test('test case 3: empty salt and info', () {
      final okm = hkdfSha256(
        ikm: Uint8List.fromList(List.filled(22, 0x0b)),
        salt: Uint8List(0),
        info: Uint8List(0),
        length: 42,
      );
      expect(
        toHex(okm),
        '8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d'
        '9d201395faa4b61a96c8',
      );
    });

    test('refuses lengths beyond 255 blocks', () {
      expect(
        () => hkdfSha256(
          ikm: Uint8List(1),
          salt: Uint8List(0),
          info: Uint8List(0),
          length: 255 * 32 + 1,
        ),
        throwsArgumentError,
      );
    });
  });

  group('AesGcmCipher as a SegmentCipher', () {
    test('round trips and hides the plaintext', () {
      final c = cipher();
      final plain =
          Uint8List.fromList(utf8.encode('buy milk, then call the bank'));
      final sealed = c.seal(plain, context: '$devA/1');
      expect(sealed.length, plain.length + aeadOverhead);
      expect(
          utf8.decode(sealed, allowMalformed: true), isNot(contains('milk')));
      expect(c.open(sealed, context: '$devA/1'), plain);
    });

    test('round trips empty and large inputs', () {
      final c = cipher();
      for (final n in [0, 1, 15, 16, 17, 4096, 100000]) {
        final plain = Uint8List.fromList(List.generate(n, (i) => i & 0xff));
        expect(c.open(c.seal(plain, context: 'x/1'), context: 'x/1'), plain);
      }
    });

    test('any flipped bit is detected (header, nonce, body, tag)', () {
      final c = cipher();
      final sealed = c.seal(Uint8List.fromList(utf8.encode('payload')),
          context: '$devA/1');
      for (var i = 0; i < sealed.length; i++) {
        final bad = Uint8List.fromList(sealed)..[i] ^= 0x01;
        expect(
          () => c.open(bad, context: '$devA/1'),
          throwsA(isA<CipherException>()),
          reason: 'byte $i',
        );
      }
    });

    test('truncation and extension are detected', () {
      final c = cipher();
      final sealed = c.seal(Uint8List.fromList([1, 2, 3]), context: 'a/1');
      for (final bad in [
        Uint8List(0),
        Uint8List.sublistView(sealed, 0, 5),
        Uint8List.sublistView(sealed, 0, sealed.length - 1),
        Uint8List.fromList([...sealed, 0]),
      ]) {
        expect(
            () => c.open(bad, context: 'a/1'), throwsA(isA<CipherException>()));
      }
    });

    test('a wrong key is refused', () {
      final sealed = cipher(7).seal(Uint8List.fromList([9]), context: 'a/1');
      expect(() => cipher(8).open(sealed, context: 'a/1'),
          throwsA(isA<CipherException>()));
    });

    test('a segment cannot be re-filed under another device or seq', () {
      final c = cipher();
      final sealed = c.seal(Uint8List.fromList([9]), context: '$devA/1');
      expect(() => c.open(sealed, context: '$devA/2'),
          throwsA(isA<CipherException>()));
      expect(() => c.open(sealed, context: '$devB/1'),
          throwsA(isA<CipherException>()));
      expect(
          () => c.open(sealed, context: ''), throwsA(isA<CipherException>()));
    });

    test('an unknown format version is refused', () {
      final c = cipher();
      final sealed = c.seal(Uint8List.fromList([9]), context: 'a/1');
      final bad = Uint8List.fromList(sealed)..[0] = 0x7f;
      expect(
          () => c.open(bad, context: 'a/1'), throwsA(isA<CipherException>()));
    });

    test('the same plaintext never seals to the same bytes', () {
      final c = cipher();
      final plain = Uint8List.fromList([1, 2, 3]);
      final seen = {
        for (var i = 0; i < 2000; i++) toHex(c.seal(plain, context: 'a/1')),
      };
      expect(seen.length, 2000);
    });

    test('nonces are unique: counter inside one cipher, random prefix across',
        () {
      final nonces = <String>{};
      for (var seed = 0; seed < 5; seed++) {
        final c = cipher(7, seed);
        for (var i = 0; i < 500; i++) {
          final sealed = c.seal(Uint8List(1), context: 'a/1');
          nonces.add(toHex(sealed.sublist(1, 13)));
        }
      }
      expect(nonces.length, 2500);
    });

    test('the counter part increments by one per seal', () {
      final c = cipher();
      int counter(Uint8List s) => ByteData.sublistView(s, 9, 13).getUint32(0);
      final a = counter(c.seal(Uint8List(1), context: 'a/1'));
      final b = counter(c.seal(Uint8List(1), context: 'a/1'));
      expect(b, a + 1);
    });

    test('refuses to seal once the counter would wrap', () {
      final c = AesGcmCipher(
        Uint8List(32),
        random: Random(1),
        startCounter: 0xffffffff,
      );
      c.seal(Uint8List(1), context: 'a/1');
      expect(() => c.seal(Uint8List(1), context: 'a/1'), throwsStateError);
    });

    test('rejects keys that are not 32 bytes', () {
      expect(() => AesGcmCipher(Uint8List(16)), throwsArgumentError);
    });

    test('the default random source works', () {
      final c = AesGcmCipher(Uint8List(32));
      expect(
          c.open(c.seal(Uint8List.fromList([5]), context: 'a/1'),
              context: 'a/1'),
          [5]);
    });
  });

  group('segment codec with the cipher', () {
    Segment seg() => Segment(
          protocolVersion: syncProtocolVersion,
          schemaVersion: 1,
          deviceId: devA,
          seq: 3,
          kind: SegmentKind.delta,
          createdWallMs: 1,
          rows: [
            row(id: 'r1', values: {'title': 'secret plan'}, at: hlc(2)),
          ],
        );

    test('encode, then decode with the same key', () {
      final codec = SegmentCodec(cipher: cipher());
      final enc = codec.encode(seg());
      expect(codec.decode(enc.bytes, expect: enc.ref), seg());
    });

    test('the stored bytes do not contain the text, even compressed', () {
      final enc = SegmentCodec(cipher: cipher()).encode(seg());
      expect(latin1.decode(enc.bytes), isNot(contains('secret plan')));
    });

    test('a wrong key surfaces as a cipher failure', () {
      final enc = SegmentCodec(cipher: cipher(7)).encode(seg());
      expect(
        () =>
            SegmentCodec(cipher: cipher(8)).decode(enc.bytes, expect: enc.ref),
        throwsA(isA<SegmentFormatException>()
            .having((e) => e.reason, 'reason', SegmentFailure.cipher)),
      );
    });

    test('a tampered file is caught by the name before the cipher', () {
      final codec = SegmentCodec(cipher: cipher());
      final enc = codec.encode(seg());
      final bad = Uint8List.fromList(enc.bytes)..[20] ^= 1;
      expect(
        () => codec.decode(bad, expect: enc.ref),
        throwsA(isA<SegmentFormatException>()
            .having((e) => e.reason, 'reason', SegmentFailure.hashMismatch)),
      );
    });
  });

  group('PairingSecret', () {
    test('a generated secret has 128 bits and a stable text form', () {
      final s = PairingSecret.generate(random: Random(3));
      expect(s.bytes.length, 16);
      expect(
          s.code,
          matches(RegExp(
              r'^([0-9A-HJKMNP-TV-Z]{4,5}-){5}[0-9A-HJKMNP-TV-Z]{1,5}$')));
      expect(PairingSecret.parse(s.code), s);
    });

    test('parsing ignores case, spaces, dashes and look-alike letters', () {
      final s = PairingSecret.fromBytes(
          Uint8List.fromList(List.generate(16, (i) => i * 7)));
      final messy = s.code
          .toLowerCase()
          .replaceAll('-', ' ')
          .replaceAll('0', 'o')
          .replaceAll('1', 'l');
      expect(PairingSecret.parse(messy), s);
    });

    test('bad codes are refused', () {
      final good = PairingSecret.generate(random: Random(4)).code;
      expect(() => PairingSecret.parse(''), throwsFormatException);
      expect(
          () => PairingSecret.parse(good.substring(2)), throwsFormatException);
      expect(() => PairingSecret.parse('${good}A'), throwsFormatException);
      expect(() => PairingSecret.parse(good.replaceFirst(good[0], 'U')),
          throwsFormatException);
    });

    test('fixed vector: bytes 0..15 give a fixed code and fixed keys', () {
      final s = PairingSecret.fromBytes(
          Uint8List.fromList(List.generate(16, (i) => i)));
      expect(s.code, _goldenCode);
      final k = s.derive();
      // Golden values: a change here is a wire-format break and invalidates
      // every paired device and every stored segment.
      expect(toHex(k.cipherKey), _goldenCipher);
      expect(toHex(k.authKey), _goldenAuth);
    });

    test('keys are 32 bytes each, distinct, and depend on the secret', () {
      final a = PairingSecret.generate(random: Random(1)).derive();
      final b = PairingSecret.generate(random: Random(2)).derive();
      expect(a.cipherKey.length, 32);
      expect(a.authKey.length, 32);
      expect(toHex(a.cipherKey), isNot(toHex(a.authKey)));
      expect(toHex(a.cipherKey), isNot(toHex(b.cipherKey)));
      expect(toHex(a.authKey), isNot(toHex(b.authKey)));
    });

    test('derivation is deterministic', () {
      final s = PairingSecret.generate(random: Random(9));
      expect(toHex(s.derive().cipherKey),
          toHex(PairingSecret.parse(s.code).derive().cipherKey));
    });

    test('secrets shorter than 16 bytes are refused', () {
      expect(() => PairingSecret.fromBytes(Uint8List(15)), throwsArgumentError);
    });

    test('two devices paired by code can read each other', () {
      final s = PairingSecret.generate(random: Random(5));
      final one = AesGcmCipher.fromPairing(s.derive());
      final two =
          AesGcmCipher.fromPairing(PairingSecret.parse(s.code).derive());
      final sealed = one.seal(Uint8List.fromList([42]), context: 'a/1');
      expect(two.open(sealed, context: 'a/1'), [42]);
    });
  });
}

// Derived independently with Python hmac/hashlib from bytes 0..15.
const String _goldenCode = '000G4-0R40M-30E20-9185G-R38E1-W';
const String _goldenCipher =
    '804d8a75ab5fde7f6493b74defe8ddd005b927f0fa52bcac4e484edc71d49a77';
const String _goldenAuth =
    '9a09f92b0a527679bf55355fde2242476e8d5c29631d1bf221399e501fd2e90d';
