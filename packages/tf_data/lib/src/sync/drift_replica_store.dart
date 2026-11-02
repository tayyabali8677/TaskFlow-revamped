/// The Drift implementation of the sync engine's [ReplicaStore].
///
/// It reads and writes the real entity tables with plain SQL (the same
/// statements work for every sync-enabled table, so adding a table is a
/// registry change and not a code change here) and keeps the per-field clocks
/// in `sync_field_clock`. See the contract in `replica_store.dart`; the shared
/// contract suite in `tf_sync/testing.dart` runs against this class too.
///
/// Rules this class adds on top of the interface:
///
/// * **Remote changes are applied with capture suspended**
///   (`TaskFlowDatabase.withCaptureSuspended`), inside one transaction, with
///   foreign keys deferred. The capture triggers therefore stay quiet; this
///   class writes the field clocks itself, because a remote row brings a
///   clock per field and a trigger can only stamp `NEW.hlc`. A row whose
///   apply fails rolls back with the rest of the batch.
/// * **Derived writes are captured**: tombstones the orphan guard or a unique
///   key resolver make are queued in `sync_outbox` like a local edit, so every
///   peer receives them.
/// * **The row `hlc` never goes down.** It is the newest field clock of the
///   merged row, or the stored value if that is higher (a local write that
///   changed no replicated column still advanced it).
/// * **A unique index that a resolver guards** (`uq_tags_name`) cannot hold
///   the two live duplicates two devices created. When a write trips it, the
///   store asks the table's resolver what to do with the incoming row in the
///   company of the rows already here, applies that answer (loser tombstoned
///   with the merge marker, memberships carried over) and then the survivor.
///   A row that still violates a constraint is parked with
///   [ParkReason.constraint] instead of failing the whole batch.
/// * **After a backup restore** (see `restoreReconcileKey`) a remote value
///   that replaces a value from the restored data is recorded in
///   `sync_conflict`, so a restore never silently loses to, or wins over, a
///   peer.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:tf_domain/tf_domain.dart' show Hlc;
import 'package:tf_sync/tf_sync.dart';

import '../database.dart';
import '../repository/sync_context.dart';
import '../repository/tombstones.dart';
import 'sync_capture.dart';
import 'sync_schema_adapter.dart';

/// Whether [error] is a SQLite constraint violation, however Drift wrapped it.
bool _isConstraint(Object error) {
  if (error is SqliteException) return error.resultCode == 19;
  if (error is DriftWrappedException) {
    final cause = error.cause;
    return cause != null && _isConstraint(cause);
  }
  return false;
}

String _q(String name) => '"${name.replaceAll('"', '""')}"';

/// A stored row, with the row-level clock the envelope holds.
final class _Loaded {
  _Loaded(this.state, this.rowHlc);
  final RowState state;
  final String rowHlc;
}

/// State threaded through one [DriftReplicaStore.applyBatch].
final class _Ctx {
  _Ctx(this.nowMs, this.options, this.horizon);

  final int nowMs;
  final ApplyOptions options;

  /// Clocks at or below this belong to restored data (null: no restore to
  /// reconcile).
  final String? horizon;

  final Set<RowRef> changed = {};
  final Set<String> touched = {};
  final List<RowState> applied = [];
  final List<ConflictRecord> conflicts = [];
  final List<MergeAnomaly> anomalies = [];
  final List<ParkedRow> parked = [];
  String newest = '';

  void see(String hlc) {
    if (hlc.compareTo(newest) > 0) newest = hlc;
  }
}

final class DriftReplicaStore implements ReplicaStore {
  DriftReplicaStore({
    required this.db,
    required this.adapter,
    required this.sync,
    List<UniqueResolver> resolvers = const [],
  }) : _resolvers = {for (final r in resolvers) r.table: r};

  final TaskFlowDatabase db;
  final SyncSchemaAdapter adapter;

