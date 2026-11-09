/// The award pipeline (P7-T18): domain events in, award rows, badges and cards
/// out, using tf_domain's `AwardEngine` and `settle`.
///
/// **How it is fed.** [RpgAwarder] is a `TaskWriteListener` (give it to
/// `TaskRepository(listener:)`), so a local task completion or re-open reaches
/// it inside the writing transaction; the other sources (a habit, a focus
/// session, a sprint, a program check-in, the daily login) have explicit
/// methods the owning repository or the app calls. Nothing that arrives by sync
/// reaches it (sync applies rows without a repository), so **a synced-in
/// completion never celebrates** and an award is never written twice: its id is
/// a function of source, kind and ordinal, and the engine only writes when the
/// key is not already in force.
///
/// **Celebrations** come out of [outcomes] only for the awards written by a
/// call here, i.e. locally originated events. The app queues them
/// (`CelebrationQueue`); this class never shows anything.
///
/// **Badge facts.** `BadgeFacts` carries 40 counts; [readBadgeFacts] measures
/// the ones that are cheap and exact from the database and the ledger (tasks
/// completed, tasks in a day, active days, notes, habits, goals, projects,
/// sprints, focus sessions and minutes, tags, reading items, mood and sleep
/// days, automations, high-priority completions, shields used). The rest read
/// zero until the app supplies them through [extraFacts]; a badge that depends
/// on one simply does not unlock yet. They are listed in
/// `docs/handoff/P7-data-progress.md`.
library;

import 'dart:async';

import 'package:drift/drift.dart' show Variable;
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'listener_guard.dart';
import 'rpg_award_repository.dart';
import 'write_events.dart';

/// What one pipeline call wrote.
final class AwardOutcome {
  const AwardOutcome({
    required this.records,
    required this.newBadges,
    required this.newCards,
    required this.levelBefore,
    required this.levelAfter,
  });

  final List<AwardRecord> records;
  final List<String> newBadges;
  final List<String> newCards;
  final int levelBefore;
  final int levelAfter;

  bool get isEmpty => records.isEmpty;

  /// Nothing was written (also what a failed award returns).
  static const AwardOutcome none = AwardOutcome(
    records: [],
    newBadges: [],
    newCards: [],
    levelBefore: 1,
    levelAfter: 1,
  );

  bool get leveledUp => levelAfter > levelBefore;
}

/// Turns local events into awards.
final class RpgAwarder implements TaskWriteListener, ProgressListener {
  RpgAwarder(
    this._db,
    this._awards, {
    DateTime Function()? now,
    this.extraFacts,
    ListenerGuard? guard,
  })  : _now = now ?? DateTime.now,
        _guard = guard ?? ListenerGuard(_db);

  /// Every call is guarded: a failing award is recorded and returns an empty
  /// outcome, and the write that raised it stands (`listener_guard.dart`).
  final ListenerGuard _guard;

  final TaskFlowDatabase _db;
  final RpgAwardRepository _awards;
  final DateTime Function() _now;

  /// Counts only the app can measure (see the library comment), merged over
  /// what [readBadgeFacts] measures.
  final Future<BadgeFacts> Function(BadgeFacts measured)? extraFacts;

  final StreamController<AwardOutcome> _outcomes =
      StreamController<AwardOutcome>.broadcast();

  /// An outcome for every call that wrote at least one record, in order.
  Stream<AwardOutcome> get outcomes => _outcomes.stream;

  Future<void> dispose() => _outcomes.close();

  LocalDate _day(DateTime at) => LocalDate(at.year, at.month, at.day);

  // ── task events (TaskWriteListener) ─────────────────────────────────────

