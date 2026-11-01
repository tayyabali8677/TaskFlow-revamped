/// The local-only import ledger: what this install did with a legacy export.
///
/// See `docs/superpowers/plans/2026-11-01-P0-scaffold-import.md` section 2.G.
/// Nothing here replicates, so these tables have no tracking columns and the
/// ledger rows are written directly rather than through `SyncContext`.
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../registry/table_registry.dart';

/// The current state of one destination row, as the planner needs it.
final class TargetState {
  const TargetState({required this.hlc, required this.deleted});

  /// The row's `hlc` column. Equal to the ledger's `target_hlc` means the row
  /// has not been touched since the importer wrote it.
  final String hlc;

  /// Whether the row is tombstoned.
  final bool deleted;
}

/// Reads and writes `import_records` and `import_runs`.
final class ImportLedger {
  ImportLedger(this._db);

  final TaskFlowDatabase _db;

  /// The ledger row for a legacy record, or null if never imported.
  Future<ImportRecordRow?> find(String legacyCollection, String legacyId) =>
      (_db.select(_db.importRecords)
            ..where(
              (r) =>
                  r.legacyCollection.equals(legacyCollection) &
                  r.legacyId.equals(legacyId),
            ))
          .getSingleOrNull();

  /// Records (or refreshes) that [legacyCollection]/[legacyId] now lives at
  /// [targetTable]/[targetId] with the given source hash and written `hlc`.
  Future<void> put({
    required String legacyCollection,
    required String legacyId,
    required String targetTable,
    required String targetId,
    required String contentHash,
    required String targetHlc,
    required String runId,
    int mappingVersion = 0,
  }) =>
      _db.into(_db.importRecords).insertOnConflictUpdate(
            ImportRecordsCompanion.insert(
              legacyCollection: legacyCollection,
              legacyId: legacyId,
              targetTable: targetTable,
              targetId: targetId,
              contentHash: contentHash,
              targetHlc: targetHlc,
              runId: runId,
              mappingVersion: Value(mappingVersion),
            ),
          );

  /// Every ledger row, optionally restricted to one legacy collection, in a
  /// stable order.
  Future<List<ImportRecordRow>> list({String? legacyCollection}) {
    final query = _db.select(_db.importRecords)
      ..orderBy([
        (r) => OrderingTerm.asc(r.legacyCollection),
        (r) => OrderingTerm.asc(r.legacyId),
      ]);
    if (legacyCollection != null) {
      query.where((r) => r.legacyCollection.equals(legacyCollection));
    }
    return query.get();
  }

  /// How many ledger rows exist.
  Future<int> count() async {
    final row = await _db
        .customSelect('SELECT COUNT(*) AS n FROM import_records')
        .getSingle();
    return row.read<int>('n');
  }

  /// `id -> state` for every row of the replicating [table], tombstoned or not.
  ///
  /// One scan for the whole table rather than one query per planned row: a
  /// 20,000-task re-import must not issue 20,000 lookups.
  Future<Map<String, TargetState>> targetStates(String table) async {
    final spec = specFor(table);
    if (!spec.replicates) {
      throw ArgumentError.value(table, 'table', 'is local-only');
    }
    final rows =
        await _db.customSelect('SELECT id, hlc, deleted_at FROM $table').get();
    return {
      for (final r in rows)
        r.read<String>('id'): TargetState(
          hlc: r.read<String>('hlc'),
          deleted: r.read<int?>('deleted_at') != null,
        ),
    };
  }

  /// Writes a run row. [status] is `completed`, `failed` or `cancelled`.
  Future<void> putRun({
    required String id,
    required int startedAt,
    int? finishedAt,
    required String sourceSha256,
    String? sourceExportedAt,
    int? sourceVersion,
    required int mappingVersion,
    required String status,
    required String reportJson,
  }) =>
      _db.into(_db.importRuns).insertOnConflictUpdate(
            ImportRunsCompanion.insert(
              id: id,
              startedAt: startedAt,
              finishedAt: Value(finishedAt),
              sourceSha256: sourceSha256,
              sourceExportedAt: Value(sourceExportedAt),
              sourceVersion: Value(sourceVersion),
              mappingVersion: mappingVersion,
              status: status,
              reportJson: reportJson,
            ),
          );

  /// The run with [id], or null.
  Future<ImportRunRow?> findRun(String id) =>
      (_db.select(_db.importRuns)..where((r) => r.id.equals(id)))
          .getSingleOrNull();

  /// Runs, newest first.
  Future<List<ImportRunRow>> listRuns() => (_db.select(_db.importRuns)
        ..orderBy([(r) => OrderingTerm.desc(r.startedAt)]))
      .get();
}