  /// The device clock; remote clocks are observed into it.
  final SyncContext sync;
  final Map<String, UniqueResolver> _resolvers;
  final Merger _merger = const Merger();

  @override
  SyncSchemaDescriptor get schema => adapter.schema;

  // ------------------------------------------------------------------ sql

  Future<List<QueryRow>> _select(String sql, [List<Object?> args = const []]) =>
      db.customSelect(
        sql,
        variables: [for (final a in args) Variable<Object>(a)],
      ).get();

  Future<void> _run(String sql, [List<Object?> args = const []]) =>
      db.customStatement(sql, args);

  Future<int> _runCount(String sql, [List<Object?> args = const []]) =>
      db.customUpdate(
        sql,
        variables: [for (final a in args) Variable<Object>(a)],
        updates: const {},
      );

  static Object? _sql(Object? v) => v is bool ? (v ? 1 : 0) : v;

  // ----------------------------------------------------------------- reads

  RowState _build(
    String table,
    Map<String, Object?> data,
    Map<String, ({String hlc, String? prev})> clocks,
  ) {
    final rowHlc = data['hlc']! as String;
    FieldValue field(String column, Object? value) {
      final c = clocks[column];
      return FieldValue(value, c?.hlc ?? rowHlc, prev: c?.prev);
    }

    return RowState(
      table: table,
      id: data['id']! as String,
      fields: {
        for (final c in adapter.dataColumns(table)) c: field(c, data[c]),
      },
      deletedAt: field('deleted_at', data['deleted_at']),
      updatedAt: data['updated_at']! as int,
      lastDeviceId: data['last_device_id']! as String,
    );
  }

  Map<String, ({String hlc, String? prev})> _clockMap(
          Iterable<QueryRow> rows) =>
      {
        for (final r in rows)
          r.read<String>('column_name'): (
            hlc: r.read<String>('hlc'),
            prev: r.read<String?>('prev_hlc'),
          ),
      };

  Future<_Loaded?> _load(String table, String id) async {
    final rows = await _select('SELECT * FROM ${_q(table)} WHERE id = ?', [id]);
    if (rows.isEmpty) return null;
    final clocks = await _select(
      'SELECT column_name, hlc, prev_hlc FROM sync_field_clock '
      'WHERE entity_table = ? AND row_id = ?',
      [table, id],
    );
    final data = rows.single.data;
    return _Loaded(
      _build(table, data, _clockMap(clocks)),
      data['hlc']! as String,
    );
  }

  Future<List<RowState>> _readTable(String table, {String? where}) async {
    final rows = await _select(
      'SELECT * FROM ${_q(table)}${where == null ? '' : ' WHERE $where'} '
      'ORDER BY id',
    );
    final clocks = <String, List<QueryRow>>{};
    for (final c in await _select(
      'SELECT row_id, column_name, hlc, prev_hlc FROM sync_field_clock '
      'WHERE entity_table = ?',
      [table],
    )) {
      clocks.putIfAbsent(c.read<String>('row_id'), () => []).add(c);
    }
    return [
      for (final r in rows)
        _build(
          table,
          r.data,
          _clockMap(clocks[r.data['id']! as String] ?? const []),
        ),
    ];
  }

  bool _synced(String table) => adapter.syncs(table);

  @override
  Future<RowState?> read(String table, String id) async {
    if (!_synced(table)) return null;
    return (await _load(table, id))?.state;
  }

  @override
  Future<List<RowState>> readAll() async => [
        for (final t in schema.topologicalOrder) ...await _readTable(t),
      ];

  void _checkColumn(String table, String column) {
    if (!schema.enabled(table).hasColumn(column)) {
      throw ArgumentError.value(column, 'column', 'is not a column of $table');
    }
  }

  @override
  Future<List<RowState>> findLive(
    String table,
    String column,
    Object? value,
  ) {
    _checkColumn(table, column);
    return _find(table, column, value, live: true);
  }

