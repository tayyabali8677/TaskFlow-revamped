/// The local-only bookkeeping tables of sync (schema v4), implementing
/// `docs/superpowers/plans/2026-11-01-P2-sync.md` section 2.3.
///
/// **None of these ever leaves this install** (`SyncClass.localOnly`): they
/// describe what THIS device has seen, queued and parked. They carry no
/// tracking columns and no tombstones, and they are not backed up (a restored
/// database rebuilds them from its rows).
///
/// Row-level `hlc` stays on the entity tables. The per-field layer that
/// 04-SYNC-READINESS section 10 deferred lives here, in a side table, so no
/// entity table changes shape.
///
/// Every table here is created by `m.createTable` in the v3 -> v4 step, which
/// emits the CURRENT definition. They are new in v4, so that is correct today;
/// a later change to one of them needs its own migration step with frozen DDL.
library;

import 'package:drift/drift.dart';

/// The clock of every replicated field of every replicated row.
///
/// Written by the capture triggers (`SyncTriggerInstaller`) from the stamp the
/// repository already put on the row, so no repository changes and a forgotten
/// call site cannot bypass it. `deleted_at` is a field like any other.
@DataClassName('SyncFieldClockRow')
class SyncFieldClocks extends Table {
  @override
  String get tableName => 'sync_field_clock';

  TextColumn get entityTable => text()
      .named('entity_table')
      .customConstraint('NOT NULL COLLATE BINARY')();

  TextColumn get rowId =>
      text().named('row_id').customConstraint('NOT NULL COLLATE BINARY')();

  TextColumn get columnName =>
      text().named('column_name').customConstraint('NOT NULL COLLATE BINARY')();

  /// The clock of the write that last changed the field. `COLLATE BINARY` for
  /// the same reason as on the entity tables (04-SR 5.1.2).
  TextColumn get hlc => text().customConstraint('NOT NULL COLLATE BINARY')();

  /// The field's clock before that write: the "what did the writer see" input
  /// of concurrent long-text detection (plan 2.4, Class 6).
  TextColumn get prevHlc =>
      text().named('prev_hlc').customConstraint('NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {entityTable, rowId, columnName};

  @override
  bool get withoutRowId => true;
}

/// Rows changed locally and not yet published. Coalesced with DISTINCT at
/// flush; `seq` only orders the queue.
@DataClassName('SyncOutboxRow')
class SyncOutboxEntries extends Table {
  @override
  String get tableName => 'sync_outbox';

  IntColumn get seq => integer().autoIncrement()();

  TextColumn get entityTable => text()
      .named('entity_table')
      .customConstraint('NOT NULL COLLATE BINARY')();

  TextColumn get rowId =>
      text().named('row_id').customConstraint('NOT NULL COLLATE BINARY')();
}

/// A single row (`id` = 1) saying whether remote changes are being applied.
/// The capture triggers are inert while `applying` is 1, so applying a merged
/// remote row does not echo it straight back into the outbox.
@DataClassName('SyncApplyStateRow')
class SyncApplyStates extends Table {
  @override
  String get tableName => 'sync_apply_state';

  IntColumn get id => integer().customConstraint('NOT NULL CHECK (id = 1)')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  IntColumn get applying => integer().withDefault(const Constant(0))();
}

/// Small key/value state: local seq, per-peer cursors, schema floor, gc epoch,
/// last digest, `gc_running`, the installed trigger hash.
@DataClassName('SyncStateRow')
class SyncStateEntries extends Table {
  @override
  String get tableName => 'sync_state';

  TextColumn get key => text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {key};

  TextColumn get value => text()();
}

/// The peer registry garbage collection reads its ack floor from.
@DataClassName('SyncPeerRow')
class SyncPeers extends Table {
  @override
  String get tableName => 'sync_peer';

  TextColumn get peerId =>
      text().named('peer_id').customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {peerId};

  TextColumn get label => text().nullable()();
  TextColumn get platform => text().nullable()();
  IntColumn get schemaVersion => integer().named('schema_version').nullable()();
  IntColumn get lastSeenMs => integer().named('last_seen_ms').nullable()();

  /// JSON map of the highest clock this peer has acknowledged per peer.
  TextColumn get ackedJson => text().named('acked_json').nullable()();

  IntColumn get stale => integer().withDefault(const Constant(0))();
}

/// A value that lost a concurrent edit (Class 6) or was quarantined as an
/// anomaly. User recoverable; never silently dropped.
@DataClassName('SyncConflictRow')
class SyncConflicts extends Table {
  @override
  String get tableName => 'sync_conflict';

  TextColumn get id => text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  TextColumn get entityTable => text()
      .named('entity_table')
      .customConstraint('NOT NULL COLLATE BINARY')();

  TextColumn get rowId =>
      text().named('row_id').customConstraint('NOT NULL COLLATE BINARY')();

  TextColumn get columnName => text().named('column_name')();

  TextColumn get lostValue => text().named('lost_value').nullable()();

  TextColumn get lostHlc =>
      text().named('lost_hlc').customConstraint('NOT NULL COLLATE BINARY')();

  TextColumn get lostDevice => text().named('lost_device').nullable()();

  TextColumn get keptHlc =>
      text().named('kept_hlc').customConstraint('NULL COLLATE BINARY')();

  IntColumn get createdAt => integer().named('created_at')();

  IntColumn get resolved => integer().withDefault(const Constant(0))();
}

/// Remote rows that cannot be applied yet (missing FK parent, clock skew,
/// gc quarantine). Retried after later applies; never dropped.
@DataClassName('SyncParkedRow')
class SyncParkedRows extends Table {
  @override
  String get tableName => 'sync_parked';

  TextColumn get entityTable => text()
      .named('entity_table')
      .customConstraint('NOT NULL COLLATE BINARY')();

  TextColumn get rowId =>
      text().named('row_id').customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {entityTable, rowId};

  TextColumn get stateJson => text().named('state_json')();

  TextColumn get reason => text()();
}
