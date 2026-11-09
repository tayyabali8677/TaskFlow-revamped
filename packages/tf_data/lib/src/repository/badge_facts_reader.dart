/// The badge facts the cheap counts in `RpgAwarder.readBadgeFacts` do not
/// cover, measured from the stored data (P7 wiring). Give `measure` to
/// `RpgAwarder(extraFacts:)`.
///
/// Measured here: goals achieved, habit challenges completed, the longest run
/// of active days, the longest break a person came back from, the best focus
/// day, completions after 22:00 and before 07:00 (local time), weekends with a
/// completion, perfect weeks and projects fully done, and the best combo.
///
/// **Not measured, left at zero on purpose** (nothing stores what they need,
/// so a badge that depends on one does not unlock): inbox-zero days, the best
/// daily-goal percent, time-blocking days, templates used, sections created
/// (this version has no sections), monthly champion months, and the two
/// perfect-habit-day counts (they need each habit's schedule per past day).
/// Every figure is derived on each call and never stored.
library;

import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'rpg_award_repository.dart';

final class BadgeFactsReader {
  BadgeFactsReader(this._db, this._awards, {LocalDate Function()? today})
      : _today = today ?? _systemToday;

  final TaskFlowDatabase _db;
  final RpgAwardRepository _awards;
  final LocalDate Function() _today;

  static LocalDate _systemToday() {
    final n = DateTime.now();
    return LocalDate(n.year, n.month, n.day);
  }

  /// [measured] with the counts above filled in.
  Future<BadgeFacts> measure(BadgeFacts measured) async {
    final ledger = await _awards.ledger();
    final active = RpgAwardRepository.activeDatesOf(ledger);
    final completions = await _completionTimes();
    final dayCounts = <LocalDate, int>{};
    for (final r in ledger.effectiveOf(AwardKind.taskComplete)) {
      dayCounts[r.occurredOn] = (dayCounts[r.occurredOn] ?? 0) + 1;
    }
    var night = 0;
    var early = 0;
    final weekendWeeks = <LocalDate>{};
    for (final at in completions) {
      if (at.hour >= 22) night++;
      if (at.hour < 7) early++;
      final day = LocalDate(at.year, at.month, at.day);
      if (day.weekday >= 6) weekendWeeks.add(startOfWeek(day));
    }
    return measured.copyWith(
      goalsCompleted: await _count(
        "SELECT COUNT(*) AS n FROM goals WHERE deleted_at IS NULL "
        "AND status = 'achieved'",
      ),
      habitChallengesCompleted: await _count(
        "SELECT COUNT(*) AS n FROM habit_challenges WHERE deleted_at IS NULL "
        "AND status = 'completed'",
      ),
      longestStreak: longestRun(active),
      longestBreakResumedDays: _longestBreak(active),
      bestFocusDayMinutes: await _bestFocusDay(),
      nightCompletions: night,
      earlyCompletions: early,
      weekendsWithCompletion: weekendWeeks.length,
      perfectWeeks: await _perfectWeeks(),
      projectsFullyDone: await _count(
        'SELECT COUNT(*) AS n FROM projects p WHERE p.deleted_at IS NULL '
        'AND EXISTS (SELECT 1 FROM tasks t WHERE t.project_id = p.id '
        'AND t.deleted_at IS NULL) '
        'AND NOT EXISTS (SELECT 1 FROM tasks t WHERE t.project_id = p.id '
        "AND t.deleted_at IS NULL AND t.status != 'completed')",
      ),
      bestCombo: dayCounts.values.fold<int>(0, (a, b) => a > b ? a : b),
    );
  }

  Future<int> _count(String sql) async =>
      (await _db.customSelect(sql).getSingle()).read<int>('n');

  Future<List<DateTime>> _completionTimes() async {
    final rows = await _db.customSelect(
      'SELECT completed_at FROM tasks WHERE deleted_at IS NULL '
      "AND status = 'completed' AND completed_at IS NOT NULL",
      readsFrom: {_db.tasks},
    ).get();
    return [
      for (final r in rows)
        DateTime.fromMillisecondsSinceEpoch(r.read<int>('completed_at')),
    ];
  }

  /// The most days a person was away (no activity) before coming back.
  static int _longestBreak(Set<LocalDate> active) {
    if (active.length < 2) return 0;
    final sorted = active.toList()..sort();
    var best = 0;
    for (var i = 1; i < sorted.length; i++) {
      final away = sorted[i - 1].daysUntil(sorted[i]) - 1;
      if (away > best) best = away;
    }
    return best;
  }

  Future<int> _bestFocusDay() async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(m), 0) AS n FROM ('
      'SELECT SUM(actual_seconds) / 60 AS m FROM focus_sessions '
      "WHERE deleted_at IS NULL AND kind = 'work' AND completed = 1 "
      'GROUP BY local_date)',
      readsFrom: {_db.focusSessions},
    ).getSingle();
    return row.read<int>('n');
  }

  /// Weeks (Monday to Sunday, already over) with at least one task due in
  /// them where every task due in them is completed.
  Future<int> _perfectWeeks() async {
    final rows = await _db.customSelect(
      'SELECT due_date, status FROM tasks WHERE deleted_at IS NULL '
      'AND is_archived = 0 AND due_date IS NOT NULL',
      readsFrom: {_db.tasks},
    ).get();
    final thisWeek = startOfWeek(_today());
    final due = <LocalDate, int>{};
    final open = <LocalDate, int>{};
    for (final r in rows) {
      final day = LocalDate.tryParse(r.read<String>('due_date'));
      if (day == null) continue;
      final week = startOfWeek(day);
      if (!week.isBefore(thisWeek)) continue;
      due[week] = (due[week] ?? 0) + 1;
      if (r.read<String>('status') != 'completed') {
        open[week] = (open[week] ?? 0) + 1;
      }
    }
    return due.keys.where((w) => (open[w] ?? 0) == 0).length;
  }
}
