/// Copies the database aside before the first launch after an update that
/// changes the schema (P9-T12).
///
/// Drift migrates in place the moment the file is opened, and a downgrade is
/// refused afterwards, so the only moment the old-schema bytes still exist is
/// before the open. The app's `BackupService` needs a migrated, open database,
/// so it cannot do this job; this is a plain file copy of the database and its
/// write-ahead log, taken while nothing has the file open.
///
/// Small and safe by construction: it never throws into the caller (a failed
/// backup must not stop the app starting), never touches the working file, and
/// never deletes anything except its own older copies beyond `keep`.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Folder inside the support directory that holds the copies.
const preUpdateBackupDirName = 'pre-update-backups';

/// Remembers the schema version the app last started with.
const schemaMarkerFileName = 'schema_version.marker';

/// What [backupBeforeSchemaChange] decided.
enum PreUpdateBackupOutcome {
  /// No database file yet (first run); the marker is recorded.
  freshInstall,

  /// The stored schema is already the current one (or newer).
  notNeeded,

  /// A copy was written.
  backedUp,

  /// Copying failed; the app starts anyway.
  failed,
}

/// The schema version stored in an SQLite file header (`user_version`, bytes
/// 60 to 63, big endian), or null when [file] is missing or not a database.
Future<int?> readUserVersion(File file) async {
  try {
    if (!await file.exists()) return null;
    final raf = await file.open();
    try {
      final head = await raf.read(100);
      if (head.length < 64) return null;
      final magic = String.fromCharCodes(head.sublist(0, 15));
      if (magic != 'SQLite format 3') return null;
      return ByteData.sublistView(head).getUint32(60);
    } finally {
      await raf.close();
    }
  } on Object {
    return null;
  }
}

/// Backs up [database] into `[supportDir]/pre-update-backups` when the schema
/// it holds is older than [targetSchemaVersion]. Call before opening it.
///
/// The marker file is the primary record of "the version this install last ran
/// with" (the header can lag behind in WAL mode); the header is the fallback
/// for the first launch after this feature ships.
Future<PreUpdateBackupOutcome> backupBeforeSchemaChange({
  required Directory supportDir,
  required File database,
  required int targetSchemaVersion,
  DateTime Function()? now,
  int keep = 3,
}) async {
  try {
    final marker = File(p.join(supportDir.path, schemaMarkerFileName));
    if (!await database.exists() || await database.length() == 0) {
      await _writeMarker(marker, targetSchemaVersion);
      return PreUpdateBackupOutcome.freshInstall;
    }
    final recorded = await _readMarker(marker);
    final stored = recorded ?? await readUserVersion(database);
    if (stored == null || stored >= targetSchemaVersion) {
      await _writeMarker(marker, targetSchemaVersion);
      return PreUpdateBackupOutcome.notNeeded;
    }

    final stamp = (now ?? DateTime.now)()
        .toUtc()
        .toIso8601String()
        .replaceAll(RegExp(r'[-:]'), '')
        .replaceAll(RegExp(r'\.\d+'), '');
    final dir = Directory(p.join(supportDir.path, preUpdateBackupDirName));
    await dir.create(recursive: true);
    final base = 'taskflow-v$stored-to-v$targetSchemaVersion-$stamp.sqlite';
    final target = p.join(dir.path, base);
    await database.copy(target);
    final wal = File('${database.path}-wal');
    if (await wal.exists()) await wal.copy('$target-wal');
    // Marker last: a failed copy above is retried on the next launch.
    await _writeMarker(marker, targetSchemaVersion);
    await _rotate(dir, keep);
    return PreUpdateBackupOutcome.backedUp;
  } on Object {
    return PreUpdateBackupOutcome.failed;
  }
}

Future<int?> _readMarker(File marker) async {
  try {
    if (!await marker.exists()) return null;
    return int.tryParse((await marker.readAsString()).trim());
  } on Object {
    return null;
  }
}

Future<void> _writeMarker(File marker, int version) async {
  await marker.parent.create(recursive: true);
  await marker.writeAsString('$version\n', flush: true);
}

/// Deletes the oldest copies beyond [keep]. Ordered by the UTC stamp at the end
/// of the name (not the whole name: "v10" sorts before "v8" as text).
Future<void> _rotate(Directory dir, int keep) async {
  String stampOf(File f) => p.basename(f.path).split('-').last;
  final mains = [
    await for (final e in dir.list())
      if (e is File && e.path.endsWith('.sqlite')) e,
  ]..sort((a, b) => stampOf(a).compareTo(stampOf(b)));
  for (final old in mains.take((mains.length - keep).clamp(0, mains.length))) {
    await old.delete();
    final wal = File('${old.path}-wal');
    if (await wal.exists()) await wal.delete();
  }
}
