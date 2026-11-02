/// When a tombstone may be physically deleted.
library;

import 'derive.dart';
import 'peer_meta.dart';
import 'row_state.dart';

/// Retention and staleness windows (P2 design spec section 3.4).
final class GcPolicy {
  const GcPolicy({
    this.retention = const Duration(days: 90),
    this.staleAfter = const Duration(days: 83),
  });

  /// A tombstone younger than this is never purged.
  final Duration retention;

  /// A peer not heard from for this long no longer holds back garbage
  /// collection. Shorter than [retention] so a device that returns after the
  /// retention window is always treated as stale, never as a silent blocker.
  final Duration staleAfter;
}

/// The peers garbage collection has to consider, and the rule it applies.
final class GcPlan {
  GcPlan._(this.policy, this.nowMs, this.active, this.stale);

  final GcPolicy policy;
  final int nowMs;

  /// Peers whose acknowledgement is required.
  final List<PeerMeta> active;

  /// Peers excluded because they have been silent too long.
  final List<PeerMeta> stale;

  /// Whether a purge by this plan excludes a device that may still return.
  /// When it does, the group epoch must advance (section 3.4).
  bool get hasStalePeers => stale.isNotEmpty;

  /// True when [tombstone] is old enough and every active peer has seen it.
  ///
  /// "Seen" means the peer's acknowledgement for the device that wrote the
  /// tombstone is at least the tombstone's clock. A peer cannot then push a
  /// live copy of the row that predates the delete without the delete winning.
  bool canPurge(RowState tombstone) {
    final deletedAt = tombstone.deletedAt;
    final at = deletedAt.value;
    if (at is! int) return false;
    if (at >= nowMs - policy.retention.inMilliseconds) return false;
    final writer = clockDevice(deletedAt.hlc);
    for (final p in active) {
      if (p.deviceId == writer) continue;
      final ack = p.acked[writer];
      if (ack == null || ack.compareTo(deletedAt.hlc) < 0) return false;
    }
    return true;
  }
}

/// Works out which peers count. [peers] is every published meta; own and
/// [forgotten] devices are ignored.
GcPlan planGc({
  required String ownId,
  required Iterable<PeerMeta> peers,
  required Set<String> forgotten,
  required int nowMs,
  GcPolicy policy = const GcPolicy(),
}) {
  final active = <PeerMeta>[];
  final stale = <PeerMeta>[];
  for (final p in peers) {
    if (p.deviceId == ownId || forgotten.contains(p.deviceId)) continue;
    final silent = nowMs - p.publishedWallMs;
    if (silent > policy.staleAfter.inMilliseconds) {
      stale.add(p);
    } else {
      active.add(p);
    }
  }
  return GcPlan._(policy, nowMs, active, stale);
}
