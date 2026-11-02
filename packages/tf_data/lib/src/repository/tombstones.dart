/// Soft deletion and tombstone garbage collection, implementing
/// `docs/specs/04-SYNC-READINESS.md` section 5.3.
///
/// **User-facing deletion is always soft. Physical deletion is reserved for
/// garbage collection.** These are two different operations and this file is
/// the only place either of them happens.
///
/// The reason is the point where the relational design and the sync design
/// collide. `ON DELETE CASCADE` would remove child rows without leaving
/// tombstones: device A deletes a project, SQLite erases its forty tasks, and
/// nothing records that they were deleted. Device B never learns, and on the
/// next merge those forty tasks come back as orphans pointing at a project that
/// no longer exists. So the schema declares every synchronisable child
/// `RESTRICT`, and the subtree is tombstoned here instead.
library;

import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:tf_sync/tf_sync.dart' show FieldValue, GcPlan, RowState;

import '../database.dart';
import '../registry/table_registry.dart';
import '../sync/sync_capture.dart';
import 'tag_name_folding.dart';
import 'sync_context.dart';

/// Whether [error] is a SQLite constraint violation (a unique index a restore
/// or write tripped over). The transaction it came from has rolled back.
bool isConstraintViolation(Object error) =>
    error is SqliteException && error.resultCode == 19;

/// What a delete would affect, or did.
final class SubtreeCounts {
  const SubtreeCounts(
    this.byTable, {
    this.deleteHlc,
    this.skippedByTable = const {},
  });

  /// Rows a `restore` left tombstoned because another parent of theirs (a
  /// tag of a task's membership, say) is still deleted. Empty otherwise.
  final Map<String, int> skippedByTable;

  int get skippedTotal => skippedByTable.values.fold(0, (a, b) => a + b);

  /// The clock reading every row of a delete carries (set by `softDelete`;
  /// null for a count made before deleting). Pass it to `restore` as
  /// `expectedHlc` so an undo only reverses the delete it belongs to.
  final String? deleteHlc;

  /// Live rows per table, keyed by table name. Tables with none are omitted.
  final Map<String, int> byTable;

  int get total => byTable.values.fold(0, (a, b) => a + b);

  bool get isEmpty => total == 0;

  @override
  String toString() =>
      byTable.entries.map((e) => '${e.value} ${e.key}').join(', ');
}

/// Thrown by `restore` when the row was edited (or deleted again) since the
/// delete being undone.
final class RestoreRefused extends StateError {
  RestoreRefused(
    this.table,
    this.id, {
    this.reason = RestoreRefusalReason.changed,
  }) : super('$table/$id not restored: ${reason.name}.');

  final String table;
  final String id;
  final RestoreRefusalReason reason;
}

/// Why a `restore` was refused.
enum RestoreRefusalReason {
  /// The row was edited or deleted again since the delete being undone.
  changed,

  /// A live tag with the same (folded) name exists now.
  tagNameTaken,

  /// A live task already uses the task number.
  taskNumberTaken,

  /// The task already carries the tag through a live membership.
  duplicateMembership,
}

/// Thrown by `restore` when a parent of the row is still deleted.
final class RestoreBlocked extends StateError {
  RestoreBlocked(this.table, this.id, this.parentTable)
      : super('$table/$id cannot be restored: its $parentTable is deleted.');

  final String table;
  final String id;
  final String parentTable;
}

/// Raised when a delete is refused because rows still reference the target.
///
/// This is the restrict-by-policy path: deleting an account that still has
/// transactions is not a cascade decision, it is a refusal. The money really
/// moved, and quietly erasing the record of it is never what was meant. The
/// user reassigns first.
final class DeleteRestrictedException implements Exception {
  const DeleteRestrictedException({
    required this.table,
    required this.id,
    required this.blockedBy,
  });

  final String table;
  final String id;

  /// Live referencing rows per table.
  final Map<String, int> blockedBy;

  @override
  String toString() {
    final detail =
        blockedBy.entries.map((e) => '${e.value} in ${e.key}').join(', ');
    return 'Cannot delete $table $id: still referenced by $detail. '
        'Reassign or delete those first.';
  }
}

