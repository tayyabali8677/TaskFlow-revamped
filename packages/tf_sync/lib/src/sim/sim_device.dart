/// One simulated device: a store, a clock, a mailbox and a way to sync.
library;

import 'package:tf_domain/tf_domain.dart';

import '../core/field_value.dart';
import '../core/in_memory_replica_store.dart';
import '../core/replica_store.dart';
import '../core/row_state.dart';
import '../core/schema_descriptor.dart';
import '../transport/mailbox.dart';
import 'sim_clock.dart';
import 'sim_ops.dart';
import 'sim_schema.dart';

/// One acknowledged local write of one field, as the user's device made it.
/// The reference model replays these; they are recorded where the write is
/// made, not read back from the store, so the oracle does not trust the thing
/// it checks.
final class WriteRecord {
  const WriteRecord({
    required this.table,
    required this.id,
    required this.column,
    required this.value,
    required this.hlc,
    required this.prev,
    required this.device,
  });

  final String table;
  final String id;

  /// A data column, or `deleted_at`.
  final String column;
  final Object? value;
  final String hlc;
  final String? prev;
  final String device;

  @override
  String toString() => '$table/$id.$column=$value @ $hlc';
}

/// How a simulated device syncs. T05's `SyncEngine` plugs in through this.
abstract interface class SimSyncDriver {
  Future<void> sync();
}

/// Builds the driver of a device once its store and mailbox exist.
typedef SimDriverFactory = SimSyncDriver Function(SimNode device);

/// What the world, the drivers and the invariants need of a device. The
/// in-memory [SimDevice] is one; a test package can supply another (a real
/// database behind real repositories) and run the same scenarios and checks.
abstract interface class SimNode {
  int get index;

  /// Both the sync device id and the HLC discriminator.
  String get id;
  SimClock get wall;
  Mailbox get mailbox;

  /// Shape version this device runs. Raised by tests to model an upgrade.
  int get schemaVersion;
  set schemaVersion(int value);

  /// The data, as the sync engine sees it.
  ReplicaStore get store;

  /// Violations noticed while writing (a stamp that did not increase).
  List<String> get problems;

  /// Runs a data or extension op. Returns false when it was skipped.
  Future<bool> exec(SimOp op);

  Future<void> sync();

  /// Rows written here and not yet published.
  Future<int> pendingLocal();

  /// Prepares the node (opens its database). Called once, before any op.
  Future<void> open();

  /// Releases what [open] acquired. Called when a world is finished with.
  Future<void> close();
}

final class SimDevice implements SimNode {
  SimDevice({
    required this.index,
    required this.id,
    required this.schema,
    required this.wall,
    required this.mailbox,
    required this.schemaVersion,
    required SimDriverFactory driver,
    MergeFn? merge,
    required this.onWrite,
  })  : clock = HlcClock(deviceId: id, wallClock: wall.now),
        stamps = [] {
    store = InMemoryReplicaStore(schema: schema, clock: clock, merge: merge);
    this.driver = driver(this);
  }

  @override
  final int index;

  /// Both the sync device id and the HLC discriminator.
  @override
  final String id;
  final SyncSchemaDescriptor schema;
  @override
  final SimClock wall;
  @override
  final Mailbox mailbox;

  /// Shape version this device runs. Raised by tests to model an upgrade.
  @override
  int schemaVersion;
  final HlcClock clock;
  @override
  late final InMemoryReplicaStore store;
  late final SimSyncDriver driver;
  final void Function(WriteRecord) onWrite;

  /// Every clock this device issued for a local write, in order.
  final List<String> stamps;

  /// Violations noticed while writing (a stamp that did not increase).
  @override
  final List<String> problems = [];

  String _stamp() {
    final s = clock.issue().toString();
    if (stamps.isNotEmpty && s.compareTo(stamps.last) <= 0) {
      problems.add('device $id: stamp $s is not above ${stamps.last}');
    }
    stamps.add(s);
    return s;
  }

  void _write(
    String table,
    String id,
    String column,
    Object? value,
    String hlc,
    String? prev,
  ) {
    onWrite(
      WriteRecord(
        table: table,
        id: id,
        column: column,
        value: value,
        hlc: hlc,
        prev: prev,
        device: this.id,
      ),
    );
  }

  Future<bool> _live(String table, String rowId) async =>
      simIsLive(await store.read(table, rowId));

  /// Whether every cascade parent of [values]/[row] is live here.
  Future<bool> _parentsLive(String table, Map<String, Object?> cols) async {
    for (final e in schema.enabled(table).cascadeFrom.entries) {
      final v = cols[e.key];
      if (v is String && !await _live(e.value, v)) return false;
      if (v == null && table == 'task_tags') return false;
    }
    return true;
  }

  /// Runs a data op. Returns false when it was skipped.
  @override
  Future<bool> exec(SimOp op) async {
    switch (op) {
      case CreateOp():
        return _create(op.table, op.id, op.values);
      case EditOp():
        return _edit(op.table, op.id, op.values);
      case DeleteOp():
        return _delete(op.table, op.id);
      case ReviveOp():
        return _revive(op.table, op.id);
      case MemberAddOp():
        return _memberAdd(op.taskId, op.tagId);
      case MemberRemoveOp():
        return _memberRemove(op.taskId, op.tagId);
      case LedgerAppendOp():
        return _create('ledger', op.id, {
          'amount_minor': op.amountMinor,
          'account_id': op.accountId,
          'category': op.category,
          'memo': null,
        });
      default:
        throw ArgumentError('Not a data op: ${op.runtimeType}');
    }
  }