  @override
  Future<void> onTaskCreated(TaskRow task) async {
    if (task.status == TaskStatus.completed) await taskCompleted(task);
  }

  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) async {
    final was = before.status == TaskStatus.completed;
    final is_ = after.status == TaskStatus.completed;
    if (!was && is_) {
      await taskCompleted(after);
    } else if (was && !is_) {
      await taskUncompleted(after);
    }
  }

  @override
  Future<void> onTaskDeleted(TaskRow task) async {
    // A deleted task keeps its award: the work was done.
  }

  @override
  Future<void> onTaskRestored(TaskRow task) async {}

  /// A task was completed (now). 10 XP, 15 when done on or before its due
  /// date, 4 stat XP to the stat of its category, plus any combo milestone;
  /// then badges and cards settle.
  Future<AwardOutcome> taskCompleted(TaskRow task) => _run((ledger, on, at) {
        final completedAt = task.completedAt == null
            ? at
            : DateTime.fromMillisecondsSinceEpoch(task.completedAt!);
        final day = _day(completedAt);
        final due = task.dueDate;
        return AwardEngine.taskCompleted(
          ledger,
          taskId: task.id,
          on: day,
          at: completedAt,
          category: task.category,
          onTime: due != null && !day.isAfter(due),
        );
      });

  /// A completed task was re-opened: its award is revoked (and any combo
  /// milestone the day no longer reaches).
  Future<AwardOutcome> taskUncompleted(TaskRow task) =>
      _run((ledger, on, at) => AwardEngine.taskUncompleted(
            ledger,
            taskId: task.id,
            on: on,
            at: at,
          ));

  // ── other sources ───────────────────────────────────────────────────────

  Future<AwardOutcome> habitCompleted(String habitId, LocalDate habitDate) =>
      _run((ledger, on, at) => AwardEngine.habitCompleted(
            ledger,
            habitId: habitId,
            habitDate: habitDate,
            on: on,
            at: at,
          ));

  Future<AwardOutcome> habitUncompleted(String habitId, LocalDate habitDate) =>
      _run((ledger, on, at) => AwardEngine.habitUncompleted(
            ledger,
            habitId: habitId,
            habitDate: habitDate,
            on: on,
            at: at,
          ));

  /// A focus session of [workMinutes] was logged ([sessionId] is its row id).
  /// The one-hour bonus counts the whole day's focus time, read from the
  /// stored sessions.
  Future<AwardOutcome> focusSessionLogged(
    String sessionId,
    int workMinutes,
  ) async {
    final dayMinutes = await _guard.attempt(
      'RpgAwarder focus minutes',
      () => _focusMinutesOnDayOf(sessionId),
    );
    return _run((ledger, on, at) => AwardEngine.focusSessionLogged(
          ledger,
          sessionId: sessionId,
          workMinutes: workMinutes,
          on: on,
          at: at,
          focusMinutesOnDay: dayMinutes,
        ));
  }

  Future<int?> _focusMinutesOnDayOf(String sessionId) async {
    final row = await _db.customSelect(
      'SELECT COALESCE(SUM(actual_seconds), 0) / 60 AS mins '
      'FROM focus_sessions WHERE deleted_at IS NULL AND completed = 1 '
      "AND kind = 'work' AND local_date = "
      '(SELECT local_date FROM focus_sessions WHERE id = ?)',
      variables: [Variable<String>(sessionId)],
      readsFrom: {_db.focusSessions},
    ).getSingleOrNull();
    return row?.read<int>('mins');
  }

  /// A key result moved to a new step (20 XP per distinct step).
  Future<AwardOutcome> goalKeyResultProgressed(
    String keyResultId,
    String progressStepId,
  ) =>
      _run((ledger, on, at) => AwardEngine.goalKrProgressed(
            ledger,
            keyResultId: keyResultId,
            progressStepId: progressStepId,
            on: on,
            at: at,
          ));

  // ── ProgressListener (habits, focus, goals) ─────────────────────────────

  @override
  Future<void> onHabitCompleted(String habitId, LocalDate date) =>
      habitCompleted(habitId, date);

  @override
  Future<void> onHabitUncompleted(String habitId, LocalDate date) =>
      habitUncompleted(habitId, date);

  @override
  Future<void> onFocusLogged(String sessionId, int workMinutes) =>
      focusSessionLogged(sessionId, workMinutes);

  @override
  Future<void> onFocusRemoved(String sessionId) =>
      focusSessionRemoved(sessionId);

  @override
  Future<void> onKeyResultProgressed(String keyResultId, String stepId) =>
      goalKeyResultProgressed(keyResultId, stepId);

  Future<AwardOutcome> focusSessionRemoved(String sessionId) =>
      _run((ledger, on, at) => AwardEngine.focusSessionRemoved(
            ledger,
            sessionId: sessionId,
            on: on,
            at: at,
          ));

  /// A sprint was completed (80 XP once per sprint).
  Future<AwardOutcome> sprintCompleted(SprintRow sprint) =>
      _run((ledger, on, at) => AwardEngine.sprintCompleted(
            ledger,
            sprintId: sprint.id,
            on: on,
            at: at,
          ));

  /// A day of a 66-day program was checked in.
  Future<AwardOutcome> programCheckedIn(String programId, int day) =>
      _run((ledger, on, at) => AwardEngine.programCheckedIn(
            ledger,
            programId: programId,
            day: day,
            on: on,
            at: at,
          ));

  /// The daily login reward (once per local day).
  Future<AwardOutcome> dailyLogin() =>
      _run((ledger, on, at) => AwardEngine.dailyLogin(ledger, on: on, at: at));

  /// A weekly challenge was completed ([weekId] names the week).
  Future<AwardOutcome> weeklyChallengeCompleted(String weekId) =>
      _run((ledger, on, at) => AwardEngine.weeklyChallengeCompleted(
            ledger,
            weekId: weekId,
            on: on,
            at: at,
          ));

  /// Hard mode was switched [enabled]. The switch is an event, not a flag.
  Future<AwardOutcome> setHardMode({required bool enabled}) =>
      _run((ledger, on, at) => HardModeRecords.toggled(
            ledger,
            enabled: enabled,
            on: on,
            at: at,
          ));

  /// Judges the days hard mode has not judged yet (every day before today
  /// while it is on) and writes the lives lost and the penalties, once each
  /// (their keys are the day). Safe to run on every start.
  Future<AwardOutcome> sweepHardMode() => _run((ledger, on, at) {
        final state = RpgAwardRepository.hardModeOf(ledger, on);
        // A completion that reached a judged day after the sweep (sync, a
        // late edit) makes that day clean: take its deductions back first.
        final stale = HardModeRecords.revokeStale(ledger, state, at: at);
        return [
          ...stale,
          ...HardModeRecords.forDays(ledger.plus(stale), state, at: at),
        ];
      }, settleAfter: false);

  // ── the pipeline ────────────────────────────────────────────────────────

  /// Runs [produce] against the current ledger, writes what it returns and
  /// settles badges and cards, all in one transaction.
  Future<AwardOutcome> _run(
    List<AwardRecord> Function(AwardLedger ledger, LocalDate on, DateTime at)
        produce, {
    bool settleAfter = true,
  }) async {
    final at = _now();
    final on = _day(at);
    final outcome = await _guard.attempt('RpgAwarder', () async {
      var ledger = await _awards.ledger();
      final levelBefore = ledger.level;
      final fresh = produce(ledger, on, at);
      final written = <AwardRecord>[...await _awards.append(fresh)];
      var newBadges = const <String>[];
      var newCards = const <String>[];
      if (settleAfter && written.isNotEmpty) {
        ledger = ledger.plus(written);
        final owned = await _awards.ownedBadges();
        final ownedCards = await _awards.ownedCards();
        final result = settle(
          ledger: ledger,
          facts: await readBadgeFacts(ledger),
          ownedBadges: owned,
          ownedCards: ownedCards,
          on: on,
          at: at,
          seasonsCompleted: _seasonsCompleted(ledger, on),
          programDays: await _programDays(),
        );
        written.addAll(await _awards.append(result.records));
        for (final b in result.newBadges) {
          await _awards.recordBadge(b, on: on, at: at);
        }
        for (final c in result.newCards) {
          await _awards.recordCard(c, on: on, at: at);
        }
        newBadges = result.newBadges;
        newCards = result.newCards;
        ledger = result.ledger;
      } else {
        ledger = ledger.plus(written);
      }
      return AwardOutcome(
        records: List.unmodifiable(written),
        newBadges: newBadges,
        newCards: newCards,
        levelBefore: levelBefore,
        levelAfter: ledger.level,
      );
    });
    if (outcome == null) return AwardOutcome.none;
    if (!outcome.isEmpty && !_outcomes.isClosed) _outcomes.add(outcome);
    return outcome;
  }

  int _seasonsCompleted(AwardLedger ledger, LocalDate today) {
    final anchor = SeasonCalendar.anchorFor(ledger);
    if (anchor == null) return 0;
    return SeasonEngine.completedCount(SeasonCalendar(anchor), today: today);
  }

  Future<int> _programDays() async {
    final row = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM rpg_program_days d '
      'JOIN rpg_programs p ON p.id = d.program_id AND p.deleted_at IS NULL '
      'AND p.archived_at IS NULL WHERE d.deleted_at IS NULL',
      readsFrom: {_db.rpgProgramDays, _db.rpgPrograms},
    ).getSingle();
    return row.read<int>('n');
  }

  /// Measures the badge facts the database and the ledger can answer exactly.
  Future<BadgeFacts> readBadgeFacts(AwardLedger ledger) async {
    Future<int> count(String sql) async =>
        (await _db.customSelect(sql).getSingle()).read<int>('n');

    final perDay = <LocalDate, int>{};
    for (final r in ledger.effectiveOf(AwardKind.taskComplete)) {
      perDay[r.occurredOn] = (perDay[r.occurredOn] ?? 0) + 1;
    }
    final activeDays = RpgAwardRepository.activeDatesOf(ledger).length;
    final tasksCompleted = ledger.countEffective(AwardKind.taskComplete);
    final focus = await _db.customSelect(
      'SELECT COUNT(*) AS n, COALESCE(SUM(actual_seconds), 0) / 60 AS mins, '
      'COALESCE(MAX(actual_seconds), 0) / 60 AS longest FROM focus_sessions '
      "WHERE deleted_at IS NULL AND kind = 'work' AND completed = 1",
      readsFrom: {_db.focusSessions},
    ).getSingle();
    final measured = BadgeFacts(
      tasksCompleted: tasksCompleted,
      maxTasksInDay: perDay.values.fold(0, (a, b) => a > b ? a : b),
      activeDays: activeDays,
      notesCreated: await count(
          'SELECT COUNT(*) AS n FROM notes WHERE deleted_at IS NULL'),
      habitsCreated: await count(
          'SELECT COUNT(*) AS n FROM habits WHERE deleted_at IS NULL'),
      goalsCreated: await count(
          'SELECT COUNT(*) AS n FROM goals WHERE deleted_at IS NULL'),
      projectsCreated: await count(
          'SELECT COUNT(*) AS n FROM projects WHERE deleted_at IS NULL'),
      sprintsCreated: await count(
          'SELECT COUNT(*) AS n FROM sprints WHERE deleted_at IS NULL'),
      sprintsCompleted: ledger.countEffective(AwardKind.sprintComplete),
      focusSessions: focus.read<int>('n'),
      totalFocusMinutes: focus.read<int>('mins'),
      longestFocusSessionMinutes: focus.read<int>('longest'),
      distinctTagsUsed:
          await count('SELECT COUNT(DISTINCT tag_id) AS n FROM task_tags '
              'WHERE deleted_at IS NULL'),
      readingItems: await count(
          'SELECT COUNT(*) AS n FROM reading_items WHERE deleted_at IS NULL'),
      moodDays: await count(
          'SELECT COUNT(*) AS n FROM mood_logs WHERE deleted_at IS NULL'),
      sleepDays: await count(
          'SELECT COUNT(*) AS n FROM sleep_logs WHERE deleted_at IS NULL'),
      automationsCreated: await count(
          'SELECT COUNT(*) AS n FROM automation_rules WHERE deleted_at IS NULL'),
      weeklyChallengesCompleted:
          ledger.countEffective(AwardKind.weeklyChallenge),
      shieldsUsed: ledger.countEffective(AwardKind.shieldUsed),
      veryHighTasksCompleted: await count(
          "SELECT COUNT(*) AS n FROM tasks WHERE deleted_at IS NULL "
          "AND status = 'completed' AND priority = 'very_high'"),
    );
    final extra = extraFacts;
    if (extra == null) return measured;
    try {
      return await extra(measured);
    } on Object catch (e, st) {
      // The award goes through on the cheap counts; the badges that need the
      // rest simply wait for the next call.
      _guard.note('RpgAwarder badge facts', e, st);
      return measured;
    }
  }
}
