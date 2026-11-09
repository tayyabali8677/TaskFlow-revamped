/// The derived indexes over note bodies: the FTS5 search index `notes_fts` and
/// the backlink index `note_link_index`.
///
/// Both are Class 3 (derived) and LOCAL-ONLY: never synced, never backed up.
/// They are a function of the live notes, so the one rule is: whenever a note
/// is created, edited, deleted, restored, applied from a peer or restored from
/// a backup, its entry is rewritten from the row. Nothing else writes them.
///
/// Where each trigger point lives:
///
/// * `NoteRepository` calls [indexNote] / [removeNote] inside the transaction
///   of every local write, delete and restore.
/// * The sync store calls [reindexIds] with every note id it applied (the
///   "rebuild on apply" rule: a remote edit, delete or revive changes the
///   body without going through the repository).
/// * `BackupService.restore` calls [rebuildAll] (the indexes are excluded from
///   the backup, so the restored notes need fresh ones).
/// * [repairStale] is the safety net (maintenance and start-up): it compares
///   every live note's clock with the clock stored in its index row and fixes
///   the difference, and drops entries of notes that are gone.
///
/// Search additionally joins the live `notes` row, so even a stale entry can
/// never show a deleted note.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';

/// Reads and rewrites `notes_fts` and `note_link_index`.
final class NoteIndexer {
  NoteIndexer(this._db);

  final TaskFlowDatabase _db;

  bool? _fts;

  /// Whether this SQLite build has the FTS5 index. Without it the link index
  /// still works and search falls back to scanning bodies.
  Future<bool> get ftsAvailable async {
    final cached = _fts;
    if (cached == true) return true;
    final row = await _db
        .customSelect(
          "SELECT 1 AS x FROM sqlite_master WHERE type = 'table' "
          "AND name = 'notes_fts'",
        )
        .get();
    return _fts = row.isNotEmpty;
  }

  /// The parsed document of [note]. A body that is not valid for its format is
  /// read as plain text, so a damaged note is still findable.
  static NoteDocument documentOf(NoteRow note) =>
      NoteDocument.tryParse(note.body, format: note.bodyFormat) ??
      NoteDocument.fromPlainText(note.body);

  /// Rewrites the entries of [note] (one transaction with the caller's).
  Future<void> indexNote(NoteRow note) => reindexRows([note]);

  /// Rewrites the entries of every row in [notes], which must be live.
  Future<void> reindexRows(List<NoteRow> notes) async {
    if (notes.isEmpty) return;
    await _db.transaction(() async {
      final ids = [for (final n in notes) n.id];
      await _deleteEntries(ids);
      final fts = await ftsAvailable;
      for (final n in notes) {
        final doc = documentOf(n);
        if (fts) {
          await _db.customInsert(
            'INSERT INTO notes_fts (title, body, note_id, hlc) '
            'VALUES (?, ?, ?, ?)',
            variables: [
              // Folded (P9-T05): the query side folds the same way.
              Variable<String>(foldText(n.title)),
              Variable<String>(foldText(doc.plainText)),
              Variable<String>(n.id),
              Variable<String>(n.hlc),
            ],
          );
        }
        final seen = <String>{};
        for (final ref in doc.links.refs) {
          if (ref.kind == 'note' && ref.id == n.id) continue;
          if (!seen.add('${ref.kind}|${ref.id}')) continue;
          await _db.customInsert(
            'INSERT OR IGNORE INTO note_link_index '
            '(source_note_id, target_kind, target_id) VALUES (?, ?, ?)',
            variables: [
              Variable<String>(n.id),
              Variable<String>(ref.kind),
              Variable<String>(ref.id),
            ],
          );
        }
      }
    });
  }

  /// Brings the stored clock of the entries of [ids] up to their notes' current
  /// clock WITHOUT rewriting the text. For a write that changed a note's
  /// metadata (its folder, its pin) and provably not its title or body: the
  /// entry's text is still right, only its clock moved on. Anything that may
  /// have changed the title or body must call [reindexRows] instead.
  Future<void> refreshClocks(Iterable<String> ids) async {
    if (!await ftsAvailable) return;
    final list = ids.toList();
    for (var i = 0; i < list.length; i += 400) {
      final chunk =
          list.sublist(i, i + 400 > list.length ? list.length : i + 400);
      final marks = List.filled(chunk.length, '?').join(', ');
      await _db.customStatement(
        'UPDATE notes_fts SET hlc = (SELECT n.hlc FROM notes n '
        'WHERE n.id = notes_fts.note_id) WHERE note_id IN ($marks)',
        chunk,
      );
    }
  }

  /// Removes the entries of the notes [ids].
  Future<void> removeNote(String id) => removeNotes([id]);

