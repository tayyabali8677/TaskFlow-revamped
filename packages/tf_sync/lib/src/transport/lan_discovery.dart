/// Finding paired devices on the local network without typing addresses.
///
/// Each device broadcasts a small beacon over UDP; a listener keeps the ones
/// whose tag proves the sender holds the same pairing code. A beacon is only a
/// hint of where to connect: every actual request is still authenticated by
/// `HttpMailbox`, so a forged or replayed beacon can at worst point a client
/// at a wrong address, where the reply fails to verify.
///
/// The datagram socket sits behind [DatagramChannel] so the logic is tested
/// with an in-memory bus. Real broadcast behaviour (Wi-Fi client isolation,
/// Android multicast lock, the Windows firewall prompt) is verified on devices.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import '../core/peer_meta.dart' show isSafeDeviceId;
import 'http_wire.dart' show constantTimeEquals;
import 'pairing.dart';

/// UDP port the beacons use.
const int discoveryPort = 47600;

/// TCP port the HTTP mailbox server uses unless told otherwise.
const int defaultServicePort = 47601;

/// Where datagrams come from and go to.
abstract interface class DatagramChannel {
  /// Every datagram received.
  Stream<Datagram> get incoming;

  /// Sends [data] to the whole local network.
  void broadcast(List<int> data);

  Future<void> close();
}

/// [DatagramChannel] over a real UDP socket.
final class UdpChannel implements DatagramChannel {
  UdpChannel._(this._socket, this._target, this._targetPort) {
    _socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      Datagram? d;
      while ((d = _socket.receive()) != null) {
        _in.add(d!);
      }
    });
  }

  /// Binds [port] (0 for any) on [address]. Beacons are sent to [target]
  /// (default the limited broadcast address) on [targetPort] (default [port]).
  static Future<UdpChannel> bind({
    int port = discoveryPort,
    InternetAddress? address,
    InternetAddress? target,
    int? targetPort,
  }) async {
    final socket = await RawDatagramSocket.bind(
      address ?? InternetAddress.anyIPv4,
      port,
      reuseAddress: true,
    );
    socket.broadcastEnabled = true;
    return UdpChannel._(
      socket,
      target ?? InternetAddress('255.255.255.255'),
      targetPort ?? socket.port,
    );
  }

  final RawDatagramSocket _socket;
  final InternetAddress _target;
  final int _targetPort;
  final StreamController<Datagram> _in = StreamController.broadcast();

  int get port => _socket.port;

  @override
  Stream<Datagram> get incoming => _in.stream;

  @override
  void broadcast(List<int> data) {
    _socket.send(data, _target, _targetPort);
  }

  @override
  Future<void> close() async {
    _socket.close();
    await _in.close();
  }
}

/// A paired device heard on the network.
final class DiscoveredPeer {
  const DiscoveredPeer({
    required this.deviceId,
    required this.host,
    required this.port,
    required this.lastSeenMs,
  });

  final String deviceId;
  final String host;
  final int port;
  final int lastSeenMs;

  Uri get uri => Uri(scheme: 'http', host: host, port: port);
}

/// A peer the user typed in, for networks where broadcast does not pass.
final class ManualPeer {
  const ManualPeer(this.host, this.port);

  /// `host`, `host:port` or `http://host:port/`. Port defaults to
  /// [defaultServicePort].
  factory ManualPeer.parse(String text) {
    var s = text.trim();
    if (s.startsWith('http://')) s = s.substring(7);
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    final i = s.lastIndexOf(':');
    final host = i < 0 ? s : s.substring(0, i);
    final port = i < 0 ? defaultServicePort : int.tryParse(s.substring(i + 1));
    if (host.isEmpty ||
        !RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(host) ||
        port == null ||
        port < 1 ||
        port > 65535) {
      throw FormatException('Not a host:port address', text);
    }
    return ManualPeer(host, port);
  }

  final String host;
  final int port;

  Uri get uri => Uri(scheme: 'http', host: host, port: port);
}

final class LanDiscovery {
  LanDiscovery({
    required this.deviceId,
    required this.servicePort,
    required PairingKeys keys,
    required this.channel,
    this.interval = const Duration(seconds: 3),
    int Function()? nowMs,
  })  : _auth = Uint8List.fromList(keys.authKey),
        _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch) {
    if (!isSafeDeviceId(deviceId)) {
      throw ArgumentError.value(deviceId, 'deviceId', 'is not a safe id');
    }
  }

  /// A peer not heard for this long is not [fresh].
  static const int peerTtlMs = 15000;

  static const int _maxDatagram = 512;

  final String deviceId;
  final int servicePort;
  final DatagramChannel channel;
  final Duration interval;
  final Uint8List _auth;
  final int Function() _nowMs;

  final Map<String, DiscoveredPeer> found = {};
  final StreamController<DiscoveredPeer> _peers = StreamController.broadcast();
  StreamSubscription<Datagram>? _sub;
  Timer? _timer;

  /// Datagrams that were not a valid beacon from a paired device.
  int ignored = 0;

  /// Emits a peer when it is first heard or its address changes.
  Stream<DiscoveredPeer> get peers => _peers.stream;

  /// Peers heard within [peerTtlMs].
  List<DiscoveredPeer> fresh() {
    final floor = _nowMs() - peerTtlMs;
    return [
      for (final p in found.values)
        if (p.lastSeenMs >= floor) p,
    ];
  }

  String _tag(String device, int port) => crypto.Hmac(crypto.sha256, _auth)
      .convert(utf8.encode('beacon\n$device\n$port'))
      .toString();

  /// This device's beacon.
  Uint8List beacon() => Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'v': 1,
            'device': deviceId,
            'port': servicePort,
            'tag': _tag(deviceId, servicePort),
          }),
        ),
      );

  void announce() => channel.broadcast(beacon());

  /// Starts hearing others and announcing this device every [interval].
  void listen() {
    _sub ??= channel.incoming.listen(_onDatagram);
    announce();
    _timer ??= Timer.periodic(interval, (_) => announce());
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _sub?.cancel();
    _sub = null;
    await channel.close();
    if (!_peers.isClosed) await _peers.close();
  }

  void _onDatagram(Datagram d) {
    final p = _parse(d);
    if (p == null) return;
    if (p.deviceId == deviceId) return;
    final old = found[p.deviceId];
    found[p.deviceId] = p;
    if (old == null || old.host != p.host || old.port != p.port) {
      if (!_peers.isClosed) _peers.add(p);
    }
  }

  DiscoveredPeer? _parse(Datagram d) {
    DiscoveredPeer? bad() {
      ignored++;
      return null;
    }

    if (d.data.length > _maxDatagram) return bad();
    final Object? j;
    try {
      j = jsonDecode(utf8.decode(d.data));
    } on FormatException {
      return bad();
    }
    if (j is! Map<String, Object?> || j['v'] != 1) return bad();
    final dev = j['device'];
    final port = j['port'];
    final tag = j['tag'];
    if (dev is! String || port is! int || tag is! String) return bad();
    if (!isSafeDeviceId(dev) || port < 1 || port > 65535) return bad();
    if (dev == deviceId) {
      // Our own beacon coming back; not an error and not a peer.
      return DiscoveredPeer(
        deviceId: dev,
        host: d.address.address,
        port: port,
        lastSeenMs: _nowMs(),
      );
    }
    if (!constantTimeEquals(_tag(dev, port), tag)) return bad();
    return DiscoveredPeer(
      deviceId: dev,
      host: d.address.address,
      port: port,
      lastSeenMs: _nowMs(),
    );
  }
}