  @override
  Future<List<RowState>> findRows(
    String table,
    String column,
    Object? value,
  ) {
    _checkColumn(table, column);
    return _find(table, column, value, live: false);
  }

  Future<List<RowState>> _find(
    String table,
    String column,
    Object? value, {
    required bool live,
  }) async {
    final ids = await _select(
      'SELECT id FROM ${_q(table)} WHERE ${_q(column)} IS ?'
      '${live ? ' AND deleted_at IS NULL' : ''} ORDER BY id',
      [_sql(value)],
    );
    return [
      for (final r in ids)
        if (await _load(table, r.read<String>('id')) case final l?) l.state,
    ];
  }

  // ---------------------------------------------------------------- outbox

  @override
  Future<OutboxBatch> readOutbox() => db.transaction(() async {
        final head = await _select('SELECT MAX(seq) AS m FROM sync_outbox');
        final token = head.single.read<int?>('m') ?? 0;
        final entries = await _select(
          'SELECT entity_table, row_id FROM sync_outbox '
          'GROUP BY entity_table, row_id ORDER BY MAX(seq)',
        );
        final rows = <RowState>[];
        for (final e in entries) {
          final table = e.read<String>('entity_table');
          if (!_synced(table)) continue;
          // A row can be gone by now (garbage collected, dropped, replaced by
          // a restore): there is nothing to publish for it.
          final row = await read(table, e.read<String>('row_id'));
          if (row != null) rows.add(row);
        }
        return OutboxBatch(rows, token);
      });

  @override
  Future<void> clearOutbox(OutboxBatch batch) async {
    await _run('DELETE FROM sync_outbox WHERE seq <= ?', [batch.token]);
  }

  /// Rows queued for publishing (distinct), including ones that no longer
  /// exist. For diagnostics.
  Future<int> outboxLength() async => (await _select(
        'SELECT COUNT(*) AS n FROM (SELECT 1 FROM sync_outbox '
        'GROUP BY entity_table, row_id)',
      ))
          .single
          .read<int>('n');

  // ----------------------------------------------------------------- apply

  @override
  Future<ApplyReport> applyBatch(
    List<RowState> rows, {
    ApplyOptions options = const ApplyOptions(),
    required int nowMs,
  }) async {
    for (final r in rows) {
      schema.checkRow(r);
    }
    final ctx = _Ctx(nowMs, options, await _restoreHorizon());
    await db.withCaptureSuspended(() async {
      await _run('PRAGMA defer_foreign_keys = ON');
      await _apply(rows, ctx);
    });
    if (ctx.touched.isNotEmpty) {
      db.markTablesUpdated([
        for (final t in db.allTables)
          if (ctx.touched.contains(t.actualTableName)) t,
      ]);
    }
    if (ctx.newest.isNotEmpty) sync.observe(Hlc.parse(ctx.newest));
    return ApplyReport(
      applied: ctx.applied,
      changed: [
        for (final ref in ctx.changed)
          if (await read(ref.table, ref.id) case final r?) r,
      ],
      conflicts: ctx.conflicts,
      anomalies: ctx.anomalies,
      parked: ctx.parked,
    );
  }

  Future<String?> _restoreHorizon() async {
    final s = await getState(restoreReconcileKey);
    if (s == null) return null;
    try {
      final j = jsonDecode(s);
      final h = j is Map<String, Object?> ? j['horizon'] : null;
      return h is String ? h : null;
    } on FormatException {
      return null;
    }
  }

