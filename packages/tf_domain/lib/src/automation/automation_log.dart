/// Automation log and activity log record models (S-82, S-78).
///
/// Both are append-only facts. A rule's **run count, last run and health are
/// derived from its log**, never stored on the rule: two devices each adding
/// one to a counter would lose a run (`docs/specs/04-SYNC-READINESS.md` class
/// 3).
library;

import '../sync/namespace_root.dart';
import '../sync/uuid.dart';
import '../value_objects/local_date.dart';

/// How one action went.
enum RunStatus {
  success('success'),
  failed('failed');

  const RunStatus(this.wire);
  final String wire;

  static RunStatus fromWire(String v) => values.firstWhere(
        (s) => s.wire == v,
        orElse: () => throw FormatException('unknown run status "$v"'),
      );
}

/// The namespace automation log ids descend from.
final Uuid automationLogNamespace =
    Uuid.v5(taskflowRootNamespace, 'automation_logs');

/// One action of one rule run, for one event.
///
/// The id is derived from `rule | event | action index`, so two devices that
/// run the same rule for the same event write the same row.
final class AutomationLogEntry {
  AutomationLogEntry({
    required this.ruleId,
    required this.ruleName,
    required this.eventKey,
    required this.actionIndex,
    required this.status,
    required this.message,
    required this.atMs,
    required this.occurredOn,
    this.taskId,
    this.depth = 0,
  }) : id = Uuid.v5(automationLogNamespace, '$ruleId|$eventKey|$actionIndex');

  final Uuid id;
  final String ruleId;

  /// The rule's name when it ran (a snapshot; the rule may be renamed).
  final String ruleName;
  final String eventKey;
  final int actionIndex;
  final RunStatus status;
  final String message;

  /// The instant of the run, milliseconds since the Unix epoch (UTC).
  final int atMs;
  final LocalDate occurredOn;

  /// The affected task, if there was one.
  final String? taskId;

  /// How deep in a rule chain this ran. Zero for a person's own change.
  final int depth;

  @override
  bool operator ==(Object other) =>
      other is AutomationLogEntry &&
      other.id == id &&
      other.status == status &&
      other.message == message &&
      other.atMs == atMs;

  @override
  int get hashCode => Object.hash(id, status, message, atMs);
}

/// How a rule has been doing, judged on its last five runs.
enum RuleHealth {
  /// No runs yet.
  unknown,

  /// No failure in the last five runs.
  healthy,

  /// One or two failures in the last five.
  degraded,

  /// Three or more failures in the last five.
  failing,
}

/// A rule's run figures, folded from its log.
final class RuleRunStats {
  const RuleRunStats({
    required this.runCount,
    required this.lastRunAtMs,
    required this.lastStatus,
    required this.health,
    required this.failingRepeatedly,
  });

  /// Distinct events the rule has run for.
  final int runCount;
  final int? lastRunAtMs;
  final RunStatus? lastStatus;
  final RuleHealth health;

  /// The last three runs all failed. S-79: this must be surfaced prominently,
  /// not buried in the log.
  final bool failingRepeatedly;

  static const RuleRunStats none = RuleRunStats(
    runCount: 0,
    lastRunAtMs: null,
    lastStatus: null,
    health: RuleHealth.unknown,
    failingRepeatedly: false,
  );

