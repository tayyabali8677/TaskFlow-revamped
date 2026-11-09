/// Hard mode: lives, the clean-day streak and the XP penalty.
///
/// The old app stored `hardModeEnabled`, `hardModeLives`, `hardModeStreak` and
/// `lastCheckDate` on the profile and mutated them in a "sweep" that ran when
/// the app opened. Here the state is **derived**: it is a function of the
/// on/off switch events and the days the user was active, so it cannot drift
/// and two devices agree.
///
/// ### The rules (unchanged from the old sweep)
///
/// - Switching on gives 3 lives. The day it is switched on is not judged.
/// - Each later day before today, up to the day it is switched off, is judged.
///   A day with any completion (task, habit or focus session) is clean and
///   extends the clean-day streak. A day with none costs a life and resets the
///   streak.
/// - When the last life goes the user loses [XpTable.hardModePenalty] XP and
///   lives reset to 3.
/// - Switching off does not clear the clean-day streak. Switching on again
///   resets lives to 3 and carries the streak on, as the old app did.
/// - Today is never judged: the day is not over.
library;

import '../value_objects/local_date.dart';
import 'award_engine.dart';
import 'award_ledger.dart';
import 'award_record.dart';
import 'xp_rules.dart';

/// Lives a hard-mode period starts with.
const int hardModeStartingLives = 3;

/// One on/off switch event.
final class HardModeToggle {
  const HardModeToggle({
    required this.enabled,
    required this.on,
    required this.atMs,
  });

  final bool enabled;

  /// The user's local day of the switch.
  final LocalDate on;
  final int atMs;

  /// The switch events in force in [ledger], oldest first.
  static List<HardModeToggle> fromLedger(AwardLedger ledger) => [
        for (final r in ledger.effective)
          if (r.kind == AwardKind.hardModeOn || r.kind == AwardKind.hardModeOff)
            HardModeToggle(
              enabled: r.kind == AwardKind.hardModeOn,
              on: r.occurredOn,
              atMs: r.occurredAtMs,
            ),
      ];
}

/// How one judged day turned out.
final class HardModeDay {
  const HardModeDay({
    required this.date,
    required this.active,
    required this.livesAfter,
    required this.streakAfter,
    required this.penaltyApplied,
  });

  final LocalDate date;
  final bool active;
  final int livesAfter;
  final int streakAfter;

  /// Whether this day cost the last life and so the XP penalty.
  final bool penaltyApplied;
}

/// The derived hard-mode state.
final class HardModeState {
  const HardModeState({
    required this.enabled,
    required this.lives,
    required this.cleanDayStreak,
    required this.days,
  });

  final bool enabled;
  final int lives;
  final int cleanDayStreak;

  /// Every judged day, oldest first.
  final List<HardModeDay> days;

  /// The days that cost a life.
  List<LocalDate> get missedDays => [
        for (final d in days)
          if (!d.active) d.date,
      ];

  /// How many times the penalty has applied.
  int get penaltyCount => days.where((d) => d.penaltyApplied).length;

  /// Total XP the penalties cost.
  int get penaltyXp => penaltyCount * XpTable.hardModePenalty;

  /// The state of a user who never switched hard mode on.
  static const HardModeState off = HardModeState(
    enabled: false,
    lives: hardModeStartingLives,
    cleanDayStreak: 0,
    days: [],
  );
}

