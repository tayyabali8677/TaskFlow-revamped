/// Note history (P5-T02, S-54).
///
/// A version is an append-only snapshot (Class 2). The repository adds three
/// things the table cannot: a restore that is itself reversible (it first
/// writes a `pre_restore` version of what it is about to overwrite), the
/// retention job that thins old snapshots by tombstoning them, and the bridge
/// from the sync engine's conflict list to history: when two devices edited
/// one body the loser is kept in `sync_conflict`, and
/// [NoteVersionRepository.keepConflictAsVersion] turns it into a
/// `conflict_loser` version the person can read and restore.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'note_indexer.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// What [NoteVersionRepository.restore] did.
final class RestoreVersionResult {
  const RestoreVersionResult({
    required this.note,
    required this.changed,
    required this.preRestoreVersionId,
  });

  final NoteRow note;

  /// False when the note already said what the version says: nothing written.
  final bool changed;

  /// The version holding what the restore overwrote (a new `pre_restore`
  /// snapshot, or the newest existing version when that already held it).
  final String? preRestoreVersionId;
}

/// A body that lost a concurrent edit, waiting in the sync conflict list.
final class NoteBodyConflict {
  const NoteBodyConflict({
    required this.id,
    required this.noteId,
    required this.lostBody,
    required this.lostHlc,
    required this.keptHlc,
    required this.createdAt,
  });

  final String id;
  final String noteId;
  final String lostBody;
  final String lostHlc;
  final String keptHlc;
  final int createdAt;
}

/// Reads and writes `note_versions`.
final class NoteVersionRepository {
  NoteVersionRepository(
    this._db,
    this._sync,
    this._tombstones, {
    NoteIndexer? indexer,
  }) : _indexer = indexer ?? NoteIndexer(_db);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;
  final NoteIndexer _indexer;

  // ── reads ───────────────────────────────────────────────────────────────

  Future<NoteVersionRow?> find(String id) => (_db.select(_db.noteVersions)
        ..where((v) => v.id.equals(id) & v.deletedAt.isNull()))
      .getSingleOrNull();

  /// The live versions of [noteId], newest first.
  Future<List<NoteVersionRow>> list(String noteId, {int? limit}) =>
      _listQuery(noteId, limit).get();

  Stream<List<NoteVersionRow>> watchList(String noteId) =>
      _listQuery(noteId, null).watch();

  SimpleSelectStatement<$NoteVersionsTable, NoteVersionRow> _listQuery(
    String noteId,
    int? limit,
  ) {
    final query = _db.select(_db.noteVersions)
      ..where((v) => v.noteId.equals(noteId) & v.deletedAt.isNull())
      ..orderBy([
        (v) => OrderingTerm.desc(v.savedAt),
        (v) => OrderingTerm.desc(v.id),
      ]);
    if (limit != null) query.limit(limit);
    return query;
  }

  Future<NoteVersionRow?> latest(String noteId) async {
    final rows = await list(noteId, limit: 1);
    return rows.isEmpty ? null : rows.single;
  }

