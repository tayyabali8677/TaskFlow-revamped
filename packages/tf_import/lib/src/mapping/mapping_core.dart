/// The small vocabulary every mapper shares: what a mapper returns, how a
/// record is hashed, and how a problem is reported.
///
/// A mapper is a pure function from typed legacy rows to [PlannedRow]s. It does
/// no database access and never throws on data; anything it cannot map becomes
/// a [MappingWarning] and a counter, never a silent drop.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:tf_domain/tf_domain.dart';

/// Bump when a change alters the output for input the previous version already
/// mapped (a different id, column value, skip decision or ordering). Adding a
/// warning or a counter does not bump it. Stored in `import_runs`.
///
/// History:
/// * 1: P0 mapper (organisation, tasks, tags, recurrence, habits, finance).
/// * 2: P1-T24. Tasks gain `category`, `startDate`, `estimateMinutes`,
///   `isPinned` and `legacy_json`; areas, projects, subtasks and rules gain
///   their v3 columns; hosts are flagged `is_template`; `reminderAt` becomes an
///   absolute reminder row.
const int mappingVersion = 2;

/// Which ledger collections each mapping version changed the OUTPUT of for
/// records the previous version already mapped (the keys are the versions that
/// introduced the change). A re-import re-applies a version bump to an
/// unchanged row only when its collection is listed for a version newer than
/// the version the ledger recorded (see `ImportPlanner`). Adding a collection
/// that is new in a version (such as `reminders` in 2) needs no entry: a row
/// the ledger has never seen is simply created.
const Map<int, Set<String>> mappingChanges = {
  2: {
    'areas',
    'projects',
    'tasks',
    'subtasks',
    'recurringTasks',
    'recurringTasks.host',
  },
};

/// Whether a row recorded at [recordedVersion] in [collection] would be
/// written differently by the current mapper.
bool mappingChangedSince(int recordedVersion, String collection) {
  for (final e in mappingChanges.entries) {
    if (e.key > recordedVersion &&
        e.key <= mappingVersion &&
        e.value.contains(collection)) {
      return true;
    }
  }
  return false;
}

/// A reference to a row that must already be written, for ordering and for
/// orphan checks in the runner.
final class RowRef implements Comparable<RowRef> {
  const RowRef(this.table, this.id);

  final String table;
  final String id;

  @override
  int compareTo(RowRef other) {
    final byTable = table.compareTo(other.table);
    return byTable != 0 ? byTable : id.compareTo(other.id);
  }

  @override
  bool operator ==(Object other) =>
      other is RowRef && other.table == table && other.id == id;

  @override
  int get hashCode => Object.hash(table, id);

  @override
  String toString() => '$table/$id';
}

/// One destination row the importer intends to write.
final class PlannedRow {
  PlannedRow({
    required this.table,
    required this.id,
    required this.legacyCollection,
    required this.legacyId,
    required Map<String, Object?> values,
    required this.contentHash,
    List<RowRef> dependsOn = const [],
    Map<String, Object?> meta = const {},
    this.derived = false,
  })  : values = Map.unmodifiable(values),
        dependsOn = List.unmodifiable(dependsOn),
        meta = Map.unmodifiable(meta);

  /// Destination table name, as in `table_registry.dart`.
  final String table;

  /// The destination primary key (a UUID string).
  final String id;

  /// Ledger key, first half. An `AppData` collection key, or a derived kind
  /// (`tags`, `taskTags`, `recurringTasks.host`) for rows the legacy data only
  /// implies.
  final String legacyCollection;

  /// Ledger key, second half.
  final String legacyId;

  /// Column values, keyed by the `ImportWriter` parameter name, typed
  /// (`LocalDate`, `TaskStatus`, `Priority`, `Frequency`, `bool`, `int`,
  /// `String`, null). Never contains an id, a task number or a hlc: the writer
  /// owns those.
  final Map<String, Object?> values;

  /// sha256 (hex) of the canonical JSON of the SOURCE record. Equal hash on a
  /// later run means the source did not change.
  final String contentHash;

  /// Rows that must exist first.
  final List<RowRef> dependsOn;

  /// Facts that belong in the ledger or the report but are not columns, such
  /// as the legacy `taskNumber`.
  final Map<String, Object?> meta;

  /// True for rows the legacy data implies rather than contains.
  final bool derived;

  RowRef get ref => RowRef(table, id);

  Map<String, Object?> toJson() => {
        'table': table,
        'id': id,
        'legacyCollection': legacyCollection,
        'legacyId': legacyId,
        'derived': derived,
        'contentHash': contentHash,
        'values': {
          for (final k in values.keys.toList()..sort()) k: jsonValue(values[k]),
        },
        'dependsOn': [for (final d in dependsOn) d.toString()],
        if (meta.isNotEmpty)
          'meta': {
            for (final k in meta.keys.toList()..sort()) k: jsonValue(meta[k]),
          },
      };
}

/// A problem found in one record, or a decision worth the owner's attention.
final class MappingWarning {
  const MappingWarning({
    required this.collection,
    required this.legacyId,
    required this.code,
    required this.message,
  });

