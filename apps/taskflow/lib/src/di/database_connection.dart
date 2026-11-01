import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The file name of the working database inside the app-support directory.
const databaseFileName = 'taskflow.sqlite';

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
QueryExecutor openAppConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return NativeDatabase.createInBackground(
      File(p.join(dir.path, databaseFileName)),
    );
  });
}
