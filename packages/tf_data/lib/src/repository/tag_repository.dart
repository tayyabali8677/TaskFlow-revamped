/// The tag repository. Same pattern as `TaskRepository`.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'membership_rows.dart';
import 'sync_context.dart';
import 'tag_name_folding.dart';
import 'tombstones.dart';

/// Reads and writes for the `tags` table.
final class TagRepository {
  TagRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Creates a tag. Throws [TagNameTaken] (a [StateError]) when another live
  /// tag has the same folded name (see [foldTagName]), rather than letting the
  /// unique index surface a raw Drift exception. The check and the insert run
  /// in one transaction.
  Future<TagRow> create({required String name, String? colour}) async {
    final trimmed = _validName(name);
    return _db.transaction(() async {
      final clash = await _findClash(trimmed);
      if (clash != null) throw TagNameTaken(trimmed, clash.id);

      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.tags).insert(
            TagsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: trimmed,
              colour: Value(colour),
            ),
          );
      return (await find(id))!;
    });
  }

  /// The trimmed name, or [ArgumentError] when it is blank once invisible
  /// characters are folded away.
  static String _validName(String name) {
    final trimmed = name.trim();
    if (foldTagName(trimmed).isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
    return trimmed;
  }

  Future<TagRow?> find(String id) => (_db.select(_db.tags)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// A live tag whose folded name equals that of [name], other than
  /// [exceptId]. Compared in Dart (see [foldTagName]); SQL `lower()` only folds
  /// ASCII, and a personal tag list is small enough that loading names is free.
  ///
  /// P2 note: the `uq_tags_name` index is exact-match, so a concurrent writer
  /// on another device can still produce two folded-equal names after a merge.
  /// Closing that needs a stored folded-name column with a unique index, which
  /// is a schema bump and its own step.
  Future<TagRow?> _findClash(String name, {String? exceptId}) async {
    final wanted = foldTagName(name);
    final rows =
        await (_db.select(_db.tags)..where((t) => t.deletedAt.isNull())).get();
    for (final row in rows) {
      if (row.id != exceptId && foldTagName(row.name) == wanted) return row;
    }
    return null;
  }

  /// Every live tag, alphabetical — tags have no user-set position, unlike
  /// areas, projects, tasks and subtasks.
  Future<List<TagRow>> list() {
    final query = _db.select(_db.tags)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.get();
  }

  Future<TagRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> colour = const Value.absent(),
  }) async {
    final trimmedName = name.present ? _validName(name.value) : null;
    return _db.transaction(() async {
      if (trimmedName != null) {
        final clash = await _findClash(trimmedName, exceptId: id);
        if (clash != null) throw TagNameTaken(trimmedName, clash.id);
      }

      final existing = await find(id);
      if (existing == null) {
        throw StateError('Tag $id does not exist or is deleted.');
      }

      final stamp = _sync.stamp();
      await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
        TagsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: trimmedName == null ? name : Value(trimmedName),
          colour: colour,
        ),
      );
      return (await find(id))!;
    });
  }

  /// Renames [id]. Throws [TagNameTaken] if another live tag already has that
  /// name ignoring case and surrounding whitespace. Changing only the case of
  /// the tag's own name is allowed.
  Future<TagRow> rename(String id, String newName) =>
      update(id, name: Value(newName));

  /// Merges [sourceId] into [targetId] in ONE transaction.
  ///
  /// Every task that carries the source and lacks the target gains the target;
  /// the source's memberships and the source tag are then tombstoned. A task
  /// that already had both ends with exactly one live target membership. Any
  /// failure rolls the whole thing back. Throws [ArgumentError] when the two
  /// ids are equal or either tag is not live.
  Future<TagMergeResult> merge(String sourceId, String targetId) async {
    if (sourceId == targetId) {
      throw ArgumentError.value(
          targetId, 'targetId', 'cannot merge a tag into itself');
    }
    return _db.transaction(() async {
      for (final id in [sourceId, targetId]) {
        if (await find(id) == null) {
          throw ArgumentError.value(id, 'tagId', 'is not a live tag');
        }
      }
      final sourceLinks = await (_db.select(_db.taskTags)
            ..where((m) => m.tagId.equals(sourceId) & m.deletedAt.isNull()))
          .get();
      final targetTaskIds = {
        for (final m in await (_db.select(_db.taskTags)
              ..where((m) => m.tagId.equals(targetId) & m.deletedAt.isNull()))
            .get())
          m.taskId,
      };

      final stamp = _sync.stamp();
      var added = 0;
      for (final link in sourceLinks) {
        if (targetTaskIds.add(link.taskId)) {
          await insertMembership(
            _db,
            stamp,
            taskId: link.taskId,
            tagId: targetId,
          );
          added++;
        }
      }
      // Tombstones the source tag and, via the dependency graph, its live
      // memberships (the counts below come from that same walk).
      final removed = await _tombstones.softDelete('tags', sourceId);
      return TagMergeResult(
        membershipsAdded: added,
        membershipsAlreadyPresent: sourceLinks.length - added,
        membershipsTombstoned: removed.byTable['task_tags'] ?? 0,
      );
    });
  }

  /// What [merge] of [sourceId] into [targetId] would do right now, without
  /// writing: the same numbers [merge] returns. For the merge dialog's preview.
  Future<TagMergeResult> mergePreview(String sourceId, String targetId) async {
    final sourceLinks = await (_db.select(_db.taskTags)
          ..where((m) => m.tagId.equals(sourceId) & m.deletedAt.isNull()))
        .get();
    final targetTaskIds = {
      for (final m in await (_db.select(_db.taskTags)
            ..where((m) => m.tagId.equals(targetId) & m.deletedAt.isNull()))
          .get())
        m.taskId,
    };
    final added = {
      for (final l in sourceLinks)
        if (!targetTaskIds.contains(l.taskId)) l.taskId,
    }.length;
    return TagMergeResult(
      membershipsAdded: added,
      membershipsAlreadyPresent: sourceLinks.length - added,
      membershipsTombstoned: sourceLinks.length,
    );
  }

  /// Live usage per tag id, for every live tag (tags in use by nothing report
  /// zero). Counts live memberships on live tasks that are neither templates
  /// nor archived (consistent with `ProjectRepository.taskCounts`). Tasks are the
  /// only taggable entity for now; more fields join [TagUsage] later.
  Future<Map<String, TagUsage>> usageCounts() async {
    final rows =
        await _db.customSelect(_usageSql, readsFrom: _usageReads).get();
    return _parseUsage(rows);
  }

  /// [usageCounts], re-emitted on any tag, membership or task change.
  Stream<Map<String, TagUsage>> watchUsageCounts() => _db
      .customSelect(_usageSql, readsFrom: _usageReads)
      .watch()
      .map(_parseUsage);

  Set<ResultSetImplementation<dynamic, dynamic>> get _usageReads =>
      {_db.tags, _db.taskTags, _db.tasks};

  static const _usageSql = 'SELECT g.id AS id, COUNT(t.id) AS tasks '
      'FROM tags g '
      'LEFT JOIN task_tags m ON m.tag_id = g.id AND m.deleted_at IS NULL '
      'LEFT JOIN tasks t ON t.id = m.task_id AND t.deleted_at IS NULL '
      'AND t.is_template = 0 AND t.is_archived = 0 '
      'WHERE g.deleted_at IS NULL GROUP BY g.id';

  Map<String, TagUsage> _parseUsage(List<QueryRow> rows) => {
        for (final r in rows)
          r.read<String>('id'): TagUsage(tasks: r.read<int>('tasks')),
      };

  /// What [delete] would tombstone, for the confirm dialog.
  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('tags', id);

  /// Live tags, alphabetical, re-emitting on any change including soft delete.
  Stream<List<TagRow>> watchAll() {
    final query = _db.select(_db.tags)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch();
  }

  /// Soft-deletes [id] and, per the dependency graph, every membership row
  /// pointing at it — the tag disappears from every task, but the tasks
  /// themselves are untouched.
  Future<SubtreeCounts> delete(String id) => _tombstones.softDelete('tags', id);
}

/// Thrown when a tag name is already used by another live tag, compared
/// ignoring case and surrounding whitespace. Extends [StateError] so callers
/// written against the earlier behaviour keep working.
final class TagNameTaken extends StateError {
  TagNameTaken(this.name, this.existingTagId)
      : super('A tag named "$name" already exists.');

  /// The name that was attempted.
  final String name;

  /// The live tag that already uses it.
  final String existingTagId;
}

/// What [TagRepository.merge] did.
final class TagMergeResult {
  const TagMergeResult({
    required this.membershipsAdded,
    required this.membershipsAlreadyPresent,
    required this.membershipsTombstoned,
  });

  /// Tasks that gained the target tag.
  final int membershipsAdded;

  /// Source memberships whose task already had the target.
  final int membershipsAlreadyPresent;

  /// Source memberships tombstoned (added + already present).
  final int membershipsTombstoned;
}

/// How much a tag is used, split by entity type. Tasks only for now.
final class TagUsage {
  const TagUsage({required this.tasks});

  final int tasks;

  int get total => tasks;
}
