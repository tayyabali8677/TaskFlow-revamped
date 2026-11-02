/// The hook where an authenticated cipher wraps a segment (P2-T14 supplies
/// AES-GCM). The interface lives here so the codec and the transports are
/// written against it from the start.
library;

import 'dart:typed_data';

/// Authenticated encryption of a whole segment.
///
/// The codec seals after compression (ciphertext does not compress) and names
/// the segment by the hash of the sealed bytes. [context] is `<deviceId>/<seq>`
/// and an implementation must bind it as associated data, so a valid segment
/// cannot be re-filed under another identity.
abstract interface class SegmentCipher {
  /// Encrypts and authenticates [plain].
  Uint8List seal(Uint8List plain, {required String context});

  /// Verifies and decrypts [sealed]. Throws [CipherException] on a wrong key,
  /// a wrong [context] or any modification.
  Uint8List open(Uint8List sealed, {required String context});
}

/// A sealed segment failed authentication or could not be opened.
final class CipherException implements Exception {
  const CipherException(this.message);
  final String message;

  @override
  String toString() => 'CipherException: $message';
}

/// No encryption: segments are stored as gzip.
final class NoCipher implements SegmentCipher {
  const NoCipher();

  @override
  Uint8List seal(Uint8List plain, {required String context}) => plain;

  @override
  Uint8List open(Uint8List sealed, {required String context}) => sealed;
}
