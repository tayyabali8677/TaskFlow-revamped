/// A due date relative to today, as structured data.
///
/// The domain decides *which* relative case applies; the UI turns it into
/// words in the user's language. No English lives here.
library;

import '../value_objects/local_date.dart';

enum DueKind {
  /// No due date.
  none,

  /// Open and due after tomorrow; see [DueLabel.days].
  inDays,

  /// Open and due tomorrow.
  tomorrow,

  /// Open and due today.
  today,

  /// Open and past due; [DueLabel.days] is how many days late (>= 1).
  overdue,

  /// Closed on or before its due date.
  completedOnTime,

  /// Closed after its due date; [DueLabel.days] is how many days late.
  completedLate,
}

final class DueLabel {
  const DueLabel._(this.kind, {this.days = 0, this.timeMinute});

  /// Computes the label.
  ///
  /// [completedOn] is the local date the task was closed; pass it for closed
  /// tasks and leave it null for open ones.
  factory DueLabel.of({
    required LocalDate? due,
    required LocalDate today,
    LocalDate? completedOn,
    int? timeMinute,
  }) {
    if (due == null) return const DueLabel._(DueKind.none);

    if (completedOn != null) {
      final late = due.daysUntil(completedOn);
      return late > 0
          ? DueLabel._(
              DueKind.completedLate,
              days: late,
              timeMinute: timeMinute,
            )
          : DueLabel._(DueKind.completedOnTime, timeMinute: timeMinute);
    }

    final ahead = today.daysUntil(due);
    if (ahead < 0) {
      return DueLabel._(DueKind.overdue, days: -ahead, timeMinute: timeMinute);
    }
    if (ahead == 0) return DueLabel._(DueKind.today, timeMinute: timeMinute);
    if (ahead == 1) {
      return DueLabel._(DueKind.tomorrow, days: 1, timeMinute: timeMinute);
    }
    return DueLabel._(DueKind.inDays, days: ahead, timeMinute: timeMinute);
  }

  final DueKind kind;

  /// Days ahead, or days late, depending on [kind]. Zero otherwise.
  final int days;

  /// The due time as minutes after midnight, when the task has one.
  final int? timeMinute;

  bool get isOverdue => kind == DueKind.overdue;

  @override
  bool operator ==(Object other) =>
      other is DueLabel &&
      other.kind == kind &&
      other.days == days &&
      other.timeMinute == timeMinute;

  @override
  int get hashCode => Object.hash(kind, days, timeMinute);

  @override
  String toString() => 'DueLabel($kind, days: $days, time: $timeMinute)';
}
