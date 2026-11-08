/// The index of stored files (P6-T06): one `files` row per distinct content,
/// kept in step with the bytes in a [FileStore].
///
/// * **File first, row after.** The bytes are written (atomically, hashed,
///   deduplicated) before the row. A crash between the two leaves a blob with
///   no row, which [FileRepository.collectGarbage] removes after the retention;
///   it never leaves a row without its bytes on the device that made it.
/// * **Content addressed.** The row id is `storedFileId(sha256)`, so the same
///   bytes added on two devices are the same row and merge as the identity.
/// * **No paths.** The row holds the hash, the size, the type and the storage
///   key derived from the hash. Only the store knows where that is.
/// * **Bytes do not travel with the row.** A synced row whose bytes are not on
///   this device reads as [FileStatus.missing] (the pending state of 04-SR
///   section 8) until the bytes are added again with [FileRepository.repair].
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../repository/finance/finance_ids.dart';
import '../repository/sync_context.dart';
import '../repository/tombstones.dart';
import 'file_store.dart';

/// Whether the bytes of a file are there and intact.
enum FileStatus {
  /// The bytes exist and have the recorded size (and hash, when checked).
  ok,

  /// No bytes under the key: lost, never copied here, or not synced yet.
  missing,

  /// Bytes exist but are not the recorded ones.
  corrupt,
}

/// The bytes of a file do not hash to the recorded SHA-256.
final class CorruptFileException implements Exception {
  const CorruptFileException(this.fileId);
  final String fileId;
  @override
  String toString() => 'CorruptFileException: the bytes of $fileId are damaged';
}

/// Bytes offered as a replacement are not the file the row describes.
final class FileHashMismatch implements Exception {
  const FileHashMismatch({required this.expected, required this.actual});
  final String expected;
  final String actual;
  @override
  String toString() => 'FileHashMismatch: expected $expected, got $actual';
}

/// Live files and their total size.
typedef FileTotals = ({int count, int bytes});

/// What a garbage collection pass did.
final class GarbageReport {
  const GarbageReport(
      {required this.rowsTombstoned, required this.blobsDeleted});

  /// Unlinked file rows tombstoned (they sync).
  final int rowsTombstoned;

  /// Blobs removed from the store (local only).
  final int blobsDeleted;
}

/// How long an unreferenced file or blob is kept before it is collected. Long
/// enough that undoing a detach, or a device returning after a holiday with a
/// link to bytes this device already dropped, still works.
const Duration fileRetention = Duration(days: 30);