  @override
  Future<void> sync() => driver.sync();

  @override
  Future<int> pendingLocal() async => store.outboxLength;

  @override
  Future<void> open() async {}

  @override
  Future<void> close() async {}

  Future<bool> _create(
    String table,
    String rowId,
    Map<String, Object?> values,
  ) async {
    if (await store.read(table, rowId) != null) return false;
    final t = schema.enabled(table);
    final cols = {for (final c in t.columns) c: values[c]};
    if (!await _parentsLive(table, cols)) return false;
    if (table == 'tags') {
      // The repository's uniqueness check: this device would not make a
      // second live tag of the same name. Another device still can.
      if ((await store.findLive('tags', 'name', cols['name'])).isNotEmpty) {
        return false;
      }
    }
    final s = _stamp();
    final ms = wall.now();
    final row = RowState(
      table: table,
      id: rowId,
      fields: {for (final e in cols.entries) e.key: FieldValue(e.value, s)},
      deletedAt: FieldValue(null, s),
      updatedAt: ms,
      lastDeviceId: id,
    );
    for (final e in cols.entries) {
      _write(table, rowId, e.key, e.value, s, null);
    }
    _write(table, rowId, 'deleted_at', null, s, null);
    store.writeLocal([row]);
    return true;
  }

  Future<bool> _edit(
    String table,
    String rowId,
    Map<String, Object?> values,
  ) async {
    final row = await store.read(table, rowId);
    if (!simIsLive(row)) return false;
    final editable = simEditableColumns(schema, table);
    final changes = <String, Object?>{
      for (final e in values.entries)
        if (editable.contains(e.key) && row!.fields[e.key]?.value != e.value)
          e.key: e.value,
    };
    if (changes.isEmpty) return false;
    final s = _stamp();
    final fields = {...row!.fields};
    for (final e in changes.entries) {
      final prev = row.fields[e.key]?.hlc;
      fields[e.key] = FieldValue(e.value, s, prev: prev);
      _write(table, rowId, e.key, e.value, s, prev);
    }
    store.writeLocal([
      RowState(
        table: table,
        id: rowId,
        fields: fields,
        deletedAt: row.deletedAt,
        updatedAt: wall.now(),
        lastDeviceId: id,
      ),
    ]);
    return true;
  }

  Future<bool> _delete(String table, String rowId) async {
    final root = await store.read(table, rowId);
    if (!simIsLive(root)) return false;
    final all = await store.readAll();
    final subtree = <RowState>[root!];
    final seen = {RowRef(table, rowId)};
    for (var i = 0; i < subtree.length; i++) {
      final parent = subtree[i];
      for (final child in all) {
        if (child.isDeleted || seen.contains(RowRef(child.table, child.id))) {
          continue;
        }
        final t = schema.enabled(child.table);
        for (final e in t.cascadeFrom.entries) {
          if (e.value == parent.table &&
              child.fields[e.key]?.value == parent.id) {
            seen.add(RowRef(child.table, child.id));
            subtree.add(child);
            break;
          }
        }
      }
    }
    final s = _stamp();
    final ms = wall.now();
    final out = <RowState>[];
    for (final r in subtree) {
      final prev = r.deletedAt.hlc;
      out.add(
        RowState(
          table: r.table,
          id: r.id,
          fields: r.fields,
          deletedAt: FieldValue(ms, s, prev: prev),
          updatedAt: ms,
          lastDeviceId: id,
        ),
      );
      _write(r.table, r.id, 'deleted_at', ms, s, prev);
    }
    store.writeLocal(out);
    return true;
  }

  Future<bool> _revive(String table, String rowId) async {
    if (table != 'subtasks' && table != 'task_tags') return false;
    final row = await store.read(table, rowId);
    if (row == null || !row.isDeleted) return false;
    final cols = {for (final e in row.fields.entries) e.key: e.value.value};
    if (!await _parentsLive(table, cols)) return false;
    final s = _stamp();
    final prev = row.deletedAt.hlc;
    store.writeLocal([
      RowState(
        table: table,
        id: rowId,
        fields: row.fields,
        deletedAt: FieldValue(null, s, prev: prev),
        updatedAt: wall.now(),
        lastDeviceId: id,
      ),
    ]);
    _write(table, rowId, 'deleted_at', null, s, prev);
    return true;
  }

  Future<bool> _memberAdd(String taskId, String tagId) async {
    if (!await _live('tasks', taskId) || !await _live('tags', tagId)) {
      return false;
    }
    final mid = membershipId(taskId, tagId);
    final row = await store.read('task_tags', mid);
    if (row == null) {
      return _create('task_tags', mid, {'task_id': taskId, 'tag_id': tagId});
    }
    if (row.isDeleted) return _revive('task_tags', mid);
    return false;
  }

  Future<bool> _memberRemove(String taskId, String tagId) async {
    final mid = membershipId(taskId, tagId);
    final row = await store.read('task_tags', mid);
    if (!simIsLive(row)) return false;
    return _delete('task_tags', mid);
  }
}
