import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'pre_update_backup.dart';

/// The file name of the working database inside the app-support directory.
const databaseFileName = 'taskflow.sqlite';

/// Where the app-managed support directory is resolved. The only reason this
/// is a provider is the headless end-to-end test, which points the real
/// connection below at a temp directory instead of `path_provider`.
final appSupportDirectoryProvider = Provider<Future<Directory> Function()>(
    (ref) => getApplicationSupportDirectory);

/// Opens the real on-disk connection.
///
/// The working database lives in the app-managed support directory and is never
/// user-chosen (`00-STAGE-A-DECISIONS.md` section 1.2.1). Opening is lazy and
/// the work runs on a background isolate, so the first frame is not blocked on
/// disk. `tf_data` stays connection-agnostic: this is the only place the app
/// picks a native connection.
///
/// WAL, foreign keys and the busy timeout are set by
/// `TaskFlowDatabase.beforeOpen`, not here.
///
/// [targetSchemaVersion], when given, turns on the pre-update backup: before the
/// file is opened (and so migrated) it is copied aside if it holds an older
/// schema (`pre_update_backup.dart`).
QueryExecutor openAppConnection([
  Future<Directory> Function() supportDirectory =
      getApplicationSupportDirectory,
  int Function()? targetSchemaVersion,
]) {
  return LazyDatabase(() async {
    final dir = await supportDirectory();
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, databaseFileName));
    if (targetSchemaVersion != null) {
      await backupBeforeSchemaChange(
        supportDir: dir,
        database: file,
        targetSchemaVersion: targetSchemaVersion(),
      );
    }
    return NativeDatabase.createInBackground(file);
  });
}
