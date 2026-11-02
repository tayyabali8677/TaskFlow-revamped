/// Small builders shared by the tf_sync tests.
library;

import 'package:tf_sync/tf_sync.dart';

const String devA = 'aaaaaaaaaaaaaaaa';
const String devB = 'bbbbbbbbbbbbbbbb';
const String devC = 'cccccccccccccccc';

/// Canonical 34-character clock for a test.
String hlc(int millis, {int counter = 0, String dev = devA}) =>
    '${millis.toRadixString(16).padLeft(12, '0')}-'
    '${counter.toRadixString(16).padLeft(4, '0')}-$dev';

FieldValue fv(Object? value, String clock, {String? prev}) =>
    FieldValue(value, clock, prev: prev);

/// A live row whose every field was written at [at] unless overridden.
RowState row({
  String table = 'tasks',
  String id = 't1',
  Map<String, Object?> values = const {},
  required String at,
  Map<String, FieldValue> fields = const {},
  FieldValue? deletedAt,
  int? updatedAt,
  String lastDeviceId = devA,
}) {
  return RowState(
    table: table,
    id: id,
    fields: {
      for (final e in values.entries) e.key: FieldValue(e.value, at),
      ...fields,
    },
    deletedAt: deletedAt ?? FieldValue(null, at),
    updatedAt: updatedAt ?? 1000,
    lastDeviceId: lastDeviceId,
  );
}

/// Returns [r] with the given field replaced and the row metadata of the
/// writer, the way a real local edit would produce it.
RowState edited(
  RowState r,
  String column,
  Object? value,
  String clock, {
  String? prev,
  String dev = devA,
  int updatedAt = 2000,
}) {
  return RowState(
    table: r.table,
    id: r.id,
    fields: {...r.fields, column: FieldValue(value, clock, prev: prev)},
    deletedAt: r.deletedAt,
    updatedAt: updatedAt,
    lastDeviceId: dev,
  );
}

RowState deleted(
  RowState r,
  String clock, {
  int when = 5000,
  String dev = devA,
}) {
  return RowState(
    table: r.table,
    id: r.id,
    fields: r.fields,
    deletedAt: FieldValue(when, clock, prev: r.deletedAt.hlc),
    updatedAt: when,
    lastDeviceId: dev,
  );
}

/// Class 1 table with a Class 6 `notes` column.
TableDescriptor tasksTable() => TableDescriptor(
      name: 'tasks',
      syncClass: SyncClass.fieldLevelLww,
      columns: const ['title', 'due', 'status', 'notes'],
      longTextColumns: const ['notes'],
    );

/// Class 2 ledger with a money-bearing column.
TableDescriptor ledgerTable() => TableDescriptor(
      name: 'ledger',
      syncClass: SyncClass.appendOnly,
      columns: const ['amount_minor', 'account_id', 'category', 'memo'],
      immutableColumns: const ['amount_minor', 'account_id'],
    );
