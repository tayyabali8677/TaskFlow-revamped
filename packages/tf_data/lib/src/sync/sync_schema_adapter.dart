/// Builds the sync engine's schema description from the table registry.
///
/// The registry (`schemaTables`, `dependencyGraph`) is the single declaration
/// of which tables sync, how they conflict and which edges cascade a
/// tombstone. This adapter turns it into the descriptor the engine validates,
/// so the engine and the database cannot disagree about the task domain.
library;

import 'package:tf_sync/tf_sync.dart';

import '../database.dart';
import '../registry/table_registry.dart';
import 'sync_capture.dart';

/// The descriptor of every sync-enabled table, plus the column lists the
/// Drift store reads and writes.
final class SyncSchemaAdapter {
  SyncSchemaAdapter._(this.schema, this._columns);

  /// What the engine validates rows against.
  final SyncSchemaDescriptor schema;

  final Map<String, List<String>> _columns;

  /// The replicated data columns of [table] (everything except the row
  /// envelope, `deleted_at` and the spec's local-only columns), in
  /// declaration order. These are the keys of a `RowState`'s fields.
  List<String> dataColumns(String table) {
    final c = _columns[table];
    if (c == null) {
      throw ArgumentError.value(table, 'table', 'does not sync');
    }
    return c;
  }

  /// Whether [table] takes part in sync.
  bool syncs(String table) => _columns.containsKey(table);

  /// Reads the live column lists from [db] and combines them with the
  /// registry. Needs the database because the columns are the schema's, not a
  /// second list to keep in step by hand.
  static Future<SyncSchemaAdapter> build(TaskFlowDatabase db) async {
    final columns = <String, List<String>>{};
    final tables = <TableDescriptor>[];
    for (final spec in syncEnabledTables) {
      final data = [
        for (final c in await db.trackedColumns(spec.name))
          if (c != 'deleted_at') c,
      ];
      columns[spec.name] = List.unmodifiable(data);
      final edges = [
        for (final e in dependencyGraph)
          if (e.child == spec.name) e,
      ];
      tables.add(
        TableDescriptor(
          name: spec.name,
          syncClass: spec.syncClass,
          columns: data,
          longTextColumns: spec.longTextColumns,
          immutableColumns: spec.immutableColumns,
          parents: {for (final e in edges) e.parent}.toList()..sort(),
          naturalKey: spec.naturalKey,
          cascadeFrom: {
            for (final e in edges)
              if (e.cascadesTombstone) e.childColumn: e.parent,
          },
        ),
      );
    }
    return SyncSchemaAdapter._(
      SyncSchemaDescriptor(tables),
      Map.unmodifiable(columns),
    );
  }
}
