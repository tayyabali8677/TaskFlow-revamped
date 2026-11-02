/// What the habits screens show, derived from rows (S-36, S-37).
///
/// Nothing here is stored: streaks, rates, "at risk" and challenge progress
/// are computed from a habit's schedule, completions and skips by the
/// `tf_domain` statistics (04-SYNC-READINESS class 3). This file only gathers
/// the inputs and keeps the results together so a row builds from one object.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// Window of the completion rate on a row, in days.
const int habitRateDays = 30;

/// Earliest day history is read from. A completion logged before a habit's
/// start date is real, so the read does not start at the start date.
final LocalDate _historyFloor = LocalDate(2000, 1, 1);

/// One habit with everything a row or the detail screen needs.
final class HabitRowModel {
  HabitRowModel._({
    required this.habit,
    required this.history,
    required this.streak,
    required this.today,
    required this.rate,
    required this.challenges,
    required this.activeChallenge,
    required this.challengeProgress,
  });

  /// Derives every figure from [completions] and [skips] as seen on [today].
  factory HabitRowModel.build({
    required HabitRow habit,
    required Set<LocalDate> completions,
    required Set<LocalDate> skips,
    required List<HabitChallengeRow> challenges,
    required LocalDate today,
  }) {
    final history = HabitHistory(
      schedule: HabitRepository.scheduleOf(habit),
      completions: completions,
      skips: skips,
      startedOn: habit.startDate,
    );
    final streak = StreakCalculator(
      schedule: history.schedule,
      completions: completions,
      skips: skips,
      startedOn: habit.startDate,
    ).calculate(today: today, availableShields: habit.shieldsAvailable);

    HabitChallengeRow? active;
    ChallengeProgress? progress;
    for (final c in challenges) {
      if (c.status != 'active') continue;
      final p = ChallengeProgress.of(
        history,
        HabitChallenge(
          startDate: c.startDate,
          endDate: c.endDate,
          targetDays: c.targetDays,
        ),
        today,
      );
      if (p.status != ChallengeStatus.active) continue;
      if (active == null || c.startDate > active.startDate) {
        active = c;
        progress = p;
      }
    }
    return HabitRowModel._(
      habit: habit,
      history: history,
      streak: streak,
      today: today,
      rate: history.periodStats(
        today.addDays(1 - habitRateDays),
        today,
        today,
      ),
      challenges: challenges,
      activeChallenge: active,
      challengeProgress: progress,
    );
  }

  final HabitRow habit;
  final HabitHistory history;
  final StreakResult streak;
  final LocalDate today;

  /// The last [habitRateDays] days.
  final PeriodStats rate;

  /// Every live challenge, newest start first.
  final List<HabitChallengeRow> challenges;

  /// The running challenge, or null: abandoned, finished and failed ones are
  /// history, not active.
  final HabitChallengeRow? activeChallenge;
  final ChallengeProgress? challengeProgress;

  HabitDayState stateOn(LocalDate date) => history.stateOn(date, today);

  bool get scheduledToday => history.schedule.isScheduledOn(today);
  bool get doneToday => history.completions.contains(today);
  bool get skippedToday =>
      !doneToday && scheduledToday && history.skips.contains(today);

  /// Due today: scheduled, not done and not skipped.
  bool get dueToday => stateOn(today) == HabitDayState.future;

  /// Due today, not done, with a streak that would be lost.
  bool get atRisk => streak.isAtRisk && !skippedToday;

  /// The last [days] days ending today, oldest first.
  List<HabitDayCell> strip(int days) => history.weekStrip(today, days: days);
}

/// The S-36 screen's data: active habits with their figures, and the archived
/// ones.
final class HabitBoard {
  const HabitBoard({
    required this.today,
    required this.active,
    required this.archived,
  });

  /// Reads every habit and its history through [repo].
  static Future<HabitBoard> load(HabitRepository repo, LocalDate today) async {
    final habits = await repo.list(includeArchived: true);
    final active = <HabitRowModel>[];
    final archived = <HabitRow>[];
    for (final h in habits) {
      if (h.archived) {
        archived.add(h);
        continue;
      }
      final done = await repo.completionsBetween(h.id, _historyFloor, today);
      final skipped = await repo.skipsBetween(h.id, _historyFloor, today);
      active.add(
        HabitRowModel.build(
          habit: h,
          completions: {for (final c in done) c.date},
          skips: {for (final s in skipped) s.date},
          challenges: await repo.challengesOf(h.id),
          today: today,
        ),
      );
    }
    return HabitBoard(today: today, active: active, archived: archived);
  }

  final LocalDate today;
  final List<HabitRowModel> active;
  final List<HabitRow> archived;

  /// No habit at all, archived or not.
  bool get isEmpty => active.isEmpty && archived.isEmpty;

  /// Habits due today (done ones included, skipped ones not).
  int get dueToday => active.where((m) => m.doneToday || m.dueToday).length;

  int get doneToday => active.where((m) => m.doneToday).length;

  /// Habits whose current streak is above zero.
  int get activeStreaks => active.where((m) => m.streak.current > 0).length;
}
