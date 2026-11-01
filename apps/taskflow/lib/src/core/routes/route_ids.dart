/// Validation of ids that arrive in a URL (a deep link, a notification tap, a
/// bookmark). A path parameter is untrusted text: check its shape before it
/// reaches a query, and show the "no longer available" state, never an error,
/// when it is wrong.
library;

final RegExp _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Whether [value] looks like a UUID (any version, either case). Rows made by
/// the app carry v7 ids and imported ones keep their old v4 ids; both pass.
/// Never throws, whatever the input.
bool isUuid(String? value) => value != null && _uuid.hasMatch(value);

/// [raw] if it is a well-formed id, else null. Lower-cased, because ids are
/// stored lower-case and SQLite text comparison is case-sensitive.
String? validRouteId(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  return isUuid(trimmed) ? trimmed.toLowerCase() : null;
}
