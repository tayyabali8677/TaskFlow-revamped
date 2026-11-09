/// Categories over `tasks.category` (P7-T36, S-86).
///
/// A category is free text on a task; there is no category table (the plan's
/// `categories` and `task_statuses` tables need a schema step F that was not
/// built, decision P7-D2). So the categories that exist are the ones some live
/// task carries, and managing them means changing that text on the tasks that
/// have it: rename, merge into another, or clear.
///
/// Every write goes through [TaskRepository.bulkUpdate], so it is one
/// transaction, stamped like any edit (it syncs per task), seen by the task
/// listeners, and returns what an undo needs: each task as it was and the clock
/// the write stamped. [undo] restores a task only while it still carries that
/// clock, so a task edited since (here or on another device) is left alone.
library;

import 'package:drift/drift.dart';

import '../database.dart';
import 'task_queries.dart';
import 'task_repository.dart';

/// One category in use.
final class CategoryUsage {
  const CategoryUsage({
    required this.name,
    required this.total,
    required this.open,
  });

  /// The text on the tasks (trimmed).
  final String name;

  /// Live tasks that carry it.
  final int total;

  /// Of those, the ones not completed or cancelled.
  final int open;
}

final class CategoryRepository {
  CategoryRepository(this._db, this._tasks);

  final TaskFlowDatabase _db;
  final TaskRepository _tasks;

  /// The longest a category name may be.
  static const int maxNameLength = 60;

  /// [raw] trimmed, or null when it is blank.
  static String? normalise(String? raw) {
    final t = raw?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  Future<List<TaskRow>> _carrying() => (_db.select(_db.tasks)
        ..where((t) =>
            t.deletedAt.isNull() &
            t.isTemplate.equals(false) &
            t.category.isNotNull()))
      .get();

  /// The categories in use, A to Z ignoring case (ties by exact text).
  Future<List<CategoryUsage>> usage() async {
    final total = <String, int>{};
    final open = <String, int>{};
    for (final t in await _carrying()) {
      final name = normalise(t.category);
      if (name == null) continue;
      total[name] = (total[name] ?? 0) + 1;
      if (t.status.isOpen) open[name] = (open[name] ?? 0) + 1;
    }
    final names = total.keys.toList()
      ..sort((a, b) {
        final byCase = a.toLowerCase().compareTo(b.toLowerCase());
        return byCase != 0 ? byCase : a.compareTo(b);
      });
    return [
      for (final n in names)
        CategoryUsage(name: n, total: total[n]!, open: open[n] ?? 0),
    ];
  }

  /// The ids of the live tasks that carry [name] (compared trimmed).
  Future<Set<String>> taskIds(String name) async => {
        for (final t in await _carrying())
          if (normalise(t.category) == name.trim()) t.id,
      };

  /// Gives every task in [from] the category [to]: a rename when [to] is new,
  /// a merge when some tasks already carry it (a name that differs only by
  /// case counts, and the existing spelling is kept). Throws [ArgumentError]
  /// for a blank or over-long [to].
  Future<BulkResult> rename(String from, String to) async {
    final target = normalise(to);
    if (target == null) {
      throw ArgumentError.value(to, 'to', 'cannot be blank');
    }
    if (target.length > maxNameLength) {
      throw ArgumentError.value(
        to,
        'to',
        'is longer than $maxNameLength characters',
      );
    }
    // A name that differs only by case from another category joins that one
    // and takes its spelling, so renaming never makes a near-duplicate.
    var name = target;
    for (final u in await usage()) {
      if (u.name != from.trim() &&
          u.name.toLowerCase() == target.toLowerCase()) {
        name = u.name;
        break;
      }
    }
    final ids = await taskIds(from);
    return _tasks.bulkUpdate(ids, TaskPatch(category: Value(name)));
  }

  /// Takes the category [name] off every task that carries it. The tasks stay;
  /// the ones with no other grouping fall back to the Inbox.
  Future<BulkResult> clear(String name) async {
    final ids = await taskIds(name);
    return _tasks.bulkUpdate(ids, const TaskPatch(category: Value(null)));
  }

  /// Puts back what [done] changed, for each task that still carries the clock
  /// that write stamped. Tasks edited since are in the result's `skipped`.
  Future<BulkResult> undo(BulkResult done) => _tasks.bulkRestore(
        {
          for (final e in done.previous.entries)
            e.key: TaskPatch(category: Value(e.value.category)),
        },
        expectedHlcs: done.hlcs,
      );
}
