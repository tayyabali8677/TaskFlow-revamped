/// Who may talk to whom when devices run different versions.
library;

import '../codec/segment.dart';
import 'peer_meta.dart';
import 'row_state.dart';

/// Rewrites rows of an older shape into this device's shape. Registered per
/// source `schemaVersion`; without one an older segment is held.
typedef SchemaShim = List<RowState> Function(List<RowState> rows);

/// Why a device may not sync.
enum SyncBlock {
  /// Some device runs a newer database shape. This one must be updated first.
  schemaBehind,

  /// Some device speaks a newer wire protocol.
  protocolBehind,
}

/// The group-level facts every sync starts from.
final class HandshakeResult {
  const HandshakeResult({
    required this.groupSchemaMax,
    required this.groupProtocolMax,
    required this.groupEpoch,
    required this.block,
    required this.peersBehindEpoch,
  });

  /// Highest `schemaVersion` any device has published, this one included.
  final int groupSchemaMax;
  final int groupProtocolMax;

  /// Highest garbage-collection epoch any device has published.
  final int groupEpoch;

  /// Non-null when this device must not push, ack or ingest.
  final SyncBlock? block;

  /// Peers whose epoch is below the group's: their unknown rows may be
  /// resurrections of purged ones.
  final Set<String> peersBehindEpoch;

  bool get blocked => block != null;
}

/// Evaluates the version rules (P2 design spec section 3.5).
///
/// A device below the group's highest shape or protocol is blocked: it does
/// not push (its rows would be the old shape), does not ack, and ingests
/// nothing, so no half-applied state exists. Nothing is lost: its edits stay
/// queued until it is updated.
HandshakeResult evaluateHandshake({
  required String ownId,
  required int ownSchema,
  required int ownProtocol,
  required int ownEpoch,
  required Iterable<PeerMeta> peers,
}) {
  var schemaMax = ownSchema;
  var protocolMax = ownProtocol;
  var epochMax = ownEpoch;
  for (final p in peers) {
    if (p.deviceId == ownId) continue;
    if (p.schemaVersion > schemaMax) schemaMax = p.schemaVersion;
    if (p.protocolVersion > protocolMax) protocolMax = p.protocolVersion;
    if (p.gcEpoch > epochMax) epochMax = p.gcEpoch;
  }
  final SyncBlock? block;
  if (ownProtocol < protocolMax) {
    block = SyncBlock.protocolBehind;
  } else if (ownSchema < schemaMax) {
    block = SyncBlock.schemaBehind;
  } else {
    block = null;
  }
  return HandshakeResult(
    groupSchemaMax: schemaMax,
    groupProtocolMax: protocolMax,
    groupEpoch: epochMax,
    block: block,
    peersBehindEpoch: {
      for (final p in peers)
        if (p.deviceId != ownId && p.gcEpoch < epochMax) p.deviceId,
    },
  );
}

/// What to do with a segment that was read successfully.
enum SegmentAction {
  /// Same shape: apply as is.
  ingest,

  /// Older shape with a registered shim: upgrade the rows, then apply.
  ingestWithShim,

  /// Wrong shape or protocol and no shim: leave it in the mailbox, do not
  /// apply, do not ack. It is applied once the shapes match.
  hold,
}

SegmentAction classifySegment(
  Segment seg, {
  required int ownSchema,
  required int ownProtocol,
  Map<int, SchemaShim> shims = const {},
}) {
  if (seg.protocolVersion != ownProtocol) return SegmentAction.hold;
  if (seg.schemaVersion == ownSchema) return SegmentAction.ingest;
  if (seg.schemaVersion < ownSchema && shims.containsKey(seg.schemaVersion)) {
    return SegmentAction.ingestWithShim;
  }
  return SegmentAction.hold;
}
