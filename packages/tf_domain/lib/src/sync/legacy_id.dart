/// Id derivation for rows imported from the old (Dexie / `AppData`) app.
///
/// Decision (P0 plan 2.E): a legacy row keeps its UUID as the new primary key
/// when it has one, and otherwise gets a deterministic version-5 id under the
/// `legacy` namespace. Both are pure functions of the legacy data, so:
///
/// * re-importing the same export is idempotent by construction,
/// * the same export imported on two devices yields the same ids, so a later
///   sync merges them as the same rows rather than as duplicates.
///
/// The `legacy` namespace is frozen. Changing it re-ids every imported row.
library;

import 'namespace_root.dart';
import 'uuid.dart';

/// The namespace for ids derived from legacy data: v5 of the TaskFlow root
/// with the literal name `legacy`.
final Uuid legacyNamespace = Uuid.v5(taskflowRootNamespace, 'legacy');

const String _separator = '|';

final RegExp _uuidShape = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Returns [id] as a [Uuid], lower-cased, when it is a strict 36-character
/// hyphenated UUID in any letter case; otherwise null.
///
/// No trimming and no brace or hyphen-less forms: the old app produced ids
/// with `crypto.randomUUID()`, and anything else is derived instead.
Uuid? tryReuseLegacyUuid(String id) {
  if (!_uuidShape.hasMatch(id)) return null;
  return Uuid.parse(id.toLowerCase());
}

/// The new primary key for the legacy row [legacyId] of [collection].
///
/// Reuses the legacy UUID when valid (the collection is then irrelevant),
/// otherwise `Uuid.v5(legacyNamespace, '$collection|$legacyId')`.
///
/// Throws [ArgumentError] for an empty id or collection, or when a derived
/// id's components contain `|` (two different pairs would join to the same
/// string). The importer must catch this per record and report the record as
/// invalid rather than abort the import.
Uuid legacyId(String collection, String legacyId) {
  _checkPart(collection, 'collection');
  final reused = tryReuseLegacyUuid(legacyId);
  if (reused != null) return reused;
  _checkPart(legacyId, 'legacyId');
  return Uuid.v5(legacyNamespace, '$collection$_separator$legacyId');
}

/// An id for a row the legacy data implies but does not contain, such as the
/// host task of a recurring template or a tag (the old app stored tag names
/// only). The name is `'$kind|${parts.join('|')}'`, with the same separator
/// rule as `deterministicId`.
Uuid derivedLegacyId(String kind, List<String> parts) {
  _checkPart(kind, 'kind');
  if (parts.isEmpty) {
    throw ArgumentError.value(parts, 'parts', 'at least one part is required');
  }
  for (final part in parts) {
    _checkPart(part, 'parts');
  }
  return Uuid.v5(legacyNamespace, [kind, ...parts].join(_separator));
}

void _checkPart(String part, String name) {
  if (part.isEmpty) {
    throw ArgumentError.value(
      part,
      name,
      'an empty component identifies nothing',
    );
  }
  if (part.contains(_separator)) {
    throw ArgumentError.value(
      part,
      name,
      'may not contain "$_separator", because two different keys would then '
      'join to the same string and share an id',
    );
  }
}

/// The ids in [legacyIds] that collapse onto the same new key.
///
/// Returns `newId -> the distinct legacy ids mapping to it`, only for keys with
/// more than one. Reusing a UUID lower-cases it, so `ABC...` and `abc...` in
/// one collection would silently become one row; the planner must report this
/// rather than let the second overwrite the first. Exact duplicates are not
/// collisions (they are the same id), and ids that cannot be derived (empty
/// or containing `|`) are skipped; callers report those separately.
Map<Uuid, List<String>> legacyIdCollisions(
  String collection,
  Iterable<String> legacyIds,
) {
  final byKey = <Uuid, Set<String>>{};
  for (final id in legacyIds) {
    final Uuid key;
    try {
      key = legacyId(collection, id);
    } on ArgumentError {
      continue;
    }
    (byKey[key] ??= <String>{}).add(id);
  }
  return {
    for (final e in byKey.entries)
      if (e.value.length > 1) e.key: e.value.toList(),
  };
}
