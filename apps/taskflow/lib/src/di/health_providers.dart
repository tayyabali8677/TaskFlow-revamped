/// Providers for Database health (S-95), About (S-96) and the start-up
/// recovery screens (ST-04, ST-05).
///
/// Like the other files in `di/`, this is a place that may name
/// `TaskFlowDatabase` and touch the file system: widgets receive the read
/// helpers and plain values built here, never the database. Every question is
/// its own provider so one failing section does not blank the others.
library;

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:tf_data/tf_data.dart';

import 'data_busy.dart';
import 'data_providers.dart';
import 'database_connection.dart';
import 'providers.dart';

/// The read-only health helper bound to the working database.
final databaseHealthProvider = FutureProvider.autoDispose<DatabaseHealth>(
  (ref) async => DatabaseHealth(await ref.watch(databaseProvider.future)),
);

/// The schema version of the working database.
final schemaVersionProvider = FutureProvider.autoDispose<int>(
  (ref) async => (await ref.watch(databaseHealthProvider.future)).schemaVersion,
);

/// Live and deleted rows of every table.
final tableCountsProvider = FutureProvider.autoDispose<List<TableCount>>(
  (ref) async => (await ref.watch(databaseHealthProvider.future)).tableCounts(),
);

/// The size of the database file in bytes, or null when it cannot be read
/// (the screen then says "unknown", never 0). Override in tests.
final databaseFileSizeProvider = FutureProvider.autoDispose<int?>((ref) async {
  try {
    final dir = await ref.watch(appSupportDirectoryProvider)();
    final file = File(p.join(dir.path, databaseFileName));
    if (!await file.exists()) return null;
    return await file.length();
  } on Object {
    return null;
  }
});

/// Runs the integrity check. A separate provider from the screen so a test can
/// drive it with a fake and watch the progress.
typedef IntegrityRunner = Future<IntegrityReport> Function(
  HealthProgress onProgress,
);

final integrityRunnerProvider = Provider<IntegrityRunner>((ref) {
  return (onProgress) async {
    final health = await ref.read(databaseHealthProvider.future);
    return health.integrityCheck(onProgress: onProgress);
  };
});

/// Compacts the database file. Refuses (returns false) while another
/// whole-database operation is running.
final compactRunnerProvider = Provider<Future<bool> Function()>((ref) {
  return () async {
    final busy = ref.read(dataBusyProvider.notifier);
    if (!busy.tryBegin(DataOperation.maintenance)) return false;
    try {
      final health = await ref.read(databaseHealthProvider.future);
      await health.compact();
      return true;
    } finally {
      busy.end(DataOperation.maintenance);
    }
  };
});

/// Where the start-up recovery puts a damaged file. Override in tests.
final databaseRecoveryProvider = Provider<DatabaseRecovery>((ref) {
  return DatabaseRecovery(ref.watch(appSupportDirectoryProvider));
});

/// How many backups the backup folder holds, for the recovery screen. It
/// reads the folder only, never the database, so it works when the database
/// cannot open. Null when the folder cannot be read.
final backupCountProvider = FutureProvider.autoDispose<int?>((ref) async {
  try {
    return (await ref.watch(backupStorageProvider).list()).length;
  } on Object {
    return null;
  }
});

/// Where the app should open once it starts (set by the recovery screen's
/// "restore from a backup"), read once by the router. Null means Today.
class StartLocation extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? location) => state = location;
}

final startLocationProvider =
    NotifierProvider<StartLocation, String?>(StartLocation.new);

/// Puts a database file the app cannot open out of the way without deleting
/// it, so a fresh database can be created in its place.
class DatabaseRecovery {
  DatabaseRecovery(this._supportDirectory, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final Future<Directory> Function() _supportDirectory;
  final DateTime Function() _clock;

  static String _stamp(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}${two(t.month)}${two(t.day)}-'
        '${two(t.hour)}${two(t.minute)}${two(t.second)}';
  }

  /// Renames `taskflow.sqlite` (and its `-wal` and `-shm` companions) to
  /// `taskflow.sqlite.damaged-<time>`, in the same folder. Returns the new
  /// name of the main file, or null when there was no file to move. A file is
  /// never deleted.
  Future<String?> setAside() async {
    final dir = await _supportDirectory();
    final suffix = '.damaged-${_stamp(_clock())}';
    String? moved;
    for (final extra in const ['', '-wal', '-shm']) {
      final file = File(p.join(dir.path, '$databaseFileName$extra'));
      if (!await file.exists()) continue;
      final target = '${file.path}$suffix';
      await file.rename(target);
      if (extra.isEmpty) moved = p.basename(target);
    }
    return moved;
  }
}
