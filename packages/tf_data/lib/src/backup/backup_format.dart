/// The versioned on-disk format of a TaskFlow backup, and its errors.
///
/// A backup is the gzip of one UTF-8 JSON document:
///
/// ```text
/// { "format": "taskflow-backup", "formatVersion": 1, "schemaVersion": 2,
///   "appVersion": "...", "createdAt": "<UTC ISO-8601>", "deviceId": "...",
///   "tables": { "<table>": [ {column: value, ...}, ... ] },
///   "counts": { "<table>": <int> }, "sha256": "<of canonical tables JSON>" }
/// ```
///
/// Three version numbers, kept separate on purpose: [backupFormatVersion] is
/// this envelope, `schemaVersion` is the Drift schema the rows were written
/// under, and `appVersion` is informational only (it never gates a restore).
library;

import 'dart:convert';
import 'dart:typed_data';

/// The `format` marker. A file without it is not a TaskFlow backup.
const String backupFormatName = 'taskflow-backup';

/// The envelope version this build writes and understands.
const int backupFormatVersion = 1;

/// File extension for backups, without the dot.
const String backupFileExtension = 'tfbackup';

/// Why a backup could not be read or restored.
enum BackupErrorKind {
  /// Not gzip, not UTF-8 JSON, or not an object.
  corrupt,

  /// Valid JSON but the `format` marker is missing or different.
  notABackup,

  /// The envelope or schema was written by a newer app than this one.
  newerVersion,

  /// The stored checksum does not match the table contents.
  checksumMismatch,

  /// Structure disagrees with itself or with the current schema: counts,
  /// unknown tables or columns, missing tables, or a schema with no migration
  /// path.
  inconsistent,

  /// The data was valid but the database refused it (foreign key violation or
  /// a constraint). The restore was rolled back.
  rejectedByDatabase,
}

/// A backup problem with a stable [kind] the UI can switch on and a [message]
/// that is safe to show.
final class BackupException implements Exception {
  const BackupException(this.kind, this.message);

  final BackupErrorKind kind;
  final String message;

  @override
  String toString() => 'BackupException(${kind.name}): $message';
}

/// What a backup file says about itself, produced without touching the
/// database. Safe to show before the user confirms a restore.
final class BackupManifest {
  const BackupManifest({
    required this.formatVersion,
    required this.schemaVersion,
    required this.appVersion,
    required this.createdAt,
    required this.deviceId,
    required this.counts,
    required this.sha256,
  });

  final int formatVersion;
  final int schemaVersion;
  final String appVersion;
  final DateTime createdAt;

  /// The install that wrote it, if it had one. Display only.
  final String? deviceId;

  /// Row counts per table, tombstones included.
  final Map<String, int> counts;

  /// Hex SHA-256 of the canonical table JSON.
  final String sha256;

  int get totalRows => counts.values.fold(0, (a, b) => a + b);
}

/// The decoded, verified content of a backup file.
final class DecodedBackup {
  const DecodedBackup(this.manifest, this.tables);

  final BackupManifest manifest;
  final Map<String, List<Map<String, Object?>>> tables;
}

/// Canonical JSON: object keys sorted at every level, no whitespace, and
/// binary values as `{"$blob": "<base64>"}`.
///
/// Canonical because the checksum and the "restore is identical" comparison
/// both depend on one value having exactly one encoding. Integers and doubles
/// stay distinct (`5` vs `5.0`) because SQLite keeps the distinction and a
/// restore must too.
String canonicalJson(Object? value) {
  final out = StringBuffer();
  _write(out, value);
  return out.toString();
}

void _write(StringBuffer out, Object? v) {
  switch (v) {
    case null:
      out.write('null');
    case bool():
    case int():
    case String():
      out.write(jsonEncode(v));
    case double():
      if (v.isNaN || v.isInfinite) {
        throw const BackupException(
          BackupErrorKind.inconsistent,
          'A non-finite number cannot be stored in a backup.',
        );
      }
      out.write(jsonEncode(v));
    case Uint8List():
      out.write('{"\$blob":${jsonEncode(base64Encode(v))}}');
    case List<Object?>():
      out.write('[');
      for (var i = 0; i < v.length; i++) {
        if (i > 0) out.write(',');
        _write(out, v[i]);
      }
      out.write(']');
    case Map<String, Object?>():
      out.write('{');
      final keys = v.keys.toList()..sort();
      for (var i = 0; i < keys.length; i++) {
        if (i > 0) out.write(',');
        out.write(jsonEncode(keys[i]));
        out.write(':');
        _write(out, v[keys[i]]);
      }
      out.write('}');
    default:
      throw BackupException(
        BackupErrorKind.inconsistent,
        'Unsupported value type ${v.runtimeType} in backup.',
      );
  }
}

/// Turns a decoded JSON cell back into what SQLite stores.
Object? decodeCell(Object? v) {
  if (v is Map<String, Object?> && v.length == 1 && v.containsKey(r'$blob')) {
    final b64 = v[r'$blob'];
    if (b64 is String) return Uint8List.fromList(base64Decode(b64));
  }
  return v;
}
