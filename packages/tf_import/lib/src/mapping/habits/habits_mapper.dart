/// Maps `habits`, `habitCompletions` and `habitSkipLogs` (plan 2.C rows 14,
/// 15, 17). Pure.
///
/// ### Facts confirmed in the old source (`/home/user/taskflow/src`)
///
/// * `targetDays` is `0 = Sunday .. 6 = Saturday`; the domain and schema use
///   ISO `1 = Monday .. 7 = Sunday`. Only Sunday changes (0 becomes 7).
/// * No code in the old app ever READS `targetDays` or `frequency`. Habits are
///   created with `targetDays: []` everywhere (`HabitsPage.tsx`,
///   `HabitPacks.tsx`, `demo.ts`) and `recalcStreak` counts consecutive
///   calendar days. So every legacy habit behaved as a daily habit, including
///   `frequency: 'weekly'` ones. A weekly habit with no `targetDays` is
///   therefore imported as every day (`1234567`), which preserves the
///   behaviour the owner actually experienced, and is reported.
/// * `streak` and `longestStreak` are stored in the old app and have no column
///   here (derived from completions). They are surfaced in
///   [HabitsMappingResult.legacyStreaks] for the informational comparison.
/// * `startDate` does not exist in legacy: earliest valid completion date,
///   else the date part of `createdAt`, else [HabitsMappingOptions.
///   fallbackStartDate], else the habit is skipped.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../legacy/v2/legacy_dataset.dart';
import '../../legacy/v2/legacy_models.dart';
import '../planned_row.dart';

/// Legacy weekday (0 = Sunday .. 6 = Saturday) to ISO (1 = Monday .. 7 =
/// Sunday). Null for anything outside 0..6.
int? legacyWeekdayToIso(int legacy) {
  if (legacy < 0 || legacy > 6) return null;
  return legacy == 0 ? 7 : legacy;
}

/// Options for [mapHabits].
final class HabitsMappingOptions {
  const HabitsMappingOptions({this.fallbackStartDate});

  /// Used as `startDate` when a habit has neither a valid completion nor a
  /// parseable `createdAt`. Null skips such a habit. Supplied by the caller
  /// (never `LocalDate.today()` inside the mapper) so a plan stays
  /// deterministic.
  final LocalDate? fallbackStartDate;
}

/// Everything the habits mapper decided.
final class HabitsMappingResult {
  HabitsMappingResult({
    required this.habits,
    required this.completions,
    required this.skips,
    required this.warnings,
    required this.counters,
    required this.legacyStreaks,
    required this.collapsed,
    required this.lossCounts,
  });

  final List<PlannedRow> habits;
  final List<PlannedRow> completions;
  final List<PlannedRow> skips;
  final List<MappingWarning> warnings;
  final Map<String, CollectionCounters> counters;

  /// New habit id to the legacy stored streak figures (informational only).
  final Map<String, ({int? streak, int? longestStreak})> legacyStreaks;

  /// Duplicate (habit, date) records folded into another record:
  /// `collection/legacyId` to `collection/keptLegacyId`.
  final Map<String, String> collapsed;

  final Map<String, int> lossCounts;

  /// Foreign-key order: habits, then completions and skips.
  List<PlannedRow> get rows => [...habits, ...completions, ...skips];

  Map<String, Object?> toJson() => {
        'rows': [for (final r in rows) r.toJson()],
        'warnings': [for (final w in warnings) w.toJson()],
        'counters': {
          for (final e in counters.entries) e.key: e.value.toJson(),
        },
        'legacyStreaks': {
          for (final e in legacyStreaks.entries)
            e.key: {
              'streak': e.value.streak,
              'longestStreak': e.value.longestStreak,
            },
        },
        'collapsed': collapsed,
        'lossCounts': lossCounts,
      };
}

const _habitsKey = 'habits';
const _completionsKey = 'habitCompletions';
const _skipsKey = 'habitSkipLogs';

