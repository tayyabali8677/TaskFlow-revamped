/// All thirteen mapped collections of one export, typed, plus the counts of
/// every collection (mapped or deferred).
library;

import '../../source/legacy_source.dart';
import '../collections.dart';
import 'legacy_models.dart';

/// A typed view of a [LegacySource].
final class LegacyDataset {
  LegacyDataset._({
    required this.source,
    required this.areas,
    required this.projects,
    required this.tasks,
    required this.subtasks,
    required this.recurringTasks,
    required this.scheduleEntries,
    required this.habits,
    required this.habitCompletions,
    required this.habitSkipLogs,
    required this.financeAccounts,
    required this.financeCategories,
    required this.financeTransactions,
    required this.financeTransfers,
    required this.counts,
    required this.nonObjectRows,
    required this.unknownKeys,
  });

  /// Reads every mapped collection of [source].
  ///
  /// Never throws on row content: an element that is not a JSON object is
  /// counted in [nonObjectRows] and skipped, a wrong-typed field lands in the
  /// row's `issues`.
  factory LegacyDataset.parse(LegacySource source) {
    final nonObject = <String, int>{};
    final unknown = <String, Set<String>>{};

    List<T> read<T extends LegacyRecord>(
      String key,
      T Function(Map<String, Object?>) fromJson,
    ) {
      final out = <T>[];
      for (final row in source.collection(key)) {
        if (row is Map<String, Object?>) {
          final model = fromJson(row);
          out.add(model);
          if (model.unknownKeys.isNotEmpty) {
            (unknown[key] ??= <String>{}).addAll(model.unknownKeys);
          }
        } else {
          nonObject[key] = (nonObject[key] ?? 0) + 1;
        }
      }
      return out;
    }

    return LegacyDataset._(
      source: source,
      areas: read('areas', LegacyArea.fromJson),
      projects: read('projects', LegacyProject.fromJson),
      tasks: read('tasks', LegacyTask.fromJson),
      subtasks: read('subtasks', LegacySubtask.fromJson),
      recurringTasks: read('recurringTasks', LegacyRecurringTask.fromJson),
      scheduleEntries: read('taskSchedule', LegacyScheduleEntry.fromJson),
      habits: read('habits', LegacyHabit.fromJson),
      habitCompletions:
          read('habitCompletions', LegacyHabitCompletion.fromJson),
      habitSkipLogs: read('habitSkipLogs', LegacyHabitSkipLog.fromJson),
      financeAccounts: read('financeAccounts', LegacyFinanceAccount.fromJson),
      financeCategories:
          read('financeCategories', LegacyFinanceCategory.fromJson),
      financeTransactions:
          read('financeTransactions', LegacyFinanceTransaction.fromJson),
      financeTransfers:
          read('financeTransfers', LegacyFinanceTransfer.fromJson),
      counts: {
        for (final key in legacyCollectionKeys)
          key: source.collection(key).length,
      },
      nonObjectRows: nonObject,
      unknownKeys: unknown,
    );
  }

  final LegacySource source;

  final List<LegacyArea> areas;
  final List<LegacyProject> projects;
  final List<LegacyTask> tasks;
  final List<LegacySubtask> subtasks;
  final List<LegacyRecurringTask> recurringTasks;
  final List<LegacyScheduleEntry> scheduleEntries;
  final List<LegacyHabit> habits;
  final List<LegacyHabitCompletion> habitCompletions;
  final List<LegacyHabitSkipLog> habitSkipLogs;
  final List<LegacyFinanceAccount> financeAccounts;
  final List<LegacyFinanceCategory> financeCategories;
  final List<LegacyFinanceTransaction> financeTransactions;
  final List<LegacyFinanceTransfer> financeTransfers;

  /// Rows read per collection, for all 49 keys (zero when absent).
  final Map<String, int> counts;

  /// Per mapped collection, rows that were not JSON objects.
  final Map<String, int> nonObjectRows;

  /// Per mapped collection, keys found that the legacy type does not declare.
  final Map<String, Set<String>> unknownKeys;
}