/// Soft deletion of a row and everything beneath it.
final class TombstoneService {
  TombstoneService(this._db, this._sync);

  final TaskFlowDatabase _db;
  final SyncContext _sync;

  /// How long a tombstone is kept before it may be purged.
  ///
  /// Ninety days is comfortably longer than any realistic offline gap. Purging
  /// early is the failure that matters: a device that has been away longer than
  /// the window never hears about the delete, so the row resurrects. Erring
  /// long costs a few kilobytes.
  static const Duration retention = Duration(days: 90);

  /// Counts the live rows a delete of [table]/[id] would tombstone.
  ///
  /// The destructive-confirm dialog shows these numbers, and it shows them
  /// because they come from this same walk. A dialog that says "40 tasks" while
  /// the delete touches a different set is worse than one that says nothing.
  Future<SubtreeCounts> subtreeCounts(String table, String id) async {
    final counts = <String, int>{};
    await _collect(table, {id}, counts, null);
    return SubtreeCounts(Map.unmodifiable(counts));
  }

  /// Soft-deletes [table]/[id] and every declared descendant, in one
  /// transaction.
  ///
  /// Throws [DeleteRestrictedException] if any restrict-by-policy child still
  /// has live rows, before writing anything.
  ///
  /// The whole subtree shares **one** clock reading. That is what section 5.3.5
  /// calls causal coherence: if the parent and its children carried different
  /// readings, a merge could order a remote edit of a child between them and
  /// revive that child under a dead parent. One reading makes the deletion a
  /// single indivisible event in causal time, exactly as it is in wall time.
  Future<SubtreeCounts> softDelete(String table, String id) async {
    final spec = specFor(table);
    if (!spec.replicates) {
      throw ArgumentError.value(
        table,
        'table',
        'is local-only, so it has no tombstone. Delete it physically: nothing '
            'replicates, so nothing can be lost',
      );
    }

    // One stamp for the entire subtree, taken before the transaction so every
    // row written below carries the identical causal position.
    final stamp = _sync.stamp();

    return _db.transaction(() async {
      await _assertNotRestricted(table, id);

      final counts = <String, int>{};
      await _collect(table, {id}, counts, stamp);
      return SubtreeCounts(Map.unmodifiable(counts), deleteHlc: stamp.hlcSql);
    });
  }

