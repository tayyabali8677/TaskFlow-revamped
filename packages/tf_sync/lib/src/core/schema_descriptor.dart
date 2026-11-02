/// What the engine needs to know about each table, checked at construction.
library;

import 'package:tf_domain/tf_domain.dart';

import 'row_state.dart';

/// A table or schema descriptor broke a rule. Thrown at construction, so a bad
/// descriptor can never be handed to the engine.
final class DescriptorException implements Exception {
  const DescriptorException(this.message);
  final String message;

  @override
  String toString() => 'DescriptorException: $message';
}

final RegExp _identifier = RegExp(r'^[a-z][a-z0-9_]*$');

/// One table as the sync engine sees it.
///
/// Only [columns] cross the wire. Derived values and local-only cache columns
/// are simply not listed, and a row carrying any other column is refused by
/// [SyncSchemaDescriptor.checkRow]. A Class 3 (derived) or Class 7
/// (local-only) table can exist in a descriptor only as `enabled: false`.
final class TableDescriptor {
  TableDescriptor({
    required this.name,
    required this.syncClass,
    required List<String> columns,
    List<String> longTextColumns = const [],
    List<String> immutableColumns = const [],
    List<String> parents = const [],
    List<String>? naturalKey,
    Map<String, String> cascadeFrom = const {},
    this.enabled = true,
  })  : columns = List.unmodifiable(columns),
        longTextColumns = List.unmodifiable(longTextColumns),
        immutableColumns = List.unmodifiable(immutableColumns),
        parents = List.unmodifiable(parents),
        naturalKey = naturalKey == null ? null : List.unmodifiable(naturalKey),
        cascadeFrom = Map.unmodifiable(cascadeFrom) {
    _validate();
  }

  /// Table name: lowercase snake case.
  final String name;

  /// Conflict class (04-SYNC-READINESS section 6).
  final SyncClass syncClass;

  /// Data columns that replicate. Excludes `id`, `hlc`, `deleted_at`,
  /// `updated_at` and `last_device_id`, which the wire model owns.
  final List<String> columns;

  /// Class 6 columns: a concurrent edit keeps the loser's text.
  final List<String> longTextColumns;

  /// Money-bearing columns of an append-only table: never overwritten.
  final List<String> immutableColumns;

  /// Names of tables this one has a foreign key to.
  final List<String> parents;

  /// Columns whose combination makes a row unique among live rows, when the
  /// table has such a key. Informational for the engine's collision hooks.
  final List<String>? naturalKey;

  /// Foreign key columns whose parent's tombstone cascades to this table:
  /// column name to parent table name. A row whose parent is deleted is
  /// tombstoned too (the orphan guard), and a row whose parent is unknown is
  /// held until the parent arrives. The column holds the parent's id.
  final Map<String, String> cascadeFrom;

  /// Whether the table syncs at all.
  final bool enabled;

  bool hasColumn(String c) => columns.contains(c);
  bool isLongText(String c) => longTextColumns.contains(c);
  bool isImmutable(String c) => immutableColumns.contains(c);

  void _validate() {
    String fail(String m) => throw DescriptorException('table "$name": $m');

    if (!_identifier.hasMatch(name)) {
      fail('name must be lowercase snake case');
    }
    if (enabled && !syncClass.replicates) {
      fail('${syncClass.name} tables never replicate and cannot be enabled');
    }
    final seen = <String>{};
    for (final c in columns) {
      if (!_identifier.hasMatch(c)) fail('column "$c" must be snake case');
      if (reservedColumns.contains(c)) {
        fail('column "$c" is reserved by the wire model');
      }
      if (!seen.add(c)) fail('column "$c" is listed twice');
    }
    for (final c in longTextColumns) {
      if (!seen.contains(c)) fail('long text column "$c" is not a column');
    }
    for (final c in immutableColumns) {
      if (!seen.contains(c)) fail('immutable column "$c" is not a column');
      if (longTextColumns.contains(c)) {
        fail('column "$c" cannot be both long text and immutable');
      }
    }
    if (immutableColumns.isNotEmpty && syncClass != SyncClass.appendOnly) {
      fail('only append-only tables have immutable columns');
    }
    if (longTextColumns.isNotEmpty &&
        syncClass != SyncClass.fieldLevelLww &&
        syncClass != SyncClass.longText &&
        syncClass != SyncClass.singleton) {
      fail('${syncClass.name} tables cannot have long text columns');
    }
    if (syncClass == SyncClass.longText && longTextColumns.isEmpty) {
      fail('a longText table must name its long text columns');
    }
    final key = naturalKey;
    if (key != null) {
      if (key.isEmpty) fail('naturalKey is empty');
      for (final c in key) {
        if (!seen.contains(c)) fail('natural key column "$c" is not a column');
      }
    }
    if (parents.contains(name)) fail('a table cannot be its own parent');
    for (final e in cascadeFrom.entries) {
      if (!seen.contains(e.key)) {
        fail('cascade column "${e.key}" is not a column');
      }
      if (!parents.contains(e.value)) {
        fail('cascade parent "${e.value}" is not in parents');
      }
    }
  }
}

