/// Helpers shared by the organisation, task, tag and recurrence mappers.
library;

import 'package:tf_domain/tf_domain.dart';

import '../mapping_core.dart';
import 'legacy_time.dart';

/// Null for null or whitespace-only text, otherwise the text unchanged.
String? nonBlank(String? s) => s == null || s.trim().isEmpty ? null : s;

TaskStatus? parseStatus(String? s) {
  for (final v in TaskStatus.values) {
    if (v.dbValue == s) return v;
  }
  return null;
}

Priority? parsePriority(String? s) {
  for (final v in Priority.values) {
    if (v.dbValue == s) return v;
  }
  return null;
}

Frequency? parseFrequency(String? s) {
  for (final v in Frequency.values) {
    if (v.dbValue == s) return v;
  }
  return null;
}

/// Hands out destination ids for one legacy collection, one record at a time,
/// and records what happened to every record read.
///
/// Every record passes through [admit] exactly once, which counts it as read.
/// The caller must then finish it with exactly one of [ok], [skipInvalid] or
/// [skipOrphan], so the counters balance.
final class IdBook {
  IdBook(this.collection, this.ctx);

  final String collection;
  final MapperContext ctx;

  /// legacy id -> destination id, for records admitted and not later skipped.
  final Map<String, String> byLegacy = {};
  final Map<String, String> _legacyByTarget = {};
  final Set<String> _seen = {};

  /// The destination id for [legacyId], or null when it was never mapped.
  String? operator [](String legacyId) => byLegacy[legacyId];

  /// Reads one record. Returns its destination id, or null when it was
  /// already counted as skipped (unusable id, repeated id, id collision).
  String? admit(String sourceId) {
    final counters = ctx.of(collection);
    counters.read++;

    if (sourceId.trim().isEmpty) {
      counters.skippedInvalid++;
      ctx.warn(collection, sourceId, 'unusable_id', 'The record has no id.');
      return null;
    }
    if (!_seen.add(sourceId)) {
      counters.collapsedDuplicates++;
      ctx.warn(
        collection,
        sourceId,
        'duplicate_id',
        'The id appears more than once in this collection; only the first '
            'record is imported.',
      );
      return null;
    }

    final String target;
    try {
      target = legacyId(collection, sourceId).toString();
    } on ArgumentError {
      counters.skippedInvalid++;
      ctx.warn(
        collection,
        sourceId,
        'unusable_id',
        'The id contains "|", which cannot be turned into a stable new id.',
      );
      return null;
    }

    final clash = _legacyByTarget[target];
    if (clash != null) {
      counters.skippedInvalid++;
      ctx.warn(
        collection,
        sourceId,
        'id_collision',
        'The id maps to the same new id as "$clash" (UUIDs compare '
            'case-insensitively).',
      );
      return null;
    }
    _legacyByTarget[target] = sourceId;
    byLegacy[sourceId] = target;
    return target;
  }

  void ok() => ctx.of(collection).mapped++;

  /// Finishes an admitted record as skipped-invalid. Its id is forgotten, so
  /// records that point at it become orphans.
  void skipInvalid(String legacyId, String code, String message) {
    _forget(legacyId);
    ctx.of(collection).skippedInvalid++;
    ctx.warn(collection, legacyId, code, message);
  }

  void skipOrphan(String legacyId, String code, String message) {
    _forget(legacyId);
    ctx.of(collection).skippedOrphans++;
    ctx.warn(collection, legacyId, code, message);
  }

  void collapse(String legacyId, String code, String message) {
    _forget(legacyId);
    ctx.of(collection).collapsedDuplicates++;
    ctx.warn(collection, legacyId, code, message);
  }

  void _forget(String legacyId) {
    final target = byLegacy.remove(legacyId);
    if (target != null) _legacyByTarget.remove(target);
  }
}

/// Epoch millis for a record's `updatedAt`, with a warning when it is missing
/// or not a date. Null means "stamp with the importing device's clock".
int? updatedMillis(
  MapperContext ctx,
  String collection,
  String id,
  String? text,
) {
  final millis = parseLegacyInstantMillis(text);
  if (millis != null) return millis;
  if (nonBlank(text) == null) {
    ctx.warn(collection, id, 'missing_updated_at', 'updatedAt is missing.');
  } else {
    ctx.warn(
      collection,
      id,
      'invalid_updated_at',
      'updatedAt "$text" is not a date; the import time is used instead.',
    );
  }
  return null;
}

/// Reports every wrong-typed field the tolerant reader noted.
void reportFieldIssues(
  MapperContext ctx,
  String collection,
  String id,
  List<String> issues,
) {
  for (final issue in issues) {
    ctx.warn(collection, id, 'field_type', issue);
  }
}

/// Counts a legacy field that had a value but has no destination column.
void gap(MapperContext ctx, String key, bool hasValue) {
  if (hasValue) ctx.count('gap.$key');
}

/// The old record's fields that have no first-class column, as canonical JSON
/// text for a `legacy_json` column: every key of [raw] except [mapped] (the
/// keys the destination columns own and keep up to date) plus [extra]. Unknown
/// keys are kept too, so a future field of the old app survives a round trip.
/// Null when nothing is left.
String? legacyJsonOf(
  Map<String, Object?> raw,
  Set<String> mapped, {
  Map<String, Object?> extra = const {},
}) {
  final out = <String, Object?>{
    for (final e in raw.entries)
      if (!mapped.contains(e.key)) e.key: e.value,
    ...extra,
  };
  return out.isEmpty ? null : canonicalJson(out);
}

/// Escapes the two characters that would break a derived id ("|" is the id
/// separator) or collide with the escape itself.
String escapeIdPart(String s) =>
    s.replaceAll('%', '%25').replaceAll('|', '%7C');
