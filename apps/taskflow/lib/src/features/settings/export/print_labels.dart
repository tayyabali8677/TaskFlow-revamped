/// The words of the print outputs (P7-T39), in the person's language, handed
/// to the pure layouts of `tf_domain`.
library;

import 'package:intl/intl.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../l10n/l10n.dart';
import '../../tasks/task_pickers.dart' show priorityName, statusName;

/// Every word a print output prints. Weekday names come from the locale's
/// calendar data (Monday first), priorities and statuses from the same words
/// the task screens use.
PrintLabels buildPrintLabels(AppLocalizations l10n, String localeName) {
  final weekday = DateFormat.E(localeName);
  return PrintLabels(
    tasksTitle: l10n.printLblTasks,
    weekTitle: l10n.printLblWeek,
    dashboardTitle: l10n.printLblDashboard,
    standupTitle: l10n.printLblStandup,
    generated: l10n.printLblGenerated,
    weekOf: l10n.printLblWeekOf,
    inbox: l10n.printLblInbox,
    columnTask: l10n.printLblTask,
    columnDue: l10n.printLblDue,
    columnPriority: l10n.printLblPriority,
    columnStatus: l10n.printLblStatus,
    columnTime: l10n.printLblTime,
    habits: l10n.printLblHabits,
    tasksSection: l10n.printLblTasks,
    nothing: l10n.printLblNothing,
    openTasks: l10n.printLblOpenTasks,
    dueToday: l10n.printLblDueToday,
    overdue: l10n.printLblOverdue,
    completedToday: l10n.printLblCompletedToday,
    focusMinutes: l10n.printLblFocusMinutes,
    habitsDone: l10n.printLblHabitsDone,
    todaysTasks: l10n.printLblToday,
    doneYesterday: l10n.printLblDoneYesterday,
    doingToday: l10n.printLblDoingToday,
    blockers: l10n.printLblBlockers,
    none: l10n.printLblNone,
    doneMark: l10n.printLblDoneMark,
    // 2026-11-09 is a Monday.
    weekdays: [
      for (var i = 0; i < 7; i++) weekday.format(DateTime(2026, 11, 9 + i)),
    ],
    priorities: {
      for (final p in Priority.values) p.dbValue: priorityName(l10n, p),
    },
    statuses: {
      for (final s in TaskStatus.values) s.dbValue: statusName(l10n, s),
    },
  );
}
