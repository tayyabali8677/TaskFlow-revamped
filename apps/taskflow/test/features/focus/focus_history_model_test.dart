/// The arithmetic behind the history and today panels: grouping by the day a
/// session started, per-task totals, the best day, goal progress.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/focus/focus_history_model.dart';
import 'package:tf_data/tf_data.dart' show FocusDayTotals, FocusSessionRow;
import 'package:tf_domain/tf_domain.dart';

FocusSessionRow _row(
  String id,
  LocalDate date,
  int start, {
  int seconds = 1500,
  String kind = 'work',
  String? taskId,
  String? title,
  bool completed = true,
}) =>
    FocusSessionRow(
      id: id,
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      taskId: taskId,
      taskTitleSnapshot: title,
      kind: kind,
      startedAt: start,
      endedAt: start + seconds * 1000,
      plannedSeconds: 1500,
      actualSeconds: seconds,
      completed: completed,
      localDate: date,
    );

void main() {
  final mon = LocalDate(2026, 11, 2);
  final tue = LocalDate(2026, 11, 3);
  final wed = LocalDate(2026, 11, 4);

  group('focusMinutes', () {
    test('rounds to the nearest minute but never shows 0 for a session', () {
      expect(focusMinutes(0), 0);
      expect(focusMinutes(-10), 0);
      expect(focusMinutes(1), 1);
      expect(focusMinutes(29), 1);
      expect(focusMinutes(89), 1);
      expect(focusMinutes(90), 2);
      expect(focusMinutes(1500), 25);
    });
  });

  group('groupByDay', () {
    test('newest day first, newest session first, breaks left out', () {
      final days = groupByDay([
        _row('a', mon, 100),
        _row('b', tue, 300),
        _row('c', mon, 200, seconds: 600),
        _row('brk', mon, 250, kind: 'short_break', seconds: 300),
        _row('d', tue, 400, seconds: 60),
      ]);
      expect(days.map((d) => d.date), [tue, mon]);
      expect(days[0].sessions.map((r) => r.id), ['d', 'b']);
      expect(days[1].sessions.map((r) => r.id), ['c', 'a']);
      expect(days[0].workSeconds, 1560);
      expect(days[1].workSeconds, 2100);
    });

    test('a session counts for the day it started', () {
      // Started on Monday, ended after midnight: its row carries Monday.
      final days = groupByDay([_row('late', mon, 1, seconds: 3000)]);
      expect(days.single.date, mon);
    });

    test('no rows, no days', () {
      expect(groupByDay(const []), isEmpty);
    });
  });

  group('totalsByTask', () {
    test('most time first; free sessions are one entry; newest title wins', () {
      final totals = totalsByTask([
        _row('1', mon, 100, taskId: 'a', title: 'Old name', seconds: 600),
        _row('2', tue, 900, taskId: 'a', title: 'New name', seconds: 600),
        _row('3', mon, 200, taskId: 'b', title: 'B', seconds: 3000),
        _row('4', mon, 300, seconds: 300),
        _row('5', tue, 300, seconds: 300),
        _row('x', mon, 50, kind: 'long_break', taskId: 'b', seconds: 900),
      ]);
      expect(totals.map((t) => t.taskId), ['b', 'a', null]);
      expect(totals[0].seconds, 3000);
      expect(totals[1].title, 'New name');
      expect(totals[1].sessions, 2);
      expect(totals[2].title, isNull);
      expect(totals[2].seconds, 600);
    });
  });

  group('bestDay', () {
    test('the day with most focus time; a tie goes to the later day', () {
      final days = groupByDay([
        _row('1', mon, 100, seconds: 3000),
        _row('2', tue, 100, seconds: 3000),
        _row('3', wed, 100, seconds: 600),
      ]);
      expect(bestDay(days)!.date, tue);
      expect(bestDay(const []), isNull);
    });
  });

  group('goal', () {
    test('fraction is clamped and a zero goal is safe', () {
      expect(goalFraction(0, 120), 0);
      expect(goalFraction(3600, 120), 0.5);
      expect(goalFraction(99999, 120), 1);
      expect(goalFraction(100, 0), 0);
      expect(goalFraction(-5, 120), 0);
    });

    test('met at exactly the goal', () {
      expect(goalMet(7199, 120), isFalse);
      expect(goalMet(7200, 120), isTrue);
      expect(goalMet(7200, 0), isFalse);
    });
  });

  test('rangeStart counts today as the last day', () {
    expect(rangeStart(wed, 1), wed);
    expect(rangeStart(wed, 7), LocalDate(2026, 10, 29));
  });

  group('streakOf', () {
    FocusDayTotals done(int n) => FocusDayTotals(
          workSeconds: n * 1500,
          completedWorkSessions: n,
          breakSeconds: 0,
        );

    test('counts back from today', () {
      final totals = {wed: done(1), tue: done(2), mon: done(1)};
      expect(streakOf(totals, wed), 3);
    });

    test('a day that is not over yet does not break it', () {
      expect(streakOf({tue: done(1), mon: done(1)}, wed), 2);
    });

    test('a gap ends it', () {
      expect(streakOf({wed: done(1), mon: done(1)}, wed), 1);
      expect(streakOf({mon: done(1)}, wed), 0);
    });

    test('a day with only a stopped session does not count', () {
      const partial = FocusDayTotals(
        workSeconds: 300,
        completedWorkSessions: 0,
        breakSeconds: 0,
      );
      expect(streakOf({wed: partial, tue: done(1)}, wed), 1);
    });

    test('nothing, no streak', () {
      expect(streakOf(const {}, wed), 0);
    });
  });
}
