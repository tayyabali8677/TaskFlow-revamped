/// How a device reaches the others: a shared folder, or the local network.
///
/// Both give the sync engine one [Mailbox] to read and write. The folder
/// transport is a plain `FolderMailbox` on the chosen folder. The network
/// transport keeps a private store on this device ("hub"), serves it over an
/// authenticated HTTP server to paired devices, and before and after each sync
/// exchanges missing segments with the devices it finds (pull their logs into
/// the hub, push this device's own log to them). The engine then only ever
/// touches the hub, so it cannot tell the two apart.
///
/// Everything on disk and on the wire is sealed with keys derived from the
/// pairing code (AES-256-GCM); the network also authenticates every request
/// with an HMAC.
///
/// The platform pieces (UDP socket, local address list) are injectable so tests
/// run without a real network; the HTTP server and clients run on loopback.
library;

import 'dart:async';
import 'dart:io';

import 'package:tf_sync/folder_mailbox.dart';
import 'package:tf_sync/http_mailbox.dart';
import 'package:tf_sync/lan_discovery.dart';
import 'package:tf_sync/tf_sync.dart';

import 'sync_settings.dart';

/// A paired device heard on the network.
final class NearbyDevice {
  const NearbyDevice({
    required this.deviceId,
    required this.host,
    required this.port,
  });

  final String deviceId;
  final String host;
  final int port;

  String get address => '$host:$port';
}

/// Everything needed to open a transport.
final class SyncTransportRequest {
  const SyncTransportRequest({
    required this.kind,
    required this.secret,
    required this.deviceId,
    required this.hubDirectory,
    this.folderPath,
    this.manualPeers = const [],
  });

  final SyncTransportKind kind;
  final PairingSecret secret;

  /// This device's sync id (16 hex characters).
  final String deviceId;
  final String? folderPath;

  /// `host:port` strings typed in by the user.
  final List<String> manualPeers;

  /// Private folder on this device for the network transport's store.
  final Directory hubDirectory;
}

/// An opened transport.
abstract interface class SyncTransport {
  /// The mailbox the engine reads and writes.
  Mailbox get mailbox;

  /// Seals segments. Same key as the mailbox's meta documents.
  SegmentCodec get codec;

  /// Brings other devices' news into [mailbox]. Never throws: a device that
  /// cannot be reached is skipped and the engine copes with what it has.
  Future<void> beforeSync();

  /// Hands this device's newly published data to the others.
  Future<void> afterSync();

  /// Devices heard on the network right now (empty for a folder).
  List<NearbyDevice> get nearby;

  /// `host:port` addresses this device can be reached at (empty for a folder).
  List<String> get addresses;

  /// Devices that failed during the last exchange, by address (for the status
  /// line; empty when all answered).
  List<String> get unreachable;

  Future<void> close();
}

/// Opens transports. Replaced in tests.
abstract interface class SyncTransportFactory {
  Future<SyncTransport> open(SyncTransportRequest request);
}

/// Opens the real transports.
final class PlatformSyncTransportFactory implements SyncTransportFactory {
  const PlatformSyncTransportFactory();

  @override
  Future<SyncTransport> open(SyncTransportRequest request) async =>
      switch (request.kind) {
        SyncTransportKind.folder => FolderSyncTransport(request),
        SyncTransportKind.lan => LanSyncTransport.start(request),
      };
}

/// A shared folder as the mailbox.
final class FolderSyncTransport implements SyncTransport {
  FolderSyncTransport(SyncTransportRequest r)
      : mailbox = FolderMailbox(
          root: Directory(r.folderPath!)..createSync(recursive: true),
          deviceId: r.deviceId,
          metaCipher: AesGcmCipher.fromPairing(r.secret.derive()),
        ),
        codec = SegmentCodec(
          cipher: AesGcmCipher.fromPairing(r.secret.derive()),
        );

  @override
  final Mailbox mailbox;

  @override
  final SegmentCodec codec;

