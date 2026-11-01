/// The slice of a task the pure rules need.
///
/// tf_data maps its row to this; nothing here knows about Drift. Dates are
/// [LocalDate]s and the due time is a floating minute-of-day, never a
/// `DateTime`. [createdAt] is a real instant because "created in the last 24
/// hours" is an elapsed-time question.
library;

import '../enums/task_status.dart';
import '../value_objects/local_date.dart';

final class TaskSnapshot {
  const TaskSnapshot({
    required this.id,
    required this.title,
    required this.status,
    required this.createdAt,
    this.dueDate,
    this.scheduledDate,
    this.dueTimeMinute,
    this.estimateMinutes,
    this.projectId,
    this.category,
    this.isSomeday = false,
    this.isTemplate = false,
    this.isArchived = false,
  });

  final String id;
  final String title;
  final TaskStatus status;

  /// When the task was created. For imported tasks the mapper MUST use the
  /// original `createdAt` kept in `legacy_json`, not the sync `created_at`
  /// (the import time), or every imported task floods the Inbox for 24 hours.
  final DateTime createdAt;
  final LocalDate? dueDate;
  final LocalDate? scheduledDate;

  /// Minutes after local midnight, or null for an all-day task.
  final int? dueTimeMinute;

  /// Estimate in minutes, or null for none.
  final int? estimateMinutes;
  final String? projectId;

  /// The old app's free-text category; null or empty means none.
  final String? category;
  final bool isSomeday;

  /// True for the host task of a recurrence rule. It is a blueprint, not work.
  final bool isTemplate;
  final bool isArchived;

  bool get hasCategory => category != null && category!.trim().isNotEmpty;

  /// Parked work: flagged someday or on hold. Nothing should nag about it.
  bool get isParked => isSomeday || status == TaskStatus.onHold;
}
