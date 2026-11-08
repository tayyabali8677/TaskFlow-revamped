/// The XP awarding rules: events in, new award records out.
///
/// Every function is pure. The clock is an argument (`on` is the user's local
/// day, `at` the instant), the ledger is an argument, and the result is the
/// list of **new** records to append. Calling a rule twice with the ledger
/// updated in between returns nothing the second time (idempotent), and two
/// devices that apply the same rule to the same starting ledger produce
/// records with the same ids.
library;

import '../value_objects/local_date.dart';
import 'award_ledger.dart';
import 'award_record.dart';
import 'xp_rules.dart';

/// Pure rules that turn domain events into award records.
abstract final class AwardEngine {
  // -- generic ----------------------------------------------------------------

  /// Grants the award at ([kind], [sourceKind], [sourceId]) unless it is
  /// already in force. The ordinal is the number of grants so far, so the
  /// grant after a revoke is a new record, not a duplicate.
  static List<AwardRecord> grant(
    AwardLedger ledger, {
    required AwardKind kind,
    required String sourceKind,
    required String sourceId,
    required LocalDate on,
    required DateTime at,
    int? xp,
    RpgStat? stat,
    int statXp = 0,
  }) {
    final key = awardKey(kind, sourceKind, sourceId);
    if (ledger.isEffective(key)) return const [];
    return [
      AwardRecord(
        kind: kind,
        sourceKind: sourceKind,
        sourceId: sourceId,
        occurredOn: on,
        occurredAtMs: at.millisecondsSinceEpoch,
        ordinal: ledger.grantCount(key),
        xp: xp,
        stat: stat,
        statXp: statXp,
      ),
    ];
  }

  /// Takes the award at the key back, if it is in force. The reversal is a new
  /// record, never a delete.
  static List<AwardRecord> revoke(
    AwardLedger ledger, {
    required AwardKind kind,
    required String sourceKind,
    required String sourceId,
    required LocalDate on,
    required DateTime at,
  }) {
    final key = awardKey(kind, sourceKind, sourceId);
    final current = ledger.effectiveFor(key);
    if (current == null) return const [];
    return [
      AwardRecord(
        kind: kind,
        sourceKind: sourceKind,
        sourceId: sourceId,
        occurredOn: on,
        occurredAtMs: at.millisecondsSinceEpoch,
        direction: AwardDirection.revoke,
        ordinal: ledger.revokeCount(key),
        xp: current.xp,
        stat: current.stat,
        statXp: current.statXp,
      ),
    ];
  }

  // -- tasks and combo --------------------------------------------------------

  /// A task was completed.
  ///
  /// Worth 10 XP, or 15 when [onTime] (the same award, not a bonus on top), and
  /// 4 stat XP to the stat of [category]. Also returns any combo milestone this
  /// completion reaches (5 and 10 completions in one local day).
  static List<AwardRecord> taskCompleted(
    AwardLedger ledger, {
    required String taskId,
    required LocalDate on,
    required DateTime at,
    String? category,
    bool onTime = false,
  }) {
    final created = grant(
      ledger,
      kind: AwardKind.taskComplete,
      sourceKind: 'task',
      sourceId: taskId,
      on: on,
      at: at,
      xp: onTime ? XpTable.taskCompleteOnTime : XpTable.taskComplete,
      stat: statForCategory(category),
      statXp: taskStatXp,
    );
    if (created.isEmpty) return const [];
    return [...created, ..._syncCombo(ledger.plus(created), on, at)];
  }

  /// A completed task was re-opened. Revokes its award and any combo milestone
  /// the day no longer reaches.
  static List<AwardRecord> taskUncompleted(
    AwardLedger ledger, {
    required String taskId,
    required LocalDate on,
    required DateTime at,
  }) {
    final key = awardKey(AwardKind.taskComplete, 'task', taskId);
    final current = ledger.effectiveFor(key);
    if (current == null) return const [];
    final revoked = revoke(
      ledger,
      kind: AwardKind.taskComplete,
      sourceKind: 'task',
      sourceId: taskId,
      on: on,
      at: at,
    );
    return [
      ...revoked,
      ..._syncCombo(ledger.plus(revoked), current.occurredOn, at),
    ];
  }

