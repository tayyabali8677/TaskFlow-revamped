/// Network faults for the simulator, as a decorator over any [Mailbox].
library;

import 'dart:math';
import 'dart:typed_data';

import '../codec/segment.dart';
import '../core/peer_meta.dart';
import '../transport/in_memory_mailbox.dart';
import '../transport/mailbox.dart';
import 'sim_clock.dart';

/// Which faults are in effect, shared by all devices.
final class SimNetwork {
  SimNetwork(this.time, this._rng);

  final SimTime time;
  final Random _rng;

  /// Devices with no connectivity at all.
  final Set<String> offline = {};

  final Set<String> _cut = {};

  /// Upper bound of the per-segment visibility delay. Each segment gets a
  /// fixed delay in `[0, maxDelayMs]` derived from its name, so a later
  /// segment can become visible before an earlier one.
  int maxDelayMs = 0;

  /// Chance that a list shows each segment twice.
  double duplicateRate = 0;

  /// Chance that a read returns the bytes cut short (a half-synced file).
  double partialReadRate = 0;

  void cut(String a, String b, {required bool cut}) {
    final key = _pair(a, b);
    if (cut) {
      _cut.add(key);
    } else {
      _cut.remove(key);
    }
  }

  static String _pair(String a, String b) =>
      a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

  /// Whether [reader] can currently see [peer]'s data.
  bool reaches(String reader, String peer) =>
      reader == peer ||
      (!offline.contains(reader) &&
          !offline.contains(peer) &&
          !_cut.contains(_pair(reader, peer)));

  bool chance(double p) => p > 0 && _rng.nextDouble() < p;

  int delayFor(SegmentRef ref, String reader) {
    if (maxDelayMs <= 0 || reader == ref.deviceId) return 0;
    // FNV-1a: String.hashCode is not promised to be stable between SDKs, and
    // a replayed seed has to see the same delays.
    var h = 0x811c9dc5;
    for (final u in '${ref.path}@$reader'.codeUnits) {
      h = ((h ^ u) * 0x01000193) & 0xFFFFFFFF;
    }
    return h % (maxDelayMs + 1);
  }

  /// Removes every fault.
  void heal() {
    offline.clear();
    _cut.clear();
    maxDelayMs = 0;
    duplicateRate = 0;
    partialReadRate = 0;
  }
}

/// A mailbox seen through the faults of a [SimNetwork].
final class SimMailbox implements Mailbox {
  SimMailbox(this._hub, this._inner, this._net);

  final InMemoryMailboxHub _hub;
  final InMemoryMailbox _inner;
  final SimNetwork _net;

  @override
  String get ownDeviceId => _inner.ownDeviceId;

  void _requireUp() {
    if (_net.offline.contains(ownDeviceId)) {
      throw const MailboxException('device is offline');
    }
  }

  @override
  Future<List<PeerMeta>> listPeers() async {
    _requireUp();
    final all = await _inner.listPeers();
    return [
      for (final m in all)
        if (_net.reaches(ownDeviceId, m.deviceId)) m,
    ];
  }

  @override
  Future<void> putOwnMeta(PeerMeta meta) async {
    _requireUp();
    await _inner.putOwnMeta(meta);
  }

  @override
  Future<List<SegmentRef>> listSegments(
    String peerId, {
    int afterSeq = 0,
  }) async {
    _requireUp();
    if (!_net.reaches(ownDeviceId, peerId)) return [];
    final all = await _inner.listSegments(peerId, afterSeq: afterSeq);
    final out = <SegmentRef>[];
    for (final ref in all) {
      final at = _hub.publishedAt(ref) ?? 0;
      if (at + _net.delayFor(ref, ownDeviceId) > _net.time.nowMs) continue;
      out.add(ref);
      if (_net.chance(_net.duplicateRate)) out.add(ref);
    }
    return out;
  }

  @override
  Future<Uint8List> getSegment(SegmentRef ref) async {
    _requireUp();
    if (!_net.reaches(ownDeviceId, ref.deviceId)) {
      throw const MailboxException('peer unreachable');
    }
    final bytes = await _inner.getSegment(ref);
    if (_net.chance(_net.partialReadRate) && bytes.length > 1) {
      return Uint8List.sublistView(bytes, 0, bytes.length ~/ 2);
    }
    return bytes;
  }

  @override
  Future<void> putOwnSegment(SegmentRef ref, Uint8List bytes) async {
    _requireUp();
    await _inner.putOwnSegment(ref, bytes);
  }

  @override
  Future<void> deleteOwnSegmentsBefore(int seq) async {
    _requireUp();
    await _inner.deleteOwnSegmentsBefore(seq);
  }
}
