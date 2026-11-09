/// What the automation screens read (S-79 to S-82): rules with their folded
/// run statistics, scheduled triggers, the run log, the current tasks as rules
/// see them, and whether this device runs time-based rules.
///
/// Run counts, last run and health are never stored: they are folded from the
/// log (`RuleRunStats`), here once per change.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../core/live/live_query.dart';
import '../../di/automation_providers.dart';
import '../../di/providers.dart';
import '../../di/rpg_providers.dart';
import '../analytics/analytics_providers.dart' show joinAll;

/// A rule with what the log says about it.
final class RuleLine {
  const RuleLine({required this.rule, required this.stats});

  final AutomationRule rule;
  final RuleRunStats stats;
}

/// Every rule, in priority order, with its stats, and the screen-level counts.
final class RulesData {
  const RulesData({
    required this.lines,
    required this.recentFailures,
  });

  final List<RuleLine> lines;

  /// Failed log entries in the last seven days.
  final int recentFailures;

  List<AutomationRule> get rules => [for (final l in lines) l.rule];

  int get activeCount => lines.where((l) => l.rule.enabled).length;

  /// Rules whose last three runs all failed.
  List<RuleLine> get failingRepeatedly => [
        for (final l in lines)
          if (l.stats.failingRepeatedly) l
      ];

  RuleLine? find(String id) {
    for (final l in lines) {
      if (l.rule.id == id) return l;
    }
    return null;
  }
}

final rulesDataProvider = StreamProvider.autoDispose<RulesData>((ref) {
  final rules = ref.watch(automationRuleRepositoryProvider);
  final logs = ref.watch(automationLogRepositoryProvider);
  final now = ref.read(clockProvider);
  return liveQuery(ref.watch(automationChangesProvider), () async {
    final list = await rules.listRules();
    final entries = await logs.entries();
    final stats = RuleRunStats.byRule(entries);
    final weekAgo =
        now().subtract(const Duration(days: 7)).millisecondsSinceEpoch;
    final failures = {
      for (final e in entries)
        if (e.status == RunStatus.failed && e.atMs >= weekAgo)
          '${e.ruleId}|${e.eventKey}',
    }.length;
    return RulesData(
      lines: [
        for (final r in list)
          RuleLine(rule: r, stats: stats[r.id] ?? RuleRunStats.none),
      ],
      recentFailures: failures,
    );
  });
});

/// One scheduled trigger and the day it last fired on THIS device.
final class TriggerLine {
  const TriggerLine({required this.row, required this.lastFired});

  final ScheduledTriggerRow row;
  final LocalDate? lastFired;
}

final scheduledTriggersProvider =
    StreamProvider.autoDispose<List<TriggerLine>>((ref) {
  final repo = ref.watch(scheduledTriggerRepositoryProvider);
  return liveQuery(ref.watch(automationChangesProvider), () async {
    final rows = await repo.list();
    return [
      for (final r in rows)
        TriggerLine(row: r, lastFired: await repo.lastFired(r.id)),
    ];
  });
});

/// The run log, newest first, bounded.
const int automationLogLimit = 500;

final class LogFilter {
  const LogFilter({this.ruleId, this.status});

  final String? ruleId;
  final RunStatus? status;

  LogFilter copyWith({
    String? ruleId,
    RunStatus? status,
    bool clearRule = false,
    bool clearStatus = false,
  }) =>
      LogFilter(
        ruleId: clearRule ? null : (ruleId ?? this.ruleId),
        status: clearStatus ? null : (status ?? this.status),
      );

  @override
  bool operator ==(Object other) =>
      other is LogFilter && other.ruleId == ruleId && other.status == status;

  @override
  int get hashCode => Object.hash(ruleId, status);
}

class LogFilterNotifier extends Notifier<LogFilter> {
  @override
  LogFilter build() => const LogFilter();

  void setRule(String? id) => state =
      id == null ? state.copyWith(clearRule: true) : state.copyWith(ruleId: id);

  void setStatus(RunStatus? s) => state =
      s == null ? state.copyWith(clearStatus: true) : state.copyWith(status: s);

  void clear() => state = const LogFilter();
}

final logFilterProvider = NotifierProvider<LogFilterNotifier, LogFilter>(
  LogFilterNotifier.new,
);

/// Entries after the filter, with which affected tasks still exist and what
/// they are called now.
final class LogData {
  const LogData({
    required this.entries,
    required this.taskTitles,
    required this.total,
  });

  final List<AutomationLogEntry> entries;

  /// Live task ids to their current titles.
  final Map<String, String> taskTitles;

  /// All entries of the filter before the limit.
  final int total;

  bool get truncated => total > entries.length;
}

final logDataProvider = StreamProvider.autoDispose<LogData>((ref) {
  final logs = ref.watch(automationLogRepositoryProvider);
  final rules = ref.watch(automationRuleRepositoryProvider);
  final filter = ref.watch(logFilterProvider);
  return liveQuery(ref.watch(automationChangesProvider), () async {
    final all =
        await logs.entries(ruleId: filter.ruleId, status: filter.status);
    final shown = all.take(automationLogLimit).toList();
    final ids = {
      for (final e in shown)
        if (e.taskId != null) e.taskId!,
    };
    return LogData(
      entries: shown,
      taskTitles: await rules.liveTaskTitles(ids),
      total: all.length,
    );
  });
});

/// Every live task as the rules see it, for the preview count and the test.
final ruleTasksProvider = StreamProvider.autoDispose<List<RuleTask>>((ref) {
  final repo = ref.watch(automationRuleRepositoryProvider);
  return liveQuery(ref.watch(automationChangesProvider), repo.ruleTasks);
});

/// Whether this device runs time-based rules and scheduled triggers.
final automationPrimaryProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(automationRunnerProvider).isPrimaryDevice(),
);

/// Whether the system would show a notification (permission only).
final automationCanNotifyProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(automationNotifierProvider).canNotify(),
);

/// Joins [rulesDataProvider] and [ruleTasksProvider] for the builder.
AsyncValue<(RulesData, List<RuleTask>)> builderData(WidgetRef ref) {
  final rules = ref.watch(rulesDataProvider);
  final tasks = ref.watch(ruleTasksProvider);
  return joinAll<(RulesData, List<RuleTask>)>(
    [rules, tasks],
    () => (rules.requireValue, tasks.requireValue),
  );
}