  Future<void> removeNotes(Iterable<String> ids) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    await _db.transaction(() => _deleteEntries(list));
  }

  /// Makes the entries of [ids] match the rows: a live note is rewritten, a
  /// deleted or missing one is removed. The sync store calls this with every
  /// note id of an applied batch.
  Future<void> reindexIds(Iterable<String> ids) async {
    final list = ids.toSet().toList();
    for (var i = 0; i < list.length; i += 400) {
      final chunk =
          list.sublist(i, i + 400 > list.length ? list.length : i + 400);
      final marks = List.filled(chunk.length, '?').join(', ');
      final rows = await _db.customSelect(
        'SELECT * FROM notes WHERE id IN ($marks) AND deleted_at IS NULL',
        variables: [for (final id in chunk) Variable<String>(id)],
      ).get();
      final live = [for (final r in rows) _db.notes.map(r.data)];
      final liveIds = {for (final n in live) n.id};
      await removeNotes(chunk.where((id) => !liveIds.contains(id)));
      await reindexRows(live);
    }
  }

  /// Drops both indexes and rebuilds them from the live notes.
  Future<void> rebuildAll() async {
    await _db.transaction(() async {
      if (await ftsAvailable)
        await _db.customStatement('DELETE FROM notes_fts');
      await _db.customStatement('DELETE FROM note_link_index');
      final rows = await _db
          .customSelect('SELECT * FROM notes WHERE deleted_at IS NULL')
          .get();
      final live = [for (final r in rows) _db.notes.map(r.data)];
      for (var i = 0; i < live.length; i += 400) {
        await reindexRows(
          live.sublist(i, i + 400 > live.length ? live.length : i + 400),
        );
      }
    });
  }

  /// Fixes whatever differs between the indexes and the notes: a live note
  /// with no entry or an entry from an older clock is rewritten, an entry of a
  /// note that is deleted or gone is removed. Returns how many notes needed
  /// attention. Without FTS5 the link index has no clock to compare, so this
  /// rebuilds it whole.
  Future<int> repairStale() async {
    return _db.transaction(() async {
      if (!await ftsAvailable) {
        final n = (await _db
                .customSelect('SELECT COUNT(*) AS n FROM notes '
                    'WHERE deleted_at IS NULL')
                .getSingle())
            .read<int>('n');
        await rebuildAll();
        return n;
      }
      final stale = await _db
          .customSelect(
            'SELECT n.id AS id FROM notes n '
            'LEFT JOIN (SELECT note_id, MAX(hlc) AS hlc, COUNT(*) AS c '
            'FROM notes_fts GROUP BY note_id) f ON f.note_id = n.id '
            'WHERE n.deleted_at IS NULL AND (f.note_id IS NULL OR f.hlc <> n.hlc '
            'OR f.c > 1)',
          )
          .get();
      final gone = await _db
          .customSelect(
            'SELECT DISTINCT note_id AS id FROM notes_fts WHERE note_id NOT IN '
            '(SELECT id FROM notes WHERE deleted_at IS NULL)',
          )
          .get();
      final orphanLinks = await _db
          .customSelect(
            'SELECT DISTINCT source_note_id AS id FROM note_link_index '
            'WHERE source_note_id NOT IN '
            '(SELECT id FROM notes WHERE deleted_at IS NULL)',
          )
          .get();
      final ids = <String>{
        for (final r in [...stale, ...gone, ...orphanLinks])
          r.read<String>('id'),
      };
      await reindexIds(ids);
      return ids.length;
    });
  }

  /// Whether every live note has exactly one current entry and nothing else
  /// is indexed. For tests and the health screen.
  Future<bool> isConsistent() async {
    if (!await ftsAvailable) return true;
    final bad = await _db
        .customSelect(
          'SELECT '
          '(SELECT COUNT(*) FROM notes n LEFT JOIN notes_fts f '
          'ON f.note_id = n.id AND f.hlc = n.hlc '
          'WHERE n.deleted_at IS NULL AND f.note_id IS NULL) AS missing, '
          '(SELECT COUNT(*) FROM notes_fts WHERE note_id NOT IN '
          '(SELECT id FROM notes WHERE deleted_at IS NULL)) AS extra, '
          '(SELECT COUNT(*) FROM (SELECT note_id FROM notes_fts '
          'GROUP BY note_id HAVING COUNT(*) > 1)) AS dup, '
          '(SELECT COUNT(*) FROM note_link_index WHERE source_note_id NOT IN '
          '(SELECT id FROM notes WHERE deleted_at IS NULL)) AS orphan',
        )
        .getSingle();
    return bad.read<int>('missing') == 0 &&
        bad.read<int>('extra') == 0 &&
        bad.read<int>('dup') == 0 &&
        bad.read<int>('orphan') == 0;
  }

  Future<void> _deleteEntries(List<String> ids) async {
    for (var i = 0; i < ids.length; i += 400) {
      final chunk = ids.sublist(i, i + 400 > ids.length ? ids.length : i + 400);
      final marks = List.filled(chunk.length, '?').join(', ');
      final vars = [for (final id in chunk) id];
      if (await ftsAvailable) {
        await _db.customStatement(
          'DELETE FROM notes_fts WHERE note_id IN ($marks)',
          vars,
        );
      }
      await _db.customStatement(
        'DELETE FROM note_link_index WHERE source_note_id IN ($marks)',
        vars,
      );
    }
  }
}
