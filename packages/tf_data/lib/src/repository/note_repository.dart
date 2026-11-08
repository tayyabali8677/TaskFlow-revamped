/// Notes (P5-T02, S-51, S-52).
///
/// A note's body is stored, never summarised: word count, excerpt, headings,
/// checklist progress and links are all computed from it by `NoteDocument`
/// (Class 3). Saving goes through [NoteRepository.saveBody], which applies the
/// version policy, and every write that changes what a note says rewrites its
/// search and backlink entries in the same transaction (`NoteIndexer`).
///
/// Deleting a note tombstones it with its versions, tags and task links
/// (`TombstoneService`), removes it from the indexes, and returns the delete's
/// clock so [NoteRepository.restore] can undo exactly that delete and index the
/// note again.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'note_folder_repository.dart';
import 'note_indexer.dart';
import 'notes_ids.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Sort keys of [NoteRepository.list].
enum NoteSort { updated, created, title }

/// Which notes [NoteRepository.list] returns.
final class NoteFilter {
  const NoteFilter({
    this.folderId,
    this.includeSubfolders = false,
    this.unfiled = false,
    this.tagId,
    this.pinnedOnly = false,
  });

  /// Only notes in this folder (a folder that is deleted or missing has no
  /// notes: its notes read as unfiled).
  final String? folderId;

  /// With [folderId]: also the notes of every folder below it.
  final bool includeSubfolders;

  /// Only notes at the root: no folder, or a folder that is deleted or gone.
  final bool unfiled;

  /// Only notes carrying this tag.
  final String? tagId;

  final bool pinnedOnly;
}

/// What [NoteRepository.saveBody] did.
final class NoteSaveResult {
  const NoteSaveResult({
    required this.note,
    required this.changed,
    required this.versionId,
  });

  final NoteRow note;

  /// False when nothing differed from what is stored: no write, no clock.
  final bool changed;

  /// The version the policy took, if any.
  final String? versionId;
}

/// Reads and writes `notes` and `note_tags`.
final class NoteRepository {
  NoteRepository(this._db, this._sync, this._tombstones, {NoteIndexer? indexer})
      : indexer = indexer ?? NoteIndexer(_db);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// The derived indexes this repository keeps in step with the rows.
  final NoteIndexer indexer;

  // ── reads ───────────────────────────────────────────────────────────────

  Future<NoteRow?> find(String id) => (_db.select(_db.notes)
        ..where((n) => n.id.equals(id) & n.deletedAt.isNull()))
      .getSingleOrNull();

  Future<List<NoteRow>> list({
    NoteFilter filter = const NoteFilter(),
    NoteSort sort = NoteSort.updated,
    bool descending = true,
    bool pinnedFirst = true,
    int? limit,
  }) async =>
      (await _listQuery(filter, sort, descending, pinnedFirst, limit)).get();

