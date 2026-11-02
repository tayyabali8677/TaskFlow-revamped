@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_sync/lan_discovery.dart';
import 'package:tf_sync/tf_sync.dart';

import '../support/builders.dart';

final PairingKeys keys = PairingSecret.generate(random: Random(21)).derive();
final PairingKeys otherKeys =
    PairingSecret.generate(random: Random(22)).derive();

/// Every channel on a bus hears every send, like a broadcast domain. The
/// sender's address is the one given to [attach].
final class FakeBus {
  final List<FakeChannel> _channels = [];

  FakeChannel attach(String address) {
    final c = FakeChannel(this, InternetAddress(address));
    _channels.add(c);
    return c;
  }

  void _deliver(FakeChannel from, List<int> data) {
    for (final c in _channels) {
      if (c._closed) continue;
      c._in.add(Datagram(Uint8List.fromList(data), from.address, 47600));
    }
  }
}

final class FakeChannel implements DatagramChannel {
  FakeChannel(this._bus, this.address);
  final FakeBus _bus;
  final InternetAddress address;
  final StreamController<Datagram> _in = StreamController.broadcast(sync: true);
  bool _closed = false;
  int sent = 0;

  @override
  Stream<Datagram> get incoming => _in.stream;

  @override
  void broadcast(List<int> data) {
    sent++;
    _bus._deliver(this, data);
  }

  void inject(List<int> data, String from) =>
      _in.add(Datagram(Uint8List.fromList(data), InternetAddress(from), 1));

  @override
  Future<void> close() async {
    _closed = true;
    await _in.close();
  }
}

LanDiscovery node(FakeBus bus, String dev, String ip,
        {int port = 47601, PairingKeys? k, int Function()? nowMs}) =>
    LanDiscovery(
      deviceId: dev,
      servicePort: port,
      keys: k ?? keys,
      channel: bus.attach(ip),
      nowMs: nowMs,
    );

