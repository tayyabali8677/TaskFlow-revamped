/// The unit two devices exchange: a row as a map of clocked fields.
library;

import 'dart:collection';

import 'canonical_json.dart';
import 'field_value.dart';

/// Column names the wire model owns. A table may not declare them as data.
const Set<String> reservedColumns = {
  'id',
  'hlc',
  'deleted_at',
  'updated_at',
  'last_device_id',
};

/// A delta-state snapshot of one row: every field carries its own clock.
///
/// Merging two states of the same row is a per-field "higher clock wins"
/// (see `Merger`). That function is commutative, associative and idempotent,
/// so delivery order, duplication and retries cannot change the outcome.
///
/// `deleted_at` is held apart from [fields] but behaves as one more field: it
/// has its own clock, and only a write that sets it can change it. A later
/// edit to the title therefore never revives a deleted row.
final class RowState {
  RowState({
    required this.table,
    required this.id,
    required Map<String, FieldValue> fields,
    required this.deletedAt,
    required this.updatedAt,
    required this.lastDeviceId,
  }) : fields = _sorted(fields) {
    if (table.isEmpty) throw ArgumentError.value(table, 'table', 'is empty');
    if (id.isEmpty) throw ArgumentError.value(id, 'id', 'is empty');
    if (updatedAt < 0) {
      throw ArgumentError.value(updatedAt, 'updatedAt', 'is negative');
    }
    if (lastDeviceId.isEmpty) {
      throw ArgumentError.value(lastDeviceId, 'lastDeviceId', 'is empty');
    }
    final v = deletedAt.value;
    if (v != null && v is! int) {
      throw ArgumentError.value(
        v,
        'deletedAt',
        'must be null (live) or integer millis',
      );
    }
  }

  /// Decodes the wire form produced by [toJson].
  factory RowState.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw FormatException('A row must be an object', json);
    }
    final t = json['t'];
    final id = json['id'];
    final f = json['f'];
    final d = json['d'];
    final u = json['u'];
    final dev = json['dev'];
    if (t is! String || id is! String || dev is! String || u is! int) {
      throw FormatException('A row needs "t", "id", "u" and "dev"', json);
    }
    if (f is! Map<String, Object?>) {
      throw FormatException('A row needs its fields ("f")', json);
    }
    if (d == null) {
      throw FormatException('A row needs "d" (deleted_at)', json);
    }
    try {
      return RowState(
        table: t,
        id: id,
        fields: {
          for (final e in f.entries) e.key: FieldValue.fromJson(e.value),
        },
        deletedAt: FieldValue.fromJson(d),
        updatedAt: u,
        lastDeviceId: dev,
      );
    } on ArgumentError catch (e) {
      throw FormatException('Bad row: ${e.message}', json);
    }
  }

  /// Table name, as declared in the schema descriptor.
  final String table;

  /// Primary key of the row.
  final String id;

  /// Data columns by name, sorted by name, unmodifiable.
  final Map<String, FieldValue> fields;

  /// The tombstone field. Value null means live; an integer is the wall-clock
  /// millis of the delete (display only; the clock orders).
  final FieldValue deletedAt;

  /// Wall-clock millis of the newest write. Display only, never ordering.
  final int updatedAt;

  /// Device that made the newest write.
  final String lastDeviceId;

  /// True when the newest tombstone write marked the row deleted.
  bool get isDeleted => deletedAt.value != null;

  /// Row level clock: the newest clock over all fields and `deleted_at`.
  String get hlc {
    var newest = deletedAt.hlc;
    for (final f in fields.values) {
      if (f.hlc.compareTo(newest) > 0) newest = f.hlc;
    }
    return newest;
  }

  /// The wire form.
  Map<String, Object?> toJson() => {
        't': table,
        'id': id,
        'f': {for (final e in fields.entries) e.key: e.value.toJson()},
        'd': deletedAt.toJson(),
        'u': updatedAt,
        'dev': lastDeviceId,
      };

  /// Canonical JSON of [toJson]: identical bytes for identical rows.
  String toCanonicalJson() => canonicalJson(toJson());

  @override
  bool operator ==(Object other) {
    if (other is! RowState) return false;
    if (other.table != table ||
        other.id != id ||
        other.updatedAt != updatedAt ||
        other.lastDeviceId != lastDeviceId ||
        other.deletedAt != deletedAt ||
        other.fields.length != fields.length) {
      return false;
    }
    for (final e in fields.entries) {
      if (other.fields[e.key] != e.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        table,
        id,
        updatedAt,
        lastDeviceId,
        deletedAt,
        Object.hashAll(fields.entries.map((e) => Object.hash(e.key, e.value))),
      );

  @override
  String toString() => 'RowState($table/$id ${toCanonicalJson()})';

  static Map<String, FieldValue> _sorted(Map<String, FieldValue> input) {
    final keys = input.keys.toList()..sort();
    final out = LinkedHashMap<String, FieldValue>();
    for (final k in keys) {
      if (reservedColumns.contains(k)) {
        throw ArgumentError.value(k, 'fields', 'is a reserved column name');
      }
      out[k] = input[k]!;
    }
    return Map.unmodifiable(out);
  }
}
