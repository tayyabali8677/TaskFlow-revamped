/// Live data of Student mode (S-35). One provider per section, so a section
/// that fails shows its own error and the others carry on.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../core/live/live_query.dart';
import '../../di/providers.dart';
import '../../di/student_providers.dart';

/// A subject with what its card shows.
final class SubjectView {
  const SubjectView({
    required this.row,
    required this.percentBp,
    required this.upcoming,
    required this.overdue,
    required this.studyMinutes,
  });

  final SubjectRow row;

  /// The weighted grade so far in hundredths of a percent, or null.
  final int? percentBp;

  /// Open assignments due today or later.
  final int upcoming;

  /// Open assignments past their due date.
  final int overdue;

  /// Every minute logged for the subject.
  final int studyMinutes;

  String get id => row.id;
}

/// Whether archived subjects are shown too.
final class ShowArchived extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final studentShowArchivedProvider =
    NotifierProvider.autoDispose<ShowArchived, bool>(ShowArchived.new);

/// The subjects, with their numbers.
final studentSubjectsProvider =
    StreamProvider.autoDispose<List<SubjectView>>((ref) {
  final subjects = ref.watch(subjectRepositoryProvider);
  final assignments = ref.watch(assignmentRepositoryProvider);
  final logs = ref.watch(studyLogRepositoryProvider);
  final reader = ref.watch(studentReaderProvider);
  final today = ref.watch(todayProvider);
  final archived = ref.watch(studentShowArchivedProvider);
  return liveQuery(ref.watch(studentChangesProvider), () async {
    final rows = await subjects.list(includeArchived: archived);
    final work = await assignments.list();
    final entries = await logs.list();
    final totals = studyTotals([
      for (final l in entries)
        StudyBlock(
            subjectId: l.subjectId, minutes: l.minutes, onDate: l.onDate),
    ]);
    return [
      for (final s in rows)
        SubjectView(
          row: s,
          percentBp: await reader.coursePercentBp(s.id),
          upcoming: [
            for (final a in work)
              if (a.subjectId == s.id &&
                  a.status != 'done' &&
                  a.dueDate != null &&
                  !a.dueDate!.isBefore(today))
                a,
          ].length,
          overdue: [
            for (final a in work)
              if (a.subjectId == s.id &&
                  a.status != 'done' &&
                  a.dueDate != null &&
                  a.dueDate!.isBefore(today))
                a,
          ].length,
          studyMinutes: totals.bySubject[s.id] ?? 0,
        ),
    ];
  });
});

/// Every live assignment (the table filters them).
final studentAssignmentsProvider =
    StreamProvider.autoDispose<List<AssignmentRow>>((ref) {
  final repo = ref.watch(assignmentRepositoryProvider);
  return liveQuery(ref.watch(studentChangesProvider), repo.list);
});

/// Every live exam, soonest first.
final studentExamsProvider = StreamProvider.autoDispose<List<ExamRow>>((ref) {
  final repo = ref.watch(examRepositoryProvider);
  return liveQuery(ref.watch(studentChangesProvider), repo.list);
});

/// GPA, projected GPA, credits, trend, next exam and study totals.
final studentSummaryProvider =
    StreamProvider.autoDispose<StudentSummary>((ref) {
  final reader = ref.watch(studentReaderProvider);
  final today = ref.watch(todayProvider);
  return liveQuery(
    ref.watch(studentChangesProvider),
    () => reader.summary(today: today),
  );
});

/// Whether any subject exists at all (live or archived): the first-use test.
final studentHasSubjectsProvider = StreamProvider.autoDispose<bool>((ref) {
  final repo = ref.watch(subjectRepositoryProvider);
  return liveQuery(
    ref.watch(studentChangesProvider),
    () async => (await repo.list(includeArchived: true)).isNotEmpty,
  );
});
