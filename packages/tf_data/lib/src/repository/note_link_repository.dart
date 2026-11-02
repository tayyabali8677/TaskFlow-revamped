/// Links between notes and tasks (P5-T02, T12).
///
/// Two different things, kept apart on purpose:
///
/// * **Explicit links** (`note_task_links`): "this note is about that task",
///   made by the person from either side. A Class 5 membership with a
///   deterministic id (`noteTaskLinkId`), so linking twice, on one device or on
///   two, is one row, and linking again after unlinking revives it. It follows
///   the task: deleting a task tombstones its links.
/// * **Links in the text** (`taskflow://note/<id>`, `taskflow://task/<id>` in a
///   body): DERIVED from the bodies into the local-only `note_link_index` by
///   `NoteIndexer`. Backlinks and the "linked task count" are read from it.
///   Nothing about them is stored on a note.
library;

import 'package:drift/drift.dart';

import '../database.dart';
import 'note_indexer.dart';
import 'notes_ids.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes `note_task_links` and reads the derived link index.
final class NoteLinkRepository {
  NoteLinkRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  // ── explicit links ──────────────────────────────────────────────────────

  /// Links [noteId] to [taskId]. Both must be live. Idempotent; a removed link
  /// is revived (same id, new clock).
  Future<NoteTaskLinkRow> link(String noteId, String taskId) {
    return _db.transaction(() async {
      if (!await _live('notes', noteId)) {
        throw ArgumentError.value(noteId, 'noteId', 'is not a live note');
      }
      if (!await _live('tasks', taskId)) {
        throw ArgumentError.value(taskId, 'taskId', 'is not a live task');
      }
      final id = noteTaskLinkId(noteId, taskId);
      final existing = await _any(id);
      if (existing != null && existing.deletedAt == null) return existing;
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.noteTaskLinks).insert(
              NoteTaskLinksCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                noteId: noteId,
                taskId: taskId,
              ),
            );
      } else {
        await (_db.update(_db.noteTaskLinks)..where((l) => l.id.equals(id)))
            .write(
          NoteTaskLinksCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
          ),
        );
      }
      return (await _any(id))!;
    });
  }

  /// Removes a link (a tombstone). Returns whether there was one.
  Future<bool> unlink(String noteId, String taskId) async {
    final id = noteTaskLinkId(noteId, taskId);
    final existing = await _any(id);
    if (existing == null || existing.deletedAt != null) return false;
    await _tombstones.softDelete('note_task_links', id);
    return true;
  }

  Future<NoteTaskLinkRow?> _any(String id) =>
      (_db.select(_db.noteTaskLinks)..where((l) => l.id.equals(id)))
          .getSingleOrNull();

  Future<bool> _live(String table, String id) async => (await _db.customSelect(
        'SELECT 1 FROM $table WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(id)],
      ).get())
          .isNotEmpty;

  /// The live tasks explicitly linked to [noteId], by title.
  Future<List<TaskRow>> tasksOf(String noteId) async {
    final rows = await _db.customSelect(
      'SELECT t.* FROM tasks t JOIN note_task_links l ON l.task_id = t.id '
      'WHERE l.note_id = ? AND l.deleted_at IS NULL AND t.deleted_at IS NULL '
      'ORDER BY t.title, t.id',
      variables: [Variable<String>(noteId)],
      readsFrom: {_db.tasks, _db.noteTaskLinks},
    ).get();
    return [for (final r in rows) _db.tasks.map(r.data)];
  }

  /// The live notes explicitly linked to [taskId], newest edit first.
  Future<List<NoteRow>> notesOfTask(String taskId) async {
    final rows = await _db.customSelect(
      'SELECT n.* FROM notes n JOIN note_task_links l ON l.note_id = n.id '
      'WHERE l.task_id = ? AND l.deleted_at IS NULL AND n.deleted_at IS NULL '
      'ORDER BY n.updated_at DESC, n.id',
      variables: [Variable<String>(taskId)],
      readsFrom: {_db.notes, _db.noteTaskLinks},
    ).get();
    return [for (final r in rows) _db.notes.map(r.data)];
  }

  // ── links in the text (derived) ─────────────────────────────────────────

  /// The live notes whose body links to the note [noteId].
  Future<List<NoteRow>> backlinksOfNote(String noteId) =>
      _backlinks('note', noteId);

  /// The live notes whose body links to the task [taskId].
  Future<List<NoteRow>> backlinksOfTask(String taskId) =>
      _backlinks('task', taskId);

  Future<List<NoteRow>> _backlinks(String kind, String id) async {
    final rows = await _db.customSelect(
      'SELECT n.* FROM notes n JOIN note_link_index i '
      'ON i.source_note_id = n.id WHERE i.target_kind = ? AND i.target_id = ? '
      'AND n.deleted_at IS NULL ORDER BY n.updated_at DESC, n.id',
      variables: [Variable<String>(kind), Variable<String>(id)],
      readsFrom: {_db.notes, _db.noteLinkIndex},
    ).get();
    return [for (final r in rows) _db.notes.map(r.data)];
  }

  /// The ids of the live tasks [noteId] points at, by an explicit link or by a
  /// link in its text. A task that is deleted or missing does not count.
  Future<Set<String>> linkedTaskIds(String noteId) async {
    final rows = await _db.customSelect(
      'SELECT t.id AS id FROM tasks t WHERE t.deleted_at IS NULL AND ('
      'EXISTS (SELECT 1 FROM note_task_links l WHERE l.task_id = t.id '
      'AND l.note_id = ?1 AND l.deleted_at IS NULL) OR '
      'EXISTS (SELECT 1 FROM note_link_index i WHERE i.target_id = t.id '
      "AND i.target_kind = 'task' AND i.source_note_id = ?1))",
      variables: [Variable<String>(noteId)],
      readsFrom: {_db.tasks, _db.noteTaskLinks, _db.noteLinkIndex},
    ).get();
    return {for (final r in rows) r.read<String>('id')};
  }

  /// The "linked tasks" count of a note: derived, never stored.
  Future<int> linkedTaskCount(String noteId) async =>
      (await linkedTaskIds(noteId)).length;

  /// The live notes [noteId]'s text points at.
  Future<List<NoteRow>> outgoingNotes(String noteId) async {
    final rows = await _db.customSelect(
      'SELECT n.* FROM notes n JOIN note_link_index i ON i.target_id = n.id '
      "WHERE i.source_note_id = ? AND i.target_kind = 'note' "
      'AND n.deleted_at IS NULL ORDER BY n.title, n.id',
      variables: [Variable<String>(noteId)],
      readsFrom: {_db.notes, _db.noteLinkIndex},
    ).get();
    return [for (final r in rows) _db.notes.map(r.data)];
  }

  /// A fresh indexer over the same database (for callers that only hold the
  /// link repository).
  NoteIndexer get indexer => NoteIndexer(_db);
}
