/// The deterministic-id rewrite of `task_tags` (P2 D5), as one pure function
/// shared by the v3 -> v4 SQL migration and the v3 -> v4 backup step, so a
/// backup taken before the upgrade restores to the same ids the upgrade gives.
library;

import 'package:tf_domain/tf_domain.dart';

/// One existing membership row, reduced to what the rewrite needs.
final class MembershipRow {
  const MembershipRow({
    required this.id,
    required this.taskId,
    required this.tagId,
    required this.isLive,
    required this.hlc,
  });

  final String id;
  final String taskId;
  final String tagId;
  final bool isLive;
  final String hlc;
}

/// Maps old membership id to the deterministic id, for the rows that must be
/// renamed.
///
/// Per (task, tag) pair exactly one row takes `taskTagId(task, tag)`: the live
/// row if there is one (the partial unique index allows at most one), else the
/// newest tombstone (clocks compare as strings, which is the HLC order; the id
/// breaks an exact tie). The other rows of the pair are tombstones and keep
/// their old ids. A pair that already has a row with the deterministic id is
/// left alone, which makes the rewrite idempotent.
Map<String, String> membershipIdRewrites(Iterable<MembershipRow> rows) {
  final byPair = <String, List<MembershipRow>>{};
  for (final r in rows) {
    byPair.putIfAbsent('${r.taskId}|${r.tagId}', () => []).add(r);
  }
  final out = <String, String>{};
  for (final group in byPair.values) {
    final target = taskTagId(group.first.taskId, group.first.tagId).toString();
    if (group.any((r) => r.id == target)) continue;
    final winner = group.reduce((a, b) {
      if (a.isLive != b.isLive) return a.isLive ? a : b;
      final c = a.hlc.compareTo(b.hlc);
      if (c != 0) return c > 0 ? a : b;
      return a.id.compareTo(b.id) <= 0 ? a : b;
    });
    out[winner.id] = target;
  }
  return out;
}
