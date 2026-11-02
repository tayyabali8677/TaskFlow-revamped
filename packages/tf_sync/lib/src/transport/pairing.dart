/// Pairing: one shared secret per household of devices, and the keys derived
/// from it. The secret is typed or scanned once; nothing else is ever
/// exchanged out of band.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

/// HKDF-SHA256 (RFC 5869), extract then expand.
Uint8List hkdfSha256({
  required Uint8List ikm,
  required Uint8List salt,
  required Uint8List info,
  required int length,
}) {
  if (length < 1 || length > 255 * 32) {
    throw ArgumentError.value(length, 'length', 'must be 1..8160');
  }
  final prk = crypto.Hmac(
    crypto.sha256,
    salt.isEmpty ? Uint8List(32) : salt,
  ).convert(ikm).bytes;
  final out = BytesBuilder();
  var t = <int>[];
  for (var i = 1; out.length < length; i++) {
    t = crypto.Hmac(crypto.sha256, prk).convert([...t, ...info, i]).bytes;
    out.add(t);
  }
  return Uint8List.fromList(out.toBytes().sublist(0, length));
}

/// The keys every paired device derives from the same secret. Distinct, by
/// distinct HKDF `info`, so leaking one use never exposes another.
final class PairingKeys {
  const PairingKeys({required this.cipherKey, required this.authKey});

  /// AES-256-GCM key for segments and meta.
  final Uint8List cipherKey;

  /// HMAC-SHA256 key for request authentication and discovery beacons.
  final Uint8List authKey;
}

/// A 128-bit secret shared by the devices of one person.
///
/// The text form is Crockford base32 in groups of five (26 characters), which
/// is what a user types or scans. 128 bits rather than a six-word code (about
/// 48 bits): the ciphertext sits in a synced folder that third parties can
/// copy, so the key must resist offline guessing.
final class PairingSecret {
  PairingSecret.fromBytes(Uint8List bytes) : bytes = Uint8List.fromList(bytes) {
    if (bytes.length != 16) {
      throw ArgumentError.value(bytes.length, 'bytes', 'must be 16 bytes');
    }
  }

  /// A fresh secret. Pass [random] only in tests.
  factory PairingSecret.generate({Random? random}) {
    final r = random ?? Random.secure();
    return PairingSecret.fromBytes(
      Uint8List.fromList([for (var i = 0; i < 16; i++) r.nextInt(256)]),
    );
  }

  /// Parses the text form. Case, spaces and dashes are ignored; `O` reads as
  /// `0` and `I`/`L` as `1`.
  factory PairingSecret.parse(String code) {
    final clean = code
        .toUpperCase()
        .replaceAll(RegExp(r'[\s-]'), '')
        .replaceAll('O', '0')
        .replaceAll('I', '1')
        .replaceAll('L', '1');
    if (clean.length != 26) {
      throw FormatException('A pairing code has 26 characters', code);
    }
    var acc = 0;
    var bits = 0;
    final out = <int>[];
    for (final ch in clean.split('')) {
      final v = _alphabet.indexOf(ch);
      if (v < 0)
        throw FormatException('Not a pairing code character: $ch', code);
      acc = (acc << 5) | v;
      bits += 5;
      if (bits >= 8) {
        bits -= 8;
        out.add((acc >> bits) & 0xff);
        acc &= (1 << bits) - 1;
      }
    }
    // 26 * 5 = 130 bits: the last 2 are padding and must be zero.
    if (acc != 0) throw FormatException('Not a pairing code', code);
    return PairingSecret.fromBytes(Uint8List.fromList(out));
  }

  static const String _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

  final Uint8List bytes;

  /// The text form, e.g. `0G4W2-...`.
  String get code {
    final sb = StringBuffer();
    var acc = 0;
    var bits = 0;
    for (final b in bytes) {
      acc = (acc << 8) | b;
      bits += 8;
      while (bits >= 5) {
        bits -= 5;
        sb.write(_alphabet[(acc >> bits) & 31]);
      }
      acc &= (1 << bits) - 1;
    }
    if (bits > 0) sb.write(_alphabet[(acc << (5 - bits)) & 31]);
    final s = sb.toString();
    return [
      for (var i = 0; i < s.length; i += 5)
        s.substring(i, i + 5 > s.length ? s.length : i + 5),
    ].join('-');
  }

  static final Uint8List _salt = Uint8List.fromList(
    utf8.encode('taskflow-sync/pairing/v1'),
  );

  PairingKeys derive() => PairingKeys(
        cipherKey: _expand('cipher'),
        authKey: _expand('auth'),
      );

  Uint8List _expand(String info) => hkdfSha256(
        ikm: bytes,
        salt: _salt,
        info: Uint8List.fromList(utf8.encode(info)),
        length: 32,
      );

  @override
  bool operator ==(Object other) =>
      other is PairingSecret && _same(other.bytes, bytes);

  @override
  int get hashCode => Object.hashAll(bytes);

  static bool _same(Uint8List a, Uint8List b) {
    var diff = a.length ^ b.length;
    for (var i = 0; i < a.length && i < b.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Never prints the secret.
  @override
  String toString() => 'PairingSecret(...)';
}
