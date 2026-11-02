/// The authenticated, sealed envelope of the HTTP mailbox. Pure Dart: the
/// server and the client both build on it, and the tests use it to forge
/// requests.
///
/// Every request carries `x-tf-device`, `x-tf-ts` (ms), `x-tf-nonce` and
/// `x-tf-auth`, an HMAC-SHA256 under the pairing auth key over
/// `method \n path+query \n ts \n nonce \n device \n sha256(body)`. The server
/// rejects a timestamp outside a two minute window and any nonce it has seen
/// inside it, so a captured request cannot be replayed. Every non-empty body
/// in either direction is sealed with AES-GCM (context bound to the request
/// nonce and direction), and a 200 response carries `x-tf-resp`, an HMAC over
/// the request nonce, the status and the body, so a man in the middle can
/// neither read nor forge anything without the pairing code.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import '../codec/aead_cipher.dart';
import 'pairing.dart';

const String headerDevice = 'x-tf-device';
const String headerTs = 'x-tf-ts';
const String headerNonce = 'x-tf-nonce';
const String headerAuth = 'x-tf-auth';
const String headerResp = 'x-tf-resp';

/// How far a request timestamp may be from the server's clock.
const int replayWindowMs = 2 * 60 * 1000;

/// Signs, verifies, seals and opens for one pairing.
final class HttpWire {
  HttpWire(PairingKeys keys, {AesGcmCipher? cipher})
      : _auth = Uint8List.fromList(keys.authKey),
        _cipher = cipher ?? AesGcmCipher.fromPairing(keys);

  final Uint8List _auth;
  final AesGcmCipher _cipher;

  static String sha256Hex(List<int> bytes) =>
      crypto.sha256.convert(bytes).toString();

  String _mac(String message) => crypto.Hmac(crypto.sha256, _auth)
      .convert(utf8.encode(message))
      .toString();

  /// The `x-tf-auth` value for a request whose body (already sealed, as sent)
  /// is [body].
  String signRequest({
    required String method,
    required String pathAndQuery,
    required int ts,
    required String nonce,
    required String device,
    required List<int> body,
  }) =>
      _mac(
        '$method\n$pathAndQuery\n$ts\n$nonce\n$device\n${sha256Hex(body)}',
      );

  bool verifyRequest({
    required String method,
    required String pathAndQuery,
    required int ts,
    required String nonce,
    required String device,
    required List<int> body,
    required String? auth,
  }) {
    if (auth == null) return false;
    final want = signRequest(
      method: method,
      pathAndQuery: pathAndQuery,
      ts: ts,
      nonce: nonce,
      device: device,
      body: body,
    );
    return constantTimeEquals(want, auth);
  }

  String signResponse({
    required String nonce,
    required int status,
    required List<int> body,
  }) =>
      _mac('RESP\n$nonce\n$status\n${sha256Hex(body)}');

  bool verifyResponse({
    required String nonce,
    required int status,
    required List<int> body,
    required String? mac,
  }) =>
      mac != null &&
      constantTimeEquals(
        signResponse(nonce: nonce, status: status, body: body),
        mac,
      );

  Uint8List sealRequest(Uint8List plain, String nonce) =>
      plain.isEmpty ? plain : _cipher.seal(plain, context: 'http/req/$nonce');

  Uint8List openRequest(Uint8List sealed, String nonce) => sealed.isEmpty
      ? sealed
      : _cipher.open(sealed, context: 'http/req/$nonce');

  Uint8List sealResponse(Uint8List plain, String nonce) =>
      plain.isEmpty ? plain : _cipher.seal(plain, context: 'http/res/$nonce');

  Uint8List openResponse(Uint8List sealed, String nonce) => sealed.isEmpty
      ? sealed
      : _cipher.open(sealed, context: 'http/res/$nonce');
}

/// String comparison whose time does not depend on where they differ.
bool constantTimeEquals(String a, String b) {
  var diff = a.length ^ b.length;
  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}