final class FileRepository {
  FileRepository(this._db, this._sync, this._store, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final FileStore _store;
  final TombstoneService _tombstones;

  // ── writes ───────────────────────────────────────────────────────────────

  /// Stores [bytes] and records the file. Idempotent: the same bytes are the
  /// same row (a deleted one is revived).
  Future<StoredFileRow> add(
    Uint8List bytes, {
    required String mimeType,
    int? width,
    int? height,
  }) async {
    _checkMeta(mimeType, width, height);
    final stored = await stage(bytes);
    final row = await _db.transaction(
      () => register(stored, mimeType: mimeType, width: width, height: height),
    );
    await ensureStored(stored, bytes);
    return row;
  }

  /// Puts [bytes] back if the blob [stored] is gone. Call after the row is
  /// live (so no collection can take it again): a collection pass that ran
  /// between [stage] and [register] may have removed the blob of a file whose
  /// row was tombstoned long ago, and the row then revived points at nothing.
  Future<void> ensureStored(StoredFile stored, Uint8List bytes) async {
    if (await _store.sizeOf(stored.key) != stored.sizeBytes) {
      await _store.putBytes(bytes);
    }
  }

  /// Writes the bytes only (step one of an attach). Throws
  /// [FileTooLargeException] past 10 MB, storing nothing.
  Future<StoredFile> stage(Uint8List bytes) => _store.putBytes(bytes);

  /// Writes (or revives) the row for bytes already stored. Call inside a
  /// transaction together with whatever links to it.
  Future<StoredFileRow> register(
    StoredFile stored, {
    required String mimeType,
    int? width,
    int? height,
  }) async {
    _checkMeta(mimeType, width, height);
    final id = storedFileId(stored.sha256);
    final existing = await (_db.select(_db.files)
          ..where((f) => f.id.equals(id)))
        .getSingleOrNull();
    if (existing == null) {
      final stamp = _sync.stamp();
      await _db.into(_db.files).insert(
            FilesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              sha256: stored.sha256,
              sizeBytes: stored.sizeBytes,
              mimeType: mimeType,
              width: Value(width),
              height: Value(height),
              storageKey: stored.key,
            ),
          );
    } else if (existing.deletedAt != null) {
      final stamp = _sync.stamp();
      await (_db.update(_db.files)..where((f) => f.id.equals(id))).write(
        FilesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          deletedAt: const Value(null),
        ),
      );
    }
    return (await find(id))!;
  }

  /// Puts the right bytes back for a file whose bytes are missing or damaged.
  /// The bytes must hash to the recorded SHA-256 ([FileHashMismatch]
  /// otherwise). Returns the status afterwards.
  Future<FileStatus> repair(String fileId, Uint8List bytes) async {
    final row = await _require(fileId);
    if (bytes.length > maxStoredFileBytes) {
      throw FileTooLargeException(bytes.length);
    }
    final actual = sha256Hex(bytes);
    if (actual != row.sha256) {
      throw FileHashMismatch(expected: row.sha256, actual: actual);
    }
    await _store.putBytes(bytes);
    return status(fileId, verifyHash: true);
  }

  /// Tombstones the row of a file nothing links to any more (refused with
  /// `DeleteRestrictedException` while a live link names it). The bytes stay
  /// until [collectGarbage].
  Future<void> removeRow(String fileId) async {
    await _require(fileId);
    await _tombstones.softDelete('files', fileId);
  }

  // ── reads ────────────────────────────────────────────────────────────────

  Future<StoredFileRow?> find(String id) => (_db.select(_db.files)
        ..where((f) => f.id.equals(id) & f.deletedAt.isNull()))
      .getSingleOrNull();

  Future<StoredFileRow?> findBySha256(String sha256) =>
      find(storedFileId(sha256));

  /// Whether the bytes of [fileId] are there. The cheap check compares sizes;
  /// [verifyHash] reads the whole file and compares the SHA-256. Throws
  /// `StateError` for a file with no live row.
  Future<FileStatus> status(String fileId, {bool verifyHash = false}) async {
    final row = await _require(fileId);
    final size = await _store.sizeOf(row.storageKey);
    if (size == null) return FileStatus.missing;
    if (size != row.sizeBytes) return FileStatus.corrupt;
    if (!verifyHash) return FileStatus.ok;
    final bytes = await _store.read(row.storageKey);
    if (bytes == null) return FileStatus.missing;
    return sha256Hex(bytes) == row.sha256 ? FileStatus.ok : FileStatus.corrupt;
  }

  /// The bytes of [fileId], verified against the recorded hash. Null when they
  /// are missing; [CorruptFileException] when they are damaged.
  Future<Uint8List?> read(String fileId) async {
    final row = await _require(fileId);
    final bytes = await _store.read(row.storageKey);
    if (bytes == null) return null;
    if (bytes.length != row.sizeBytes || sha256Hex(bytes) != row.sha256) {
      throw CorruptFileException(fileId);
    }
    return bytes;
  }

  /// How many live files there are and how many bytes they take.
  Future<FileTotals> totals() async {
    final r = await _db
        .customSelect('SELECT COUNT(*) AS n, COALESCE(SUM(size_bytes), 0) AS b '
            'FROM files WHERE deleted_at IS NULL')
        .getSingle();
    return (count: r.read<int>('n'), bytes: r.read<int>('b'));
  }

  // ── garbage collection ───────────────────────────────────────────────────

  /// One pass, in two steps, both gated by [retention]:
  ///
  /// 1. A live file row that no live receipt link names, and that nothing has
  ///    touched (the row, or any link to it, attached or detached) for the
  ///    retention, is tombstoned. That syncs, like any delete.
  /// 2. A blob in the store is removed when no live file row has its hash and
  ///    either the row was tombstoned longer than the retention ago, or there
  ///    is no row at all and the blob is older than the retention (a crash
  ///    between writing the bytes and the row).
  ///
  /// So a detach can be undone, and bytes are never dropped in the same pass
  /// that gave up the row.
  Future<GarbageReport> collectGarbage({
    Duration retention = fileRetention,
  }) async {
    final cutoff = _sync.nowMillis - retention.inMilliseconds;

    final idle = await _db.customSelect(
      'SELECT f.id AS id FROM files f WHERE f.deleted_at IS NULL '
      'AND f.updated_at < ? '
      'AND NOT EXISTS (SELECT 1 FROM transaction_receipts l '
      '  WHERE l.file_id = f.id AND (l.deleted_at IS NULL OR l.updated_at >= ?))',
      variables: [Variable<int>(cutoff), Variable<int>(cutoff)],
    ).get();
    var tombstoned = 0;
    for (final r in idle) {
      await _tombstones.softDelete('files', r.read<String>('id'));
      tombstoned++;
    }

    var deleted = 0;
    for (final key in await _store.keys()) {
      final sha = sha256OfKey(key);
      // Decide and delete in one database transaction: a row revived by an
      // attach (which registers inside a transaction too) is either seen here
      // as live or written after this blob is gone, and the attach then puts
      // its bytes back (`ensureStored`).
      final removed = await _db.transaction(() async {
        final rows = await (_db.select(_db.files)
              ..where((f) => f.sha256.equals(sha)))
            .get();
        if (rows.any((r) => r.deletedAt == null)) return false;
        final int? since;
        if (rows.isEmpty) {
          since = await _store.modifiedAtMillis(key);
        } else {
          since = rows.map((r) => r.deletedAt!).reduce((a, b) => a > b ? a : b);
        }
        if (since == null || since < cutoff) return _store.delete(key);
        return false;
      });
      if (removed) deleted++;
    }
    return GarbageReport(rowsTombstoned: tombstoned, blobsDeleted: deleted);
  }

  // ── internals ────────────────────────────────────────────────────────────

  Future<StoredFileRow> _require(String id) async {
    final row = await find(id);
    if (row == null) throw StateError('no file $id');
    return row;
  }

  static void _checkMeta(String mimeType, int? width, int? height) {
    if (!RegExp(r'^[a-z0-9][a-z0-9.+-]*/[a-z0-9][a-z0-9.+-]*$')
        .hasMatch(mimeType)) {
      throw ArgumentError.value(mimeType, 'mimeType', 'not a media type');
    }
    if (width != null && width <= 0) {
      throw ArgumentError.value(width, 'width', 'must be positive');
    }
    if (height != null && height <= 0) {
      throw ArgumentError.value(height, 'height', 'must be positive');
    }
  }
}
