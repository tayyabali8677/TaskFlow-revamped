/// Note folders (P5-T02, S-53).
///
/// A folder is a Class 1 row whose `parent_id` is a SOFT reference (see
/// `tables_p5.dart`): two devices can each do something valid offline that
/// together builds a cycle, or leaves a folder under one the other deleted.
/// Every reader goes through `FolderTree`, which repairs both the same way on
/// every device (an orphan shows at the root, a cycle is cut at its smallest
/// id); this repository additionally refuses to CREATE a cycle locally.
///
/// **Deleting a folder never deletes notes.** Its notes go to the root and its
/// child folders move up to its own parent, in the same transaction as the
/// folder's tombstone. [FolderDeleteResult] records exactly what moved so
/// [NoteFolderRepository.restoreDeleted] can put it all back, and only what is
/// still where the delete left it.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'note_indexer.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// What [NoteFolderRepository.delete] did, kept so the delete can be undone.
final class FolderDeleteResult {
  const FolderDeleteResult({
    required this.folderId,
    required this.deleteHlc,
    required this.moveHlc,
    required this.parentId,
    required this.movedNoteIds,
    required this.movedFolderIds,
  });

  final String folderId;

  /// The clock the folder's tombstone carries (`restore`'s `expectedHlc`).
  final String deleteHlc;

  /// The clock every moved note and folder carries. An undo moves back only
  /// the rows still carrying it, so an edit made since is never overwritten.
  final String moveHlc;

  /// Where the child folders went (the deleted folder's own parent; null is the
  /// root).
  final String? parentId;

  final List<String> movedNoteIds;
  final List<String> movedFolderIds;
}

/// Reads and writes `note_folders`.
final class NoteFolderRepository {
  NoteFolderRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  // ── reads ───────────────────────────────────────────────────────────────

  Future<NoteFolderData?> find(String id) => (_db.select(_db.noteFolders)
        ..where((f) => f.id.equals(id) & f.deletedAt.isNull()))
      .getSingleOrNull();

  /// Every live folder, by parent then position then name.
  Future<List<NoteFolderData>> list() => _listQuery().get();

  Stream<List<NoteFolderData>> watchAll() => _listQuery().watch();

  SimpleSelectStatement<$NoteFoldersTable, NoteFolderData> _listQuery() =>
      _db.select(_db.noteFolders)
        ..where((f) => f.deletedAt.isNull())
        ..orderBy([
          (f) => OrderingTerm.asc(f.position),
          (f) => OrderingTerm.asc(f.name),
          (f) => OrderingTerm.asc(f.id),
        ]);

  /// The folder tree as every device draws it (orphans at the root, cycles
  /// cut deterministically).
  Future<FolderTree> tree() async => treeOf(await list());

  /// A [FolderTree] over [folders].
  static FolderTree treeOf(Iterable<NoteFolderData> folders) => FolderTree([
        for (final f in folders)
          NoteFolderRow(
            id: f.id,
            name: f.name,
            parentId: f.parentId,
            position: f.position,
          ),
      ]);

  // ── writes ──────────────────────────────────────────────────────────────

