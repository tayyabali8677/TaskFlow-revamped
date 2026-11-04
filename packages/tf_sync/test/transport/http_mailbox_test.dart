@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_sync/folder_mailbox.dart';
import 'package:tf_sync/http_mailbox.dart';
import 'package:tf_sync/testing.dart';

import '../support/builders.dart';
import 'mailbox_contract.dart';

final PairingKeys keys = PairingSecret.generate(random: Random(11)).derive();
final PairingKeys otherKeys =
    PairingSecret.generate(random: Random(12)).derive();

/// A server over a fresh in-memory hub.
Future<(HttpMailboxServer, InMemoryMailboxHub)> startServer({
  PairingKeys? k,
  int Function()? nowMs,
  int maxBodyBytes = 64 << 20,
}) async {
  final hub = InMemoryMailboxHub();
  final server = HttpMailboxServer(
    storeFor: hub.mailbox,
    keys: k ?? keys,
    address: InternetAddress.loopbackIPv4,
    nowMs: nowMs,
    maxBodyBytes: maxBodyBytes,
  );
  await server.start();
  addTearDown(server.stop);
  return (server, hub);
}

HttpMailbox client(HttpMailboxServer s, String dev,
    {PairingKeys? k, int Function()? nowMs}) {
  final c = HttpMailbox(
    base: s.uri,
    deviceId: dev,
    keys: k ?? keys,
    nowMs: nowMs,
    timeout: const Duration(seconds: 5),
  );
  addTearDown(c.close);
  return c;
}

/// A hand-built request, for forging, replaying and tampering.
Future<({int status, Uint8List body, HttpHeaders headers})> raw(
  HttpMailboxServer s,
  String method,
  String pathAndQuery, {
  String device = devA,
  int? ts,
  String? nonce,
  Uint8List? body,
  String? authOverride,
  PairingKeys? k,
  bool sign = true,
}) async {
  final wire = HttpWire(k ?? keys);
  final n = nonce ?? 'n${Random().nextInt(1 << 30)}';
  final t = ts ?? DateTime.now().millisecondsSinceEpoch;
  final sealed = wire.sealRequest(body ?? Uint8List(0), n);
  final http = HttpClient();
  try {
    final req = await http.openUrl(
      method,
      s.uri.replace(
          path: pathAndQuery.split('?').first,
          query:
              pathAndQuery.contains('?') ? pathAndQuery.split('?').last : null),
    );
    if (sign) {
      req.headers
        ..set(headerDevice, device)
        ..set(headerTs, '$t')
        ..set(headerNonce, n)
        ..set(
          headerAuth,
          authOverride ??
              wire.signRequest(
                method: method,
                pathAndQuery: pathAndQuery,
                ts: t,
                nonce: n,
                device: device,
                body: sealed,
              ),
        );
    }
    req.add(sealed);
    final res = await req.close();
    final bytes = await res.fold<BytesBuilder>(
        BytesBuilder(), (b, chunk) => b..add(chunk));
    return (
      status: res.statusCode,
      body: bytes.toBytes(),
      headers: res.headers
    );
  } finally {
    http.close(force: true);
  }
}

Segment _seg(String dev, int seq) => Segment(
      protocolVersion: syncProtocolVersion,
      schemaVersion: 1,
      deviceId: dev,
      seq: seq,
      kind: SegmentKind.delta,
      createdWallMs: 1,
      rows: [
        row(
            id: 'r$seq',
            values: {'title': 'secret title'},
            at: hlc(seq + 1, dev: dev)),
      ],
    );

PeerMeta _meta(String dev, {int head = 0}) => PeerMeta(
      deviceId: dev,
      label: 'my-private-label',
      platform: 'test',
      schemaVersion: 1,
      protocolVersion: syncProtocolVersion,
      gcEpoch: 0,
      headSeq: head,
      acked: const {},
      publishedWallMs: 10,
    );