/// All tables of a database, validated as a set.
final class SyncSchemaDescriptor {
  SyncSchemaDescriptor(Iterable<TableDescriptor> tables)
      : _tables = _index(tables) {
    _validate();
    topologicalOrder = List.unmodifiable(_order());
  }

  final Map<String, TableDescriptor> _tables;

  /// Enabled table names, parents before children, ties broken by name so every
  /// device computes the same order.
  late final List<String> topologicalOrder;

  /// Every table, enabled or not.
  Iterable<TableDescriptor> get tables => _tables.values;

  /// The tables that sync.
  Iterable<TableDescriptor> get enabledTables =>
      _tables.values.where((t) => t.enabled);

  /// The enabled table [name]. Throws for unknown and disabled tables.
  TableDescriptor enabled(String name) {
    final t = _tables[name];
    if (t == null) throw DescriptorException('unknown table "$name"');
    if (!t.enabled) {
      throw DescriptorException('table "$name" does not sync');
    }
    return t;
  }

  /// Throws unless [row] belongs to an enabled table and uses only its
  /// columns. This is the gate that keeps a derived or local-only value out of
  /// the change surface.
  void checkRow(RowState row) {
    final t = enabled(row.table);
    for (final c in row.fields.keys) {
      if (!t.hasColumn(c)) {
        throw DescriptorException(
          'row ${row.table}/${row.id} carries "$c", which is not a synced '
          'column',
        );
      }
    }
  }

  static Map<String, TableDescriptor> _index(Iterable<TableDescriptor> tables) {
    final out = <String, TableDescriptor>{};
    for (final t in tables) {
      if (out.containsKey(t.name)) {
        throw DescriptorException('table "${t.name}" is listed twice');
      }
      out[t.name] = t;
    }
    return Map.unmodifiable(out);
  }

  void _validate() {
    for (final t in _tables.values) {
      for (final p in t.parents) {
        final parent = _tables[p];
        if (parent == null) {
          throw DescriptorException(
            'table "${t.name}" has unknown parent "$p"',
          );
        }
        if (t.enabled && !parent.enabled) {
          throw DescriptorException(
            'table "${t.name}" syncs but its parent "$p" does not',
          );
        }
      }
    }
    // Cycle check over all tables, enabled or not.
    final state = <String, int>{}; // 1 = visiting, 2 = done
    void visit(String n, List<String> path) {
      final s = state[n];
      if (s == 2) return;
      if (s == 1) {
        throw DescriptorException('parent cycle: ${[...path, n].join(' > ')}');
      }
      state[n] = 1;
      for (final p in _tables[n]!.parents) {
        visit(p, [...path, n]);
      }
      state[n] = 2;
    }

    for (final n in _tables.keys.toList()..sort()) {
      visit(n, const []);
    }
  }

  List<String> _order() {
    final names = enabledTables.map((t) => t.name).toList()..sort();
    final placed = <String>{};
    final out = <String>[];
    while (out.length < names.length) {
      var progressed = false;
      for (final n in names) {
        if (placed.contains(n)) continue;
        if (_tables[n]!.parents.every(placed.contains)) {
          placed.add(n);
          out.add(n);
          progressed = true;
          break; // restart from the smallest name, for a stable order
        }
      }
      if (!progressed) {
        throw const DescriptorException('parent cycle among enabled tables');
      }
    }
    return out;
  }
}