  @override
  Future<void> beforeSync() async {}

  @override
  Future<void> afterSync() async {}

  @override
  List<NearbyDevice> get nearby => const [];

  @override
  List<String> get addresses => const [];

  @override
  List<String> get unreachable => const [];

  @override
  Future<void> close() async {}
}

/// Opens the UDP channel for discovery; null when the platform refuses (then
/// only typed-in addresses work).
typedef DiscoveryChannelOpener = Future<DatagramChannel?> Function();

/// Lists this device's IPv4 addresses.
typedef LocalAddressLister = Future<List<String>> Function();

Future<DatagramChannel?> _openUdp() async {
  try {
    return await UdpChannel.bind();
  } on SocketException {
    return null;
  }
}

Future<List<String>> _listAddresses() async {
  try {
    final all = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    return [
      for (final i in all)
        for (final a in i.addresses) a.address,
    ];
  } on Object {
    return const [];
  }
}

/// The local network as the mailbox. See the library comment.
final class LanSyncTransport implements SyncTransport {
  LanSyncTransport._({
    required this.mailbox,
    required this.codec,
    required this.request,
    required this.keys,
    required this.server,
    required this.discovery,
    required List<String> hosts,
    required this.nowMs,
  }) : _hosts = hosts;

  /// Starts serving and announcing. If [port] is taken (another TaskFlow on
  /// the same computer) the server takes a free one; the beacon carries it.
  static Future<LanSyncTransport> start(
    SyncTransportRequest request, {
    int port = defaultServicePort,
    InternetAddress? bindAddress,
    DiscoveryChannelOpener? openChannel,
    LocalAddressLister? listAddresses,
    int Function()? nowMs,
  }) async {
    final keys = request.secret.derive();
    final hub = request.hubDirectory..createSync(recursive: true);
    FolderMailbox storeFor(String id) => FolderMailbox(
          root: hub,
          deviceId: id,
          metaCipher: AesGcmCipher.fromPairing(keys),
        );
    final now = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

    Future<HttpMailboxServer> boot(int p) async {
      final s = HttpMailboxServer(
        storeFor: storeFor,
        keys: keys,
        address: bindAddress,
        port: p,
        nowMs: now,
      );
      await s.start();
      return s;
    }

    HttpMailboxServer server;
    try {
      server = await boot(port);
    } on SocketException {
      server = await boot(0);
    }

    LanDiscovery? discovery;
    final channel = await (openChannel ?? _openUdp)();
    if (channel != null) {
      discovery = LanDiscovery(
        deviceId: request.deviceId,
        servicePort: server.port,
        keys: keys,
        channel: channel,
        nowMs: now,
      )..listen();
    }
    final hosts = await (listAddresses ?? _listAddresses)();
    return LanSyncTransport._(
      mailbox: storeFor(request.deviceId),
      codec: SegmentCodec(cipher: AesGcmCipher.fromPairing(keys)),
      request: request,
      keys: keys,
      server: server,
      discovery: discovery,
      hosts: hosts,
      nowMs: now,
    );
  }

  final SyncTransportRequest request;
  final PairingKeys keys;
  final HttpMailboxServer server;
  final LanDiscovery? discovery;
  final int Function() nowMs;
  final List<String> _hosts;
  final List<String> _unreachable = [];

  @override
  final Mailbox mailbox;

  @override
  final SegmentCodec codec;

  FolderMailbox _storeFor(String id) => FolderMailbox(
        root: request.hubDirectory,
        deviceId: id,
        metaCipher: AesGcmCipher.fromPairing(keys),
      );

  @override
  List<NearbyDevice> get nearby => [
        for (final p in discovery?.fresh() ?? const <DiscoveredPeer>[])
          NearbyDevice(deviceId: p.deviceId, host: p.host, port: p.port),
      ];

  @override
  List<String> get addresses => [for (final h in _hosts) '$h:${server.port}'];

  @override
  List<String> get unreachable => List.unmodifiable(_unreachable);

