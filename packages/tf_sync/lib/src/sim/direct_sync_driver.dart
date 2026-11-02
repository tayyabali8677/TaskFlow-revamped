/// The simplest possible syncer: publish the outbox, apply every segment seen.
///
/// No handshake, no garbage collection, no skew guard. It exists so the
/// simulator and its oracles can be proven (including against a deliberately
/// broken merge) independently of the real engine.
library;

import '../codec/segment.dart';
import '../codec/segment_codec.dart';
import '../core/peer_meta.dart';
import '../transport/mailbox.dart';
import 'sim_device.dart';

final class DirectSyncDriver implements SimSyncDriver {
  DirectSyncDriver(this.device);

  final SimDevice device;
  final SegmentCodec _codec = const SegmentCodec();
  final Set<SegmentRef> _applied = {};
  int _seq = 0;

  @override
  Future<void> sync() async {
    final mb = device.mailbox;
    try {
      for (final meta in await mb.listPeers()) {
        if (meta.deviceId == device.id) continue;
        for (final ref in await mb.listSegments(meta.deviceId)) {
          if (_applied.contains(ref)) continue;
          final Segment seg;
          try {
            seg = _codec.decode(await mb.getSegment(ref), expect: ref);
          } on SegmentFormatException {
            continue; // partial read; try again next time
          }
          await device.store.applyBatch(
            seg.rows,
            nowMs: device.wall.now(),
          );
          _applied.add(ref);
        }
      }
      final batch = await device.store.readOutbox();
      if (!batch.isEmpty) {
        final enc = _codec.encode(
          Segment(
            protocolVersion: syncProtocolVersion,
            schemaVersion: device.schemaVersion,
            deviceId: device.id,
            seq: ++_seq,
            kind: SegmentKind.delta,
            createdWallMs: device.wall.now(),
            rows: batch.rows,
          ),
        );
        await mb.putOwnSegment(enc.ref, enc.bytes);
        await device.store.clearOutbox(batch);
      }
      await mb.putOwnMeta(
        PeerMeta(
          deviceId: device.id,
          label: device.id,
          platform: 'sim',
          schemaVersion: device.schemaVersion,
          protocolVersion: syncProtocolVersion,
          gcEpoch: 0,
          headSeq: _seq,
          acked: const {},
          publishedWallMs: device.wall.now() < 0 ? 0 : device.wall.now(),
        ),
      );
    } on MailboxException {
      return; // offline: nothing happened, try again later
    }
  }
}