  /// The combo count of [day]: in-force task completions that day. A combo is
  /// derived, not a stored counter, and "resets" at the start of each local
  /// day, as the old counter did.
  static int comboCount(AwardLedger ledger, LocalDate day) =>
      ledger.countEffective(AwardKind.taskComplete, on: day);

  static List<AwardRecord> _syncCombo(
    AwardLedger ledger,
    LocalDate day,
    DateTime at,
  ) {
    final count = comboCount(ledger, day);
    final out = <AwardRecord>[];
    for (final (milestone, kind) in [
      (5, AwardKind.combo5),
      (10, AwardKind.combo10),
    ]) {
      final sourceId = '$day:$milestone';
      if (count >= milestone) {
        out.addAll(
          grant(
            ledger,
            kind: kind,
            sourceKind: 'combo',
            sourceId: sourceId,
            on: day,
            at: at,
          ),
        );
      } else {
        out.addAll(
          revoke(
            ledger,
            kind: kind,
            sourceKind: 'combo',
            sourceId: sourceId,
            on: day,
            at: at,
          ),
        );
      }
    }
    return out;
  }

  // -- habits, routine, focus -------------------------------------------------

  /// A habit was completed on [habitDate]. 5 XP and 3 discipline.
  ///
  /// The source is the habit and the habit date together, matching the
  /// natural key of a habit completion, so ticking the same habit on the same
  /// day twice is one award.
  static List<AwardRecord> habitCompleted(
    AwardLedger ledger, {
    required String habitId,
    required LocalDate habitDate,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.habitComplete,
        sourceKind: 'habit',
        sourceId: '$habitId:$habitDate',
        on: on,
        at: at,
        stat: RpgStat.discipline,
        statXp: habitStatXp,
      );

  /// A habit completion was removed.
  static List<AwardRecord> habitUncompleted(
    AwardLedger ledger, {
    required String habitId,
    required LocalDate habitDate,
    required LocalDate on,
    required DateTime at,
  }) =>
      revoke(
        ledger,
        kind: AwardKind.habitComplete,
        sourceKind: 'habit',
        sourceId: '$habitId:$habitDate',
        on: on,
        at: at,
      );

  /// A routine step was done. 8 XP.
  static List<AwardRecord> routineStepDone(
    AwardLedger ledger, {
    required String stepId,
    required LocalDate stepDate,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.routineStep,
        sourceKind: 'routine',
        sourceId: '$stepId:$stepDate',
        on: on,
        at: at,
      );

  /// A focus session finished: 5 XP and `max(2, round(mins / 5))` focus stat XP.
  ///
  /// [focusMinutesOnDay] is the day's focus total counting this session. When
  /// it reaches 60 the one-hour bonus (20 XP) is granted for that day.
  static List<AwardRecord> focusSessionLogged(
    AwardLedger ledger, {
    required String sessionId,
    required int workMinutes,
    required LocalDate on,
    required DateTime at,
    int? focusMinutesOnDay,
  }) {
    final session = grant(
      ledger,
      kind: AwardKind.focusSession,
      sourceKind: 'focus',
      sourceId: sessionId,
      on: on,
      at: at,
      stat: RpgStat.focus,
      statXp: focusStatXp(workMinutes),
    );
    if (session.isEmpty) return const [];
    final bonus = (focusMinutesOnDay ?? workMinutes) >= 60
        ? grant(
            ledger.plus(session),
            kind: AwardKind.focus1h,
            sourceKind: 'focus_day',
            sourceId: on.toString(),
            on: on,
            at: at,
          )
        : const <AwardRecord>[];
    return [...session, ...bonus];
  }

  /// A focus session was deleted.
  static List<AwardRecord> focusSessionRemoved(
    AwardLedger ledger, {
    required String sessionId,
    required LocalDate on,
    required DateTime at,
  }) =>
      revoke(
        ledger,
        kind: AwardKind.focusSession,
        sourceKind: 'focus',
        sourceId: sessionId,
        on: on,
        at: at,
      );

  // -- once-a-day, once-a-week and milestones ---------------------------------

  /// The daily login reward, once per local day. 5 XP.
  static List<AwardRecord> dailyLogin(
    AwardLedger ledger, {
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.dailyLogin,
        sourceKind: 'login',
        sourceId: on.toString(),
        on: on,
        at: at,
      );

  /// One more day of a streak. 10 XP.
  static List<AwardRecord> streakDayContinued(
    AwardLedger ledger, {
    required String streakSourceId,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.streakDay,
        sourceKind: 'streak',
        sourceId: '$streakSourceId:$on',
        on: on,
        at: at,
      );

  /// Streak milestones reached at [streakLength]: 7, 30 and 100 days (50, 200
  /// and 500 XP). Every milestone at or below the length is returned if not
  /// already awarded for this streak source.
  static List<AwardRecord> streakMilestones(
    AwardLedger ledger, {
    required String streakSourceId,
    required int streakLength,
    required LocalDate on,
    required DateTime at,
  }) {
    final out = <AwardRecord>[];
    for (final (days, kind) in [
      (7, AwardKind.streak7),
      (30, AwardKind.streak30),
      (100, AwardKind.streak100),
    ]) {
      if (streakLength < days) continue;
      out.addAll(
        grant(
          ledger,
          kind: kind,
          sourceKind: 'streak_milestone',
          sourceId: streakSourceId,
          on: on,
          at: at,
        ),
      );
    }
    return out;
  }

  /// A sprint was completed. 80 XP.
  static List<AwardRecord> sprintCompleted(
    AwardLedger ledger, {
    required String sprintId,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.sprintComplete,
        sourceKind: 'sprint',
        sourceId: sprintId,
        on: on,
        at: at,
      );

  /// A key result moved forward. 20 XP per distinct progress step.
  static List<AwardRecord> goalKrProgressed(
    AwardLedger ledger, {
    required String keyResultId,
    required String progressStepId,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.goalKrProgress,
        sourceKind: 'key_result',
        sourceId: '$keyResultId:$progressStepId',
        on: on,
        at: at,
      );

  /// A weekly challenge was completed. 100 XP, once per ISO week.
  static List<AwardRecord> weeklyChallengeCompleted(
    AwardLedger ledger, {
    required String weekId,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.weeklyChallenge,
        sourceKind: 'week',
        sourceId: weekId,
        on: on,
        at: at,
      );

  /// A day of the 66-day program was checked in. 20 XP and 5 discipline.
  static List<AwardRecord> programCheckedIn(
    AwardLedger ledger, {
    required String programId,
    required int day,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.programCheckIn,
        sourceKind: 'program_day',
        sourceId: '$programId:$day',
        on: on,
        at: at,
        stat: RpgStat.discipline,
        statXp: programStatXp,
      );

  /// A badge was earned. 10 XP, once per badge for ever.
  static List<AwardRecord> badgeEarned(
    AwardLedger ledger, {
    required String badgeKey,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.badgeEarned,
        sourceKind: 'badge',
        sourceId: badgeKey,
        on: on,
        at: at,
      );

  /// A card was unlocked. 15 XP, once per card for ever.
  static List<AwardRecord> cardEarned(
    AwardLedger ledger, {
    required String cardKey,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.cardEarned,
        sourceKind: 'card',
        sourceId: cardKey,
        on: on,
        at: at,
      );

  // -- streak shields ---------------------------------------------------------

  /// A streak shield was gained. [sourceId] says why (one shield per reason).
  static List<AwardRecord> shieldGranted(
    AwardLedger ledger, {
    required String sourceId,
    required LocalDate on,
    required DateTime at,
  }) =>
      grant(
        ledger,
        kind: AwardKind.shieldGranted,
        sourceKind: 'shield',
        sourceId: sourceId,
        on: on,
        at: at,
      );

  /// Spends one shield for [sourceId] (what it protected, for example a habit
  /// and date). Returns nothing when no shield is left or it was already spent
  /// there.
  static List<AwardRecord> shieldUsed(
    AwardLedger ledger, {
    required String sourceId,
    required LocalDate on,
    required DateTime at,
  }) {
    if (ledger.shields <= 0) return const [];
    return grant(
      ledger,
      kind: AwardKind.shieldUsed,
      sourceKind: 'shield',
      sourceId: sourceId,
      on: on,
      at: at,
    );
  }
}
