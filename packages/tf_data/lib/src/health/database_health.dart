/// Read-only questions about the database file, for the Database health
/// screen (S-95): how many rows each table holds, whether SQLite finds the
/// file or its links damaged, and (when the caller says it is safe) compacting
/// it.
///
/// Nothing here changes the schema or any row. The counts and the check read
/// only; [DatabaseHealth.compact] runs `VACUUM`, which rewrites the file but
/// never its content.
///
/// The check reports **counts and table names**, never SQLite's own wording:
/// that text can quote row content, and it is not something a person can act
/// on. The screen turns the counts into plain sentences.
library;

import '../database.dart';

/// Row counts of one table.
final class TableCount {
  const TableCount(this.table, this.live, this.deleted);

  /// The SQL table name.
  final String table;

  /// Rows a person can see.
  final int live;

  /// Rows marked deleted and kept for sync (tombstones). Zero for a table
  /// without them.
  final int deleted;

  int get total => live + deleted;
}

/// What the integrity check found.
final class IntegrityReport {
  const IntegrityReport({
    required this.structureProblems,
    required this.brokenLinks,
  });

  /// How many problems SQLite's page-level check reported (0 when it said
  /// "ok"). Capped by SQLite at 100.
  final int structureProblems;

  /// Rows that point at a row that does not exist, by the table they are in.
  final Map<String, int> brokenLinks;

  int get brokenLinkCount => brokenLinks.values.fold(0, (a, b) => a + b);

  bool get isHealthy => structureProblems == 0 && brokenLinks.isEmpty;
}

/// Reports progress as `(done, total)` steps.
typedef HealthProgress = void Function(int done, int total);

final class DatabaseHealth {
  DatabaseHealth(this._db);

  final TaskFlowDatabase _db;

  /// The schema version this build created or migrated the file to.
  int get schemaVersion => _db.schemaVersion;

  /// The user tables that exist now (not SQLite's own, not the search index's
  /// internals), by name.
  Future<List<String>> tableNames() async {
    final rows = await _db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite\\_%' ESCAPE '\\' "
          "AND name NOT LIKE 'notes\\_fts%' ESCAPE '\\' "
          'ORDER BY name',
        )
        .get();
    return [for (final r in rows) r.read<String>('name')];
  }

  /// Live and deleted row counts of every table, in name order.
  Future<List<TableCount>> tableCounts() async {
    final out = <TableCount>[];
    for (final table in await tableNames()) {
      final columns = {
        for (final r
            in await _db.customSelect('PRAGMA table_info("$table")').get())
          r.read<String>('name'),
      };
      final String sql;
      if (columns.contains('deleted_at')) {
        sql = 'SELECT '
            'COALESCE(SUM(CASE WHEN deleted_at IS NULL THEN 1 ELSE 0 END), 0) '
            'AS live, '
            'COALESCE(SUM(CASE WHEN deleted_at IS NOT NULL THEN 1 ELSE 0 END), 0) '
            'AS gone FROM "$table"';
      } else {
        sql = 'SELECT COUNT(*) AS live, 0 AS gone FROM "$table"';
      }
      final row = await _db.customSelect(sql).getSingle();
      out.add(TableCount(table, row.read<int>('live'), row.read<int>('gone')));
    }
    return out;
  }

  /// Runs SQLite's integrity check, then looks for broken links table by
  /// table. [onProgress] is called after each step with `(done, total)`; the
  /// total is the page check plus one step per table, known up front.
  Future<IntegrityReport> integrityCheck({HealthProgress? onProgress}) async {
    final tables = await tableNames();
    final total = 1 + tables.length;
    var done = 0;

    final structure = await _db.customSelect('PRAGMA integrity_check').get();
    final first = structure.isEmpty
        ? 'ok'
        : structure.first.data.values.first?.toString() ?? 'ok';
    final structureProblems =
        structure.length == 1 && first == 'ok' ? 0 : structure.length;
    onProgress?.call(++done, total);

    final broken = <String, int>{};
    for (final table in tables) {
      final rows =
          await _db.customSelect('PRAGMA foreign_key_check("$table")').get();
      if (rows.isNotEmpty) broken[table] = rows.length;
      onProgress?.call(++done, total);
    }
    return IntegrityReport(
      structureProblems: structureProblems,
      brokenLinks: broken,
    );
  }

  /// Rewrites the file without its free pages (`VACUUM`). The caller decides
  /// when it is safe: no other whole-database work running and the last check
  /// clean. It cannot run inside a transaction.
  Future<void> compact() => _db.customStatement('VACUUM');
}