  Future<void> _apply(List<RowState> rows, _Ctx ctx) async {
    final order = {
      for (var i = 0; i < schema.topologicalOrder.length; i++)
        schema.topologicalOrder[i]: i,
    };

    // Rows parked for a missing parent get another chance with every apply.
    final retry = [
      for (final p in await readParked(reason: ParkReason.missingParent)) p,
    ];
    await unpark(retry);

    var queue = [for (final p in retry) p.row, ...rows]..sort((a, b) {
        final byTable = order[a.table]!.compareTo(order[b.table]!);
        return byTable != 0 ? byTable : a.id.compareTo(b.id);
      });

    var progress = true;
    while (queue.isNotEmpty && progress) {
      progress = false;
      final next = <RowState>[];
      for (final r in queue) {
        final existing = await _load(r.table, r.id);
        if (existing == null && ctx.options.parkUnknown) {
          ctx.parked.add(await _parkRow(r, ParkReason.quarantine, ctx.nowMs));
          progress = true;
          continue;
        }
        MergeOutcome? outcome;
        final RowState merged;
        if (existing == null) {
          merged = r;
        } else {
          outcome = _merger.merge(existing.state, r, schema.enabled(r.table));
          merged = outcome.state;
        }
        if (await _missingParent(merged)) {
          next.add(r);
          continue;
        }
        progress = true;
        if (existing == null || merged != existing.state) {
          final done = await _writeOrResolve(existing, merged, r, ctx);
          if (!done) continue;
        }
        ctx.applied.add(r);
        ctx.see(r.hlc);
        if (outcome != null) {
          ctx.anomalies.addAll(outcome.anomalies);
          ctx.conflicts.addAll(
            await _recordConflicts(outcome.conflicts, ctx.nowMs),
          );
          if (ctx.horizon != null) {
            ctx.conflicts.addAll(
              await _recordRestoreLosses(existing!.state, merged, ctx),
            );
          }
        }
      }
      queue = next;
    }
    for (final r in queue) {
      ctx.parked.add(await _parkRow(r, ParkReason.missingParent, ctx.nowMs));
    }

    await _orphanGuard(ctx);

    // Orphan-guard writes carry clocks above anything received; observe the
    // newest of everything so the next local stamp is above all of it.
    for (final ref in ctx.changed) {
      final l = await _load(ref.table, ref.id);
      if (l != null) ctx.see(l.state.hlc);
    }
  }

  Future<bool> _missingParent(RowState r) async {
    final t = schema.enabled(r.table);
    for (final e in t.cascadeFrom.entries) {
      final v = r.fields[e.key]?.value;
      if (v is! String) continue;
      final rows = await _select(
        'SELECT 1 FROM ${_q(e.value)} WHERE id = ?',
        [v],
      );
      if (rows.isEmpty) return true;
    }
    return false;
  }

  /// Writes [merged]. If the database refuses it, lets the table's resolver
  /// decide; if that does not help, parks [original]. Returns false when the
  /// row was parked.
  Future<bool> _writeOrResolve(
    _Loaded? existing,
    RowState merged,
    RowState original,
    _Ctx ctx,
  ) async {
    try {
      await db.transaction(
        () => _write(existing, merged, capture: ctx.options.capture, ctx: ctx),
      );
      ctx.changed.add(RowRef(merged.table, merged.id));
      return true;
    } on Object catch (e) {
      if (!_isConstraint(e)) rethrow;
    }

    final resolver = _resolvers[merged.table];
    if (resolver != null && !merged.isDeleted) {
      try {
        final derived = await resolver.resolve(merged, _Overlay(this, merged));
        if (derived.isNotEmpty) {
          await db.transaction(() async {
            var selfReplaced = false;
            // Losers first: the survivor's unique key is free once they are
            // tombstoned. Their dependants are re-created on the survivor in
            // the same transaction (foreign keys are deferred).
            final ordered = [
              ...derived.where((d) => d.isDeleted),
              ...derived.where((d) => !d.isDeleted),
            ];
            for (final d in ordered) {
              if (d.table == merged.table && d.id == merged.id) {
                selfReplaced = true;
              }
              await _mergeWrite(d, ctx);
            }
            if (!selfReplaced) {
              await _write(
                existing,
                merged,
                capture: ctx.options.capture,
                ctx: ctx,
              );
              ctx.changed.add(RowRef(merged.table, merged.id));
            }
          });
          return true;
        }
      } on Object catch (e) {
        if (!_isConstraint(e)) rethrow;
      }
    }
    ctx.parked.add(await _parkRow(original, ParkReason.constraint, ctx.nowMs));
    return false;
  }