  Future<int> count(String noteId) async {
    final row = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM note_versions WHERE note_id = ? '
      'AND deleted_at IS NULL',
      variables: [Variable<String>(noteId)],
      readsFrom: {_db.noteVersions},
    ).getSingle();
    return row.read<int>('n');
  }

  // ── writes ──────────────────────────────────────────────────────────────

  /// Takes a version of the note as it is now ("save a version", S-54).
  /// Returns null when the newest version already holds exactly this body.
  Future<NoteVersionRow?> snapshot(
    String noteId, {
    VersionReason reason = VersionReason.manual,
  }) {
    return _db.transaction(() async {
      final note = await _liveNote(noteId);
      final last = await latest(noteId);
      if (last != null && last.body == note.body) return null;
      return (await find(await _insert(note, reason)))!;
    });
  }

  /// Puts the note back to what [versionId] says, reversibly: the body it is
  /// about to overwrite is first kept as a `pre_restore` version (unless the
  /// newest version already holds it), so restoring the pre-restore version
  /// undoes this. One transaction; the indexes follow.
  Future<RestoreVersionResult> restore(String versionId) {
    return _db.transaction(() async {
      final version = await find(versionId);
      if (version == null) {
        throw StateError('Version $versionId does not exist or is deleted.');
      }
      final note = await _liveNote(version.noteId);
      if (note.body == version.body &&
          note.title == version.title &&
          note.bodyFormat == version.bodyFormat) {
        return RestoreVersionResult(
          note: note,
          changed: false,
          preRestoreVersionId: null,
        );
      }
      final last = await latest(note.id);
      String preRestoreId;
      if (last != null && last.body == note.body && last.title == note.title) {
        preRestoreId = last.id;
      } else {
        preRestoreId = await _insert(note, VersionReason.preRestore);
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.notes)..where((n) => n.id.equals(note.id))).write(
        NotesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          body: Value(version.body),
          title: Value(version.title),
          bodyFormat: Value(version.bodyFormat),
        ),
      );
      final restored = await (_db.select(_db.notes)
            ..where((n) => n.id.equals(note.id)))
          .getSingle();
      await _indexer.indexNote(restored);
      return RestoreVersionResult(
        note: restored,
        changed: true,
        preRestoreVersionId: preRestoreId,
      );
    });
  }

  /// Deletes one version (a tombstone; "delete a version", S-54).
  Future<SubtreeCounts> delete(String versionId) =>
      _tombstones.softDelete('note_versions', versionId);

  Future<SubtreeCounts> restoreDeleted(
    String versionId, {
    required String expectedHlc,
  }) =>
      _tombstones.restore('note_versions', versionId, expectedHlc: expectedHlc);

  // ── retention ───────────────────────────────────────────────────────────

  /// Thins the history of [noteId] (every note when null) by
  /// `VersionPolicy.planRetention`: older than 30 days, one per day; at most
  /// 100 kept; conflict losers exempt. Tombstones, never deletes; a
  /// maintenance job, not part of a save. Returns the ids tombstoned.
  Future<List<String>> applyRetention({
    String? noteId,
    int? nowMillis,
    int utcOffsetMinutes = 0,
  }) {
    final now = nowMillis ?? _sync.nowMillis;
    return _db.transaction(() async {
      final noteIds = noteId != null
          ? [noteId]
          : [
              for (final r in await _db.customSelect(
                'SELECT DISTINCT note_id FROM note_versions '
                'WHERE deleted_at IS NULL ORDER BY note_id',
                readsFrom: {_db.noteVersions},
              ).get())
                r.read<String>('note_id'),
            ];
      final removed = <String>[];
      for (final id in noteIds) {
        final versions = await list(id);
        final plan = VersionPolicy.planRetention(
          [
            for (final v in versions)
              VersionStub(
                id: v.id,
                savedAt: v.savedAt,
                reason: VersionReason.fromDb(v.reason),
              ),
          ],
          nowMillis: now,
          utcOffsetMinutes: utcOffsetMinutes,
        );
        for (final versionId in plan) {
          await _tombstones.softDelete('note_versions', versionId);
          removed.add(versionId);
        }
      }
      return removed;
    });
  }

  // ── conflicts ───────────────────────────────────────────────────────────

  /// The bodies of [noteId] that lost a concurrent edit and have not been
  /// dealt with, oldest first. They live in `sync_conflict` (nothing is
  /// written to history until the person asks).
  Future<List<NoteBodyConflict>> conflictsOf(String noteId) async {
    final rows = await _db.customSelect(
      'SELECT id, row_id, lost_value, lost_hlc, kept_hlc, created_at '
      "FROM sync_conflict WHERE entity_table = 'notes' "
      "AND column_name = 'body' AND resolved = 0 AND row_id = ? "
      'ORDER BY created_at, id',
      variables: [Variable<String>(noteId)],
    ).get();
    return [
      for (final r in rows)
        if (r.read<String?>('lost_value') != null)
          NoteBodyConflict(
            id: r.read<String>('id'),
            noteId: r.read<String>('row_id'),
            lostBody: jsonDecode(r.read<String>('lost_value')) as String,
            lostHlc: r.read<String>('lost_hlc'),
            keptHlc: r.read<String?>('kept_hlc') ?? '',
            createdAt: r.read<int>('created_at'),
          ),
    ];
  }

  /// Keeps the losing body of [conflictId] as a `conflict_loser` version of its
  /// note (timestamped when it was written on the other device) and marks the
  /// conflict resolved, in one transaction.
  Future<NoteVersionRow> keepConflictAsVersion(String conflictId) {
    return _db.transaction(() async {
      final row = await _db.customSelect(
        'SELECT row_id, lost_value, lost_hlc FROM sync_conflict '
        "WHERE id = ? AND entity_table = 'notes' AND column_name = 'body'",
        variables: [Variable<String>(conflictId)],
      ).getSingleOrNull();
      if (row == null || row.read<String?>('lost_value') == null) {
        throw StateError('Conflict $conflictId is not a note body conflict.');
      }
      final note = await _liveNote(row.read<String>('row_id'));
      final lostBody = jsonDecode(row.read<String>('lost_value')) as String;
      // A second tap, or the same conflict from a second pane: the version
      // already exists, make no twin.
      final twin = await (_db.select(_db.noteVersions)
            ..where((v) =>
                v.noteId.equals(note.id) &
                v.body.equals(lostBody) &
                v.reason.equals(VersionReason.conflictLoser.dbValue) &
                v.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull();
      if (twin != null) {
        await _db.customStatement(
          'UPDATE sync_conflict SET resolved = 1 WHERE id = ?',
          [conflictId],
        );
        return twin;
      }
      final lostHlc = row.read<String>('lost_hlc');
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
              body: lostBody,
              bodyFormat: Value(note.bodyFormat),
              savedAt: Hlc.tryParse(lostHlc)?.millis ?? _sync.nowMillis,
              reason: VersionReason.conflictLoser.dbValue,
            ),
          );
      await _db.customStatement(
        'UPDATE sync_conflict SET resolved = 1 WHERE id = ?',
        [conflictId],
      );
      return (await find(id))!;
    });
  }

  // ── internals ───────────────────────────────────────────────────────────

  Future<NoteRow> _liveNote(String noteId) async {
    final note = await (_db.select(_db.notes)
          ..where((n) => n.id.equals(noteId) & n.deletedAt.isNull()))
        .getSingleOrNull();
    if (note == null) {
      throw StateError('Note $noteId does not exist or is deleted.');
    }
    return note;
  }

  Future<String> _insert(NoteRow note, VersionReason reason) async {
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
            savedAt: _sync.nowMillis,
            reason: reason.dbValue,
          ),
        );
    return id;
  }
}
