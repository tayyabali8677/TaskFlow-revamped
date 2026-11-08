/// The LAN mailbox server: a plain `dart:io` [HttpServer] in front of any
/// store of mailboxes.
///
/// The store is a function from a device id to a [Mailbox] writing as that
/// device (an `InMemoryMailboxHub` for tests, a `FolderMailbox` for a server
/// that survives restarts). The server serves every log it holds, so a device
/// that is reachable from two others relays between them. Every request must
/// pass the pairing HMAC (see `http_wire.dart`); a paired device can only
/// write under its own id.
///
/// Routes (all authenticated, bodies sealed):
///   GET    /v1/peers                         -> JSON list of meta documents
///   PUT    /v1/meta                          -> own meta
///   GET    /v1/segments/{dev}?after=N        -> JSON [[seq, sha256], ...]
///   GET    /v1/segment/{dev}/{seq}/{sha}     -> segment bytes
///   PUT    /v1/segment/{dev}/{seq}/{sha}     -> own segment
///   DELETE /v1/segments/{dev}?before=N       -> own log compaction
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../codec/segment.dart';
import '../core/peer_meta.dart';
import 'http_wire.dart';
import 'mailbox.dart';
import 'pairing.dart';

final class HttpMailboxServer {
  HttpMailboxServer({
    required this.storeFor,
    required PairingKeys keys,
    InternetAddress? address,
    this.port = 0,
    this.maxBodyBytes = 64 << 20,
    this.readTimeout = const Duration(seconds: 30),
    int Function()? nowMs,
  })  : _wire = HttpWire(keys),
        _address = address ?? InternetAddress.anyIPv4,
        _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  /// The mailbox that writes as (and reads for) a device.
  final Mailbox Function(String deviceId) storeFor;

  /// 0 picks a free port; read [port] after [start].
  int port;
  final int maxBodyBytes;

  /// How long a request body may go without a new chunk before the
  /// connection is dropped. Without it a peer that stops sending holds the
  /// socket and the buffered bytes for ever (the body is read before the
  /// signature can be checked, so this runs before authentication).
  final Duration readTimeout;

  final HttpWire _wire;
  final InternetAddress _address;
  final int Function() _nowMs;
  HttpServer? _server;
  final Map<String, int> _seen = {};

  /// Requests turned away at the door (bad credentials, replay, stale clock).
  int rejectedRequests = 0;

  Uri get uri => Uri(scheme: 'http', host: _address.address, port: port);

  Future<void> start() async {
    final s = await HttpServer.bind(_address, port, shared: false);
    port = s.port;
    _server = s;
    s.listen(
      (req) => unawaited(_handle(req)),
      onError: (Object _) {},
    );
  }

  Future<void> stop() async {
    final s = _server;
    _server = null;
    await s?.close(force: true);
  }

  // ---------------------------------------------------------------------------

  Future<void> _handle(HttpRequest req) async {
    try {
      await _serve(req);
    } on Object {
      try {
        req.response.statusCode = HttpStatus.internalServerError;
        await req.response.close();
      } on Object {
        // The peer is gone.
      }
    }
  }

  Future<void> _serve(HttpRequest req) async {
    final h = req.headers;
    final device = h.value(headerDevice);
    final nonce = h.value(headerNonce);
    final ts = int.tryParse(h.value(headerTs) ?? '');
    final auth = h.value(headerAuth);
    if (device == null ||
        nonce == null ||
        ts == null ||
        auth == null ||
        nonce.length > 64 ||
        !isSafeDeviceId(device) ||
        (ts - _nowMs()).abs() > replayWindowMs) {
      return _reject(req);
    }
    if (req.contentLength > maxBodyBytes) {
      return _plain(req, HttpStatus.requestEntityTooLarge);
    }
    final Uint8List? body;
    try {
      body = await _readCapped(req);
    } on TimeoutException {
      rejectedRequests++;
      req.response.detachSocket().then((s) => s.destroy(), onError: (_) {});
      return;
    }
    if (body == null) return _plain(req, HttpStatus.requestEntityTooLarge);

    final pathAndQuery =
        req.uri.hasQuery ? '${req.uri.path}?${req.uri.query}' : req.uri.path;
    final ok = _wire.verifyRequest(
      method: req.method,
      pathAndQuery: pathAndQuery,
      ts: ts,
      nonce: nonce,
      device: device,
      body: body,
      auth: auth,
    );
    if (!ok) return _reject(req);
    // Remember only authenticated nonces, so strangers cannot fill the cache.
    _forgetOld();
    if (_seen.containsKey(nonce)) return _reject(req);
    _seen[nonce] = ts;

    final Uint8List plain;
    try {
      plain = _wire.openRequest(body, nonce);
    } on Object {
      return _reject(req);
    }

    try {
      final (status, out) = await _route(req, device, plain);
      await _reply(req, nonce, status, out);
    } on MailboxException {
      await _reply(req, nonce, HttpStatus.serviceUnavailable, Uint8List(0));
    } on ArgumentError {
      await _reply(req, nonce, HttpStatus.badRequest, Uint8List(0));
    } on FormatException {
      await _reply(req, nonce, HttpStatus.badRequest, Uint8List(0));
    }
  }

