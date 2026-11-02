/// AES-256-GCM for segments and meta documents, on `package:pointycastle`
/// (pure Dart, synchronous, so it fits [SegmentCipher]).
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart' as pc;

import '../transport/pairing.dart';
import 'cipher.dart';

/// Bytes a sealed message adds to its plaintext: version, nonce, tag.
const int aeadOverhead = 1 + _nonceLength + _tagLength;

const int _nonceLength = 12;
const int _tagLength = 16;
const int _formatVersion = 1;

/// Raw AES-256-GCM seal. Returns `ciphertext || tag`. Exposed for the known
/// answer tests; production code goes through [AesGcmCipher], which owns nonce
/// generation.
Uint8List aesGcmSeal({
  required Uint8List key,
  required Uint8List nonce,
  required Uint8List plain,
  required Uint8List aad,
}) {
  final gcm = pc.GCMBlockCipher(pc.AESEngine())
    ..init(
      true,
      pc.AEADParameters(pc.KeyParameter(key), _tagLength * 8, nonce, aad),
    );
  return gcm.process(plain);
}

/// Raw AES-256-GCM open of `ciphertext || tag`. Throws [CipherException] when
/// the tag does not verify.
Uint8List aesGcmOpen({
  required Uint8List key,
  required Uint8List nonce,
  required Uint8List sealed,
  required Uint8List aad,
}) {
  if (sealed.length < _tagLength) {
    throw const CipherException('Sealed data is shorter than its tag');
  }
  try {
    final gcm = pc.GCMBlockCipher(pc.AESEngine())
      ..init(
        false,
        pc.AEADParameters(pc.KeyParameter(key), _tagLength * 8, nonce, aad),
      );
    return gcm.process(sealed);
  } on pc.InvalidCipherTextException {
    throw const CipherException('Authentication failed: wrong key or modified');
  } on ArgumentError {
    throw const CipherException('Sealed data is malformed');
  }
}

/// Seals every segment (and meta) with AES-256-GCM.
///
/// Format: `version(1) || nonce(12) || ciphertext || tag(16)`. The nonce is an
/// 8-byte random prefix chosen when the cipher is created plus a 4-byte
/// counter, so it is unique within one instance by construction and across
/// instances and restarts with probability 1 - 2^-64 per pair. The cipher
/// refuses to seal after 2^32 messages rather than wrap. Associated data is a
/// fixed label plus the caller's `context`, so a valid segment cannot be
/// re-filed under another `<deviceId>/<seq>`.
final class AesGcmCipher implements SegmentCipher {
  /// [key] must be 32 bytes. [random] exists so tests are deterministic; leave
  /// it null in the app, which then uses a secure source. [startCounter] is a
  /// test hook for the wrap guard.
  AesGcmCipher(
    Uint8List key, {
    Random? random,
    int startCounter = 0,
  })  : _key = Uint8List.fromList(key),
        _prefix = _randomBytes(random ?? Random.secure(), 8),
        _counter = startCounter {
    if (key.length != 32) {
      throw ArgumentError.value(key.length, 'key', 'must be 32 bytes');
    }
  }

  /// The segment cipher for a paired device.
  factory AesGcmCipher.fromPairing(PairingKeys keys, {Random? random}) =>
      AesGcmCipher(keys.cipherKey, random: random);

  final Uint8List _key;
  final Uint8List _prefix;
  int _counter;

  static Uint8List _randomBytes(Random r, int n) =>
      Uint8List.fromList([for (var i = 0; i < n; i++) r.nextInt(256)]);

  static final Uint8List _label = Uint8List.fromList(
    utf8.encode('taskflow-sync/aead/v1\u0000'),
  );

  static Uint8List _aad(String context) =>
      Uint8List.fromList([..._label, ...utf8.encode(context)]);

  Uint8List _nextNonce() {
    if (_counter > 0xffffffff) {
      throw StateError('Nonce counter exhausted: create a new cipher');
    }
    final nonce = Uint8List(_nonceLength)..setRange(0, 8, _prefix);
    ByteData.sublistView(nonce).setUint32(8, _counter);
    _counter++;
    return nonce;
  }

  @override
  Uint8List seal(Uint8List plain, {required String context}) {
    final nonce = _nextNonce();
    final body = aesGcmSeal(
      key: _key,
      nonce: nonce,
      plain: plain,
      aad: _aad(context),
    );
    return (BytesBuilder(copy: false)
          ..addByte(_formatVersion)
          ..add(nonce)
          ..add(body))
        .toBytes();
  }

  @override
  Uint8List open(Uint8List sealed, {required String context}) {
    if (sealed.length < aeadOverhead) {
      throw const CipherException('Sealed data is too short');
    }
    if (sealed[0] != _formatVersion) {
      throw CipherException('Unknown cipher format ${sealed[0]}');
    }
    return aesGcmOpen(
      key: _key,
      nonce: Uint8List.sublistView(sealed, 1, 1 + _nonceLength),
      sealed: Uint8List.sublistView(sealed, 1 + _nonceLength),
      aad: _aad(context),
    );
  }
}