/// Maps the habit collections of [data].
HabitsMappingResult mapHabitsDataset(
  LegacyDataset data, {
  HabitsMappingOptions options = const HabitsMappingOptions(),
}) =>
    mapHabits(
      habits: data.habits,
      completions: data.habitCompletions,
      skips: data.habitSkipLogs,
      options: options,
    );

/// Maps the habit collections. Never throws on record content.
HabitsMappingResult mapHabits({
  required List<LegacyHabit> habits,
  required List<LegacyHabitCompletion> completions,
  required List<LegacyHabitSkipLog> skips,
  HabitsMappingOptions options = const HabitsMappingOptions(),
}) {
  final warnings = <MappingWarning>[];
  final lossCounts = <String, int>{};
  final counters = {
    _habitsKey: CollectionCounters(),
    _completionsKey: CollectionCounters(),
    _skipsKey: CollectionCounters(),
  };
  final collapsed = <String, String>{};

  void warn(String collection, String id, String code, String message) =>
      warnings.add(MappingWarning(
        collection: collection,
        legacyId: id,
        code: code,
        message: message,
      ));

  void reportIssues(String collection, LegacyRecord r) {
    for (final issue in r.issues) {
      warn(collection, r.id, 'wrongType', issue);
    }
  }

  String? idOf(String collection, LegacyRecord r, CollectionCounters c) {
    try {
      return legacyId(collection, r.id).toString();
    } on ArgumentError catch (e) {
      c.skippedInvalid++;
      warn(collection, r.id, 'invalidId',
          'cannot derive an id: ${e.message ?? e}');
      return null;
    }
  }

  LocalDate? dateOf(String? s) => s == null ? null : LocalDate.tryParse(s);

  // Valid completion dates per legacy habit id, for the startDate fallback.
  final earliestCompletion = <String, LocalDate>{};
  for (final c in completions) {
    final habit = c.habitId;
    final date = dateOf(c.date);
    if (habit == null || date == null) continue;
    final current = earliestCompletion[habit];
    if (current == null || date < current) earliestCompletion[habit] = date;
  }

  // ─── habits ─────────────────────────────────────────────────────────────
  final hc = counters[_habitsKey]!;
  final habitRows = <PlannedRow>[];
  final habitIdByLegacy = <String, String>{};
  final seenHabits = <String, String>{};
  final legacyStreaks = <String, ({int? streak, int? longestStreak})>{};
  var shieldsDefaulted = 0;

  for (final h in habits) {
    hc.read++;
    reportIssues(_habitsKey, h);
    final id = idOf(_habitsKey, h, hc);
    if (id == null) continue;

    final hash = sourceContentHash(h.raw);
    final kept = seenHabits[id];
    if (kept != null) {
      hc.collapsedDuplicates++;
      if (kept != hash) {
        warn(_habitsKey, h.id, 'conflictingDuplicate',
            'a different habit already maps to the same id; the first is kept');
      }
      continue;
    }
    seenHabits[id] = hash;

    final name = h.name;
    if (name == null || name.trim().isEmpty) {
      hc.skippedInvalid++;
      warn(_habitsKey, h.id, 'missingName', 'habit has no name');
      continue;
    }

    // Schedule.
    final frequency = h.frequency;
    if (frequency != 'daily' && frequency != 'weekly') {
      warn(_habitsKey, h.id, 'unknownFrequency',
          'frequency ${frequency == null ? 'is missing' : '"$frequency"'}; treated as daily');
    }
    final days = <int>{};
    var outOfRange = false;
    for (final d in h.targetDays) {
      final iso = legacyWeekdayToIso(d);
      if (iso == null) {
        outOfRange = true;
      } else {
        days.add(iso);
      }
    }
    if (outOfRange) {
      warn(_habitsKey, h.id, 'targetDayOutOfRange',
          'targetDays held values outside 0..6; they were dropped');
    }
    final String scheduleDays;
    if (days.isEmpty) {
      scheduleDays = '1234567';
      if (frequency == 'weekly') {
        warn(
            _habitsKey,
            h.id,
            'weeklyWithoutTargetDays',
            'weekly habit with no targetDays; the old app never reads '
                'targetDays and counts every calendar day, so it is imported '
                'as every day');
      }
    } else {
      final sorted = days.toList()..sort();
      scheduleDays = sorted.join();
      if (frequency == 'daily' && scheduleDays != '1234567') {
        warn(_habitsKey, h.id, 'dailyWithTargetDays',
            'daily habit with targetDays; the listed days are kept');
      }
    }

    // Start date.
    var startDate = earliestCompletion[h.id];
    if (startDate == null) {
      final created = h.createdAt;
      if (created != null && created.length >= 10) {
        startDate = LocalDate.tryParse(created.substring(0, 10));
      }
    }
    startDate ??= options.fallbackStartDate;
    if (startDate == null) {
      hc.skippedInvalid++;
      warn(_habitsKey, h.id, 'noStartDate',
          'no completion, no createdAt and no fallback start date');
      continue;
    }

    if (h.description != null && h.description!.isNotEmpty) {
      lossCounts['$_habitsKey.description'] =
          (lossCounts['$_habitsKey.description'] ?? 0) + 1;
    }
    shieldsDefaulted++;

    habitIdByLegacy[h.id] = id;
    legacyStreaks[id] = (streak: h.streak, longestStreak: h.longestStreak);
    hc.mapped++;
    habitRows.add(PlannedRow(
      table: 'habits',
      id: id,
      legacyCollection: _habitsKey,
      legacyId: h.id,
      contentHash: hash,
      values: {
        'name': name,
        'colour': _blankToNull(h.color),
        'icon': _blankToNull(h.icon),
        'scheduleDays': scheduleDays,
        'startDate': startDate.toString(),
        'shieldsAvailable': 0,
        'archived': h.isArchived ?? false,
        'legacyUpdatedAtMillis':
            isoToMillis(h.updatedAt) ?? isoToMillis(h.createdAt),
      },
    ));
  }
  if (shieldsDefaulted > 0) {
    warn(
        _habitsKey,
        '*',
        'shieldsDefaulted',
        'streak shields are one global setting in the old app, not per habit; '
            '$shieldsDefaulted habits import with 0 shields');
  }

  // ─── completions ────────────────────────────────────────────────────────
  final completionRows = _mapDated<LegacyHabitCompletion>(
    key: _completionsKey,
    table: 'habit_completions',
    records: completions,
    counters: counters[_completionsKey]!,
    habitIdByLegacy: habitIdByLegacy,
    warn: warn,
    reportIssues: reportIssues,
    idOf: idOf,
    collapsed: collapsed,
    habitOf: (r) => r.habitId,
    dateOf: (r) => dateOf(r.date),
    rawDate: (r) => r.date,
    naturalId: habitCompletionId,
    // Deterministic winner of a duplicate: earliest recordedAt, then file order.
    rank: (r) => isoToMillis(r.completedAt) ?? 1 << 62,
    values: (r, date) {
      final recorded = isoToMillis(r.completedAt);
      if (recorded == null) {
        warn(_completionsKey, r.id, 'missingCompletedAt',
            'completedAt missing or invalid; the start of the day (UTC) is used');
      }
      return {
        'recordedAt': recorded ?? date.epochDay * Duration.millisecondsPerDay,
        'legacyUpdatedAtMillis': recorded,
      };
    },
  );

  // ─── skips ──────────────────────────────────────────────────────────────
  final skipRows = _mapDated<LegacyHabitSkipLog>(
    key: _skipsKey,
    table: 'habit_skips',
    records: skips,
    counters: counters[_skipsKey]!,
    habitIdByLegacy: habitIdByLegacy,
    warn: warn,
    reportIssues: reportIssues,
    idOf: idOf,
    collapsed: collapsed,
    habitOf: (r) => r.habitId,
    dateOf: (r) => dateOf(r.date),
    rawDate: (r) => r.date,
    naturalId: habitSkipId,
    rank: (r) => isoToMillis(r.createdAt) ?? 1 << 62,
    values: (r, date) => {
      'reason': _blankToNull(r.reason),
      'legacyUpdatedAtMillis': isoToMillis(r.createdAt),
    },
  );

  // The stored longestStreak can outlive the completions that produced it
  // (the old app deleted completions with the habit's history trimmed). Flag
  // habits whose derivable longest run is shorter; no values in the message.
  final datesByHabit = <String, List<int>>{};
  for (final row in completionRows) {
    (datesByHabit[row.values['habitId']! as String] ??= [])
        .add(LocalDate.parse(row.values['date']! as String).epochDay);
  }
  for (final row in habitRows) {
    final stored = legacyStreaks[row.id]?.longestStreak;
    if (stored == null) continue;
    final days = (datesByHabit[row.id] ?? [])..sort();
    var longest = 0;
    var run = 0;
    for (var i = 0; i < days.length; i++) {
      run = (i > 0 && days[i] == days[i - 1] + 1) ? run + 1 : 1;
      if (run > longest) longest = run;
    }
    if (stored > longest) {
      warn(
          _habitsKey,
          row.legacyId,
          'streakHistoryLost',
          'stored longestStreak exceeds the longest run in the imported '
              'completions; the earlier history is not in the export');
    }
  }

  return HabitsMappingResult(
    habits: habitRows,
    completions: completionRows,
    skips: skipRows,
    warnings: List.unmodifiable(warnings),
    counters: counters,
    legacyStreaks: Map.unmodifiable(legacyStreaks),
    collapsed: Map.unmodifiable(collapsed),
    lossCounts: Map.unmodifiable(lossCounts),
  );
}