  /// Merges [r] into whatever is stored and writes the result as this
  /// device's own write (queued for publishing). For derived writes.
  Future<void> _mergeWrite(RowState r, _Ctx ctx) async {
    final existing = await _load(r.table, r.id);
    final RowState merged = existing == null
        ? r
        : _merger.merge(existing.state, r, schema.enabled(r.table)).state;
    if (existing != null && merged == existing.state) return;
    await _write(existing, merged, capture: true, ctx: ctx);
    ctx.changed.add(RowRef(r.table, r.id));
    ctx.see(merged.hlc);
  }

  Future<void> _write(
    _Loaded? existing,
    RowState m, {
    required bool capture,
    required _Ctx ctx,
  }) async {
    final table = m.table;
    final cols = adapter.dataColumns(table);
    final hlc = existing != null && existing.rowHlc.compareTo(m.hlc) > 0
        ? existing.rowHlc
        : m.hlc;
    final values = [for (final c in cols) _sql(m.fields[c]?.value)];
    if (existing == null) {
      final names = [
        'id',
        'hlc',
        'updated_at',
        'last_device_id',
        'deleted_at',
        ...cols,
      ];
      await _run(
        'INSERT INTO ${_q(table)} (${names.map(_q).join(', ')}) '
        'VALUES (${List.filled(names.length, '?').join(', ')})',
        [
          m.id,
          hlc,
          m.updatedAt,
          m.lastDeviceId,
          m.deletedAt.value,
          ...values,
        ],
      );
    } else {
      final sets = [
        'hlc = ?',
        'updated_at = ?',
        'last_device_id = ?',
        'deleted_at = ?',
        for (final c in cols) '${_q(c)} = ?',
      ];
      await _run(
        'UPDATE ${_q(table)} SET ${sets.join(', ')} WHERE id = ?',
        [
          hlc,
          m.updatedAt,
          m.lastDeviceId,
          m.deletedAt.value,
          ...values,
          m.id,
        ],
      );
    }
    final before = existing?.state;
    for (final c in cols) {
      final f = m.fields[c];
      if (f == null || before?.fields[c] == f) continue;
      await _putClock(table, m.id, c, f);
    }
    if (before == null || before.deletedAt != m.deletedAt) {
      await _putClock(table, m.id, 'deleted_at', m.deletedAt);
    }
    if (capture) {
      await _run(
        'INSERT INTO sync_outbox (entity_table, row_id) VALUES (?, ?)',
        [table, m.id],
      );
    }
    ctx.touched.add(table);
  }

  Future<void> _putClock(
    String table,
    String id,
    String column,
    FieldValue f,
  ) =>
      _run(
        'INSERT INTO sync_field_clock '
        '(entity_table, row_id, column_name, hlc, prev_hlc) '
        'VALUES (?, ?, ?, ?, ?) '
        'ON CONFLICT (entity_table, row_id, column_name) DO UPDATE SET '
        'hlc = excluded.hlc, prev_hlc = excluded.prev_hlc',
        [table, id, column, f.hlc, f.prev],
      );

