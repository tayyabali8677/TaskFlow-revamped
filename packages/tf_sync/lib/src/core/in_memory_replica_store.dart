/// A [ReplicaStore] that keeps everything in maps. The simulator's storage and
/// the reference implementation of the store contract.
library;

import 'package:tf_domain/tf_domain.dart';

import 'derive.dart';
import 'digest.dart';
import 'merger.dart';
import 'replica_store.dart';
import 'row_state.dart';
import 'schema_descriptor.dart';

/// The shape of [Merger.merge]; lets tests plug in a deliberately broken merge
/// to prove the oracles can fail.
typedef MergeFn = MergeOutcome Function(
  RowState a,
  RowState b,
  TableDescriptor table,
);

final class InMemoryReplicaStore implements ReplicaStore {
  InMemoryReplicaStore({
    required this.schema,
    required this.clock,
    MergeFn? merge,
  }) : _merge = merge ?? const Merger().merge {
    for (final t in schema.enabledTables) {
      _rows[t.name] = {};
    }
  }

  @override
  final SyncSchemaDescriptor schema;

  /// The device clock. Remote clocks are observed into it on apply.
  final HlcClock clock;

  final MergeFn _merge;
  final Map<String, Map<String, RowState>> _rows = {};
  final Map<RowRef, int> _outbox = {};
  int _outboxSeq = 0;
  final Map<String, ParkedRow> _parked = {};
  final Map<String, ConflictRecord> _conflicts = {};
  final Map<String, String> _state = {};

  /// Replaces rows with the device's own writes and queues them for
  /// publishing. The caller (the simulated device or a test) built them with
  /// stamps from [clock].
  void writeLocal(Iterable<RowState> rows) {
    for (final r in rows) {
      schema.checkRow(r);
      _rows[r.table]![r.id] = r;
      _outbox[RowRef(r.table, r.id)] = ++_outboxSeq;
    }
  }

  /// Number of rows queued for publishing.
  int get outboxLength => _outbox.length;

  /// Count of rows held, tombstones included.
  int get rowCount => _rows.values.fold(0, (n, t) => n + t.length);

  @override
  Future<OutboxBatch> readOutbox() async {
    final entries = _outbox.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final rows = <RowState>[];
    for (final e in entries) {
      final r = _rows[e.key.table]![e.key.id];
      if (r != null) rows.add(r);
    }
    return OutboxBatch(rows, _outboxSeq);
  }

  @override
  Future<void> clearOutbox(OutboxBatch batch) async {
    _outbox.removeWhere((_, seq) => seq <= batch.token);
  }

  @override
  Future<ApplyReport> applyBatch(
    List<RowState> rows, {
    ApplyOptions options = const ApplyOptions(),
    required int nowMs,
  }) async {
    for (final r in rows) {
      schema.checkRow(r);
    }
    final order = {
      for (var i = 0; i < schema.topologicalOrder.length; i++)
        schema.topologicalOrder[i]: i,
    };
    final changed = <RowRef>{};
    final applied = <RowState>[];
    final conflicts = <ConflictRecord>[];
    final anomalies = <MergeAnomaly>[];
    final parkedNow = <ParkedRow>[];
    var newest = '';

    // Rows parked for a missing parent get another chance with every apply.
    final retry = _parked.values
        .where((p) => p.reason == ParkReason.missingParent)
        .map((p) => p.row)
        .toList();
    _parked.removeWhere((_, p) => p.reason == ParkReason.missingParent);

    var queue = [...retry, ...rows]..sort((a, b) {
        final byTable = order[a.table]!.compareTo(order[b.table]!);
        return byTable != 0 ? byTable : a.id.compareTo(b.id);
      });

    var progress = true;
    while (queue.isNotEmpty && progress) {
      progress = false;
      final next = <RowState>[];
      for (final r in queue) {
        final existing = _rows[r.table]![r.id];
        if (existing == null && options.parkUnknown) {
          parkedNow.add(_park(r, ParkReason.quarantine, nowMs));
          progress = true;
          continue;
        }
        MergeOutcome? outcome;
        final RowState merged;
        if (existing == null) {
          merged = r;
        } else {
          outcome = _merge(existing, r, schema.enabled(r.table));
          merged = outcome.state;
        }
        if (_missingParent(merged)) {
          next.add(r);
          continue;
        }
        progress = true;
        applied.add(r);
        if (r.hlc.compareTo(newest) > 0) newest = r.hlc;
        if (outcome != null) {
          for (final c in outcome.conflicts) {
            if (!_conflicts.containsKey(_conflictKey(c))) {
              _conflicts[_conflictKey(c)] = c;
              conflicts.add(c);
            }
          }
          anomalies.addAll(outcome.anomalies);
        }
        if (existing == null || merged != existing) {
          _rows[r.table]![r.id] = merged;
          changed.add(RowRef(r.table, r.id));
          if (options.capture) _outbox[RowRef(r.table, r.id)] = ++_outboxSeq;
        }
      }
      queue = next;
    }
    for (final r in queue) {
      parkedNow.add(_park(r, ParkReason.missingParent, nowMs));
    }

    _orphanGuard(changed);

    // Orphan-guard writes carry clocks above anything received; observe the
    // newest of everything so the next local stamp is above all of it.
    for (final ref in changed) {
      final h = _rows[ref.table]![ref.id]!.hlc;
      if (h.compareTo(newest) > 0) newest = h;
    }
    if (newest.isNotEmpty) clock.observe(Hlc.parse(newest));

    return ApplyReport(
      applied: applied,
      changed: [for (final ref in changed) _rows[ref.table]![ref.id]!],
      conflicts: conflicts,
      anomalies: anomalies,
      parked: parkedNow,
    );
  }

