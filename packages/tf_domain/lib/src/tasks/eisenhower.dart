/// The Eisenhower matrix (S-17): which of four quadrants a task is in, and
/// which edits move it to another.
///
/// A task is **important** when its priority is at or above the rule's
/// threshold, and **urgent** when it has a due date at most
/// `urgentWithinDays` days away (overdue counts). A task without a due date
/// is never urgent. Dragging a task to a quadrant edits only the fields that
/// have to change, and nothing when it is already there.
library;

import '../enums/priority.dart';
import '../value_objects/local_date.dart';

enum Quadrant {
  /// Urgent and important: do it now.
  doNow(urgent: true, important: true),

  /// Important, not urgent: schedule it.
  schedule(urgent: false, important: true),

  /// Urgent, not important: hand it off or batch it.
  delegate(urgent: true, important: false),

  /// Neither: drop it or leave it.
  eliminate(urgent: false, important: false);

  const Quadrant({required this.urgent, required this.important});

  final bool urgent;
  final bool important;

  static Quadrant of({required bool urgent, required bool important}) =>
      important ? (urgent ? doNow : schedule) : (urgent ? delegate : eliminate);
}

/// The user-tunable thresholds.
final class EisenhowerRule {
  const EisenhowerRule({
    this.importantAtOrAbove = Priority.high,
    this.urgentWithinDays = 2,
  })  : assert(urgentWithinDays >= 0 && urgentWithinDays <= 60),
        assert(importantAtOrAbove != Priority.veryLow);

  static const EisenhowerRule standard = EisenhowerRule();

  /// The least priority that counts as important. Very low is not offered:
  /// nothing would be unimportant.
  final Priority importantAtOrAbove;

  /// A due date this many days away or sooner is urgent.
  final int urgentWithinDays;

  /// The priorities the settings offer.
  static const List<Priority> thresholdChoices = [
    Priority.veryHigh,
    Priority.high,
    Priority.medium,
    Priority.low,
  ];

  bool isImportant(Priority p) => p.rank <= importantAtOrAbove.rank;

  bool isUrgent(LocalDate? due, LocalDate today) =>
      due != null && today.daysUntil(due) <= urgentWithinDays;

  Quadrant quadrantOf({
    required Priority priority,
    required LocalDate? due,
    required LocalDate today,
  }) =>
      Quadrant.of(
        urgent: isUrgent(due, today),
        important: isImportant(priority),
      );

  /// What to change so a task with [priority] and [due] lands in [target].
  /// Null fields mean "leave alone".
  QuadrantEdit editFor(
    Quadrant target, {
    required Priority priority,
    required LocalDate? due,
    required LocalDate today,
  }) {
    Priority? newPriority;
    LocalDate? newDue;
    final important = isImportant(priority);
    if (target.important && !important) {
      newPriority = importantAtOrAbove;
    } else if (!target.important && important) {
      // The level just below the threshold.
      newPriority = Priority.values[importantAtOrAbove.rank + 1];
    }
    final urgent = isUrgent(due, today);
    if (target.urgent && !urgent) {
      newDue = today;
    } else if (!target.urgent && urgent) {
      // Postponed to the first day outside the window.
      newDue = today.addDays(urgentWithinDays + 1);
    }
    return QuadrantEdit(priority: newPriority, dueDate: newDue);
  }
}

/// The fields a move changes; null leaves a field alone.
final class QuadrantEdit {
  const QuadrantEdit({this.priority, this.dueDate});

  final Priority? priority;
  final LocalDate? dueDate;

  bool get isEmpty => priority == null && dueDate == null;

  @override
  bool operator ==(Object other) =>
      other is QuadrantEdit &&
      other.priority == priority &&
      other.dueDate == dueDate;

  @override
  int get hashCode => Object.hash(priority, dueDate);

  @override
  String toString() => 'QuadrantEdit($priority, $dueDate)';
}