  /// Tombstones live rows under a deleted parent, to a fixpoint. The writes
  /// are derived (see `derivedTombstone`) and queued for publishing, so every
  /// replica ends with the same tombstone whichever order it saw things in.
  Future<void> _orphanGuard(_Ctx ctx) async {
    final work = [...ctx.changed];
    while (work.isNotEmpty) {
      final ref = work.removeLast();
      final loaded = await _load(ref.table, ref.id);
      if (loaded == null) continue;
      final row = loaded.state;
      final t = schema.enabled(ref.table);

      if (!row.isDeleted) {
        for (final e in t.cascadeFrom.entries) {
          final pid = row.fields[e.key]?.value;
          if (pid is! String) continue;
          final parent = await read(e.value, pid);
          if (parent != null && parent.isDeleted) {
            final d = derivedTombstone(row, parentTombstone: parent.deletedAt);
            await _write(loaded, d, capture: true, ctx: ctx);
            ctx.changed.add(ref);
            work.add(ref);
            break;
          }
        }
      } else {
        for (final child in schema.enabledTables) {
          for (final e in child.cascadeFrom.entries) {
            if (e.value != ref.table) continue;
            final kids = await _select(
              'SELECT id FROM ${_q(child.name)} '
              'WHERE ${_q(e.key)} = ? AND deleted_at IS NULL',
              [ref.id],
            );
            for (final k in kids) {
              final cl = await _load(child.name, k.read<String>('id'));
              if (cl == null) continue;
              final d = derivedTombstone(
                cl.state,
                parentTombstone: row.deletedAt,
              );
              await _write(cl, d, capture: true, ctx: ctx);
              final cref = RowRef(child.name, cl.state.id);
              ctx.changed.add(cref);
              work.add(cref);
            }
          }
        }
      }
    }
  }

  // ------------------------------------------------------------- conflicts

  String _conflictId(ConflictRecord c) =>
      '${c.table}/${c.rowId}/${c.column}/${c.lostHlc}';