  /// Undoes [softDelete] of [table]/[id]: revives the row and every cascading
  /// descendant tombstoned by that same delete (they all carry the delete's
  /// one `hlc`; a child deleted earlier or later stays deleted). One
  /// transaction and one fresh clock reading, so the revival wins the merge
  /// against the tombstone it undoes.
  ///
  /// Safety, all checked before anything is written:
  ///  * [expectedHlc] must equal the root's current hlc (what the delete
  ///    stamped, `SubtreeCounts.deleteHlc`); if the row changed since, the
  ///    undo is refused with [RestoreRefused].
  ///  * every parent the row points at must be live, else [RestoreBlocked]
  ///    (a live row under a dead parent is a sync orphan). With
  ///    [unlinkDeadParents] a nullable reference to a dead parent (a project's
  ///    area) is cleared instead, so the row comes back unassigned.
  ///
  /// Revived children whose *other* parents are still deleted (a membership
  /// whose tag was deleted since) stay tombstoned and are reported in
  /// `SubtreeCounts.skippedByTable`. Revival that would break a uniqueness
  /// rule (live tag name, task number, task/tag pair) is refused with
  /// [RestoreRefused]. [inTransaction] runs after the revive, inside the same
  /// transaction, so follow-up writes are atomic with it.
  ///
  /// Throws [StateError] when the row is missing or live.
  Future<SubtreeCounts> restore(
    String table,
    String id, {
    required String expectedHlc,
    bool unlinkDeadParents = false,
    Future<void> Function()? inTransaction,
  }) async {
    final spec = specFor(table);
    if (!spec.replicates) {
      throw ArgumentError.value(table, 'table', 'is local-only');
    }
    final stamp = _sync.stamp();
    return _db.transaction(() async {
      final row = await _db.customSelect(
        'SELECT * FROM $table WHERE id = ?',
        variables: [Variable<String>(id)],
      ).getSingleOrNull();
      if (row == null || row.read<int?>('deleted_at') == null) {
        throw StateError('$table/$id is not a deleted row.');
      }
      final hlc = row.read<String>('hlc');
      if (hlc != expectedHlc) throw RestoreRefused(table, id);

      final unlink = <String>[];
      for (final edge in dependencyGraph.where((e) => e.child == table)) {
        final parentId = row.data[edge.childColumn] as String?;
        if (parentId == null) continue;
        final parent = await _db.customSelect(
          'SELECT deleted_at FROM ${edge.parent} WHERE id = ?',
          variables: [Variable<String>(parentId)],
        ).getSingleOrNull();
        final live = parent != null && parent.read<int?>('deleted_at') == null;
        if (live) continue;
        if (!unlinkDeadParents || !await _nullable(table, edge.childColumn)) {
          throw RestoreBlocked(table, id, edge.parent);
        }
        unlink.add(edge.childColumn);
      }

      final counts = <String, int>{};
      final skipped = <String, int>{};
      // The unlink rides in the revive's own UPDATE, so it carries the same
      // stamp: a separate unstamped write to a replicated column is exactly
      // what the database-level guard refuses.
      await _revive(
        table,
        {id},
        hlc,
        counts,
        skipped,
        stamp,
        root: true,
        unlink: unlink,
      );
      await inTransaction?.call();
      return SubtreeCounts(
        Map.unmodifiable(counts),
        deleteHlc: stamp.hlcSql,
        skippedByTable: Map.unmodifiable(skipped),
      );
    });
  }

  Future<bool> _nullable(String table, String column) async {
    final info = await _db.customSelect('PRAGMA table_info($table)').get();
    return info.any(
      (r) => r.read<String>('name') == column && r.read<int>('notnull') == 0,
    );
  }

  Future<void> _revive(
    String table,
    Set<String> ids,
    String deleteHlc,
    Map<String, int> counts,
    Map<String, int> skipped,
    Stamp stamp, {
    required bool root,
    List<String> unlink = const [],
  }) async {
    if (ids.isEmpty) return;
    if (!specFor(table).replicates) return;
    if (!root) {
      // Every FK edge of a revived child must point at a live parent, not only
      // the one the walk came down. Parents are revived before their children,
      // so "live" already includes this restore's own revivals.
      final keep = <String>{};
      for (final id in ids) {
        if (await _allParentsLive(table, id)) {
          keep.add(id);
        } else {
          skipped[table] = (skipped[table] ?? 0) + 1;
        }
      }
      ids = keep;
      if (ids.isEmpty) return;
    }
    await _assertNoClash(table, ids);
    final unlinkSql =
        root ? [for (final c in unlink) ', $c = NULL'].join() : '';
    final n = await _db.customUpdate(
      'UPDATE $table SET deleted_at = NULL, hlc = ?, updated_at = ?, '
      'last_device_id = ?$unlinkSql '
      'WHERE id IN ${_placeholders(ids.length)} '
      'AND deleted_at IS NOT NULL AND hlc = ?',
      variables: [
        Variable<String>(stamp.hlcSql),
        Variable<int>(stamp.updatedAt),
        Variable<String>(stamp.deviceSql),
        for (final id in ids) Variable<String>(id),
        Variable<String>(deleteHlc),
      ],
      updates: {
        _db.allTables.firstWhere((t) => t.actualTableName == table),
      },
      updateKind: UpdateKind.update,
    );
    if (n > 0) counts[table] = (counts[table] ?? 0) + n;
    for (final edge in cascadingChildrenOf(table)) {
      final rows = await _db.customSelect(
        'SELECT id FROM ${edge.child} WHERE ${edge.childColumn} IN '
        '${_placeholders(ids.length)} AND deleted_at IS NOT NULL AND hlc = ?',
        variables: [
          for (final id in ids) Variable<String>(id),
          Variable<String>(deleteHlc),
        ],
      ).get();
      await _revive(
        edge.child,
        {for (final r in rows) r.read<String>('id')},
        deleteHlc,
        counts,
        skipped,
        stamp,
        root: false,
      );
    }
  }

