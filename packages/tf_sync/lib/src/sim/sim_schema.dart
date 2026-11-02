/// The toy schema the simulator runs on. It mirrors the shape of the real task
/// domain: a cascade tree, a naturally keyed table, a membership table with
/// deterministic ids, Class 6 text columns and an append-only ledger.
library;

import 'package:tf_domain/tf_domain.dart' show SyncClass;

import '../core/row_state.dart';
import '../core/schema_descriptor.dart';

/// Tables a delete cascades through, root first.
const List<String> simTreeTables = ['areas', 'projects', 'tasks', 'subtasks'];

SyncSchemaDescriptor buildSimSchema() => SyncSchemaDescriptor([
      TableDescriptor(
        name: 'areas',
        syncClass: SyncClass.fieldLevelLww,
        columns: const ['name'],
      ),
      TableDescriptor(
        name: 'projects',
        syncClass: SyncClass.fieldLevelLww,
        columns: const ['name', 'description', 'area_id'],
        longTextColumns: const ['description'],
        parents: const ['areas'],
        cascadeFrom: const {'area_id': 'areas'},
      ),
      TableDescriptor(
        name: 'tasks',
        syncClass: SyncClass.fieldLevelLww,
        columns: const ['title', 'notes', 'due', 'status', 'project_id'],
        longTextColumns: const ['notes'],
        parents: const ['projects'],
        cascadeFrom: const {'project_id': 'projects'},
      ),
      TableDescriptor(
        name: 'subtasks',
        syncClass: SyncClass.fieldLevelLww,
        columns: const ['title', 'done', 'task_id'],
        parents: const ['tasks'],
        cascadeFrom: const {'task_id': 'tasks'},
      ),
      TableDescriptor(
        name: 'tags',
        syncClass: SyncClass.fieldLevelLww,
        columns: const ['name'],
        naturalKey: const ['name'],
      ),
      TableDescriptor(
        name: 'task_tags',
        syncClass: SyncClass.setMembership,
        columns: const ['task_id', 'tag_id'],
        parents: const ['tasks', 'tags'],
        cascadeFrom: const {'task_id': 'tasks', 'tag_id': 'tags'},
      ),
      TableDescriptor(
        name: 'ledger',
        syncClass: SyncClass.appendOnly,
        columns: const ['amount_minor', 'account_id', 'category', 'memo'],
        immutableColumns: const ['amount_minor', 'account_id'],
      ),
    ]);

/// Deterministic id of a membership row, the stand-in for the real
/// `uuidv5(task_id|tag_id)`.
String membershipId(String taskId, String tagId) => '$taskId|$tagId';

/// Columns of [table] a local edit may change (immutable ones excluded).
List<String> simEditableColumns(SyncSchemaDescriptor schema, String table) {
  final t = schema.enabled(table);
  return [
    for (final c in t.columns)
      if (!t.isImmutable(c) && !t.cascadeFrom.containsKey(c)) c,
  ];
}

/// Whether `row` is the simulator's idea of a live row.
bool simIsLive(RowState? row) => row != null && !row.isDeleted;