  /// Every address worth dialling: heard on the network, then typed in.
  List<Uri> _targets() {
    final seen = <String>{};
    final out = <Uri>[];
    void add(Uri u) {
      if (seen.add('${u.host}:${u.port}')) out.add(u);
    }

    for (final p in nearby) {
      add(Uri(scheme: 'http', host: p.host, port: p.port));
    }
    for (final text in request.manualPeers) {
      try {
        add(ManualPeer.parse(text).uri);
      } on FormatException {
        // A stored address that no longer parses is ignored.
      }
    }
    // Never dial ourselves.
    out.removeWhere(
      (u) => u.port == server.port && (_hosts.contains(u.host) || _isLoop(u)),
    );
    return out;
  }

  bool _isLoop(Uri u) => u.host == '127.0.0.1' || u.host == 'localhost';

  @override
  Future<void> beforeSync() => _exchange(pull: true, push: false);

  @override
  Future<void> afterSync() => _exchange(pull: false, push: true);

  Future<void> _exchange({required bool pull, required bool push}) async {
    if (pull) _unreachable.clear();
    for (final target in _targets()) {
      final client = HttpMailbox(
        base: target,
        deviceId: request.deviceId,
        keys: keys,
        timeout: const Duration(seconds: 5),
        nowMs: nowMs,
      );
      try {
        if (pull) await _pull(client);
        if (push) await _push(client);
      } on MailboxException {
        final a = '${target.host}:${target.port}';
        if (!_unreachable.contains(a)) _unreachable.add(a);
      } on Object {
        // Any other failure of one device must not stop the others.
        final a = '${target.host}:${target.port}';
        if (!_unreachable.contains(a)) _unreachable.add(a);
      } finally {
        client.close();
      }
    }
  }

  /// Copies the other device's metas and segments that this hub lacks.
  Future<void> _pull(HttpMailbox client) async {
    final own = request.deviceId;
    final remoteMetas = await client.listPeers();
    final localMetas = {
      for (final m in await mailbox.listPeers()) m.deviceId: m,
    };
    for (final m in remoteMetas) {
      if (m.deviceId == own) continue;
      final local = localMetas[m.deviceId];
      if (local == null || _isNewerMeta(m, local)) {
        await _storeFor(m.deviceId).putOwnMeta(m);
      }
      final store = _storeFor(m.deviceId);
      final have = {
        for (final r in await store.listSegments(m.deviceId)) r.fileName,
      };
      for (final ref in await client.listSegments(m.deviceId)) {
        if (have.contains(ref.fileName)) continue;
        await store.putOwnSegment(ref, await client.getSegment(ref));
      }
    }
  }

  /// Copies this device's own meta and segments the other device lacks.
  Future<void> _push(HttpMailbox client) async {
    final own = request.deviceId;
    PeerMeta? meta;
    for (final m in await mailbox.listPeers()) {
      if (m.deviceId == own) meta = m;
    }
    if (meta == null) return;
    final remote = {
      for (final r in await client.listSegments(own)) r.fileName,
    };
    for (final ref in await mailbox.listSegments(own)) {
      if (remote.contains(ref.fileName)) continue;
      await client.putOwnSegment(ref, await mailbox.getSegment(ref));
    }
    await client.putOwnMeta(meta);
  }

  @override
  Future<void> close() async {
    await server.stop();
    await discovery?.stop();
  }
}

/// Whether [remote] supersedes [local]. Ordered by what only grows (the log
/// head, then the GC epoch) and only then by the sender's wall clock: a device
/// that once published with its clock set ahead would otherwise be frozen at
/// that meta, and its later epoch and acknowledgements would never arrive.
bool _isNewerMeta(PeerMeta remote, PeerMeta local) {
  if (remote.headSeq != local.headSeq) return remote.headSeq > local.headSeq;
  if (remote.gcEpoch != local.gcEpoch) return remote.gcEpoch > local.gcEpoch;
  return remote.publishedWallMs > local.publishedWallMs;
}