  /// Live query: re-emits when a note, a folder or a tag membership changes.
  Stream<List<NoteRow>> watchList({
    NoteFilter filter = const NoteFilter(),
    NoteSort sort = NoteSort.updated,
    bool descending = true,
    bool pinnedFirst = true,
  }) async* {
    Future<List<NoteRow>> read() => list(
          filter: filter,
          sort: sort,
          descending: descending,
          pinnedFirst: pinnedFirst,
        );
    yield await read();
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.notes, _db.noteFolders, _db.noteTags]),
    )) {
      yield await read();
    }
  }

  /// One live note, re-emitted when it changes; null once it is deleted.
  /// Reads that single row, not the whole table: every link card and the
  /// editor itself watch a note, and a save must not make each of them read
  /// every body in the library.
  Stream<NoteRow?> watchOne(String id) => (_db.select(_db.notes)
        ..where((n) => n.id.equals(id) & n.deletedAt.isNull()))
      .watchSingleOrNull();

  Future<Selectable<NoteRow>> _listQuery(
    NoteFilter filter,
    NoteSort sort,
    bool descending,
    bool pinnedFirst,
    int? limit,
  ) async {
    final where = <String>['n.deleted_at IS NULL'];
    final vars = <Variable<Object>>[];
    if (filter.pinnedOnly) where.add('n.pinned = 1');
    if (filter.unfiled) {
      where.add('(n.folder_id IS NULL OR n.folder_id NOT IN '
          '(SELECT id FROM note_folders WHERE deleted_at IS NULL))');
    } else if (filter.folderId != null) {
      var ids = <String>[filter.folderId!];
      if (filter.includeSubfolders) {
        final tree = await NoteFolderRepository(_db, _sync, _tombstones).tree();
        if (tree.contains(filter.folderId!)) {
          ids = [filter.folderId!, ...tree.descendants(filter.folderId!)];
        }
      }
      where.add('n.folder_id IN (${List.filled(ids.length, '?').join(', ')}) '
          'AND n.folder_id IN '
          '(SELECT id FROM note_folders WHERE deleted_at IS NULL)');
      vars.addAll([for (final id in ids) Variable<String>(id)]);
    }
    if (filter.tagId != null) {
      where.add('n.id IN (SELECT note_id FROM note_tags '
          'WHERE tag_id = ? AND deleted_at IS NULL)');
      vars.add(Variable<String>(filter.tagId!));
    }
    final dir = descending ? 'DESC' : 'ASC';
    final key = switch (sort) {
      NoteSort.updated => 'n.updated_at $dir',
      NoteSort.created => 'n.created_at $dir',
      NoteSort.title => "n.title COLLATE NOCASE $dir",
    };
    final sql = 'SELECT n.* FROM notes n WHERE ${where.join(' AND ')} '
        'ORDER BY ${pinnedFirst ? 'n.pinned DESC, ' : ''}$key, n.id'
        '${limit == null ? '' : ' LIMIT $limit'}';
    return _db.customSelect(sql, variables: vars, readsFrom: {
      _db.notes,
      _db.noteFolders,
      _db.noteTags,
    }).map((row) => _db.notes.map(row.data));
  }

  /// Live notes per folder id (a note in a deleted or missing folder counts
  /// as unfiled) and the unfiled count, with each folder's own notes only.
  Future<({Map<String, int> perFolder, int unfiled})> counts() async {
    final folders = await NoteFolderRepository(_db, _sync, _tombstones).list();
    final tree = NoteFolderRepository.treeOf(folders);
    final rows = await _db.customSelect(
      'SELECT folder_id FROM notes WHERE deleted_at IS NULL',
      readsFrom: {_db.notes},
    ).get();
    final c =
        tree.noteCounts([for (final r in rows) r.read<String?>('folder_id')]);
    return (perFolder: c.perFolder, unfiled: c.root);
  }

  /// A note's derived summary: everything the list needs that comes from the
  /// body. Parsing is cheap but not free, so lists ask for it per page.
  static NoteSummary summaryOf(NoteRow note, {int excerptLength = 160}) {
    final doc = NoteIndexer.documentOf(note);
    return NoteSummary(
      note: note,
      excerpt: doc.excerpt(maxLength: excerptLength),
      wordCount: doc.wordCount,
      checklist: doc.checklist,
    );
  }

  // ── writes ──────────────────────────────────────────────────────────────

  /// Creates a note. A body that does not parse in its format is refused with
  /// [ArgumentError] before anything is written.
  Future<NoteRow> create({
    String title = '',
    String? body,
    String bodyFormat = bodyFormatDeltaV1,
    String? folderId,
    String? icon,
    String? colour,
    bool pinned = false,
  }) async {
    final text = body ?? emptyDeltaBody;
    _checkBody(text, bodyFormat);
    return _db.transaction(() async {
      if (folderId != null &&
          await NoteFolderRepository(_db, _sync, _tombstones).find(folderId) ==
              null) {
        throw ArgumentError.value(folderId, 'folderId', 'is not a live folder');
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.notes).insert(
            NotesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              createdAt: _sync.nowMillis,
              folderId: Value(folderId),
              title: Value(title),
              icon: Value(icon),
              colour: Value(colour),
              pinned: Value(pinned),
              body: Value(text),
              bodyFormat: Value(bodyFormat),
            ),
          );
      final note = (await find(id))!;
      await indexer.indexNote(note);
      return note;
    });
  }

  /// Saves the body (and optionally the title) of [id].
  ///
  /// Nothing differs from what is stored: no write and no clock (the save
  /// machine's retry of a save that did land is therefore harmless). Otherwise
  /// the note is written, a version is taken when `VersionPolicy` says so
  /// (always for [VersionReason.manual]), and the indexes are rewritten, in
  /// one transaction. A malformed body is refused with [ArgumentError].
  ///
  /// [baseBody] is the body the caller built [body] on (what it last read or
  /// wrote). When the stored body is something else, another device changed
  /// the note in between, and this write would replace its text without any
  /// conflict being recorded (the clock says the write follows what it read).
  /// The stored text is then kept as a `conflict_loser` version first.
  ///
  /// A note with no history yet gets its current text as a first version
  /// before an edit replaces it, so the text a note had when it was first
  /// edited is never the one thing that cannot be restored.
  Future<NoteSaveResult> saveBody(
    String id,
    String body, {
    String? title,
    VersionReason reason = VersionReason.autosave,
    String? baseBody,
  }) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Note $id does not exist or is deleted.');
      }
      _checkBody(body, existing.bodyFormat);
      final bodyChanged = body != existing.body;
      final titleChanged = title != null && title != existing.title;
      if (!bodyChanged && !titleChanged && reason != VersionReason.manual) {
        return NoteSaveResult(note: existing, changed: false, versionId: null);
      }
      final noHistory = await _latestVersion(id) == null;
      if (bodyChanged) {
        final foreign = baseBody != null && baseBody != existing.body;
        if (foreign) {
          await _keepIfNew(existing, VersionReason.conflictLoser);
        } else if (noHistory && !NoteIndexer.documentOf(existing).isEmpty) {
          await _keepIfNew(existing, VersionReason.autosave);
        }
      }
      var note = existing;
      if (bodyChanged || titleChanged) {
        final stamp = _sync.stamp();
        await (_db.update(_db.notes)..where((n) => n.id.equals(id))).write(
          NotesCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            body: bodyChanged ? Value(body) : const Value.absent(),
            title: titleChanged ? Value(title) : const Value.absent(),
          ),
        );
        note = (await find(id))!;
      }

      final last = await _latestVersion(id);
      final take = VersionPolicy.shouldSnapshot(
        newBody: body,
        nowMillis: _sync.nowMillis,
        reason: reason,
        format: note.bodyFormat,
        last: last == null || noHistory
            ? null
            : LastVersion(savedAt: last.savedAt, body: last.body),
      );
      String? versionId;
      if (take) versionId = await _insertVersion(note, reason);
      await indexer.indexNote(note);
      return NoteSaveResult(
        note: note,
        changed: bodyChanged || titleChanged,
        versionId: versionId,
      );
    });
  }

  /// Changes the metadata of [id]; absent values are left alone, unchanged
  /// ones are not rewritten.
  Future<NoteRow> setMeta(
    String id, {
    Value<String> title = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<bool> pinned = const Value.absent(),
  }) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Note $id does not exist or is deleted.');
      }
      final changed = (title.present && title.value != existing.title) ||
          (icon.present && icon.value != existing.icon) ||
          (colour.present && colour.value != existing.colour) ||
          (pinned.present && pinned.value != existing.pinned);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.notes)..where((n) => n.id.equals(id))).write(
        NotesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          title: title,
          icon: icon,
          colour: colour,
          pinned: pinned,
        ),
      );
      final note = (await find(id))!;
      if (title.present) {
        await indexer.indexNote(note);
      } else {
        // The text is unchanged; only the clock moved on.
        await indexer.refreshClocks([id]);
      }
      return note;
    });
  }

  Future<NoteRow> pin(String id, {bool pinned = true}) =>
      setMeta(id, pinned: Value(pinned));

  /// Moves [id] into [folderId] (null: the root). The folder must be live.
  Future<NoteRow> move(String id, String? folderId) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Note $id does not exist or is deleted.');
      }
      if (folderId != null &&
          await NoteFolderRepository(_db, _sync, _tombstones).find(folderId) ==
              null) {
        throw ArgumentError.value(folderId, 'folderId', 'is not a live folder');
      }
      if (existing.folderId == folderId) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.notes)..where((n) => n.id.equals(id))).write(
        NotesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          folderId: Value(folderId),
        ),
      );
      await indexer.refreshClocks([id]);
      return (await find(id))!;
    });
  }

  /// Copies [id] (body, metadata, folder and tags; not the history or the
  /// explicit task links) into a new note titled [title], in one transaction.
  Future<NoteRow> duplicate(String id, {required String title}) {
    return _db.transaction(() async {
      final source = await find(id);
      if (source == null) {
        throw StateError('Note $id does not exist or is deleted.');
      }
      final copy = await create(
        title: title,
        body: source.body,
        bodyFormat: source.bodyFormat,
        folderId: source.folderId != null &&
                await NoteFolderRepository(_db, _sync, _tombstones)
                        .find(source.folderId!) !=
                    null
            ? source.folderId
            : null,
        icon: source.icon,
        colour: source.colour,
      );
      await setTags(copy.id, (await tagIdsOf(id)).toSet());
      return copy;
    });
  }

  /// Soft-deletes the note with its versions, tags and task links, removes it
  /// from the search and backlink indexes, in one transaction. The result's
  /// `deleteHlc` is what [restore] needs.
  Future<SubtreeCounts> delete(String id) {
    return _db.transaction(() async {
      final counts = await _tombstones.softDelete('notes', id);
      await indexer.removeNote(id);
      return counts;
    });
  }

  /// What [delete] of [id] would remove (for the confirm dialog).
  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('notes', id);

  /// Undoes [delete]: revives the note and everything that delete took, and
  /// indexes the note again, in one transaction.
  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) {
    return _tombstones.restore(
      'notes',
      id,
      expectedHlc: expectedHlc,
      inTransaction: () => indexer.reindexIds([id]),
    );
  }

  // ── tags ────────────────────────────────────────────────────────────────

  Future<List<String>> tagIdsOf(String noteId) async {
    final rows = await (_db.select(_db.noteTags)
          ..where((t) => t.noteId.equals(noteId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.tagId)]))
        .get();
    return [for (final r in rows) r.tagId];
  }

  Future<List<TagRow>> tagsOf(String noteId) async {
    final rows = await _db.customSelect(
      'SELECT t.* FROM tags t JOIN note_tags nt ON nt.tag_id = t.id '
      'WHERE nt.note_id = ? AND nt.deleted_at IS NULL AND t.deleted_at IS NULL '
      'ORDER BY t.name, t.id',
      variables: [Variable<String>(noteId)],
      readsFrom: {_db.tags, _db.noteTags},
    ).get();
    return [for (final r in rows) _db.tags.map(r.data)];
  }

  /// The tags of [noteId], re-emitted when a membership or a tag changes.
  Stream<List<TagRow>> watchTagsOf(String noteId) async* {
    yield await tagsOf(noteId);
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.noteTags, _db.tags]),
    )) {
      yield await tagsOf(noteId);
    }
  }

  /// Live note ids carrying [tagId].
  Future<List<String>> noteIdsWithTag(String tagId) async {
    final rows = await (_db.select(_db.noteTags)
          ..where((t) => t.tagId.equals(tagId) & t.deletedAt.isNull()))
        .get();
    return [for (final r in rows) r.noteId];
  }

  /// Tags [tagId] onto [noteId]. Idempotent; a removed membership is revived
  /// (same deterministic id, new clock).
  Future<void> addTag(String noteId, String tagId) {
    return _db.transaction(() async {
      await _requireLive(noteId, tagId);
      await _ensureTag(noteId, tagId, _sync.stamp());
    });
  }

  Future<void> removeTag(String noteId, String tagId) async {
    final id = noteTagId(noteId, tagId);
    final row = await (_db.select(_db.noteTags)
          ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (row == null) return;
    await _tombstones.softDelete('note_tags', id);
  }

  /// Makes the live tags of [noteId] exactly [tagIds], writing only the
  /// difference, in one transaction. Throws [ArgumentError] before writing if
  /// the note or a tag is missing or deleted.
  Future<void> setTags(String noteId, Set<String> tagIds) {
    return _db.transaction(() async {
      if (await find(noteId) == null) {
        throw ArgumentError.value(noteId, 'noteId', 'is not a live note');
      }
      if (tagIds.isNotEmpty) {
        final live = await (_db.select(_db.tags)
              ..where((t) => t.id.isIn(tagIds) & t.deletedAt.isNull()))
            .get();
        final missing = tagIds.difference({for (final t in live) t.id});
        if (missing.isNotEmpty) {
          throw ArgumentError.value(
              missing.toList(), 'tagIds', 'are not live tags');
        }
      }
      final current = (await tagIdsOf(noteId)).toSet();
      final toAdd = tagIds.difference(current);
      final stamp = toAdd.isEmpty ? null : _sync.stamp();
      for (final tagId in toAdd) {
        await _ensureTag(noteId, tagId, stamp!);
      }
      for (final tagId in current.difference(tagIds)) {
        await _tombstones.softDelete('note_tags', noteTagId(noteId, tagId));
      }
    });
  }

  Future<void> _requireLive(String noteId, String tagId) async {
    if (await find(noteId) == null) {
      throw ArgumentError.value(noteId, 'noteId', 'is not a live note');
    }
    final tag = await (_db.select(_db.tags)
          ..where((t) => t.id.equals(tagId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (tag == null) {
      throw ArgumentError.value(tagId, 'tagId', 'is not a live tag');
    }
  }

  Future<void> _ensureTag(String noteId, String tagId, Stamp stamp) async {
    final id = noteTagId(noteId, tagId);
    final existing = await (_db.select(_db.noteTags)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (existing == null) {
      await _db.into(_db.noteTags).insert(
            NoteTagsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              noteId: noteId,
              tagId: tagId,
            ),
          );
    } else if (existing.deletedAt != null) {
      await (_db.update(_db.noteTags)..where((t) => t.id.equals(id))).write(
        NoteTagsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          deletedAt: const Value(null),
        ),
      );
    }
  }

  // ── versions (shared with NoteVersionRepository) ────────────────────────

  Future<NoteVersionRow?> _latestVersion(String noteId) =>
      (_db.select(_db.noteVersions)
            ..where((v) => v.noteId.equals(noteId) & v.deletedAt.isNull())
            ..orderBy([
              (v) => OrderingTerm.desc(v.savedAt),
              (v) => OrderingTerm.desc(v.id),
            ])
            ..limit(1))
          .getSingleOrNull();

  /// Keeps the stored state of [note] as a version stamped with the time it
  /// was written, unless a live version already holds exactly that body.
  Future<void> _keepIfNew(NoteRow note, VersionReason reason) async {
    final held = await _db.customSelect(
      'SELECT 1 AS x FROM note_versions WHERE note_id = ? AND body = ? '
      'AND deleted_at IS NULL LIMIT 1',
      variables: [Variable<String>(note.id), Variable<String>(note.body)],
      readsFrom: {_db.noteVersions},
    ).get();
    if (held.isNotEmpty) return;
    final now = _sync.nowMillis;
    await _insertVersion(
      note,
      reason,
      savedAt: note.updatedAt < now ? note.updatedAt : now,
    );
  }

  Future<String> _insertVersion(
    NoteRow note,
    VersionReason reason, {
    int? savedAt,
  }) async {
    final stamp = _sync.stamp();
    final id = Uuid.v7().toString();
    await _db.into(_db.noteVersions).insert(
          NoteVersionsCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            noteId: note.id,
            title: Value(note.title),
            body: note.body,
            bodyFormat: Value(note.bodyFormat),
            savedAt: savedAt ?? _sync.nowMillis,
            reason: reason.dbValue,
          ),
        );
    return id;
  }

  static void _checkBody(String body, String format) {
    if (format == bodyFormatDeltaV1 && NoteDocument.tryParse(body) == null) {
      throw ArgumentError.value(
          body, 'body', 'is not a valid $format document');
    }
  }
}

/// A note with what the list shows of its body, all derived.
final class NoteSummary {
  const NoteSummary({
    required this.note,
    required this.excerpt,
    required this.wordCount,
    required this.checklist,
  });

  final NoteRow note;
  final String excerpt;
  final int wordCount;
  final ChecklistProgress checklist;
}