  Future<bool> _allParentsLive(String table, String id) async {
    final row = await _db.customSelect(
      'SELECT * FROM $table WHERE id = ?',
      variables: [Variable<String>(id)],
    ).getSingleOrNull();
    if (row == null) return false;
    for (final edge in dependencyGraph.where((e) => e.child == table)) {
      final parentId = row.data[edge.childColumn] as String?;
      if (parentId == null) continue;
      final parent = await _db.customSelect(
        'SELECT deleted_at FROM ${edge.parent} WHERE id = ?',
        variables: [Variable<String>(parentId)],
      ).getSingleOrNull();
      if (parent == null || parent.read<int?>('deleted_at') != null) {
        return false;
      }
    }
    return true;
  }

  /// Throws [RestoreRefused] when reviving [ids] would collide with a live row
  /// under a uniqueness rule (the partial unique indexes, plus the folded tag
  /// name the repository enforces).
  Future<void> _assertNoClash(String table, Set<String> ids) async {
    final marks = _placeholders(ids.length);
    final vars = [for (final id in ids) Variable<String>(id)];
    switch (table) {
      case 'tags':
        final mine = await _db
            .customSelect(
              'SELECT id, name FROM tags WHERE id IN $marks',
              variables: vars,
            )
            .get();
        final live = await _db
            .customSelect('SELECT id, name FROM tags WHERE deleted_at IS NULL')
            .get();
        for (final m in mine) {
          final wanted = foldTagName(m.read<String>('name'));
          for (final l in live) {
            if (!ids.contains(l.read<String>('id')) &&
                foldTagName(l.read<String>('name')) == wanted) {
              throw RestoreRefused(
                table,
                m.read<String>('id'),
                reason: RestoreRefusalReason.tagNameTaken,
              );
            }
          }
        }
      case 'tasks':
        final clash = await _db
            .customSelect(
              'SELECT t.id AS id FROM tasks t JOIN tasks o '
              'ON o.task_number = t.task_number AND o.deleted_at IS NULL '
              'AND o.id <> t.id WHERE t.id IN $marks LIMIT 1',
              variables: vars,
            )
            .getSingleOrNull();
        if (clash != null) {
          throw RestoreRefused(
            table,
            clash.read<String>('id'),
            reason: RestoreRefusalReason.taskNumberTaken,
          );
        }
      case 'task_tags':
        final clash = await _db
            .customSelect(
              'SELECT t.id AS id FROM task_tags t JOIN task_tags o '
              'ON o.task_id = t.task_id AND o.tag_id = t.tag_id '
              'AND o.deleted_at IS NULL AND o.id <> t.id '
              'WHERE t.id IN $marks LIMIT 1',
              variables: vars,
            )
            .getSingleOrNull();
        if (clash != null) {
          throw RestoreRefused(
            table,
            clash.read<String>('id'),
            reason: RestoreRefusalReason.duplicateMembership,
          );
        }
    }
  }

  /// Refuses the delete if a restrict-by-policy child still has live rows.
  ///
  /// Checked up front and inside the transaction, so the answer cannot change
  /// between the check and the write.
  Future<void> _assertNotRestricted(String table, String id) async {
    final blocked = <String, int>{};
    for (final edge in restrictingChildrenOf(table)) {
      final count = await _countLive(edge, {id});
      if (count > 0) {
        blocked[edge.child] = (blocked[edge.child] ?? 0) + count;
      }
    }
    if (blocked.isNotEmpty) {
      throw DeleteRestrictedException(
        table: table,
        id: id,
        blockedBy: Map.unmodifiable(blocked),
      );
    }
  }