  String _conflictKey(ConflictRecord c) =>
      '${c.table}/${c.rowId}/${c.column}/${c.lostHlc}';

  ParkedRow _park(RowState r, ParkReason reason, int nowMs) {
    final key = '${r.table}/${r.id}/${reason.name}';
    final held = _parked[key];
    final RowState row;
    if (held == null) {
      row = r;
    } else {
      row = _merge(held.row, r, schema.enabled(r.table)).state;
    }
    final p = ParkedRow(row, reason, held?.parkedAtMs ?? nowMs);
    _parked[key] = p;
    return p;
  }

  bool _missingParent(RowState r) {
    final t = schema.enabled(r.table);
    for (final e in t.cascadeFrom.entries) {
      final v = r.fields[e.key]?.value;
      if (v is String && !_rows[e.value]!.containsKey(v)) return true;
    }
    return false;
  }

  /// Tombstones live rows under a deleted parent, to a fixpoint. The writes
  /// are derived (see [derivedTombstone]) and queued for publishing so every
  /// replica ends with the same tombstone whichever order it saw things in.
  void _orphanGuard(Set<RowRef> changed) {
    final work = [...changed];
    while (work.isNotEmpty) {
      final ref = work.removeLast();
      final row = _rows[ref.table]?[ref.id];
      if (row == null) continue;
      final t = schema.enabled(ref.table);

      if (!row.isDeleted) {
        for (final e in t.cascadeFrom.entries) {
          final pid = row.fields[e.key]?.value;
          if (pid is! String) continue;
          final parent = _rows[e.value]![pid];
          if (parent != null && parent.isDeleted) {
            final d = derivedTombstone(row, parentTombstone: parent.deletedAt);
            _rows[ref.table]![ref.id] = d;
            _outbox[ref] = ++_outboxSeq;
            changed.add(ref);
            work.add(ref);
            break;
          }
        }
      } else {
        for (final child in schema.enabledTables) {
          for (final e in child.cascadeFrom.entries) {
            if (e.value != ref.table) continue;
            for (final c in _rows[child.name]!.values.toList()) {
              if (c.isDeleted || c.fields[e.key]?.value != ref.id) continue;
              final d = derivedTombstone(c, parentTombstone: row.deletedAt);
              final cref = RowRef(c.table, c.id);
              _rows[c.table]![c.id] = d;
              _outbox[cref] = ++_outboxSeq;
              changed.add(cref);
              work.add(cref);
            }
          }
        }
      }
    }
  }

  @override
  Future<RowState?> read(String table, String id) async => _rows[table]?[id];

  @override
  Future<List<RowState>> readAll() async => [
        for (final t in schema.topologicalOrder)
          ...(_rows[t]!.values.toList()..sort((a, b) => a.id.compareTo(b.id))),
      ];

  @override
  Future<List<RowState>> findLive(
    String table,
    String column,
    Object? value,
  ) async {
    final want = value;
    return [
      for (final r in _rows[table]!.values)
        if (!r.isDeleted && r.fields[column]?.value == want) r,
    ]..sort((a, b) => a.id.compareTo(b.id));
  }

  @override
  Future<List<RowState>> findRows(
    String table,
    String column,
    Object? value,
  ) async =>
      [
        for (final r in _rows[table]!.values)
          if (r.fields[column]?.value == value) r,
      ]..sort((a, b) => a.id.compareTo(b.id));

  @override
  Future<void> park(List<ParkedRow> rows) async {
    for (final p in rows) {
      _park(p.row, p.reason, p.parkedAtMs);
    }
  }

  @override
  Future<List<ParkedRow>> readParked({ParkReason? reason}) async => [
        for (final p in _parked.values)
          if (reason == null || p.reason == reason) p,
      ];

  @override
  Future<void> unpark(Iterable<ParkedRow> rows) async {
    for (final p in rows) {
      _parked.remove('${p.row.table}/${p.row.id}/${p.reason.name}');
    }
  }

  @override
  Future<List<ConflictRecord>> readConflicts() async =>
      _conflicts.values.toList();

  @override
  Future<String?> getState(String key) async => _state[key];

  @override
  Future<void> setState(String key, String? value) async {
    if (value == null) {
      _state.remove(key);
    } else {
      _state[key] = value;
    }
  }

  @override
  Future<int> purgeTombstones(bool Function(RowState) canPurge) async {
    var n = 0;
    for (final table in schema.topologicalOrder.reversed) {
      for (final r in _rows[table]!.values.toList()) {
        if (!r.isDeleted || !canPurge(r)) continue;
        if (_hasChild(r)) continue;
        _rows[table]!.remove(r.id);
        _outbox.remove(RowRef(table, r.id));
        n++;
      }
    }
    return n;
  }

  bool _hasChild(RowState parent) {
    for (final child in schema.enabledTables) {
      for (final e in child.cascadeFrom.entries) {
        if (e.value != parent.table) continue;
        for (final c in _rows[child.name]!.values) {
          if (c.fields[e.key]?.value == parent.id) return true;
        }
      }
    }
    return false;
  }

  @override
  Future<int> dropRows(Iterable<RowRef> refs) async {
    var n = 0;
    for (final ref in refs) {
      if (_rows[ref.table]?.remove(ref.id) != null) n++;
      _outbox.remove(ref);
    }
    return n;
  }

  @override
  Future<String> digest() async => stateDigest(await readAll());
}