  Future<NoteFolderData> create({
    required String name,
    String? parentId,
    String? icon,
    String? colour,
    int? position,
  }) async {
    _checkName(name);
    return _db.transaction(() async {
      if (parentId != null && await find(parentId) == null) {
        throw ArgumentError.value(parentId, 'parentId', 'is not a live folder');
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.noteFolders).insert(
            NoteFoldersCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: name.trim(),
              parentId: Value(parentId),
              icon: Value(icon),
              colour: Value(colour),
              position: Value(position ?? await _nextPosition(parentId)),
            ),
          );
      return (await find(id))!;
    });
  }

  Future<NoteFolderData> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> colour = const Value.absent(),
  }) async {
    if (name.present) _checkName(name.value);
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Folder $id does not exist or is deleted.');
      }
      final newName = name.present ? name.value.trim() : existing.name;
      final changed = newName != existing.name ||
          (icon.present && icon.value != existing.icon) ||
          (colour.present && colour.value != existing.colour);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.noteFolders)..where((f) => f.id.equals(id))).write(
        NoteFoldersCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name.present ? Value(newName) : const Value.absent(),
          icon: icon,
          colour: colour,
        ),
      );
      return (await find(id))!;
    });
  }

  /// Moves [id] under [newParentId] (null: the root), last among its new
  /// siblings. Refused with [ArgumentError] when it would create a cycle (a
  /// folder under itself or one of its descendants) or the parent is not a
  /// live folder.
  Future<NoteFolderData> move(String id, String? newParentId) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Folder $id does not exist or is deleted.');
      }
      if (newParentId != null && await find(newParentId) == null) {
        throw ArgumentError.value(
            newParentId, 'newParentId', 'is not a live folder');
      }
      final tree = await this.tree();
      if (tree.wouldCycle(id, newParentId)) {
        throw ArgumentError.value(
            newParentId, 'newParentId', 'would put a folder inside itself');
      }
      // Compared as the tree sees it: a folder that already sits under that
      // parent (after orphan repair) is not rewritten.
      if (tree.parentOf(id) == newParentId &&
          existing.parentId == newParentId) {
        return existing;
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.noteFolders)..where((f) => f.id.equals(id))).write(
        NoteFoldersCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          parentId: Value(newParentId),
          position: Value(await _nextPosition(newParentId)),
        ),
      );
      return (await find(id))!;
    });
  }

  /// Renumbers the children of [parentId] in [orderedIds] 0..n-1 in one
  /// transaction and one clock reading; unmoved folders are not rewritten.
  Future<void> reorder(String? parentId, List<String> orderedIds) async {
    if (orderedIds.toSet().length != orderedIds.length) {
      throw ArgumentError.value(orderedIds, 'orderedIds', 'has duplicates');
    }
    return _db.transaction(() async {
      final rows = await (_db.select(_db.noteFolders)
            ..where((f) => f.id.isIn(orderedIds) & f.deletedAt.isNull()))
          .get();
      final byId = {for (final r in rows) r.id: r};
      final missing = orderedIds.where((id) => !byId.containsKey(id)).toList();
      if (missing.isNotEmpty) {
        throw ArgumentError.value(
            missing, 'orderedIds', 'are not live folders');
      }
      final stamp = _sync.stamp();
      for (var i = 0; i < orderedIds.length; i++) {
        final row = byId[orderedIds[i]]!;
        if (row.position == i && row.parentId == parentId) continue;
        await (_db.update(_db.noteFolders)
              ..where((f) => f.id.equals(orderedIds[i])))
            .write(
          NoteFoldersCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            position: Value(i),
            parentId: Value(parentId),
          ),
        );
      }
    });
  }

  /// Deletes the folder and nothing else: its notes go to the root and its
  /// child folders move up to its parent, then the folder alone is
  /// tombstoned, all in one transaction. A failure leaves everything as it
  /// was.
  Future<FolderDeleteResult> delete(String id) {
    return _db.transaction(() async {
      final folder = await find(id);
      if (folder == null) {
        throw StateError('Folder $id does not exist or is deleted.');
      }
      final tree = await this.tree();
      final plan = tree.planDelete(id);
      final parent = plan.newParentId;
      final moveStamp = _sync.stamp();

      final noteRows = await _db.customSelect(
        'SELECT id FROM notes WHERE folder_id = ? AND deleted_at IS NULL '
        'ORDER BY id',
        variables: [Variable<String>(id)],
        readsFrom: {_db.notes},
      ).get();
      final noteIds = [for (final r in noteRows) r.read<String>('id')];
      for (final noteId in noteIds) {
        await (_db.update(_db.notes)..where((n) => n.id.equals(noteId))).write(
          NotesCompanion(
            hlc: Value(moveStamp.hlcSql),
            updatedAt: Value(moveStamp.updatedAt),
            lastDeviceId: Value(moveStamp.deviceSql),
            folderId: const Value(null),
          ),
        );
      }

      await NoteIndexer(_db).refreshClocks(noteIds);

      // Every live row that names the folder as its parent, whether or not the
      // tree drew it there (a cycle repair can differ from the raw column).
      final childRows = await _db.customSelect(
        'SELECT id FROM note_folders WHERE parent_id = ? '
        'AND deleted_at IS NULL ORDER BY id',
        variables: [Variable<String>(id)],
        readsFrom: {_db.noteFolders},
      ).get();
      final childIds = [for (final r in childRows) r.read<String>('id')];
      for (final childId in childIds) {
        await (_db.update(_db.noteFolders)..where((f) => f.id.equals(childId)))
            .write(
          NoteFoldersCompanion(
            hlc: Value(moveStamp.hlcSql),
            updatedAt: Value(moveStamp.updatedAt),
            lastDeviceId: Value(moveStamp.deviceSql),
            parentId: Value(parent == childId ? null : parent),
          ),
        );
      }

      final counts = await _tombstones.softDelete('note_folders', id);
      return FolderDeleteResult(
        folderId: id,
        deleteHlc: counts.deleteHlc!,
        moveHlc: moveStamp.hlcSql,
        parentId: parent,
        movedNoteIds: noteIds,
        movedFolderIds: childIds,
      );
    });
  }

  /// Undoes [delete]: revives the folder and moves back the notes and child
  /// folders that are still where the delete left them (an edit made since,
  /// anywhere, keeps its row where it is). Refused with [RestoreRefused] when
  /// the folder itself was changed since.
  Future<void> restoreDeleted(FolderDeleteResult result) {
    return _db.transaction(() async {
      await _tombstones.restore(
        'note_folders',
        result.folderId,
        expectedHlc: result.deleteHlc,
      );
      final stamp = _sync.stamp();
      for (final noteId in result.movedNoteIds) {
        await _db.customUpdate(
          'UPDATE notes SET folder_id = ?, hlc = ?, updated_at = ?, '
          'last_device_id = ? WHERE id = ? AND hlc = ? '
          'AND deleted_at IS NULL',
          variables: [
            Variable<String>(result.folderId),
            Variable<String>(stamp.hlcSql),
            Variable<int>(stamp.updatedAt),
            Variable<String>(stamp.deviceSql),
            Variable<String>(noteId),
            Variable<String>(result.moveHlc),
          ],
          updates: {_db.notes},
          updateKind: UpdateKind.update,
        );
      }
      await NoteIndexer(_db).refreshClocks(result.movedNoteIds);
      for (final childId in result.movedFolderIds) {
        await _db.customUpdate(
          'UPDATE note_folders SET parent_id = ?, hlc = ?, updated_at = ?, '
          'last_device_id = ? WHERE id = ? AND hlc = ? '
          'AND deleted_at IS NULL',
          variables: [
            Variable<String>(result.folderId),
            Variable<String>(stamp.hlcSql),
            Variable<int>(stamp.updatedAt),
            Variable<String>(stamp.deviceSql),
            Variable<String>(childId),
            Variable<String>(result.moveHlc),
          ],
          updates: {_db.noteFolders},
          updateKind: UpdateKind.update,
        );
      }
    });
  }

  Future<int> _nextPosition(String? parentId) async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS p FROM note_folders '
      'WHERE parent_id IS ? AND deleted_at IS NULL',
      variables: [Variable<String>(parentId)],
      readsFrom: {_db.noteFolders},
    ).getSingle();
    return row.read<int>('p');
  }

  static void _checkName(String name) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
  }
}
