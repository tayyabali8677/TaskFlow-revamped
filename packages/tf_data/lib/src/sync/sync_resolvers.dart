/// The unique-key resolvers of the synced tables (P2 design spec 3.7).
///
/// Uniqueness the database enforces for live rows can still be broken by two
/// devices that each did the right thing offline. The resolvers pick the same
/// winner on every replica, so no coordination is needed.
library;

import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/tf_sync.dart';

import '../repository/notes_ids.dart';

/// Resolvers for the real schema.
///
/// * `tags(name)`: the lowest id wins. The loser is tombstoned with
///   `deleted_at = 0` (the merge marker) and ALL its live memberships, on
///   tasks, notes and reading items, are re-created on the winner under their
///   deterministic ids (`taskTagId`, `noteTagId`, `readingItemTagId`). Without
///   the last two, two devices that each made the tag "ideas" would lose
///   every note and reading item tagged with the loser when the duplicates
///   merge.
/// * `recurrence_rules(task_id)`: one live rule per task, enforced only in
///   repository code, so two devices adding a rule to one task break it. The
///   oldest rule (lowest row clock, then lowest id) wins and the loser is
///   tombstoned. Its overrides die with it: an override is keyed by its rule.
///
/// Tags that differ only in case or invisible characters (the repository's
/// folded-name rule) are different keys here; the database index does not
/// merge them either.
List<UniqueResolver> taskDomainResolvers() => [
      _TagMergeResolver([
        for (final d in [
          Dependents(
            table: 'task_tags',
            parentColumn: 'tag_id',
            otherColumn: 'task_id',
            idFor: (task, tag) => taskTagId(task! as String, tag).toString(),
          ),
          Dependents(
            table: 'note_tags',
            parentColumn: 'tag_id',
            otherColumn: 'note_id',
            idFor: (note, tag) => noteTagId(note! as String, tag),
          ),
          Dependents(
            table: 'reading_item_tags',
            parentColumn: 'tag_id',
            otherColumn: 'reading_item_id',
            idFor: (item, tag) => readingItemTagId(item! as String, tag),
          ),
        ])
          KeyedWinnerResolver(
            table: 'tags',
            keyColumns: const ['name'],
            dependents: d,
          ),
      ]),
      KeyedWinnerResolver(
        table: 'recurrence_rules',
        keyColumns: const ['task_id'],
        order: lowestHlcThenId,
      ),
    ];

/// The tag resolver with more than one kind of membership.
///
/// `KeyedWinnerResolver` moves the dependants of one membership table. Tags
/// have three (tasks, notes, reading items), so this runs one resolver per
/// table and merges their answers: the loser's tombstone is the same write in
/// every one of them and is emitted once; the moved memberships are different
/// rows and all kept.
final class _TagMergeResolver implements UniqueResolver {
  _TagMergeResolver(this._parts) : assert(_parts.isNotEmpty);

  final List<KeyedWinnerResolver> _parts;

  @override
  String get table => _parts.first.table;

  Future<List<RowState>> _all(
    Future<List<RowState>> Function(KeyedWinnerResolver r) ask,
  ) async {
    final out = <RowState>[];
    final seen = <String>{};
    for (final part in _parts) {
      for (final row in await ask(part)) {
        if (seen.add('${row.table}/${row.id}')) out.add(row);
      }
    }
    return out;
  }

  @override
  Future<List<RowState>> resolve(RowState changed, ReplicaStore store) =>
      _all((r) => r.resolve(changed, store));

  @override
  Future<List<RowState>> rescue(RowState tombstone, ReplicaStore store) =>
      _all((r) => r.rescue(tombstone, store));

  @override
  Future<List<RowState>> adopt(RowState incoming, ReplicaStore store) =>
      _all((r) => r.adopt(incoming, store));

  @override
  Future<bool> survivorPresent(RowState tombstone, ReplicaStore store) =>
      _parts.first.survivorPresent(tombstone, store);
}