/// Derives the hard-mode state at [today].
///
/// [toggles] may arrive in any order and may repeat; they are sorted by
/// instant. [activeDates] is every local day with at least one completion.
HardModeState deriveHardMode({
  required Iterable<HardModeToggle> toggles,
  required Set<LocalDate> activeDates,
  required LocalDate today,
}) {
  final ordered = toggles.toList()
    ..sort((a, b) {
      final c = a.atMs.compareTo(b.atMs);
      if (c != 0) return c;
      // On before off at the same instant, so the result does not depend on
      // arrival order.
      return (a.enabled ? 0 : 1).compareTo(b.enabled ? 0 : 1);
    });

  var enabled = false;
  var lives = hardModeStartingLives;
  var streak = 0;
  LocalDate? cursor;
  final days = <HardModeDay>[];

  void judge(LocalDate from, LocalDate toExclusive) {
    var d = from;
    while (d.isBefore(toExclusive)) {
      final active = activeDates.contains(d);
      var penalty = false;
      if (active) {
        streak++;
      } else {
        lives--;
        streak = 0;
        if (lives <= 0) {
          penalty = true;
          lives = hardModeStartingLives;
        }
      }
      days.add(
        HardModeDay(
          date: d,
          active: active,
          livesAfter: lives,
          streakAfter: streak,
          penaltyApplied: penalty,
        ),
      );
      d = d.addDays(1);
    }
  }

  for (final t in ordered) {
    if (t.enabled && !enabled) {
      enabled = true;
      lives = hardModeStartingLives;
      cursor = t.on.addDays(1);
    } else if (!t.enabled && enabled) {
      judge(cursor!, t.on);
      enabled = false;
      cursor = null;
    }
  }
  if (enabled) judge(cursor!, today);

  return HardModeState(
    enabled: enabled,
    lives: lives,
    cleanDayStreak: streak,
    days: List.unmodifiable(days),
  );
}

/// Hard-mode record writers.
abstract final class HardModeRecords {
  /// The switch event as a record. One per switch instant, so two devices
  /// switching at different instants both count and the later one wins.
  static List<AwardRecord> toggled(
    AwardLedger ledger, {
    required bool enabled,
    required LocalDate on,
    required DateTime at,
  }) =>
      AwardEngine.grant(
        ledger,
        kind: enabled ? AwardKind.hardModeOn : AwardKind.hardModeOff,
        sourceKind: 'hardmode',
        sourceId: '${at.millisecondsSinceEpoch}',
        on: on,
        at: at,
      );

  /// Revokes the life-lost and penalty records of days that [state] no longer
  /// judges as they were written: a completion for a judged day can arrive
  /// after the sweep (another device, a late edit), which makes the day clean
  /// and moves the day the last life goes. The stale records are taken back
  /// (a revoke, never a delete); [forDays] then writes what is missing, so the
  /// stored deductions always match what the switches and the active days
  /// derive.
  static List<AwardRecord> revokeStale(
    AwardLedger ledger,
    HardModeState state, {
    required DateTime at,
  }) {
    final lost = {
      for (final d in state.days)
        if (!d.active) d.date.toString(),
    };
    final penalised = {
      for (final d in state.days)
        if (d.penaltyApplied) d.date.toString(),
    };
    final out = <AwardRecord>[];
    for (final (kind, wanted) in [
      (AwardKind.lifeLost, lost),
      (AwardKind.hardModePenalty, penalised),
    ]) {
      for (final r in ledger.effectiveOf(kind).toList()) {
        if (r.sourceKind != 'hardmode_day' || wanted.contains(r.sourceId)) {
          continue;
        }
        out.addAll(
          AwardEngine.revoke(
            ledger,
            kind: kind,
            sourceKind: r.sourceKind,
            sourceId: r.sourceId,
            on: r.occurredOn,
            at: at,
          ),
        );
      }
    }
    return out;
  }

  /// The life-lost and penalty records for judged [state] days not yet in
  /// [ledger]. Keyed by the judged date, so a sweep that runs twice, or on two
  /// devices, writes each fact once.
  static List<AwardRecord> forDays(
    AwardLedger ledger,
    HardModeState state, {
    required DateTime at,
  }) {
    final out = <AwardRecord>[];
    for (final d in state.days) {
      if (d.active) continue;
      out.addAll(
        AwardEngine.grant(
          ledger,
          kind: AwardKind.lifeLost,
          sourceKind: 'hardmode_day',
          sourceId: d.date.toString(),
          on: d.date,
          at: at,
        ),
      );
      if (d.penaltyApplied) {
        out.addAll(
          AwardEngine.grant(
            ledger,
            kind: AwardKind.hardModePenalty,
            sourceKind: 'hardmode_day',
            sourceId: d.date.toString(),
            on: d.date,
            at: at,
          ),
        );
      }
    }
    return out;
  }
}