  /// Stores the records not already held; returns those that were new.
  Future<List<ConflictRecord>> _recordConflicts(
    Iterable<ConflictRecord> records,
    int nowMs,
  ) async {
    final fresh = <ConflictRecord>[];
    for (final c in records) {
      final n = await _runCount(
        'INSERT OR IGNORE INTO sync_conflict (id, entity_table, row_id, '
        'column_name, lost_value, lost_hlc, lost_device, kept_hlc, created_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          _conflictId(c),
          c.table,
          c.rowId,
          c.column,
          canonicalJson(c.lostValue),
          c.lostHlc,
          c.lostDevice,
          c.keptHlc,
          nowMs,
        ],
      );
      if (n > 0) fresh.add(c);
    }
    return fresh;
  }

  /// After a restore: a remote value that replaced a value from the restored
  /// data is kept in `sync_conflict` (see the library comment).
  Future<List<ConflictRecord>> _recordRestoreLosses(
    RowState before,
    RowState after,
    _Ctx ctx,
  ) {
    final horizon = ctx.horizon!;
    final lost = <ConflictRecord>[];
    void check(String column, FieldValue was, FieldValue now) {
      if (now.hlc == was.hlc || was.hlc.compareTo(horizon) > 0) return;
      if (now.hlc.compareTo(was.hlc) < 0) return;
      if (now.canonicalValue == was.canonicalValue) return;
      lost.add(
        ConflictRecord(
          table: before.table,
          rowId: before.id,
          column: column,
          lostValue: was.value,
          lostHlc: was.hlc,
          keptHlc: now.hlc,
        ),
      );
    }

    for (final e in before.fields.entries) {
      final now = after.fields[e.key];
      if (now != null) check(e.key, e.value, now);
    }
    check('deleted_at', before.deletedAt, after.deletedAt);
    return _recordConflicts(lost, ctx.nowMs);
  }

  @override
  Future<List<ConflictRecord>> readConflicts() async {
    final rows = await _select(
      'SELECT entity_table, row_id, column_name, lost_value, lost_hlc, '
      'kept_hlc FROM sync_conflict ORDER BY created_at, id',
    );
    return [
      for (final r in rows)
        ConflictRecord(
          table: r.read<String>('entity_table'),
          rowId: r.read<String>('row_id'),
          column: r.read<String>('column_name'),
          lostValue: r.read<String?>('lost_value') == null
              ? null
              : jsonDecode(r.read<String>('lost_value')),
          lostHlc: r.read<String>('lost_hlc'),
          keptHlc: r.read<String?>('kept_hlc') ?? '',
        ),
    ];
  }

  // --------------------------------------------------------------- parking

  Future<ParkedRow> _parkRow(RowState r, ParkReason reason, int nowMs) async {
    final held = await _select(
      'SELECT state_json FROM sync_parked WHERE entity_table = ? AND row_id = ?',
      [r.table, r.id],
    );
    var row = r;
    var at = nowMs;
    if (held.isNotEmpty) {
      final (heldRow, heldAt) =
          _decodeParked(held.single.read<String>('state_json'));
      row = _merger.merge(heldRow, r, schema.enabled(r.table)).state;
      at = heldAt;
    }
    await _run(
      'INSERT INTO sync_parked (entity_table, row_id, state_json, reason) '
      'VALUES (?, ?, ?, ?) ON CONFLICT (entity_table, row_id) DO UPDATE SET '
      'state_json = excluded.state_json, reason = excluded.reason',
      [
        r.table,
        r.id,
        jsonEncode({'at': at, 'row': row.toJson()}),
        reason.name
      ],
    );
    return ParkedRow(row, reason, at);
  }

  (RowState, int) _decodeParked(String json) {
    final j = jsonDecode(json) as Map<String, Object?>;
    return (RowState.fromJson(j['row']), j['at']! as int);
  }

  @override
  Future<void> park(List<ParkedRow> rows) async {
    await db.transaction(() async {
      for (final p in rows) {
        await _parkRow(p.row, p.reason, p.parkedAtMs);
      }
    });
  }

  @override
  Future<List<ParkedRow>> readParked({ParkReason? reason}) async {
    final rows = await _select(
      'SELECT state_json, reason FROM sync_parked'
      '${reason == null ? '' : ' WHERE reason = ?'} '
      'ORDER BY entity_table, row_id',
      [if (reason != null) reason.name],
    );
    return [
      for (final r in rows)
        () {
          final (row, at) = _decodeParked(r.read<String>('state_json'));
          return ParkedRow(
            row,
            ParkReason.values.byName(r.read<String>('reason')),
            at,
          );
        }(),
    ];
  }

  @override
  Future<void> unpark(Iterable<ParkedRow> rows) async {
    for (final p in rows) {
      await _run(
        'DELETE FROM sync_parked '
        'WHERE entity_table = ? AND row_id = ? AND reason = ?',
        [p.row.table, p.row.id, p.reason.name],
      );
    }
  }

  // ----------------------------------------------------------------- state

  @override
  Future<String?> getState(String key) async {
    final rows = await _select(
      'SELECT value FROM sync_state WHERE key = ?',
      [key],
    );
    return rows.isEmpty ? null : rows.single.read<String>('value');
  }

  @override
  Future<void> setState(String key, String? value) async {
    if (value == null) {
      await _run('DELETE FROM sync_state WHERE key = ?', [key]);
    } else {
      await _run(
        'INSERT INTO sync_state (key, value) VALUES (?, ?) '
        'ON CONFLICT (key) DO UPDATE SET value = excluded.value',
        [key, value],
      );
    }
  }

  // ------------------------------------------------------------ gc / drop

  Future<bool> _hasChild(RowState parent) async {
    for (final child in schema.enabledTables) {
      for (final e in child.cascadeFrom.entries) {
        if (e.value != parent.table) continue;
        final rows = await _select(
          'SELECT 1 FROM ${_q(child.name)} WHERE ${_q(e.key)} = ? LIMIT 1',
          [parent.id],
        );
        if (rows.isNotEmpty) return true;
      }
    }
    return false;
  }

  Future<void> _remove(String table, String id) =>
      TombstoneCollector(db).removeRow(table, id);

  @override
  Future<int> purgeTombstones(
      bool Function(RowState tombstone) canPurge) async {
    final touched = <String>{};
    final n = await db.withPhysicalDeleteAllowed(() async {
      await _run('PRAGMA defer_foreign_keys = ON');
      var removed = 0;
      for (final table in schema.topologicalOrder.reversed) {
        for (final row in await _readTable(
          table,
          where: 'deleted_at IS NOT NULL',
        )) {
          if (!canPurge(row) || await _hasChild(row)) continue;
          await _remove(table, row.id);
          touched.add(table);
          removed++;
        }
      }
      return removed;
    });
    _notify(touched);
    return n;
  }

  @override
  Future<int> dropRows(Iterable<RowRef> refs) async {
    final touched = <String>{};
    final n = await db.withPhysicalDeleteAllowed(() async {
      await _run('PRAGMA defer_foreign_keys = ON');
      var removed = 0;
      for (final ref in refs) {
        if (!_synced(ref.table)) continue;
        final had = await _load(ref.table, ref.id) != null;
        await _remove(ref.table, ref.id);
        if (had) {
          removed++;
          touched.add(ref.table);
        }
      }
      return removed;
    });
    _notify(touched);
    return n;
  }

  void _notify(Set<String> tables) {
    if (tables.isEmpty) return;
    db.markTablesUpdated([
      for (final t in db.allTables)
        if (tables.contains(t.actualTableName)) t,
    ]);
  }

  @override
  Future<String> digest() async => stateDigest(await readAll());
}

