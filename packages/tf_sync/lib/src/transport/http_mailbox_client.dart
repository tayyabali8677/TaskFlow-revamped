/// The LAN mailbox client: a [Mailbox] whose store is another device's
/// [HttpMailboxServer]. Every failure that can mean "not now" (refused,
/// timed out, 5xx, a server that cannot prove it holds the pairing code)
/// surfaces as a [MailboxException], so the engine records it and carries on.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../codec/segment.dart';
import '../core/peer_meta.dart';
import 'http_wire.dart';
import 'mailbox.dart';
import 'pairing.dart';

final class HttpMailbox implements Mailbox {
  HttpMailbox({
    required this.base,
    required String deviceId,
    required PairingKeys keys,
    this.timeout = const Duration(seconds: 10),
    int Function()? nowMs,
    HttpClient? httpClient,
  })  : ownDeviceId = deviceId,
        _wire = HttpWire(keys),
        _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
        _http = httpClient ?? HttpClient() {
    if (!isSafeDeviceId(deviceId)) {
      throw ArgumentError.value(deviceId, 'deviceId', 'is not a safe id');
    }
    _http.connectionTimeout = timeout;
  }

  /// `http://host:port` of the server.
  final Uri base;
  final Duration timeout;

  @override
  final String ownDeviceId;

  final HttpWire _wire;
  final int Function() _nowMs;
  final HttpClient _http;
  static final Random _random = Random.secure();

  void close() => _http.close(force: true);

  @override
  Future<List<PeerMeta>> listPeers() async {
    final body = await _call('GET', '/v1/peers');
    final list = _decode(body);
    if (list is! List<Object?>) throw const MailboxException('Bad peers reply');
    try {
      return [for (final m in list) PeerMeta.fromJson(m)]
        ..sort((a, b) => a.deviceId.compareTo(b.deviceId));
    } on FormatException {
      throw const MailboxException('Bad peers reply');
    }
  }

  @override
  Future<void> putOwnMeta(PeerMeta meta) async {
    if (meta.deviceId != ownDeviceId) {
      throw ArgumentError.value(meta.deviceId, 'meta', 'is not this device');
    }
    await _call(
      'PUT',
      '/v1/meta',
      body: Uint8List.fromList(utf8.encode(meta.toCanonicalJson())),
    );
  }

  @override
  Future<List<SegmentRef>> listSegments(
    String peerId, {
    int afterSeq = 0,
  }) async {
    if (!isSafeDeviceId(peerId)) return [];
    final body = await _call('GET', '/v1/segments/$peerId?after=$afterSeq');
    final list = _decode(body);
    if (list is! List<Object?>) {
      throw const MailboxException('Bad segments reply');
    }
    try {
      return [
        for (final e in list)
          SegmentRef(
            deviceId: peerId,
            seq: (e! as List<Object?>)[0]! as int,
            sha256: (e as List<Object?>)[1]! as String,
          ),
      ];
    } on Object {
      throw const MailboxException('Bad segments reply');
    }
  }

  @override
  Future<Uint8List> getSegment(SegmentRef ref) => _call(
        'GET',
        '/v1/segment/${ref.deviceId}/${ref.seq}/${ref.sha256}',
      );

  @override
  Future<void> putOwnSegment(SegmentRef ref, Uint8List bytes) async {
    if (ref.deviceId != ownDeviceId) {
      throw ArgumentError.value(ref, 'ref', 'is not this device\'s segment');
    }
    await _call(
      'PUT',
      '/v1/segment/${ref.deviceId}/${ref.seq}/${ref.sha256}',
      body: bytes,
    );
  }

  @override
  Future<void> deleteOwnSegmentsBefore(int seq) async {
    await _call('DELETE', '/v1/segments/$ownDeviceId?before=$seq');
  }

  // ---------------------------------------------------------------------------

  Object? _decode(Uint8List body) {
    try {
      return jsonDecode(utf8.decode(body));
    } on FormatException {
      throw const MailboxException('Bad reply');
    }
  }

  Future<Uint8List> _call(
    String method,
    String pathAndQuery, {
    Uint8List? body,
  }) async {
    final nonce = [
      for (var i = 0; i < 12; i++)
        _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    final ts = _nowMs();
    final sealed = _wire.sealRequest(body ?? Uint8List(0), nonce);
    final auth = _wire.signRequest(
      method: method,
      pathAndQuery: pathAndQuery,
      ts: ts,
      nonce: nonce,
      device: ownDeviceId,
      body: sealed,
    );
    try {
      return await _send(
        method,
        pathAndQuery,
        nonce: nonce,
        ts: ts,
        auth: auth,
        sealed: sealed,
      ).timeout(timeout);
    } on TimeoutException {
      throw MailboxException('$method $pathAndQuery timed out');
    } on SocketException catch (e) {
      throw MailboxException('Cannot reach $base: ${e.message}');
    } on HttpException catch (e) {
      throw MailboxException('HTTP error: ${e.message}');
    } on TlsException catch (e) {
      throw MailboxException('Connection error: ${e.message}');
    }
  }

  Future<Uint8List> _send(
    String method,
    String pathAndQuery, {
    required String nonce,
    required int ts,
    required String auth,
    required Uint8List sealed,
  }) async {
    final q = pathAndQuery.indexOf('?');
    final uri = base.replace(
      path: q < 0 ? pathAndQuery : pathAndQuery.substring(0, q),
      query: q < 0 ? null : pathAndQuery.substring(q + 1),
    );
    final req = await _http.openUrl(method, uri);
    req.headers
      ..set(headerDevice, ownDeviceId)
      ..set(headerTs, '$ts')
      ..set(headerNonce, nonce)
      ..set(headerAuth, auth);
    req.contentLength = sealed.length;
    req.add(sealed);
    final res = await req.close();
    final out = BytesBuilder(copy: false);
    await for (final chunk in res) {
      out.add(chunk);
    }
    final bytes = out.takeBytes();
    final status = res.statusCode;
    if (status == HttpStatus.unauthorized) {
      throw const MailboxException(
        'Not authorized (401): wrong pairing code or clocks differ by '
        'more than two minutes',
      );
    }
    if (status != HttpStatus.ok) {
      throw MailboxException('Server answered $status');
    }
    if (!_wire.verifyResponse(
      nonce: nonce,
      status: status,
      body: bytes,
      mac: res.headers.value(headerResp),
    )) {
      throw const MailboxException('Reply is not from a paired device');
    }
    try {
      return _wire.openResponse(bytes, nonce);
    } on Object {
      throw const MailboxException('Reply could not be opened');
    }
  }
}