  /// Folds the entries of one rule. A run is one event; it failed if any of its
  /// actions failed. Duplicate ids (the same run logged by two devices)
  /// collapse.
  static RuleRunStats fromLog(Iterable<AutomationLogEntry> entries) {
    final byId = <String, AutomationLogEntry>{};
    for (final e in entries) {
      byId[e.id.toString()] = e;
    }
    if (byId.isEmpty) return none;
    final runs = <String, ({int at, bool failed})>{};
    for (final e in byId.values) {
      final prev = runs[e.eventKey];
      runs[e.eventKey] = (
        at: prev == null || e.atMs > prev.at ? e.atMs : prev.at,
        failed: (prev?.failed ?? false) || e.status == RunStatus.failed,
      );
    }
    final ordered = runs.entries.toList()
      ..sort((a, b) {
        final c = a.value.at.compareTo(b.value.at);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    final last5 = ordered.reversed.take(5).toList();
    final failures = last5.where((r) => r.value.failed).length;
    final last3 = ordered.reversed.take(3).toList();
    final latest = ordered.last.value;
    return RuleRunStats(
      runCount: ordered.length,
      lastRunAtMs: latest.at,
      lastStatus: latest.failed ? RunStatus.failed : RunStatus.success,
      health: failures == 0
          ? RuleHealth.healthy
          : failures >= 3
              ? RuleHealth.failing
              : RuleHealth.degraded,
      failingRepeatedly:
          last3.length == 3 && last3.every((r) => r.value.failed),
    );
  }

  /// Folds a whole log into stats per rule id.
  static Map<String, RuleRunStats> byRule(Iterable<AutomationLogEntry> log) {
    final grouped = <String, List<AutomationLogEntry>>{};
    for (final e in log) {
      (grouped[e.ruleId] ??= []).add(e);
    }
    return {for (final g in grouped.entries) g.key: fromLog(g.value)};
  }
}

/// Filters the automation log (S-82): by rule and status, newest first.
List<AutomationLogEntry> filterLog(
  Iterable<AutomationLogEntry> log, {
  String? ruleId,
  RunStatus? status,
}) {
  final byId = <String, AutomationLogEntry>{};
  for (final e in log) {
    if (ruleId != null && e.ruleId != ruleId) continue;
    if (status != null && e.status != status) continue;
    byId[e.id.toString()] = e;
  }
  return byId.values.toList()
    ..sort((a, b) {
      final c = b.atMs.compareTo(a.atMs);
      return c != 0 ? c : a.id.toString().compareTo(b.id.toString());
    });
}

// -- activity log (S-78) ------------------------------------------------------

enum ActivityAction {
  created('created'),
  completed('completed'),
  updated('updated'),
  deleted('deleted'),
  restored('restored');

  const ActivityAction(this.wire);
  final String wire;
}

/// One line of the activity log. Written centrally by a repository-layer
/// recorder, never by feature code, and not for rows applied by sync (the
/// origin device already logged them).
final class ActivityLogEntry {
  const ActivityLogEntry({
    required this.id,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.entityName,
    required this.atMs,
    required this.occurredOn,
    this.meta = const {},
  });

  /// Unique per entry. A random or time-ordered id from the caller: unlike an
  /// award, an edit made twice is two real events.
  final String id;
  final ActivityAction action;

  /// For example `task`, `habit`, `sprint`, `project`.
  final String entityType;
  final String entityId;

  /// The name when it happened, so an entry still reads after a deletion.
  final String entityName;
  final int atMs;
  final LocalDate occurredOn;
  final Map<String, Object?> meta;
}

/// One day of the activity log.
final class ActivityDay {
  const ActivityDay(this.date, this.entries);

  final LocalDate date;

  /// Newest first.
  final List<ActivityLogEntry> entries;
}

/// Filters and groups the activity log by day, newest day first, with the
/// filters of S-78: action, entity type and a text search on the name.
List<ActivityDay> groupActivityByDay(
  Iterable<ActivityLogEntry> log, {
  Set<ActivityAction> actions = const {},
  Set<String> entityTypes = const {},
  String search = '',
  LocalDate? from,
  LocalDate? to,
}) {
  final needle = search.trim().toLowerCase();
  final byDay = <LocalDate, List<ActivityLogEntry>>{};
  for (final e in log) {
    if (actions.isNotEmpty && !actions.contains(e.action)) continue;
    if (entityTypes.isNotEmpty && !entityTypes.contains(e.entityType)) continue;
    if (needle.isNotEmpty && !e.entityName.toLowerCase().contains(needle)) {
      continue;
    }
    if (from != null && e.occurredOn.isBefore(from)) continue;
    if (to != null && e.occurredOn.isAfter(to)) continue;
    (byDay[e.occurredOn] ??= []).add(e);
  }
  final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final d in days)
      ActivityDay(
        d,
        byDay[d]!
          ..sort((a, b) {
            final c = b.atMs.compareTo(a.atMs);
            return c != 0 ? c : a.id.compareTo(b.id);
          }),
      ),
  ];
}