  /// Walks the cascading subtree, counting rows and optionally tombstoning
  /// them.
  ///
  /// [stamp] null means count only. Sharing one traversal between the dialog's
  /// count and the actual delete is deliberate: two traversals would eventually
  /// disagree.
  Future<void> _collect(
    String table,
    Set<String> ids,
    Map<String, int> counts,
    Stamp? stamp,
  ) async {
    if (ids.isEmpty) return;

    final spec = specFor(table);
    if (!spec.replicates) return;

    // Recurse first so descendants are collected before this level is marked,
    // because marking a parent would otherwise hide it from the live filter
    // the child lookup uses.
    for (final edge in cascadingChildrenOf(table)) {
      final childIds = await _liveChildIds(edge, ids);
      await _collect(edge.child, childIds, counts, stamp);
    }

    final affected = await _markOrCount(table, ids, stamp);
    if (affected > 0) {
      counts[table] = (counts[table] ?? 0) + affected;
    }
  }

  /// The live children of [ids] along [edge].
  Future<Set<String>> _liveChildIds(
    DependencyEdge edge,
    Set<String> ids,
  ) async {
    final rows = await _db.customSelect(
      'SELECT id FROM ${edge.child} '
      'WHERE ${edge.childColumn} IN ${_placeholders(ids.length)} '
      'AND deleted_at IS NULL',
      variables: [for (final id in ids) Variable<String>(id)],
    ).get();
    return {for (final row in rows) row.read<String>('id')};
  }

  Future<int> _countLive(DependencyEdge edge, Set<String> ids) async {
    final row = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM ${edge.child} '
      'WHERE ${edge.childColumn} IN ${_placeholders(ids.length)} '
      'AND deleted_at IS NULL',
      variables: [for (final id in ids) Variable<String>(id)],
    ).getSingle();
    return row.read<int>('n');
  }

  /// Marks [ids] in [table] as deleted, or counts them when [stamp] is null.
  ///
  /// Only rows that are still live are touched, so deleting an already-deleted
  /// row is a no-op rather than a second tombstone with a newer clock. A second
  /// tombstone would move the row's causal position forward for no reason and
  /// could win against a legitimate concurrent edit.
  Future<int> _markOrCount(String table, Set<String> ids, Stamp? stamp) async {
    final where = 'id IN ${_placeholders(ids.length)} AND deleted_at IS NULL';
    final idVars = [for (final id in ids) Variable<String>(id)];

    if (stamp == null) {
      final row = await _db
          .customSelect(
            'SELECT COUNT(*) AS n FROM $table WHERE $where',
            variables: idVars,
          )
          .getSingle();
      return row.read<int>('n');
    }

    return _db.customUpdate(
      'UPDATE $table SET deleted_at = ?, hlc = ?, updated_at = ?, '
      'last_device_id = ? WHERE $where',
      variables: [
        Variable<int>(stamp.updatedAt),
        Variable<String>(stamp.hlcSql),
        Variable<int>(stamp.updatedAt),
        Variable<String>(stamp.deviceSql),
        ...idVars,
      ],
      // Tell Drift which table changed, or live `watch()` queries (the Today
      // screen) would keep showing a row that was just deleted.
      updates: {
        _db.allTables.firstWhere((t) => t.actualTableName == table),
      },
      updateKind: UpdateKind.update,
    );
  }
}

/// One tombstone, as the garbage collector sees it.
final class TombstoneInfo {
  const TombstoneInfo({
    required this.table,
    required this.id,
    required this.deletedAt,
    required this.deletedAtHlc,
  });

  final String table;
  final String id;

  /// The `deleted_at` value: wall-clock millis, or `0` for a duplicate that
  /// lost a merge (older than any retention window).
  final int deletedAt;

  /// Clock of the write that set `deleted_at` (the field clock; the row's
  /// own clock if the field has none).
  final String deletedAtHlc;
}

/// What the peers of a sync group have acknowledged, as a gate for
/// [TombstoneCollector.purge].
///
/// A tombstone may be purged only when every active peer has seen it, else a
/// peer that still holds the live row could send it back (P2 design 3.4). With
/// no floor (the argument omitted) the collector keeps today's behaviour:
/// retention only, which is right for a database that is not in a group.
final class AckFloor {
  const AckFloor(this._allows);

