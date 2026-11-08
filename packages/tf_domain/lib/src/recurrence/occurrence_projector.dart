/// Projects a recurrence rule onto a date window.
///
/// Wraps [RecurrenceSchedule]: the rule says when, the overrides say what the
/// user changed, and the template task supplies the title, time and estimate.
/// The result is what lists, the calendar and the reminder planner show.
///
/// An occurrence's identity is `(taskId, scheduledDate)`; where it lands is
/// `effectiveDate`. A skipped occurrence is an override with status
/// `cancelled`; completed ones keep their own status. The template task's own
/// status is never consulted, so completing an occurrence cannot close the
/// blueprint.
library;

import '../enums/priority.dart';
import '../enums/task_status.dart';
import '../tasks/task_snapshot.dart';
import '../value_objects/local_date.dart';
import 'recurrence_rule.dart';
import 'recurrence_schedule.dart';

/// A rule attached to its template task.
final class RecurrenceBinding {
  const RecurrenceBinding({
    required this.taskId,
    required this.rule,
    this.paused = false,
    this.autoAdvance = false,
    this.defaultPriority = Priority.medium,
  });

  /// The template host task.
  final String taskId;
  final RecurrenceRule rule;

  /// A paused rule produces nothing.
  final bool paused;
  final bool autoAdvance;
  final Priority defaultPriority;
}

/// One occurrence with the template's details attached.
final class ProjectedOccurrence {
  const ProjectedOccurrence({
    required this.taskId,
    required this.title,
    required this.occurrence,
    this.dueTimeMinute,
    this.estimateMinutes,
  });

  final String taskId;
  final String title;
  final Occurrence occurrence;
  final int? dueTimeMinute;
  final int? estimateMinutes;

  LocalDate get scheduledDate => occurrence.scheduledDate;
  LocalDate get effectiveDate => occurrence.effectiveDate;
  TaskStatus get status => occurrence.status;

  /// Skipped by the user (cancelled override).
  bool get isSkipped => status == TaskStatus.cancelled;
  bool get isCompleted => status == TaskStatus.completed;
  bool get isOpen => status.isOpen;

  @override
  bool operator ==(Object other) =>
      other is ProjectedOccurrence &&
      other.taskId == taskId &&
      other.title == title &&
      other.occurrence == occurrence &&
      other.dueTimeMinute == dueTimeMinute &&
      other.estimateMinutes == estimateMinutes;

  @override
  int get hashCode =>
      Object.hash(taskId, title, occurrence, dueTimeMinute, estimateMinutes);

  @override
  String toString() => 'ProjectedOccurrence($taskId, $occurrence)';
}

abstract final class OccurrenceProjector {
  /// Occurrences that **land** in [from]..[to], sorted by effective date,
  /// then scheduled date.
  ///
  /// Closed occurrences (completed, skipped) are included so a list can show
  /// them struck through; set [openOnly] to drop them. Pass [today] to apply
  /// the binding's smart skip.
  static List<ProjectedOccurrence> project({
    required RecurrenceBinding binding,
    required TaskSnapshot template,
    required LocalDate from,
    required LocalDate to,
    Iterable<OccurrenceOverride> overrides = const [],
    LocalDate? today,
    bool openOnly = false,
  }) {
    if (binding.paused || to < from) return const [];

    // Overrides for dates the rule does not produce are stale rows (the rule
    // was edited). Ignore them rather than throw.
    final valid = overrides.where(
      (o) => binding.rule.includes(o.scheduledDate),
    );
    final schedule = RecurrenceSchedule(
      rule: binding.rule,
      defaultPriority: binding.defaultPriority,
      autoAdvance: binding.autoAdvance,
      overrides: valid,
    );

    // The scan only has to reach as far as an override can move an
    // occurrence: with no reschedules, an occurrence lands on its own date.
    // (Smart skip carries old occurrences to today, so it keeps the wide scan.)
    final slack = binding.autoAdvance
        ? 370
        : valid.fold<int>(0, (m, o) {
            final moved = o.rescheduledTo;
            if (moved == null) return m;
            final d = o.scheduledDate.daysUntil(moved).abs();
            return d > m ? d : m;
          });
    final result = schedule
        .occurrencesLandingBetween(from, to, today: today, slackDays: slack)
        .where((o) => !openOnly || o.isOpen)
        .map(
          (o) => ProjectedOccurrence(
            taskId: binding.taskId,
            title: template.title,
            occurrence: o,
            dueTimeMinute: template.dueTimeMinute,
            estimateMinutes: template.estimateMinutes,
          ),
        )
        .toList();
    result.sort((a, b) {
      final byEffective = a.effectiveDate.compareTo(b.effectiveDate);
      return byEffective != 0
          ? byEffective
          : a.scheduledDate.compareTo(b.scheduledDate);
    });
    return List.unmodifiable(result);
  }
}
