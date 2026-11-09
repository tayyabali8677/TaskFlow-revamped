/// The analytics reader and what it listens to (P7-T24, S-77).
///
/// A new file rather than an edit of `providers.dart`, like `p7_providers.dart`.
/// Like those it may read the database provider: widgets receive the reader
/// and a plain `Stream<void>` that fires when anything the charts read was
/// written (by this device, an import or sync).
library;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'providers.dart';

final analyticsReaderProvider = Provider<AnalyticsReader>(
  (ref) => AnalyticsReader(ref.watch(databaseProvider).requireValue),
);

/// Fires when a task, a focus session, a mood, a habit tick, a goal or a name
/// the charts show changes.
final analyticsChangesProvider = Provider<Stream<void>>((ref) {
  final db = ref.watch(databaseProvider).requireValue;
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.tasks,
          db.focusSessions,
          db.moodLogs,
          db.habits,
          db.habitCompletions,
          db.habitSkips,
          db.goals,
          db.keyResults,
          db.projects,
          db.areas,
        ]),
      )
      .map((_) {});
});