/// The store as the resolver should see it while a row is being applied: the
/// stored rows plus the incoming one, which cannot be stored yet.
final class _Overlay implements ReplicaStore {
  _Overlay(this._base, this._pending);

  final DriftReplicaStore _base;
  final RowState _pending;

  bool _matches(String table, String column, Object? value) =>
      table == _pending.table &&
      !_pending.isDeleted &&
      _pending.fields[column]?.value == value;

  @override
  Future<List<RowState>> findLive(
    String table,
    String column,
    Object? value,
  ) async {
    final rows = await _base.findLive(table, column, value);
    if (!_matches(table, column, value)) return rows;
    return [
      for (final r in rows)
        if (r.id != _pending.id) r,
      _pending,
    ]..sort((a, b) => a.id.compareTo(b.id));
  }

  @override
  Future<List<RowState>> findRows(
    String table,
    String column,
    Object? value,
  ) async {
    final rows = await _base.findRows(table, column, value);
    if (!_matches(table, column, value)) return rows;
    return [
      for (final r in rows)
        if (r.id != _pending.id) r,
      _pending,
    ]..sort((a, b) => a.id.compareTo(b.id));
  }

  @override
  Future<RowState?> read(String table, String id) async =>
      table == _pending.table && id == _pending.id
          ? _pending
          : _base.read(table, id);

  @override
  SyncSchemaDescriptor get schema => _base.schema;

  @override
  Future<OutboxBatch> readOutbox() => _base.readOutbox();
  @override
  Future<void> clearOutbox(OutboxBatch batch) => _base.clearOutbox(batch);
  @override
  Future<ApplyReport> applyBatch(
    List<RowState> rows, {
    ApplyOptions options = const ApplyOptions(),
    required int nowMs,
  }) =>
      _base.applyBatch(rows, options: options, nowMs: nowMs);
  @override
  Future<List<RowState>> readAll() => _base.readAll();
  @override
  Future<void> park(List<ParkedRow> rows) => _base.park(rows);
  @override
  Future<List<ParkedRow>> readParked({ParkReason? reason}) =>
      _base.readParked(reason: reason);
  @override
  Future<void> unpark(Iterable<ParkedRow> rows) => _base.unpark(rows);
  @override
  Future<List<ConflictRecord>> readConflicts() => _base.readConflicts();
  @override
  Future<String?> getState(String key) => _base.getState(key);
  @override
  Future<void> setState(String key, String? value) =>
      _base.setState(key, value);
  @override
  Future<int> purgeTombstones(bool Function(RowState tombstone) canPurge) =>
      _base.purgeTombstones(canPurge);
  @override
  Future<int> dropRows(Iterable<RowRef> refs) => _base.dropRows(refs);
  @override
  Future<String> digest() => _base.digest();
}
