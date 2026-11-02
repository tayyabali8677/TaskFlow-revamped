/// The pure part of the habits screen: what a row shows is derived from the
/// habit's completions and skips, never stored (04-SYNC-READINESS class 3).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/habits/habit_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

final _today = LocalDate(2026, 11, 4); // a Wednesday

HabitRow _habit({
  String id = 'h1',
  String days = '1234567',
  LocalDate? start,
  int shields = 0,
  bool archived = false,
  int position = 0,
}) =>
    HabitRow(
      id: id,
      hlc: 'x',
      updatedAt: 0,
      lastDeviceId: 'd',
      name: 'Read',
      scheduleDays: days,
      startDate: start ?? LocalDate(2026, 10, 1),
      shieldsAvailable: shields,
      archived: archived,
      position: position,
    );

Set<LocalDate> _days(Iterable<int> back) => {
      for (final b in back) _today.addDays(-b),
    };

HabitChallengeRow _challenge({
  int target = 5,
  LocalDate? start,
  LocalDate? end,
  String status = 'active',
}) =>
    HabitChallengeRow(
      id: 'c1',
      hlc: 'x',
      updatedAt: 0,
      lastDeviceId: 'd',
      habitId: 'h1',
      title: 'Five',
      targetDays: target,
      startDate: start ?? _today.addDays(-2),
      endDate: end ?? _today.addDays(7),
      status: status,
    );

void main() {
  group('HabitRowModel', () {
    test('streak counts back from today and is not stored', () {
      final m = HabitRowModel.build(
        habit: _habit(),
        completions: _days([0, 1, 2, 4]),
        skips: const {},
        challenges: const [],
        today: _today,
      );
      expect(m.streak.current, 3);
      expect(m.streak.longest, 3);
      expect(m.doneToday, isTrue);
    });

    test('an unfinished today does not break the streak and is at risk', () {
      final m = HabitRowModel.build(
        habit: _habit(),
        completions: _days([1, 2, 3]),
        skips: const {},
        challenges: const [],
        today: _today,
      );
      expect(m.streak.current, 3);
      expect(m.doneToday, isFalse);
      expect(m.atRisk, isTrue);
    });

    test('a skipped day is neither credit nor penalty and is not at risk', () {
      final m = HabitRowModel.build(
        habit: _habit(),
        completions: _days([1, 2]),
        skips: _days([0]),
        challenges: const [],
        today: _today,
      );
      expect(m.skippedToday, isTrue);
      expect(m.atRisk, isFalse);
      expect(m.streak.current, 2);
    });

    test('shields cover missed days in the streak', () {
      final m = HabitRowModel.build(
        habit: _habit(shields: 1),
        completions: _days([0, 1, 3, 4]),
        skips: const {},
        challenges: const [],
        today: _today,
      );
      expect(m.streak.current, 4);
      expect(m.streak.shieldsUsed, 1);
    });

    test('a weekday habit is not due on a Saturday', () {
      final saturday = LocalDate(2026, 11, 7);
      final m = HabitRowModel.build(
        habit: _habit(days: '12345'),
        completions: const {},
        skips: const {},
        challenges: const [],
        today: saturday,
      );
      expect(m.scheduledToday, isFalse);
      expect(m.atRisk, isFalse);
      expect(m.stateOn(saturday), HabitDayState.notScheduled);
    });

    test('the strip is the last N days ending today, oldest first', () {
      final m = HabitRowModel.build(
        habit: _habit(),
        completions: _days([0, 2]),
        skips: _days([1]),
        challenges: const [],
        today: _today,
      );
      final strip = m.strip(3);
      expect([
        for (final c in strip) c.date
      ], [
        _today.addDays(-2),
        _today.addDays(-1),
        _today,
      ]);
      expect([
        for (final c in strip) c.state
      ], [
        HabitDayState.done,
        HabitDayState.skipped,
        HabitDayState.done,
      ]);
    });

    test('the 30-day rate counts eligible days only', () {
      final m = HabitRowModel.build(
        habit: _habit(start: _today.addDays(-3)),
        completions: _days([0, 1]),
        skips: const {},
        challenges: const [],
        today: _today,
      );
      // Started 3 days ago: days -3, -2, -1 are over (3), plus today is done.
      expect(m.rate.eligible, 4);
      expect(m.rate.completed, 2);
    });

    test('the active challenge is derived from completions', () {
      final m = HabitRowModel.build(
        habit: _habit(),
        completions: _days([0, 1, 2]),
        skips: const {},
        challenges: [_challenge()],
        today: _today,
      );
      expect(m.activeChallenge, isNotNull);
      expect(m.challengeProgress!.completed, 3);
      expect(m.challengeProgress!.status, ChallengeStatus.active);
    });

    test('a challenge with a missed day is not the active one', () {
      final m = HabitRowModel.build(
        habit: _habit(),
        completions: _days([0]),
        skips: const {},
        challenges: [_challenge()],
        today: _today,
      );
      expect(m.activeChallenge, isNull);
    });

    test('an abandoned challenge is never active', () {
      final m = HabitRowModel.build(
        habit: _habit(),
        completions: _days([0, 1, 2]),
        skips: const {},
        challenges: [_challenge(status: 'abandoned')],
        today: _today,
      );
      expect(m.activeChallenge, isNull);
    });
  });

  group('HabitBoard', () {
    HabitRowModel model(String id, Iterable<int> done, {Iterable<int>? skip}) =>
        HabitRowModel.build(
          habit: _habit(id: id),
          completions: _days(done),
          skips: _days(skip ?? const []),
          challenges: const [],
          today: _today,
        );

    test('today counts only habits that are due and not skipped', () {
      final board = HabitBoard(
        today: _today,
        active: [
          model('a', [0, 1]),
          model('b', [1]),
          model('c', [], skip: [0]),
          HabitRowModel.build(
            habit: _habit(id: 'd', days: '67'),
            completions: const {},
            skips: const {},
            challenges: const [],
            today: _today,
          ),
        ],
        archived: [_habit(id: 'z', archived: true)],
      );
      expect(board.dueToday, 2);
      expect(board.doneToday, 1);
      expect(board.activeStreaks, 2);
      expect(board.archived, hasLength(1));
    });

    test('an empty board has nothing due', () {
      final board =
          HabitBoard(today: _today, active: const [], archived: const []);
      expect(board.dueToday, 0);
      expect(board.doneToday, 0);
      expect(board.isEmpty, isTrue);
    });
  });
}