  /// The legacy collection (or derived kind) the record belongs to.
  final String collection;

  /// The record's id as written, possibly empty.
  final String legacyId;

  /// Stable machine code, e.g. `unknown_status`.
  final String code;

  /// A sentence a person can act on. Never contains record content other than
  /// the offending value itself.
  final String message;

  Map<String, Object?> toJson() => {
        'collection': collection,
        'legacyId': legacyId,
        'code': code,
        'message': message,
      };

  @override
  String toString() => '$collection/$legacyId [$code] $message';
}

/// What happened to every record read from one collection. The invariant the
/// reconciliation report relies on (plan 2.F):
/// `read == mapped + skippedInvalid + skippedOrphans + collapsedDuplicates`.
final class CollectionCounters {
  int read = 0;
  int mapped = 0;
  int skippedInvalid = 0;
  int skippedOrphans = 0;
  int collapsedDuplicates = 0;

  bool get balanced =>
      read == mapped + skippedInvalid + skippedOrphans + collapsedDuplicates;

  Map<String, Object?> toJson() => {
        'read': read,
        'mapped': mapped,
        'skippedInvalid': skippedInvalid,
        'skippedOrphans': skippedOrphans,
        'collapsedDuplicates': collapsedDuplicates,
      };
}

/// Collects the warnings and counters of one mapping run.
final class MapperContext {
  MapperContext({this.legacyZone = 'Asia/Karachi'});

  /// IANA zone the old app's owner lived in. Used to turn `scheduledFor`
  /// instants back into the calendar day the owner saw.
  final String legacyZone;

  final List<MappingWarning> warnings = [];
  final Map<String, CollectionCounters> counters = {};

  /// Extra named counts: derived rows (`derived.tags`) and legacy fields that
  /// had a value but no destination column (`gap.tasks.timeEstimate`).
  final Map<String, int> extras = {};

  CollectionCounters of(String collection) =>
      counters.putIfAbsent(collection, CollectionCounters.new);

  void warn(
    String collection,
    String legacyId,
    String code,
    String message,
  ) =>
      warnings.add(
        MappingWarning(
          collection: collection,
          legacyId: legacyId,
          code: code,
          message: message,
        ),
      );

  void count(String key, [int by = 1]) => extras[key] = (extras[key] ?? 0) + by;

  MappingResult finish(List<PlannedRow> rows) => MappingResult(
        rows: rows,
        warnings: warnings,
        counters: counters,
        extras: extras,
      );
}

/// The output of a mapper (or of several, merged by the caller).
final class MappingResult {
  MappingResult({
    required List<PlannedRow> rows,
    required List<MappingWarning> warnings,
    required Map<String, CollectionCounters> counters,
    required Map<String, int> extras,
  })  : rows = List.unmodifiable(rows),
        warnings = List.unmodifiable(warnings),
        counters = Map.unmodifiable(counters),
        extras = Map.unmodifiable(extras);

  /// In dependency order, and, within a table, in the order the writer must be
  /// called (task numbers are allocated in call order).
  final List<PlannedRow> rows;
  final List<MappingWarning> warnings;
  final Map<String, CollectionCounters> counters;
  final Map<String, int> extras;

  Map<String, Object?> toJson() => {
        'mappingVersion': mappingVersion,
        'counters': {
          for (final k in counters.keys.toList()..sort())
            k: counters[k]!.toJson(),
        },
        'extras': {for (final k in extras.keys.toList()..sort()) k: extras[k]},
        'warnings': [for (final w in warnings) w.toJson()],
        'rows': [for (final r in rows) r.toJson()],
      };
}

/// sha256 (hex) of the canonical JSON of a decoded source record.
String contentHashOf(Object? decoded) =>
    crypto.sha256.convert(utf8.encode(canonicalJson(decoded))).toString();

/// JSON with object keys sorted at every depth, so the same record always
/// encodes to the same text. Whole-valued doubles encode as integers, matching
/// what `JSON.stringify` produced in the old app (JS has one number type).
String canonicalJson(Object? value) => jsonEncode(_canonical(value));

Object? _canonical(Object? v) {
  if (v is Map<String, Object?>) {
    return {for (final k in v.keys.toList()..sort()) k: _canonical(v[k])};
  }
  if (v is List<Object?>) return [for (final e in v) _canonical(e)];
  // JSON cannot carry NaN or Infinity; a token keeps the hash total.
  if (v is double && !v.isFinite) return '\u0000$v';
  if (v is double && v == v.truncateToDouble()) return v.toInt();
  return v;
}

/// Converts a typed column value to plain JSON for plans and goldens.
Object? jsonValue(Object? v) => switch (v) {
      null => null,
      LocalDate() => v.toString(),
      TaskStatus() => v.dbValue,
      Priority() => v.dbValue,
      ProjectStatus() => v.dbValue,
      Frequency() => v.dbValue,
      Currency() => v.code,
      _ => v,
    };
