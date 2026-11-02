/// The one primitive every transport reduces to: a dumb store of per-device
/// logs of immutable segments plus one small mutable meta document per device.
library;

import 'dart:typed_data';

import '../codec/segment.dart';
import '../core/peer_meta.dart';

/// The transport could not do what was asked right now (offline, timeout,
/// peer gone). Always retryable; the engine records it and carries on.
final class MailboxException implements Exception {
  const MailboxException(this.message);
  final String message;

  @override
  String toString() => 'MailboxException: $message';
}

/// A mailbox bound to one device: it reads every device's log but writes only
/// its own, so a synced folder or a WebDAV share never sees a write-write
/// conflict.
///
/// Segments are immutable and named by content hash, so duplicates, replays
/// and partial uploads are harmless: a reader verifies the bytes against the
/// name and ignores a mismatch until a retry succeeds.
abstract interface class Mailbox {
  /// The device this mailbox writes as.
  String get ownDeviceId;

  /// The meta document of every device that has published one, own included.
  Future<List<PeerMeta>> listPeers();

  /// Replaces this device's meta document.
  Future<void> putOwnMeta(PeerMeta meta);

  /// Segments of [peerId] with `seq > afterSeq`, ascending by seq. Two refs
  /// may share a seq after a crash-and-republish; both are valid.
  Future<List<SegmentRef>> listSegments(String peerId, {int afterSeq = 0});

  /// The stored bytes. The caller verifies them against `ref.sha256`.
  Future<Uint8List> getSegment(SegmentRef ref);

  /// Appends to this device's log. [ref] must name this device.
  Future<void> putOwnSegment(SegmentRef ref, Uint8List bytes);

  /// Deletes this device's segments with `seq < seq` (log compaction).
  Future<void> deleteOwnSegmentsBefore(int seq);
}
