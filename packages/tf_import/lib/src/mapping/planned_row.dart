/// The smallest shared vocabulary of the mapping layer: a planned row, a
/// warning, per-collection counters, and the source content hash.
///
/// Kept deliberately tiny. The habits and finance mappers (P0-T21) need these
/// to talk to the planner (P0-T22); the organisation mappers (P0-T20) need the
/// same four things, so whichever lands second reconciles onto this file.
/// Mappers are pure: no database access, no clock, no randomness.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

/// One destination row the importer intends to write.
final class PlannedRow {
  const PlannedRow({
    required this.table,
    required this.id,
    required this.legacyCollection,
    required this.legacyId,
    required this.values,
    required this.contentHash,
    this.dependsOn = const [],
  });

  /// Destination table name, for example `transactions`.
  final String table;

  /// The new primary key.
  final String id;

  /// The export key the row came from, for example `financeTransactions`.
  final String legacyCollection;
  final String legacyId;

  /// Column values keyed by the `ImportWriter` parameter name. Only JSON-safe
  /// scalars (String, int, bool, null) so a plan serialises for goldens.
  /// Money is an `int` of minor units, never a double.
  final Map<String, Object?> values;

  /// sha256 of the canonical JSON of the SOURCE record (see
  /// [sourceContentHash]); what the import ledger compares on a re-run.
  final String contentHash;

  /// `table:id` of every row that must exist first (foreign keys).
  final List<String> dependsOn;

  Map<String, Object?> toJson() => {
        'table': table,
        'id': id,
        'legacyCollection': legacyCollection,
        'legacyId': legacyId,
        'values': values,
        'contentHash': contentHash,
        'dependsOn': dependsOn,
      };
}

/// A quirk the owner should hear about. Never thrown; data does not throw.
final class MappingWarning {
  const MappingWarning({
    required this.collection,
    required this.legacyId,
    required this.code,
    required this.message,
  });

  final String collection;
  final String legacyId;

  /// Stable machine-readable code, for example `subMinorPrecision`.
  final String code;
  final String message;

  Map<String, Object?> toJson() => {
        'collection': collection,
        'legacyId': legacyId,
        'code': code,
        'message': message,
      };

  @override
  String toString() => '[$collection/$legacyId] $code: $message';
}

/// Per-collection tallies for the reconciliation invariant
/// `read == mapped + collapsedDuplicates + skippedOrphans + skippedInvalid`
/// (plan 2.F; `inserted/updated/unchanged` split `mapped` later, in the
/// planner).
final class CollectionCounters {
  int read = 0;
  int mapped = 0;
  int collapsedDuplicates = 0;
  int skippedOrphans = 0;
  int skippedInvalid = 0;

  bool get balanced =>
      read == mapped + collapsedDuplicates + skippedOrphans + skippedInvalid;

  Map<String, int> toJson() => {
        'read': read,
        'mapped': mapped,
        'collapsedDuplicates': collapsedDuplicates,
        'skippedOrphans': skippedOrphans,
        'skippedInvalid': skippedInvalid,
      };
}

/// sha256 hex of [raw] encoded as JSON with object keys sorted recursively,
/// so key order in the file never changes the hash.
String sourceContentHash(Map<String, Object?> raw) =>
    sha256.convert(utf8.encode(jsonEncode(_canonical(raw)))).toString();

Object? _canonical(Object? v) {
  // JSON cannot carry these; tokens keep the hash total and distinct.
  if (v is double && !v.isFinite) return '\u0000$v';
  if (v is Map) {
    final keys = v.keys.map((k) => k.toString()).toList()..sort();
    return {for (final k in keys) k: _canonical(v[k])};
  }
  if (v is List) return [for (final e in v) _canonical(e)];
  return v;
}

/// Unix millis of an ISO datetime string, or null when absent or unparseable.
int? isoToMillis(String? iso) {
  if (iso == null || iso.isEmpty) return null;
  return DateTime.tryParse(iso)?.millisecondsSinceEpoch;
}
