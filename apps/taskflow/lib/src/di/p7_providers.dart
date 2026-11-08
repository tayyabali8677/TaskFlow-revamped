/// Repositories and change streams of the P7 task extensions: custom fields,
/// assignees, votes, relations and sprints (P7-T05 data, P7-T06 to T13 UI).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Like it, this is a place that may read the database provider: widgets
/// receive the repositories and a plain `Stream<void>` that fires when
/// anything they show was written (by this device, an import or sync).
library;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

/// Field definitions and the value of a field on a task.
final customFieldRepositoryProvider = Provider<CustomFieldRepository>(
  (ref) => CustomFieldRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// The people a task can be given to, and the link on the task.
final assigneeRepositoryProvider = Provider<AssigneeRepository>(
  (ref) => AssigneeRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Votes. The voter is this device (P7-D4).
final voteRepositoryProvider = Provider<VoteRepository>(
  (ref) => VoteRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Sprints, their tasks and story points.
final sprintRepositoryProvider = Provider<SprintRepository>(
  (ref) => SprintRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Fires when a field, a value or a task changes.
final customFieldChangesProvider = Provider<Stream<void>>((ref) {
  final db = _db(ref);
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.customFieldDefs,
          db.customFieldValues,
          db.tasks,
        ]),
      )
      .map((_) {});
});

/// Fires when a person or the task that points at one changes.
final assigneeChangesProvider = Provider<Stream<void>>((ref) {
  final db = _db(ref);
  return db
      .tableUpdates(TableUpdateQuery.onAllTables([db.assignees, db.tasks]))
      .map((_) {});
});

/// Fires when a vote is cast or taken back.
final voteChangesProvider = Provider<Stream<void>>((ref) {
  final db = _db(ref);
  return db
      .tableUpdates(TableUpdateQuery.onAllTables([db.taskVotes, db.tasks]))
      .map((_) {});
});

/// Fires when a sprint, its membership or any task changes (a sprint's
/// numbers come from its tasks).
final sprintChangesProvider = Provider<Stream<void>>((ref) {
  final db = _db(ref);
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([db.sprints, db.sprintTasks, db.tasks]),
      )
      .map((_) {});
});