void main() {
  test('two paired devices find each other and learn address and port',
      () async {
    final bus = FakeBus();
    final a = node(bus, devA, '192.168.1.10', port: 47601);
    final b = node(bus, devB, '192.168.1.20', port: 47602);
    addTearDown(a.stop);
    addTearDown(b.stop);
    a.listen();
    b.listen();
    a.announce();
    b.announce();
    await Future<void>.delayed(Duration.zero);
    expect(a.found.keys, [devB]);
    expect(a.found[devB]!.host, '192.168.1.20');
    expect(a.found[devB]!.port, 47602);
    expect(a.found[devB]!.uri, Uri.parse('http://192.168.1.20:47602'));
    expect(b.found[devA]!.port, 47601);
  });

  test('a device does not discover itself', () async {
    final bus = FakeBus();
    final a = node(bus, devA, '192.168.1.10');
    addTearDown(a.stop);
    a.listen();
    a.announce();
    await Future<void>.delayed(Duration.zero);
    expect(a.found, isEmpty);
  });

  test('a beacon from a device with another pairing code is ignored', () async {
    final bus = FakeBus();
    final a = node(bus, devA, '192.168.1.10');
    final stranger = node(bus, devB, '192.168.1.99', k: otherKeys);
    addTearDown(a.stop);
    addTearDown(stranger.stop);
    a.listen();
    stranger.announce();
    await Future<void>.delayed(Duration.zero);
    expect(a.found, isEmpty);
    expect(a.ignored, 1);
  });

  test('a tag cannot be reused for another device or port', () async {
    final bus = FakeBus();
    final a = node(bus, devA, '192.168.1.10');
    addTearDown(a.stop);
    final real = node(bus, devB, '192.168.1.20', port: 47602);
    final captured = real.beacon();
    final j = jsonDecode(utf8.decode(captured)) as Map<String, Object?>;
    final fake = bus.attach('192.168.1.66');
    a.listen();
    fake.broadcast(utf8.encode(jsonEncode({...j, 'port': 9999})));
    fake.broadcast(utf8.encode(jsonEncode({...j, 'device': devC})));
    await Future<void>.delayed(Duration.zero);
    expect(a.found, isEmpty);
  });

  test('garbage, oversized and malformed datagrams are ignored', () async {
    final bus = FakeBus();
    final a = node(bus, devA, '192.168.1.10');
    addTearDown(a.stop);
    final ch = a.channel as FakeChannel;
    a.listen();
    ch.inject(utf8.encode('hello'), '10.0.0.2');
    ch.inject(Uint8List(2000), '10.0.0.2');
    ch.inject(utf8.encode('[1,2]'), '10.0.0.2');
    ch.inject(
        utf8.encode('{"v":1,"device":"../x","port":1,"tag":"00"}'), '10.0.0.2');
    ch.inject(utf8.encode('{"v":1,"device":"$devB","port":70000,"tag":"00"}'),
        '10.0.0.2');
    ch.inject(utf8.encode('{"v":2,"device":"$devB","port":80,"tag":"00"}'),
        '10.0.0.2');
    await Future<void>.delayed(Duration.zero);
    expect(a.found, isEmpty);
    expect(a.ignored, 6);
  });

  test('peers stream reports a new device once and an address change again',
      () async {
    final bus = FakeBus();
    final a = node(bus, devA, '192.168.1.10');
    final b = node(bus, devB, '192.168.1.20');
    addTearDown(a.stop);
    addTearDown(b.stop);
    final seen = <String>[];
    a.peers.listen((p) => seen.add('${p.deviceId}@${p.host}'));
    a.listen();
    b.announce();
    b.announce();
    await Future<void>.delayed(Duration.zero);
    expect(seen, ['$devB@192.168.1.20']);

    // The phone moved to another address.
    final moved = node(bus, devB, '192.168.1.77');
    addTearDown(moved.stop);
    moved.announce();
    await Future<void>.delayed(Duration.zero);
    expect(seen.last, '$devB@192.168.1.77');
    expect(a.found[devB]!.host, '192.168.1.77');
  });

  test('stale peers are dropped after the ttl', () async {
    var now = 1000;
    final bus = FakeBus();
    final a = node(bus, devA, '192.168.1.10', nowMs: () => now);
    final b = node(bus, devB, '192.168.1.20');
    addTearDown(a.stop);
    addTearDown(b.stop);
    a.listen();
    b.announce();
    await Future<void>.delayed(Duration.zero);
    expect(a.fresh(), hasLength(1));
    now += LanDiscovery.peerTtlMs + 1;
    expect(a.fresh(), isEmpty);
    expect(a.found, hasLength(1), reason: 'known but not fresh');
  });

  test('periodic announcing sends until stopped', () async {
    final bus = FakeBus();
    final a = LanDiscovery(
      deviceId: devA,
      servicePort: 1,
      keys: keys,
      channel: bus.attach('192.168.1.10'),
      interval: const Duration(milliseconds: 10),
    );
    a.listen();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await a.stop();
    final n = (a.channel as FakeChannel).sent;
    expect(n, greaterThanOrEqualTo(3));
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect((a.channel as FakeChannel).sent, n);
  });

  group('manual peers', () {
    test('ip:port parses, with and without scheme', () {
      final p = ManualPeer.parse('192.168.1.5:47601');
      expect((p.host, p.port), ('192.168.1.5', 47601));
      expect(p.uri, Uri.parse('http://192.168.1.5:47601'));
      expect(ManualPeer.parse(' http://pc.local:8080/ ').host, 'pc.local');
      expect(ManualPeer.parse('10.0.0.1').port, defaultServicePort);
    });

    test('nonsense is refused', () {
      for (final bad in [
        '',
        ':80',
        'a b:80',
        '1.2.3.4:0',
        '1.2.3.4:99999',
        '1.2.3.4:x'
      ]) {
        expect(() => ManualPeer.parse(bad), throwsFormatException, reason: bad);
      }
    });
  });

  test('the real UDP channel carries a beacon between two sockets', () async {
    // Loopback unicast stands in for the broadcast address; real broadcast
    // behaviour is checked on devices (plan E8).
    final rx = await UdpChannel.bind(
      port: 0,
      address: InternetAddress.loopbackIPv4,
      target: InternetAddress.loopbackIPv4,
    );
    final tx = await UdpChannel.bind(
      port: 0,
      address: InternetAddress.loopbackIPv4,
      target: InternetAddress.loopbackIPv4,
      targetPort: rx.port,
    );
    final a =
        LanDiscovery(deviceId: devA, servicePort: 1, keys: keys, channel: rx);
    final b = LanDiscovery(
        deviceId: devB, servicePort: 47602, keys: keys, channel: tx);
    addTearDown(a.stop);
    addTearDown(b.stop);
    a.listen();
    b.announce();
    for (var i = 0; i < 50 && a.found.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(a.found[devB]!.port, 47602);
    expect(a.found[devB]!.host, '127.0.0.1');
  });
}
