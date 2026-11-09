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
/// desync. **A listener that throws does NOT roll the write back:** every call
/// goes through a `ListenerGuard` (`listener_guard.dart`) in a savepoint of its
/// own, so what the listener had written is undone, the failure is recorded and
/// the write stands. (A failing automation action is still just a log entry.)
library;

import '../database.dart';
import 'listener_guard.dart';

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
///
/// With a [guard] each member runs on its own, in a nested transaction: one
/// that throws is rolled back and recorded and the next still runs. Without
/// one the members run bare, as before (the repository still guards the
/// whole call).
final class CompositeTaskListener implements TaskWriteListener {
  const CompositeTaskListener(this.listeners, {this.guard});

  final List<TaskWriteListener> listeners;
  final ListenerGuard? guard;

  Future<void> _each(
    String event,
    Future<void> Function(TaskWriteListener l) call,
  ) async {
    final g = guard;
    for (final l in listeners) {
      if (g == null) {
        await call(l);
      } else {
        await g.run('${l.runtimeType}.$event', () => call(l));
      }
    }
  }

  @override
  Future<void> onTaskCreated(TaskRow task) =>
      _each('onTaskCreated', (l) => l.onTaskCreated(task));

  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) =>
      _each('onTaskChanged', (l) => l.onTaskChanged(before, after));

  @override
  Future<void> onTaskDeleted(TaskRow task) =>
      _each('onTaskDeleted', (l) => l.onTaskDeleted(task));

  @override
  Future<void> onTaskRestored(TaskRow task) =>
      _each('onTaskRestored', (l) => l.onTaskRestored(task));
}