  final bool Function(TombstoneInfo) _allows;

  /// Whether [tombstone] has been acknowledged by everyone who counts.
  bool allows(TombstoneInfo tombstone) => _allows(tombstone);

  /// The floor of a garbage-collection plan: the retention window and the
  /// per-writer acknowledgements of the active peers (`SyncEngine.gcPlan`).
  factory AckFloor.fromPlan(GcPlan plan) => AckFloor(
        (t) => plan.canPurge(
          RowState(
            table: t.table,
            id: t.id,
            fields: const {},
            deletedAt: FieldValue(t.deletedAt, t.deletedAtHlc),
            updatedAt: 0,
            lastDeviceId: 'gc',
          ),
        ),
      );
}

/// Physical deletion of expired tombstones. The only place rows are really
/// removed.
final class TombstoneCollector {
  TombstoneCollector(this._db);

  final TaskFlowDatabase _db;

  /// Purges tombstones older than [retention], counting rows removed per table.
  ///
  /// Runs as a maintenance job with its own transaction, never during a user
  /// interaction, and is surfaced on the database health screen as a statistic
  /// rather than as a delete the user performs.
  ///
  /// Three rules govern eligibility:
  ///
  /// * The tombstone must be older than the retention window. By then the
  ///   deletion has replicated, so purging cannot cause a resurrection.
  /// * With a [floor], a tombstone of a table that syncs must also have been
  ///   acknowledged by every active peer. Tables that do not sync are not
  ///   affected. Without a floor, retention alone decides (the database is
  ///   not in a sync group).
  /// * Nothing may still reference the row. A parent whose child is somehow
  ///   still there stays, because removing it would orphan the child.
  ///
  /// Tables are purged children-first so no foreign key is violated on the way.
  Future<Map<String, int>> purge({
    Duration retention = TombstoneService.retention,
    DateTime? now,
    AckFloor? floor,
  }) async {
    final cutoff = (now ?? DateTime.now()).millisecondsSinceEpoch -
        retention.inMilliseconds;
    final removed = <String, int>{};

    // Lifts the database-level hard-delete guard for this transaction only
    // (the flag is cleared before commit, and a rollback undoes it too).
    await _db.withPhysicalDeleteAllowed(() async {
      // Foreign keys are enforced at commit rather than per statement for the
      // duration of this transaction. The money tables reference themselves
      // through their correction chains, so an intermediate state during the
      // purge can legitimately violate a constraint that the final state does
      // not. Deferring checks the end result, which is the thing that matters,
      // and still refuses to commit an inconsistent database.
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');

      for (final table in purgeOrder()) {
        final spec = specFor(table);
        if (!spec.replicates) continue;

        final where = [
          'deleted_at IS NOT NULL',
          'deleted_at < ?',
          ..._childGuards(table),
        ].join(' AND ');

        if (floor != null && spec.syncEnabled) {
          final n = await _removeWhere(
            table,
            where,
            [Variable<int>(cutoff)],
            (t) async => floor.allows(t),
          );
          if (n > 0) removed[table] = n;
          continue;
        }

        final count = await _db.customUpdate(
          'DELETE FROM $table WHERE $where',
          variables: [Variable<int>(cutoff)],
          updates: {},
        );
        if (count > 0) {
          removed[table] = count;
          if (spec.syncEnabled) {
            // The field clocks of a row that no longer exists are garbage
            // (25 per task, forever). A re-created row, e.g. a deterministic
            // membership id, would also inherit a bogus `prev_hlc` from them.
            await _db.customStatement(
              'DELETE FROM sync_field_clock WHERE entity_table = ? '
              'AND row_id NOT IN (SELECT id FROM $table)',
              [table],
            );
            await _db.customStatement(
              'DELETE FROM sync_outbox WHERE entity_table = ? '
              'AND row_id NOT IN (SELECT id FROM $table)',
              [table],
            );
          }
        }
      }
    });

    return Map.unmodifiable(removed);
  }

