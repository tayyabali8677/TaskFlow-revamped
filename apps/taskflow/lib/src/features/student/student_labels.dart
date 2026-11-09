/// The words of Student mode that depend on a value.
library;

import '../../l10n/l10n.dart';
import 'student_model.dart';

String assignmentTypeName(AppLocalizations l10n, String type) => switch (type) {
      'homework' => l10n.studentTypeHomework,
      'quiz' => l10n.studentTypeQuiz,
      'exam' => l10n.studentTypeExam,
      'project' => l10n.studentTypeProject,
      'lab' => l10n.studentTypeLab,
      _ => type,
    };

String filterName(AppLocalizations l10n, AssignmentFilter f) => switch (f) {
      AssignmentFilter.all => l10n.studentFilterAll,
      AssignmentFilter.overdue => l10n.studentFilterOverdue,
      AssignmentFilter.upcoming => l10n.studentFilterUpcoming,
    };

/// "3 days overdue", "Due today", "2 days left", "Done" or "No due date".
String standingText(
  AppLocalizations l10n,
  AssignmentStanding standing,
  int? days,
) =>
    switch (standing) {
      AssignmentStanding.done => l10n.studentStandingDone,
      AssignmentStanding.overdue => l10n.studentDaysOverdue(-(days ?? 0)),
      AssignmentStanding.dueToday => l10n.studentDueToday,
      AssignmentStanding.upcoming => l10n.studentDaysLeft(days ?? 0),
      AssignmentStanding.undated => l10n.studentNoDueDate,
    };

/// Study minutes as hours and minutes: "45 min", "2 h", "2 h 15 min".
String studyTime(AppLocalizations l10n, int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return l10n.studentMinutesShort(m);
  if (m == 0) return l10n.studentHoursShort(h);
  return l10n.studentHoursMinutesShort(h, m);
}