/// Shared body of completions and skips: both are keyed by (habit, date).
List<PlannedRow> _mapDated<R extends LegacyRecord>({
  required String key,
  required String table,
  required List<R> records,
  required CollectionCounters counters,
  required Map<String, String> habitIdByLegacy,
  required void Function(String, String, String, String) warn,
  required void Function(String, LegacyRecord) reportIssues,
  required String? Function(String, LegacyRecord, CollectionCounters) idOf,
  required Map<String, String> collapsed,
  required String? Function(R) habitOf,
  required LocalDate? Function(R) dateOf,
  required String? Function(R) rawDate,
  required Uuid Function(String habitId, LocalDate date) naturalId,
  required int Function(R) rank,
  required Map<String, Object?> Function(R, LocalDate) values,
}) {
  // Group by natural id first so the winner of a duplicate is chosen once,
  // independent of file order: earliest rank, then file order.
  final groups = <String, List<({R record, String habitId, LocalDate date})>>{};

  for (final r in records) {
    counters.read++;
    reportIssues(key, r);

    final habitLegacy = habitOf(r);
    final habitId = habitLegacy == null ? null : habitIdByLegacy[habitLegacy];
    if (habitId == null) {
      counters.skippedOrphans++;
      warn(
          key, r.id, 'orphanHabit', 'habitId does not match an imported habit');
      continue;
    }
    final date = dateOf(r);
    if (date == null) {
      counters.skippedInvalid++;
      warn(key, r.id, 'invalidDate',
          'date "${rawDate(r) ?? ''}" is not YYYY-MM-DD');
      continue;
    }
    final id = naturalId(habitId, date).toString();
    (groups[id] ??= []).add((record: r, habitId: habitId, date: date));
  }

  final rows = <PlannedRow>[];
  for (final entry in groups.entries) {
    final members = entry.value;
    var winner = members.first;
    for (final m in members.skip(1)) {
      if (rank(m.record) < rank(winner.record)) winner = m;
    }
    for (final m in members) {
      if (!identical(m, winner)) {
        counters.collapsedDuplicates++;
        collapsed['$key/${m.record.id}'] = '$key/${winner.record.id}';
      }
    }
    counters.mapped++;
    final r = winner.record;
    rows.add(PlannedRow(
      table: table,
      id: entry.key,
      legacyCollection: key,
      legacyId: r.id,
      contentHash: sourceContentHash(r.raw),
      dependsOn: ['habits:${winner.habitId}'],
      values: {
        'habitId': winner.habitId,
        'date': winner.date.toString(),
        ...values(r, winner.date),
      },
    ));
  }
  return rows;
}

String? _blankToNull(String? s) => (s == null || s.trim().isEmpty) ? null : s;
