/// The repository write events the award pipeline, the automation runner and
/// the activity log listen to (P7-T18, T25, T27).
///
/// **Local writes only, by construction.** The listeners are called from the
/// repository methods (`TaskRepository.create`, `update`, `setStatus`,
/// `delete` and the bulk paths over them). A change that arrives by sync is
/// applied by `DriftReplicaStore` with raw SQL and never goes through a
/// repository, so it fires nothing: a phone does not celebrate thirty awards
/// after its first sync, an automation does not run twice, and the activity
/// log does not record the other device's work again (that device logged it).
///
/// **Inside the writing transaction.** A listener runs in the same database
/// transaction as the write that raised the event, after the write: the award,
/// the log entry and the write commit or roll back together, so they cannot
/// desync. A listener that throws rolls the write back; the listeners here
/// therefore catch what they can survive (a failing automation action is a log
/// entry, not an error).
library;

import '../database.dart';

/// What a task write did, for a listener.
abstract interface class TaskWriteListener {
  /// A task was created ([task] is the stored row).
  Future<void> onTaskCreated(TaskRow task);

  /// A task was changed: [before] and [after] are the rows either side of one
  /// write. Not called for a write that changed nothing.
  Future<void> onTaskChanged(TaskRow before, TaskRow after);

  /// A task was deleted (its subtree tombstoned). [task] is the row as it was.
  Future<void> onTaskDeleted(TaskRow task);

  /// A deleted task was brought back by an undo.
  Future<void> onTaskRestored(TaskRow task);
}

/// Several listeners, called in order.
final class CompositeTaskListener implements TaskWriteListener {
  const CompositeTaskListener(this.listeners);

  final List<TaskWriteListener> listeners;

  @override
  Future<void> onTaskCreated(TaskRow task) async {
    for (final l in listeners) {
      await l.onTaskCreated(task);
    }
  }

  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) async {
    for (final l in listeners) {
      await l.onTaskChanged(before, after);
    }
  }

  @override
  Future<void> onTaskDeleted(TaskRow task) async {
    for (final l in listeners) {
      await l.onTaskDeleted(task);
    }
  }

  @override
  Future<void> onTaskRestored(TaskRow task) async {
    for (final l in listeners) {
      await l.onTaskRestored(task);
    }
  }
}