  /// A row is only purgeable once nothing at all still points at it,
  /// tombstoned or not. Descendants are purged earlier in the same
  /// transaction, so by the time a parent is reached its subtree is gone.
  List<String> _childGuards(String table) => [
        for (final edge in dependencyGraph)
          if (edge.parent == table)
            'NOT EXISTS (SELECT 1 FROM ${edge.child} c '
                'WHERE c.${edge.childColumn} = $table.id)',
      ];

  Future<int> _removeWhere(
    String table,
    String where,
    List<Variable<Object>> variables,
    Future<bool> Function(TombstoneInfo) approve,
  ) async {
    final rows = await _db
        .customSelect(
          'SELECT id, deleted_at, COALESCE((SELECT hlc FROM sync_field_clock '
          "WHERE entity_table = '$table' AND row_id = $table.id "
          "AND column_name = 'deleted_at'), hlc) AS dhlc "
          'FROM $table WHERE $where ORDER BY id',
          variables: variables,
        )
        .get();
    var n = 0;
    for (final r in rows) {
      final info = TombstoneInfo(
        table: table,
        id: r.read<String>('id'),
        deletedAt: r.read<int>('deleted_at'),
        deletedAtHlc: r.read<String>('dhlc'),
      );
      if (!await approve(info)) continue;
      await removeRow(table, info.id);
      n++;
    }
    return n;
  }

  /// Purges the tombstones of the tables that sync for which [approve] says
  /// yes, children first, never a row something still points at. The sync
  /// store's `purgeTombstones` is this with the engine's rule as [approve];
  /// age is the caller's business. Returns rows removed per table.
  Future<Map<String, int>> purgeApproved(
    Future<bool> Function(String table, String id) approve,
  ) async {
    final removed = <String, int>{};
    await _db.withPhysicalDeleteAllowed(() async {
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');
      for (final table in purgeOrder()) {
        if (!specFor(table).syncEnabled) continue;
        final n = await _removeWhere(
          table,
          ['deleted_at IS NOT NULL', ..._childGuards(table)].join(' AND '),
          const [],
          (t) => approve(t.table, t.id),
        );
        if (n > 0) removed[table] = n;
      }
    });
    return Map.unmodifiable(removed);
  }

  /// Physically removes one row of a sync-enabled table together with its
  /// field clocks and queue entries. Garbage collection and a resync after a
  /// garbage-collection epoch are the only callers (the sync store's purge and
  /// drop); both run inside `withPhysicalDeleteAllowed`, which lifts the
  /// database's hard-delete guard. Keeping the statement here keeps this file
  /// the only place that deletes replicating rows (04-SR 5.3.5).
  Future<void> removeRow(String table, String id) async {
    final spec = specFor(table);
    if (!spec.syncEnabled) {
      throw ArgumentError.value(table, 'table', 'does not sync');
    }
    await _db.customStatement('DELETE FROM $table WHERE id = ?', [id]);
    await _db.customStatement(
      'DELETE FROM sync_field_clock WHERE entity_table = ? AND row_id = ?',
      [table, id],
    );
    await _db.customStatement(
      'DELETE FROM sync_outbox WHERE entity_table = ? AND row_id = ?',
      [table, id],
    );
  }

  /// How many tombstones exist per table, for the database health screen.
  Future<Map<String, int>> tombstoneCounts() async {
    final counts = <String, int>{};
    for (final spec in schemaTables) {
      if (!spec.replicates) continue;
      final row = await _db
          .customSelect(
            'SELECT COUNT(*) AS n FROM ${spec.name} WHERE deleted_at IS NOT NULL',
          )
          .getSingle();
      final n = row.read<int>('n');
      if (n > 0) counts[spec.name] = n;
    }
    return Map.unmodifiable(counts);
  }
}

/// `(?, ?, ?)` for [count] bound variables.
///
/// The table and column names interpolated into the SQL in this file all come
/// from the const [schemaTables] and [dependencyGraph], never from user input
/// or row data. Every value, by contrast, is bound. That split is deliberate:
/// SQLite cannot parameterise an identifier, so the only safe source for one is
/// a compile-time constant.
String _placeholders(int count) => '(${List.filled(count, '?').join(', ')})';