  Future<(int, Uint8List)> _route(
    HttpRequest req,
    String device,
    Uint8List body,
  ) async {
    final segs = req.uri.pathSegments;
    final store = storeFor(device);
    const ok = HttpStatus.ok;
    if (segs.isEmpty || segs.first != 'v1') return (HttpStatus.notFound, _none);

    // GET /v1/peers
    if (req.method == 'GET' && segs.length == 2 && segs[1] == 'peers') {
      final peers = await store.listPeers();
      return (ok, _json([for (final m in peers) m.toJson()]));
    }
    // PUT /v1/meta
    if (req.method == 'PUT' && segs.length == 2 && segs[1] == 'meta') {
      final meta = PeerMeta.fromJson(jsonDecode(utf8.decode(body)));
      if (meta.deviceId != device) return (HttpStatus.forbidden, _none);
      await store.putOwnMeta(meta);
      return (ok, _none);
    }
    // /v1/segments/{dev}
    if (segs.length == 3 && segs[1] == 'segments') {
      final peer = segs[2];
      if (!isSafeDeviceId(peer)) return (HttpStatus.badRequest, _none);
      if (req.method == 'GET') {
        final after = _intParam(req, 'after') ?? 0;
        final refs = await store.listSegments(peer, afterSeq: after);
        return (
          ok,
          _json([
            for (final r in refs) [r.seq, r.sha256]
          ])
        );
      }
      if (req.method == 'DELETE') {
        if (peer != device) return (HttpStatus.forbidden, _none);
        final before = _intParam(req, 'before');
        if (before == null) return (HttpStatus.badRequest, _none);
        await store.deleteOwnSegmentsBefore(before);
        return (ok, _none);
      }
    }
    // /v1/segment/{dev}/{seq}/{sha}
    if (segs.length == 5 && segs[1] == 'segment') {
      final seq = int.tryParse(segs[3]);
      if (!isSafeDeviceId(segs[2]) || seq == null || seq < 1) {
        return (HttpStatus.badRequest, _none);
      }
      final SegmentRef ref;
      try {
        ref = SegmentRef(deviceId: segs[2], seq: seq, sha256: segs[4]);
      } on ArgumentError {
        return (HttpStatus.badRequest, _none);
      }
      if (req.method == 'GET') {
        try {
          return (ok, await store.getSegment(ref));
        } on MailboxException {
          return (HttpStatus.notFound, _none);
        }
      }
      if (req.method == 'PUT') {
        if (ref.deviceId != device) return (HttpStatus.forbidden, _none);
        if (HttpWire.sha256Hex(body) != ref.sha256) {
          return (HttpStatus.badRequest, _none);
        }
        await store.putOwnSegment(ref, body);
        return (ok, _none);
      }
    }
    return (HttpStatus.notFound, _none);
  }

  static final Uint8List _none = Uint8List(0);

  static Uint8List _json(Object value) =>
      Uint8List.fromList(utf8.encode(jsonEncode(value)));

  static int? _intParam(HttpRequest req, String name) {
    final v = req.uri.queryParameters[name];
    if (v == null) return null;
    final n = int.tryParse(v);
    if (n == null || n < 0) throw ArgumentError.value(v, name);
    return n;
  }

  Future<Uint8List?> _readCapped(HttpRequest req) async {
    final out = BytesBuilder(copy: false);
    await for (final chunk in req.timeout(readTimeout)) {
      out.add(chunk);
      if (out.length > maxBodyBytes) return null;
    }
    return out.takeBytes();
  }

  void _forgetOld() {
    final floor = _nowMs() - replayWindowMs;
    _seen.removeWhere((_, ts) => ts < floor);
  }

  Future<void> _reject(HttpRequest req) async {
    rejectedRequests++;
    await _plain(req, HttpStatus.unauthorized);
  }

  Future<void> _plain(HttpRequest req, int status) async {
    // Drain what the peer is still sending so the socket closes cleanly.
    req.response.statusCode = status;
    await req.response.close();
  }

  Future<void> _reply(
    HttpRequest req,
    String nonce,
    int status,
    Uint8List plain,
  ) async {
    final sealed = status == HttpStatus.ok
        ? _wire.sealResponse(plain, nonce)
        : Uint8List(0);
    final res = req.response
      ..statusCode = status
      ..headers.set(
        headerResp,
        _wire.signResponse(nonce: nonce, status: status, body: sealed),
      )
      ..contentLength = sealed.length;
    res.add(sealed);
    await res.close();
  }
}
