/// The oracle: what the data must look like once everything has been
/// delivered, computed without the merger, the store or the engine.
///
/// It replays the recorded local writes (every field of every acknowledged
/// edit) and decides each field by "highest clock wins", an immutable column
/// by "earliest wins", and liveness by the row's own `deleted_at` plus its
/// cascade parents. Nothing here is shared with the code under test except the
/// schema description.
library;

import '../core/canonical_json.dart';
import '../core/schema_descriptor.dart';
import 'sim_device.dart';

/// What one row must look like at quiescence.
final class ExpectedRow {
  ExpectedRow(this.table, this.id, this.values, this.ownDeleted);
  final String table;
  final String id;

  /// Winning value per column.
  final Map<String, Object?> values;

  /// The row's own `deleted_at` is set.
  final bool ownDeleted;

  /// Dead because of its own `deleted_at` or a dead cascade parent.
  bool dead = false;
}

final class ReferenceModel {
  ReferenceModel(this.schema, Iterable<WriteRecord> writes)
      : writes = List.of(writes) {
    for (final w in this.writes) {
      _byHlc['${w.table}/${w.id}/${w.column}/${w.hlc}'] = w;
    }
    _build();
  }

  final SyncSchemaDescriptor schema;
  final List<WriteRecord> writes;
  final Map<String, WriteRecord> _byHlc = {};
  final Map<String, Map<String, ExpectedRow>> rows = {};

  void _build() {
    final winners = <String, Map<String, WriteRecord>>{};
    for (final w in writes) {
      final key = '${w.table}/${w.id}';
      final cols = winners.putIfAbsent(key, () => {});
      final held = cols[w.column];
      if (held == null || _beats(w, held)) cols[w.column] = w;
    }
    for (final e in winners.entries) {
      final any = e.value.values.first;
      final del = e.value['deleted_at'];
      final row = ExpectedRow(
        any.table,
        any.id,
        {
          for (final c in e.value.entries)
            if (c.key != 'deleted_at') c.key: c.value.value,
        },
        del != null && del.value != null,
      );
      rows.putIfAbsent(any.table, () => {})[any.id] = row;
    }
    for (final t in rows.values) {
      for (final r in t.values) {
        r.dead = r.ownDeleted;
      }
    }
    // Propagate death down the cascade edges to a fixpoint.
    var changed = true;
    while (changed) {
      changed = false;
      for (final r in allRows) {
        if (r.dead) continue;
        for (final e in schema.enabled(r.table).cascadeFrom.entries) {
          final pid = r.values[e.key];
          if (pid is! String) continue;
          final parent = rows[e.value]?[pid];
          if (parent != null && parent.dead) {
            r.dead = true;
            changed = true;
            break;
          }
        }
      }
    }
  }

  bool _beats(WriteRecord w, WriteRecord held) {
    final immutable = schema.enabled(w.table).isImmutable(w.column);
    final c = w.hlc.compareTo(held.hlc);
    if (c != 0) return immutable ? c < 0 : c > 0;
    return canonicalJson(w.value).compareTo(canonicalJson(held.value)) < 0;
  }

  Iterable<ExpectedRow> get allRows => rows.values.expand((t) => t.values);

  ExpectedRow? row(String table, String id) => rows[table]?[id];

  /// Clocks of [column]'s writes that the final value was built on: the
  /// winner and everything reachable through `prev`.
  Set<String> ancestry(String table, String id, String column) {
    final cols = <String, WriteRecord>{};
    WriteRecord? best;
    for (final w in writes) {
      if (w.table == table && w.id == id && w.column == column) {
        cols[w.hlc] = w;
        if (best == null || _beats(w, best)) best = w;
      }
    }
    final out = <String>{};
    var cur = best;
    while (cur != null && out.add(cur.hlc)) {
      final p = cur.prev;
      cur = p == null ? null : cols[p];
    }
    return out;
  }

  /// All writes to [column] of a row.
  List<WriteRecord> writesTo(String table, String id, String column) => [
        for (final w in writes)
          if (w.table == table && w.id == id && w.column == column) w,
      ];
}
