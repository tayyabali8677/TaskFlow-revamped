import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);

void main() {
  final from = d('2026-01-01');
  final to = d('2026-12-31');

  CompletionHeatmap build({
    Map<LocalDate, int> tasks = const {},
    Map<LocalDate, int> habits = const {},
    CompletionMetric metric = CompletionMetric.all,
  }) =>
      CompletionHeatmap.build(
        from: from,
        to: to,
        tasks: tasks,
        habits: habits,
        metric: metric,
      );

  test('a cell per day of the range with the sum of tasks and habits', () {
    final h = build(
      tasks: {d('2026-03-01'): 2, d('2026-03-02'): 1},
      habits: {d('2026-03-01'): 3},
    );
    expect(h.days.length, 365);
    expect(h.countOn(d('2026-03-01')), 5);
    expect(h.dayAt(d('2026-03-01'))!.tasks, 2);
    expect(h.dayAt(d('2026-03-01'))!.habits, 3);
    expect(h.countOn(d('2026-03-02')), 1);
    expect(h.countOn(d('2026-03-03')), 0);
    expect(h.total, 6);
    expect(h.activeDays, 2);
  });

  test('completions outside the range are ignored', () {
    final h = build(
      tasks: {d('2025-12-31'): 4, d('2027-01-01'): 9, d('2026-06-06'): 1},
    );
    expect(h.total, 1);
    expect(h.countOn(d('2025-12-31')), 0);
    expect(h.dayAt(d('2025-12-31')), isNull);
  });

  test('the metric narrows what counts', () {
    final tasks = {d('2026-02-02'): 2};
    final habits = {d('2026-02-02'): 5, d('2026-02-03'): 1};
    expect(build(tasks: tasks, habits: habits).total, 8);
    expect(
      build(tasks: tasks, habits: habits, metric: CompletionMetric.tasks).total,
      2,
    );
    expect(
      build(tasks: tasks, habits: habits, metric: CompletionMetric.habits)
          .total,
      6,
    );
  });

  test('levels step from none to four by the share of the busiest day', () {
    final h = build(tasks: {d('2026-05-01'): 10});
    expect(h.levelOf(0), 0);
    expect(h.levelOf(1), 1, reason: 'never zero for a non-zero count');
    expect(h.levelOf(3), 2);
    expect(h.levelOf(5), 2);
    expect(h.levelOf(6), 3);
    expect(h.levelOf(10), CompletionHeatmap.maxLevel);
    expect(h.levelOf(99), CompletionHeatmap.maxLevel);
    expect(build().levelOf(3), 0, reason: 'an empty year has no scale');
  });

  test('best day is the busiest, the earliest on a tie', () {
    final h = build(tasks: {d('2026-04-04'): 3, d('2026-04-01'): 3});
    expect(h.bestDay!.date, d('2026-04-01'));
    expect(build().bestDay, isNull);
  });

  test('streaks: longest, and the current one that survives an open today', () {
    final h = build(tasks: {
      d('2026-02-01'): 1,
      d('2026-02-02'): 1,
      d('2026-02-03'): 1,
      d('2026-02-10'): 1,
      d('2026-02-11'): 1,
    });
    expect(h.longestStreak, 3);
    expect(h.currentStreak(d('2026-02-11')), 2);
    expect(h.currentStreak(d('2026-02-12')), 2,
        reason: 'today has nothing yet, yesterday still counts');
    expect(h.currentStreak(d('2026-02-13')), 0);
  });

  test('byMonth adds up to the total and follows month order', () {
    final h = build(
      tasks: {d('2026-01-31'): 1, d('2026-02-01'): 2},
      habits: {d('2026-12-31'): 4},
    );
    final months = h.byMonth;
    expect(months.length, 12);
    expect(months.first.month, 1);
    expect(months.last.month, 12);
    expect(months[0].tasks, 1);
    expect(months[1].tasks, 2);
    expect(months[11].habits, 4);
    expect(
      months.fold<int>(0, (a, m) => a + m.tasks + m.habits),
      h.total,
    );
  });

  test('a leap year has 366 cells', () {
    final h = CompletionHeatmap.build(
      from: d('2028-01-01'),
      to: d('2028-12-31'),
      tasks: const {},
      habits: const {},
    );
    expect(h.days.length, 366);
  });

  group('focus minutes (P16)', () {
    final tasks = {d('2026-04-01'): 2};
    final habits = {d('2026-04-01'): 1};
    final focus = {d('2026-04-01'): 50, d('2026-04-02'): 25};

    test('the focus metric counts minutes and only minutes', () {
      final h = CompletionHeatmap.build(
        from: from,
        to: to,
        tasks: tasks,
        habits: habits,
        focus: focus,
        metric: CompletionMetric.focus,
      );
      expect(h.countOn(d('2026-04-01')), 50);
      expect(h.dayAt(d('2026-04-01'))!.tasks, 0);
      expect(h.dayAt(d('2026-04-01'))!.habits, 0);
      expect(h.total, 75);
      expect(h.totalFocusMinutes, 75);
      expect(h.bestDay!.date, d('2026-04-01'));
      expect(h.byMonth[3].focus, 75);
      expect(h.byMonth.fold<int>(0, (a, m) => a + m.focus), h.total);
      expect(CompletionMetric.focus.isMinutes, isTrue);
    });

    test('the completion metrics never count minutes', () {
      for (final m in [
        CompletionMetric.all,
        CompletionMetric.tasks,
        CompletionMetric.habits,
      ]) {
        final h = CompletionHeatmap.build(
          from: from,
          to: to,
          tasks: tasks,
          habits: habits,
          focus: focus,
          metric: m,
        );
        expect(h.totalFocusMinutes, 0, reason: m.name);
        expect(m.isMinutes, isFalse);
      }
    });
  });

  group('period', () {
    final today = d('2026-11-16');

    test('this year and a chosen year are whole calendar years', () {
      expect(const HeatmapPeriod.thisYear().range(today),
          (from: d('2026-01-01'), to: d('2026-12-31')));
      expect(const HeatmapPeriod.year(2024).range(today),
          (from: d('2024-01-01'), to: d('2024-12-31')));
      expect(const HeatmapPeriod.year(2024).yearOn(today), 2024);
    });

    test('the last 12 months are twelve whole months ending this month', () {
      final r = const HeatmapPeriod.last12Months().range(today);
      expect(r, (from: d('2025-12-01'), to: d('2026-11-30')));
      expect(const HeatmapPeriod.last12Months().yearOn(today), isNull);
      final h = CompletionHeatmap.build(
        from: r.from,
        to: r.to,
        tasks: const {},
        habits: const {},
      );
      expect(h.byMonth.length, 12);
      expect(h.byMonth.first, (
        year: 2025,
        month: 12,
        tasks: 0,
        habits: 0,
        focus: 0,
      ));
      // In January the window starts in February of the year before.
      expect(const HeatmapPeriod.last12Months().range(d('2027-01-03')).from,
          d('2026-02-01'));
    });

    test('periods compare by value', () {
      expect(const HeatmapPeriod.year(2025), const HeatmapPeriod.year(2025));
      expect(const HeatmapPeriod.year(2025) == const HeatmapPeriod.thisYear(),
          isFalse);
    });
  });
}