void main() {
  runMailboxContract('HttpMailbox', () async {
    final (server, _) = await startServer();
    return (a: client(server, devA), b: client(server, devB));
  });

  group('authentication', () {
    test('a client with the wrong pairing code is refused', () async {
      final (server, _) = await startServer();
      final stranger = client(server, devA, k: otherKeys);
      await expectLater(
        stranger.listPeers(),
        throwsA(isA<MailboxException>()
            .having((e) => e.message, 'message', contains('401'))),
      );
      expect(server.rejectedRequests, 1);
    });

    test('a wrong-key client cannot write either', () async {
      final (server, hub) = await startServer();
      final stranger = client(server, devA, k: otherKeys);
      final enc = const SegmentCodec().encode(_seg(devA, 1));
      await expectLater(stranger.putOwnSegment(enc.ref, enc.bytes),
          throwsA(isA<MailboxException>()));
      expect(hub.allRefs(), isEmpty);
    });

    test('requests without credentials get 401 and no data', () async {
      final (server, hub) = await startServer();
      await hub.mailbox(devA).putOwnMeta(_meta(devA));
      final r = await raw(server, 'GET', '/v1/peers', sign: false);
      expect(r.status, 401);
      expect(latin1.decode(r.body), isNot(contains('my-private-label')));
    });

    test('a replayed request is refused', () async {
      final (server, hub) = await startServer();
      await hub.mailbox(devA).putOwnMeta(_meta(devA));
      final first = await raw(server, 'GET', '/v1/peers', nonce: 'fixed-nonce');
      final again = await raw(server, 'GET', '/v1/peers', nonce: 'fixed-nonce');
      expect(first.status, 200);
      expect(again.status, 401);
    });

    test('a request outside the two minute window is refused', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final (server, _) = await startServer(nowMs: () => now);
      for (final skew in [-(replayWindowMs + 1000), replayWindowMs + 1000]) {
        final r = await raw(server, 'GET', '/v1/peers', ts: now + skew);
        expect(r.status, 401, reason: 'skew $skew');
      }
      final ok = await raw(server, 'GET', '/v1/peers', ts: now - 60000);
      expect(ok.status, 200);
    });

    test('a signature does not carry over to another path, method or body',
        () async {
      final (server, _) = await startServer();
      final wire = HttpWire(keys);
      final ts = DateTime.now().millisecondsSinceEpoch;
      final auth = wire.signRequest(
        method: 'GET',
        pathAndQuery: '/v1/peers',
        ts: ts,
        nonce: 'abc',
        device: devA,
        body: const [],
      );
      final other = await raw(server, 'GET', '/v1/segments/$devB',
          ts: ts, nonce: 'abc', authOverride: auth);
      expect(other.status, 401);
      final meth = await raw(server, 'DELETE', '/v1/peers',
          ts: ts, nonce: 'abd', authOverride: auth);
      expect(meth.status, 401);
    });

    test('the pairing code gates a body that was altered in flight', () async {
      final (server, _) = await startServer();
      final enc = const SegmentCodec().encode(_seg(devA, 1));
      final wire = HttpWire(keys);
      final ts = DateTime.now().millisecondsSinceEpoch;
      final path = '/v1/segment/$devA/1/${enc.ref.sha256}';
      final sealed = wire.sealRequest(enc.bytes, 'nn1');
      final auth = wire.signRequest(
        method: 'PUT',
        pathAndQuery: path,
        ts: ts,
        nonce: 'nn1',
        device: devA,
        body: sealed,
      );
      // Same signature, different body.
      final r = await raw(server, 'PUT', path,
          ts: ts, nonce: 'nn1', body: Uint8List(40), authOverride: auth);
      expect(r.status, 401);
    });

    test('a server that cannot sign its answer is not believed', () async {
      final fake = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => fake.close(force: true));
      fake.listen((req) async {
        await req.drain<void>();
        req.response
          ..statusCode = 200
          ..write('[]');
        await req.response.close();
      });
      final c = HttpMailbox(
        base: Uri.parse('http://127.0.0.1:${fake.port}'),
        deviceId: devA,
        keys: keys,
        timeout: const Duration(seconds: 5),
      );
      addTearDown(c.close);
      await expectLater(c.listPeers(), throwsA(isA<MailboxException>()));
    });

    test('a server holding another pairing code is not believed', () async {
      final (server, hub) = await startServer(k: otherKeys);
      await hub.mailbox(devB).putOwnMeta(_meta(devB));
      final c = client(server, devA); // right url, wrong keys
      await expectLater(c.listPeers(), throwsA(isA<MailboxException>()));
    });
  });

  group('confidentiality and ownership', () {
    test('bodies on the wire carry neither labels nor segment text', () async {
      final (server, hub) = await startServer();
      final a = client(server, devA);
      final enc = const SegmentCodec().encode(_seg(devA, 1));
      await a.putOwnMeta(_meta(devA, head: 1));
      await a.putOwnSegment(enc.ref, enc.bytes);
      final peers = await raw(server, 'GET', '/v1/peers');
      expect(peers.status, 200);
      expect(latin1.decode(peers.body), isNot(contains('my-private-label')));
      expect(latin1.decode(peers.body), isNot(contains('deviceId')));
      // The server's own store holds the opened data.
      expect((await hub.mailbox(devB).listPeers()).single.label,
          'my-private-label');
    });

    test('a device cannot write another device\'s log or meta over the wire',
        () async {
      final (server, hub) = await startServer();
      final enc = const SegmentCodec().encode(_seg(devB, 1));
      final r = await raw(
          server, 'PUT', '/v1/segment/$devB/1/${enc.ref.sha256}',
          device: devA, body: enc.bytes);
      expect(r.status, 403);
      expect(hub.allRefs(), isEmpty);
      final del = await raw(server, 'DELETE', '/v1/segments/$devB?before=9',
          device: devA);
      expect(del.status, 403);
      final meta = await raw(server, 'PUT', '/v1/meta',
          device: devA,
          body: Uint8List.fromList(utf8.encode(_meta(devB).toCanonicalJson())));
      expect(meta.status, 403);
    });

    test('a segment whose bytes do not match its name is refused', () async {
      final (server, hub) = await startServer();
      final enc = const SegmentCodec().encode(_seg(devA, 1));
      final r = await raw(
          server, 'PUT', '/v1/segment/$devA/1/${enc.ref.sha256}',
          body: Uint8List.fromList([...enc.bytes, 1]));
      expect(r.status, 400);
      expect(hub.allRefs(), isEmpty);
    });

    test('an oversized body is refused with 413', () async {
      final (server, _) = await startServer(maxBodyBytes: 1000);
      final enc = const SegmentCodec().encode(_seg(devA, 1));
      // On Windows the server may reset the connection before the client has
      // read the 413 (it refuses without draining the body); a reset is also
      // a refusal.
      try {
        final r = await raw(
            server, 'PUT', '/v1/segment/$devA/1/${enc.ref.sha256}',
            body: Uint8List(5000));
        expect(r.status, 413);
      } on HttpException {
        // refused by closing the connection
      } on SocketException {
        // same
      }
    });

    test('unknown routes and malformed parameters are 404 / 400', () async {
      final (server, _) = await startServer();
      expect((await raw(server, 'GET', '/v1/nope')).status, 404);
      expect((await raw(server, 'GET', '/v2/peers')).status, 404);
      expect(
          (await raw(server, 'GET', '/v1/segments/$devB?after=x')).status, 400);
      expect((await raw(server, 'GET', '/v1/segment/$devB/1/zz')).status, 400);
    });
  });

  group('availability', () {
    test('an unreachable server is a MailboxException, not a crash', () async {
      final tmp = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = tmp.port;
      await tmp.close();
      final c = HttpMailbox(
        base: Uri.parse('http://127.0.0.1:$port'),
        deviceId: devA,
        keys: keys,
        timeout: const Duration(seconds: 2),
      );
      addTearDown(c.close);
      await expectLater(c.listPeers(), throwsA(isA<MailboxException>()));
    });

    test('a server restarted on the same folder resumes where it stopped',
        () async {
      final dir = Directory.systemTemp.createTempSync('tf_http_restart_');
      addTearDown(() => dir.deleteSync(recursive: true));
      Future<HttpMailboxServer> boot(int port) async {
        final s = HttpMailboxServer(
          storeFor: (id) => FolderMailbox(root: dir, deviceId: id),
          keys: keys,
          address: InternetAddress.loopbackIPv4,
          port: port,
        );
        await s.start();
        return s;
      }

      var server = await boot(0);
      final port = server.port;
      final a = HttpMailbox(
          base: server.uri,
          deviceId: devA,
          keys: keys,
          timeout: const Duration(seconds: 2));
      final b = HttpMailbox(
          base: server.uri,
          deviceId: devB,
          keys: keys,
          timeout: const Duration(seconds: 2));
      addTearDown(a.close);
      addTearDown(b.close);

      const codec = SegmentCodec();
      final one = codec.encode(_seg(devA, 1));
      final two = codec.encode(_seg(devA, 2));
      await a.putOwnSegment(one.ref, one.bytes);

      await server.stop();
      await expectLater(a.putOwnSegment(two.ref, two.bytes),
          throwsA(isA<MailboxException>()));
      await expectLater(b.listSegments(devA), throwsA(isA<MailboxException>()));

      server = await boot(port);
      addTearDown(server.stop);
      expect((await b.listSegments(devA)).map((r) => r.seq), [1]);
      await a.putOwnSegment(two.ref, two.bytes); // the retry
      expect((await b.listSegments(devA)).map((r) => r.seq), [1, 2]);
      expect(await b.getSegment(two.ref), two.bytes);
    });
  });

  group('gossip through a hub', () {
    test('A <-> B <-> C with no A-C link converge', () async {
      final w = SimWorld(
        const SimConfig(
          deviceCount: 3,
          driver: DirectSyncDriver.new,
          resolvesDuplicates: true,
          maxClockOffsetMs: 0,
          maxDriftPpm: 0,
        ),
        seed: 1,
      );
      // B hosts; A and C each have a link to B only.
      final (server, hub) = await startServer();
      final ids = [for (final d in w.devices) d.id];
      final mailboxes = <Mailbox>[
        client(server, ids[0]),
        hub.mailbox(ids[1]), // B's own engine reads its own store directly
        client(server, ids[2]),
      ];
      final engines = [
        for (var i = 0; i < 3; i++)
          SyncEngine(
            config: EngineConfig(
              deviceId: ids[i],
              schemaVersion: 1,
              resolvers: simResolvers(),
            ),
            store: w.devices[i].store,
            mailbox: mailboxes[i],
            wallMs: w.devices[i].wall.now,
          ),
      ];

      await w.devices[0]
          .exec(const CreateOp(0, 'areas', 'a1', {'name': 'from A'}));
      await w.devices[2]
          .exec(const CreateOp(2, 'areas', 'c1', {'name': 'from C'}));
      for (var round = 0; round < 3; round++) {
        w.time.advance(1000);
        for (final e in engines) {
          final r = await e.sync();
          expect(r.errors, isEmpty);
        }
      }
      expect(await checkConvergence(w), isEmpty);
      expect(await w.devices[2].store.read('areas', 'a1'), isNotNull);
      expect(await w.devices[0].store.read('areas', 'c1'), isNotNull);
    });
  });
}
