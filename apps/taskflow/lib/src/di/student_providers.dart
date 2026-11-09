/// Student mode data (P7-T31): the repositories and the stream that says the
/// student tables changed.
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Like it, this is a place that may read the database provider;
/// widgets receive the repositories and a plain `Stream<void>`.
library;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

final subjectRepositoryProvider = Provider<SubjectRepository>(
  (ref) => SubjectRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

final assignmentRepositoryProvider = Provider<AssignmentRepository>(
  (ref) => AssignmentRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

final examRepositoryProvider = Provider<ExamRepository>(
  (ref) => ExamRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

final studyLogRepositoryProvider = Provider<StudyLogRepository>(
  (ref) => StudyLogRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// GPA, projected GPA, credits, the semester trend and study totals, folded by
/// the domain over the rows. Uses the default (old app) grade scale.
final studentReaderProvider = Provider<StudentReader>(
  (ref) => StudentReader(_db(ref)),
);

/// Fires when a subject, an assignment, an exam or a study entry is written
/// (by this device, an import or sync).
final studentChangesProvider = Provider<Stream<void>>((ref) {
  final db = _db(ref);
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.subjects,
          db.assignments,
          db.exams,
          db.studyLogs,
        ]),
      )
      .map((_) {});
});
