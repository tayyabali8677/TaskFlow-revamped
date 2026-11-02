/// How a task's fields read in rows, cards and cells. Shared by the list, the
/// board and the table so one task never says two different things.
library;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// The due date of a task as the due label wants it.
typedef DueDisplay = ({String? text, TfDueKind kind, String? absolute});

DueDisplay dueDisplayOf(BuildContext context, TaskRow task, LocalDate today) {
  final l10n = context.l10n;
  final closed = task.status.isClosed;
  final due = DueLabel.of(
    due: task.dueDate,
    today: today,
    completedOn: closed ? today : null,
  );
  final text = switch (due.kind) {
    DueKind.none => null,
    DueKind.today => l10n.tasklistDueToday,
    DueKind.tomorrow => l10n.tasklistDueTomorrow,
    DueKind.inDays => l10n.tasklistDueInDays(due.days),
    DueKind.overdue => l10n.tasklistDueOverdue(due.days),
    _ => null,
  };
  final kind = switch (due.kind) {
    DueKind.none => TfDueKind.none,
    DueKind.inDays => TfDueKind.future,
    DueKind.tomorrow => TfDueKind.tomorrow,
    DueKind.today => TfDueKind.today,
    DueKind.overdue => TfDueKind.overdue,
    DueKind.completedOnTime => TfDueKind.completedOnTime,
    DueKind.completedLate => TfDueKind.completedLate,
  };
  final locale = Localizations.localeOf(context).toString();
  final absolute = task.dueDate == null
      ? null
      : DateFormat.yMMMEd(locale).format(
          DateTime(
            task.dueDate!.year,
            task.dueDate!.month,
            task.dueDate!.day,
          ),
        );
  return (text: text, kind: kind, absolute: absolute);
}

/// "2h", "45m", "1h 30m"; null for no estimate.
String? estimateText(AppLocalizations l10n, int? minutes) {
  if (minutes == null || minutes <= 0) return null;
  if (minutes % 60 == 0) return l10n.tasklistEstimateH(minutes ~/ 60);
  if (minutes < 60) return l10n.tasklistEstimateM(minutes);
  return l10n.tasklistEstimateHM(minutes ~/ 60, minutes % 60);
}

TfStatusTone statusTone(TaskStatus s) => switch (s) {
      TaskStatus.completed => TfStatusTone.completed,
      TaskStatus.inProgress => TfStatusTone.inProgress,
      TaskStatus.pending => TfStatusTone.pending,
      TaskStatus.notStarted => TfStatusTone.notStarted,
      TaskStatus.onHold => TfStatusTone.onHold,
      TaskStatus.cancelled => TfStatusTone.cancelled,
    };
