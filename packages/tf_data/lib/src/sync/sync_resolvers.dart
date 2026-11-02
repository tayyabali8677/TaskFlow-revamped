/// The unique-key resolvers of the task domain (P2 design spec 3.7).
///
/// Uniqueness the database enforces for live rows can still be broken by two
/// devices that each did the right thing offline. The resolvers pick the same
/// winner on every replica, so no coordination is needed.
library;

import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/tf_sync.dart';

/// Resolvers for the real schema.
///
/// * `tags(name)`: the lowest id wins. The loser is tombstoned with
///   `deleted_at = 0` (the merge marker) and its live memberships are
///   re-created on the winner under the deterministic membership id.
/// * `recurrence_rules(task_id)`: one live rule per task, enforced only in
///   repository code, so two devices adding a rule to one task break it. The
///   oldest rule (lowest row clock, then lowest id) wins and the loser is
///   tombstoned. Its overrides die with it: an override is keyed by its rule.
///
/// Tags that differ only in case or invisible characters (the repository's
/// folded-name rule) are different keys here; the database index does not
/// merge them either.
List<UniqueResolver> taskDomainResolvers() => [
      KeyedWinnerResolver(
        table: 'tags',
        keyColumns: const ['name'],
        dependents: Dependents(
          table: 'task_tags',
          parentColumn: 'tag_id',
          otherColumn: 'task_id',
          idFor: (task, tag) => taskTagId(task! as String, tag).toString(),
        ),
      ),
      KeyedWinnerResolver(
        table: 'recurrence_rules',
        keyColumns: const ['task_id'],
        order: lowestHlcThenId,
      ),
    ];
