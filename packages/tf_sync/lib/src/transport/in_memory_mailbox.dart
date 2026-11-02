/// A mailbox that lives in memory: the transport of the simulator and of the
/// engine tests, and the reference for the mailbox contract.
library;

import 'dart:typed_data';

import '../codec/segment.dart';
import '../core/peer_meta.dart';
import 'mailbox.dart';

/// Something that happened in the hub, for invariants that audit history.
final class HubEvent {
  const HubEvent({
    required this.kind,
    required this.deviceId,
    required this.atMs,
    this.seq,
    this.meta,
  });

  /// `segment` or `meta`.
  final String kind;
  final String deviceId;
  final int atMs;
  final int? seq;
  final PeerMeta? meta;
}

/// The shared store behind a set of [InMemoryMailbox]es: one log and one meta
/// document per device.
final class InMemoryMailboxHub {
  InMemoryMailboxHub({int Function()? nowMs}) : _nowMs = nowMs ?? (() => 0);

  final int Function() _nowMs;
  final Map<String, PeerMeta> metas = {};
  final Map<String, Map<String, _Stored>> _logs = {};

  /// Every publish, in order.
  final List<HubEvent> events = [];

  /// A mailbox for [deviceId] on this hub.
  InMemoryMailbox mailbox(String deviceId) => InMemoryMailbox(this, deviceId);

  /// Publication time of a stored segment, or null when absent.
  int? publishedAt(SegmentRef ref) => _logs[ref.deviceId]?[ref.fileName]?.at;

  /// Every stored segment ref of every device, ascending by (device, seq).
  List<SegmentRef> allRefs() {
    final out = [
      for (final log in _logs.values) ...log.values.map((s) => s.ref),
    ]..sort((a, b) {
        final d = a.deviceId.compareTo(b.deviceId);
        return d != 0 ? d : a.seq.compareTo(b.seq);
      });
    return out;
  }

  /// Raw stored bytes, for tests that read without a mailbox.
  Uint8List? bytes(SegmentRef ref) => _logs[ref.deviceId]?[ref.fileName]?.bytes;
}

final class _Stored {
  _Stored(this.ref, this.bytes, this.at);
  final SegmentRef ref;
  final Uint8List bytes;
  final int at;
}

final class InMemoryMailbox implements Mailbox {
  InMemoryMailbox(this.hub, this.ownDeviceId);

  final InMemoryMailboxHub hub;

  @override
  final String ownDeviceId;

  @override
  Future<List<PeerMeta>> listPeers() async => hub.metas.values.toList()
    ..sort((a, b) => a.deviceId.compareTo(b.deviceId));

  @override
  Future<void> putOwnMeta(PeerMeta meta) async {
    if (meta.deviceId != ownDeviceId) {
      throw ArgumentError.value(meta.deviceId, 'meta', 'is not this device');
    }
    hub.metas[ownDeviceId] = meta;
    hub.events.add(
      HubEvent(
        kind: 'meta',
        deviceId: ownDeviceId,
        atMs: hub._nowMs(),
        meta: meta,
      ),
    );
  }

  @override
  Future<List<SegmentRef>> listSegments(
    String peerId, {
    int afterSeq = 0,
  }) async {
    final log = hub._logs[peerId];
    if (log == null) return [];
    return [
      for (final s in log.values)
        if (s.ref.seq > afterSeq) s.ref,
    ]..sort((a, b) {
        final c = a.seq.compareTo(b.seq);
        return c != 0 ? c : a.sha256.compareTo(b.sha256);
      });
  }

  @override
  Future<Uint8List> getSegment(SegmentRef ref) async {
    final s = hub._logs[ref.deviceId]?[ref.fileName];
    if (s == null) throw MailboxException('No such segment ${ref.path}');
    return Uint8List.fromList(s.bytes);
  }

  @override
  Future<void> putOwnSegment(SegmentRef ref, Uint8List bytes) async {
    if (ref.deviceId != ownDeviceId) {
      throw ArgumentError.value(ref, 'ref', 'is not this device\'s segment');
    }
    final log = hub._logs.putIfAbsent(ownDeviceId, () => {});
    // Content addressed: a second put of the same name is a no-op.
    log.putIfAbsent(
      ref.fileName,
      () => _Stored(ref, Uint8List.fromList(bytes), hub._nowMs()),
    );
    hub.events.add(
      HubEvent(
        kind: 'segment',
        deviceId: ownDeviceId,
        atMs: hub._nowMs(),
        seq: ref.seq,
      ),
    );
  }

  @override
  Future<void> deleteOwnSegmentsBefore(int seq) async {
    hub._logs[ownDeviceId]?.removeWhere((_, s) => s.ref.seq < seq);
  }
}
