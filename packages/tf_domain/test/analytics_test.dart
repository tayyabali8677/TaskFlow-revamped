import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);

AnalyticsTask task(
  String id, {
  TaskStatus status = TaskStatus.pending,
  Priority? priority,
  String? created,
  String? due,
  String? done,
  int? hour,
  int? estimate,
  int logged = 0,
  String? project,
  String? area,
  String? category,
}) => AnalyticsTask(
  id: id,
  status: done != null ? TaskStatus.completed : status,
  priority: priority,
  createdOn: created == null ? null : d(created),
  dueDate: due == null ? null : d(due),
  completedOn: done == null ? null : d(done),
  completedHour: hour,
  estimateMinutes: estimate,
  loggedMinutes: logged,
  projectId: project,
  areaId: area,
  category: category,
);

T data<T>(ChartResult<T> r) {
  expect(r.isInsufficient, isFalse, reason: 'expected data');
  return r.dataOrNull as T;
}

String needs<T>(ChartResult<T> r) {
  expect(r, isA<ChartInsufficient<T>>());
  return (r as ChartInsufficient<T>).needs;
}

final today = d('2026-03-20'); // a Friday
final p7 = AnalyticsPeriod.preset(PeriodKind.last7, today: today);
final p30 = AnalyticsPeriod.preset(PeriodKind.last30, today: today);

void oracleTests() {
  final oracle = jsonDecode(
    File('test/oracle/analytics_oracle.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  group('oracle parity with the old mood chart formulas', () {
    test('productivity figure, 22 inputs', () {
      final rows = (oracle['productivity'] as List)
          .cast<Map<String, dynamic>>();
      expect(rows.length, 22);
      for (final r in rows) {
        expect(
          ActivityAnalytics.dailyProductivity(
            focusMinutes: r['focus'] as int,
            tasksDone: r['done'] as int,
          ),
          r['value'],
          reason: 'focus ${r['focus']} done ${r['done']}',
        );
      }
    });

    test('pearson correlation, 21 series', () {
      final rows = (oracle['pearson'] as List).cast<Map<String, dynamic>>();
      expect(rows.length, 21);
      for (final r in rows) {
        expect(
          ActivityAnalytics.pearson(
            (r['moods'] as List).cast<num>(),
            (r['prods'] as List).cast<num>(),
          ),
          closeTo((r['r'] as num).toDouble(), 1e-12),
          reason: '${r['moods']} vs ${r['prods']}',
        );
      }
    });
  });
}

void main() {
  oracleTests();
  group('period model', () {
    test('presets are inclusive of today', () {
      expect(p7.start, d('2026-03-14'));
      expect(p7.end, today);
      expect(p7.days, 7);
      expect(p30.days, 30);
      expect(AnalyticsPeriod.preset(PeriodKind.last90, today: today).days, 90);
      expect(
        AnalyticsPeriod.preset(PeriodKind.last365, today: today).days,
        365,
      );
    });

    test('previous is the equally long period just before', () {
      final prev = p7.previous;
      expect(prev.end, d('2026-03-13'));
      expect(prev.start, d('2026-03-07'));
      expect(prev.days, 7);
      expect(prev.previous.end, d('2026-03-06'));
      final c = AnalyticsPeriod.custom(d('2026-03-10'), d('2026-03-12'));
      expect(c.previous.start, d('2026-03-07'));
      expect(c.previous.kind, PeriodKind.custom);
    });

    test('custom must not be backwards, and cannot be a preset kind', () {
      expect(
        () => AnalyticsPeriod.custom(d('2026-03-12'), d('2026-03-10')),
        throwsArgumentError,
      );
      expect(
        () => AnalyticsPeriod.preset(PeriodKind.custom, today: today),
        throwsArgumentError,
      );
      expect(AnalyticsPeriod.custom(today, today).days, 1);
    });

    test('periods span year ends and leap days by calendar days', () {
      final p = AnalyticsPeriod.preset(
        PeriodKind.last30,
        today: d('2028-03-05'),
      );
      expect(p.start, d('2028-02-05'));
      expect(p.dates.contains(d('2028-02-29')), isTrue);
      expect(p.dates.length, 30);
    });

    test('delta: change and percent, none against a zero baseline', () {
      expect(const PeriodDelta(current: 15, previous: 10).percentChange, 50);
      expect(const PeriodDelta(current: 5, previous: 10).change, -5);
      expect(const PeriodDelta(current: 5, previous: 0).percentChange, isNull);
    });

    test('compare runs the figure over both periods', () {
      final sessions = [
        AnalyticsFocus(date: d('2026-03-15'), minutes: 60),
        AnalyticsFocus(date: d('2026-03-08'), minutes: 30),
      ];
      final delta = ActivityAnalytics.compare(
        p7,
        (p) => ActivityAnalytics.focusMinutes(sessions, p),
      );
      expect(delta.current, 60);
      expect(delta.previous, 30);
      expect(delta.percentChange, 100);
    });

    test('buckets clip to the period and flag partial edges', () {
      final b = bucketsFor(p7, BucketSize.week);
      // Sat 14 Mar .. Sun 15 Mar, then Mon 16 .. Fri 20.
      expect(b.length, 2);
      expect(b[0].start, d('2026-03-14'));
      expect(b[0].end, d('2026-03-15'));
      expect(b[0].isPartial, isTrue);
      expect(b[1].start, d('2026-03-16'));
      expect(b[1].end, d('2026-03-20'));
      expect(b[1].isPartial, isTrue);
      expect(bucketsFor(p7, BucketSize.day).length, 7);
      final m = bucketsFor(
        AnalyticsPeriod.custom(d('2026-01-15'), d('2026-03-10')),
        BucketSize.month,
      );
      expect(m.map((x) => x.start.toString()), [
        '2026-01-15',
        '2026-02-01',
        '2026-03-01',
      ]);
      expect(m[1].isPartial, isFalse);
      // A Sunday week start moves the boundary.
      final s = bucketsFor(p7, BucketSize.week, weekStart: WeekStart.sunday);
      expect(s[0].end, d('2026-03-14'));
    });

    test('analyticsPercentOf rounds half up and tolerates zero', () {
      expect(analyticsPercentOf(1, 3), 33);
      expect(analyticsPercentOf(2, 3), 67);
      expect(analyticsPercentOf(1, 8), 13); // 12.5 -> 13
      expect(analyticsPercentOf(0, 0), 0);
    });
  });

  group('completion rate and trend', () {
    final tasks = [
      task('a', created: '2026-03-16', done: '2026-03-17'),
      task('b', created: '2026-03-16', status: TaskStatus.inProgress),
      task('c', created: '2026-03-17', status: TaskStatus.cancelled),
      task('d', created: '2026-03-01', done: '2026-03-16'),
      task('e'),
    ];

    test('cohort is tasks created in the period, cancelled excluded', () {
      final r = data(TaskAnalytics.completionRate(tasks, p7));
      expect((r.completed, r.total, r.percent), (1, 2, 50));
    });

    test('no tasks created in the period is insufficient and says so', () {
      expect(
        needs(TaskAnalytics.completionRate(tasks, p7.previous)),
        contains('created in this period'),
      );
      expect(TaskAnalytics.completionRate(const [], p7).isInsufficient, isTrue);
    });

    test('trend: created, completed and cohort rate per week', () {
      final t = data(
        TaskAnalytics.completionTrend([
          ...tasks,
          task('f', created: '2026-03-14', done: '2026-03-15'),
        ], p7),
      );
      expect(t.length, 2);
      expect(t[0].created, 1); // f
      expect(t[0].completed, 1);
      expect(t[1].created, 2); // a, b (c is cancelled)
      expect(t[1].completed, 2); // a on the 17th, d on the 16th
      expect(t[1].ratePercent, 50);
      expect(t[0].ratePercent, 100);
    });

    test('a trend needs activity in two buckets', () {
      expect(
        TaskAnalytics.completionTrend([
          task('a', created: '2026-03-16', done: '2026-03-17'),
        ], p7).isInsufficient,
        isTrue,
      );
    });

    test('late completion rate', () {
      final r = data(
        TaskAnalytics.lateCompletionRate([
          task(
            'a',
            created: '2026-03-10',
            due: '2026-03-15',
            done: '2026-03-16',
          ),
          task(
            'b',
            created: '2026-03-10',
            due: '2026-03-16',
            done: '2026-03-16',
          ),
          task('c', created: '2026-03-10', done: '2026-03-17'),
        ], p7),
      );
      expect((r.completed, r.total), (1, 3));
      expect(
        TaskAnalytics.lateCompletionRate(const [], p7).isInsufficient,
        isTrue,
      );
    });
  });

  group('weekly velocity', () {
    test('always returns the requested weeks, the last one current', () {
      final tasks = [
        task('a', done: '2026-03-20'),
        task('b', done: '2026-03-16'),
        task('c', done: '2026-03-09'),
        task('d', done: '2025-12-29'), // 12 weeks back is 2025-12-29's week
        task('e', done: '2025-12-28'), // just outside
      ];
      final v = TaskAnalytics.weeklyVelocity(tasks, today: today);
      expect(v.length, 12);
      expect(v.last.isCurrent, isTrue);
      expect(v.last.weekStart, d('2026-03-16'));
      expect(v.last.count, 2);
      expect(v[10].count, 1);
      expect(v.first.weekStart, d('2025-12-29'));
      expect(v.first.count, 1);
      expect(TaskAnalytics.averageVelocity(v), 4 / 12);
      expect(TaskAnalytics.averageVelocity(const []), 0);
    });

    test('a Sunday week start groups differently', () {
      final v = TaskAnalytics.weeklyVelocity(
        [task('a', done: '2026-03-15')], // a Sunday
        today: today,
        weeks: 2,
        weekStart: WeekStart.sunday,
      );
      expect(v.last.weekStart, d('2026-03-15'));
      expect(v.last.count, 1);
    });
  });

  group('distributions', () {
    final tasks = [
      task(
        'a',
        status: TaskStatus.pending,
        priority: Priority.high,
        created: '2026-03-16',
      ),
      task(
        'b',
        priority: Priority.high,
        created: '2026-03-16',
        done: '2026-03-17',
      ),
      task('c', priority: Priority.veryLow, created: '2026-03-18'),
      task('d', created: '2026-03-18'),
      task('old', priority: Priority.low, created: '2025-01-01'),
    ];

    test(
      'status distribution in declaration order, empty statuses omitted',
      () {
        final s = data(TaskAnalytics.statusDistribution(tasks, p7));
        expect(s.map((x) => (x.key, x.count)).toList(), [
          (TaskStatus.completed, 1),
          (TaskStatus.pending, 3),
        ]);
        expect(s.map((x) => x.percent).toList(), [25, 75]);
      },
    );

    test('priority distribution most urgent first, unprioritised left out', () {
      final s = data(TaskAnalytics.priorityDistribution(tasks, p7));
      expect(s.map((x) => (x.key, x.count)).toList(), [
        (Priority.high, 2),
        (Priority.veryLow, 1),
      ]);
      expect(s.map((x) => x.percent).toList(), [67, 33]);
    });

    test('empty period', () {
      final empty = AnalyticsPeriod.custom(d('2020-01-01'), d('2020-01-07'));
      expect(
        TaskAnalytics.statusDistribution(tasks, empty).isInsufficient,
        isTrue,
      );
      expect(
        TaskAnalytics.priorityDistribution(tasks, empty).isInsufficient,
        isTrue,
      );
    });
  });

  group('time per priority and estimates', () {
    test('average logged minutes per priority', () {
      final r = data(
        TaskAnalytics.timePerPriority([
          task('a', priority: Priority.high, created: '2026-03-16', logged: 30),
          task('b', priority: Priority.high, created: '2026-03-16', logged: 45),
          task('c', priority: Priority.low, created: '2026-03-16', logged: 10),
          task('d', priority: Priority.low, created: '2026-03-16'), // no time
        ], p7),
      );
      expect(r.length, 2);
      expect(
        (r[0].priority, r[0].avgMinutes, r[0].taskCount, r[0].totalMinutes),
        (Priority.high, 38, 2, 75),
      ); // 37.5 rounds up
      expect(r[1].avgMinutes, 10);
    });

    test('nothing logged is insufficient', () {
      expect(
        TaskAnalytics.timePerPriority([
          task('a', priority: Priority.low, created: '2026-03-16'),
        ], p7).isInsufficient,
        isTrue,
      );
    });

    test('estimate accuracy buckets at plus or minus 10 percent', () {
      final r = data(
        TaskAnalytics.estimateAccuracy([
          task(
            'over',
            created: '2026-03-16',
            estimate: 60,
            logged: 67,
          ), // +11.7%
          task(
            'edge-over',
            created: '2026-03-16',
            estimate: 100,
            logged: 110,
          ), // exactly +10 -> on
          task('on', created: '2026-03-16', estimate: 60, logged: 60),
          task(
            'edge-under',
            created: '2026-03-16',
            estimate: 100,
            logged: 90,
          ), // exactly -10 -> on
          task(
            'under',
            created: '2026-03-16',
            estimate: 60,
            logged: 50,
          ), // -16.7%
          task('noest', created: '2026-03-16', logged: 50),
          task('nolog', created: '2026-03-16', estimate: 50),
        ], p7),
      );
      expect((r.total, r.over, r.onTrack, r.under), (5, 1, 3, 1));
      // (3 + 0.5) / 5 = 70%
      expect(r.accuracyScore, 70);
      expect(r.estimatedMinutes, 380);
      expect(r.loggedMinutes, 377);
      expect(r.varianceMinutes, -3);
    });

    test('estimate accuracy needs both estimate and time', () {
      expect(
        needs(
          TaskAnalytics.estimateAccuracy([
            task('a', created: '2026-03-16', estimate: 30),
          ], p7),
        ),
        contains('estimate and logged time'),
      );
    });
  });

  group('hourly heatmap', () {
    // 2026-03-16 is a Monday.
    final tasks = [
      for (var i = 0; i < 4; i++) task('m$i', done: '2026-03-16', hour: 9),
      task('t', done: '2026-03-17', hour: 14),
      task('late', done: '2026-03-20', hour: 23),
      task('nohour', done: '2026-03-18'),
      task('outside', done: '2026-02-01', hour: 9),
    ];

    test('grid is weekday by stored hour, Monday first', () {
      final h = data(TaskAnalytics.hourlyHeatmap(tasks, p7));
      expect(h.total, 6);
      expect(h.grid[0][9], 4);
      expect(h.grid[1][14], 1);
      expect(h.grid[4][23], 1);
      expect(h.max, 4);
      expect(h.peakHour, 9);
      expect(h.peakWeekday, 1);
      expect(h.levelAt(1, 9), 4);
      expect(h.levelAt(2, 14), 2); // 1/4 = 25%
      expect(h.levelAt(3, 3), 0);
    });

    test('fewer than five timed completions is insufficient', () {
      expect(
        TaskAnalytics.hourlyHeatmap(tasks.take(3), p7).isInsufficient,
        isTrue,
      );
    });

    test('the hour is the stored local hour, not re-derived', () {
      // Same completion with a stored hour of 0: lands in hour 0 whatever the
      // zone of the machine running this.
      final h = data(
        TaskAnalytics.hourlyHeatmap([
          for (var i = 0; i < 5; i++) task('x$i', done: '2026-03-16', hour: 0),
        ], p7),
      );
      expect(h.grid[0][0], 5);
    });

    test('a spring-forward day keeps its hours', () {
      // 2026-03-08 (US DST start): 02:00 does not exist locally, but 03:xx does.
      final p = AnalyticsPeriod.custom(d('2026-03-08'), d('2026-03-08'));
      final h = data(
        TaskAnalytics.hourlyHeatmap([
          for (var i = 0; i < 3; i++) task('a$i', done: '2026-03-08', hour: 1),
          for (var i = 0; i < 3; i++) task('b$i', done: '2026-03-08', hour: 3),
        ], p),
      );
      expect(h.grid[6][1], 3); // Sunday
      expect(h.grid[6][3], 3);
      expect(h.peakHour, 1); // tie goes to the earlier hour
    });
  });

  group('burndown', () {
    final tasks = [
      task('a', created: '2026-03-01'),
      task('b', created: '2026-03-01', done: '2026-03-16'),
      task('c', created: '2026-03-17'),
      task('x', created: '2026-03-01', status: TaskStatus.cancelled),
    ];
    final p = AnalyticsPeriod.custom(d('2026-03-15'), d('2026-03-18'));

    test('open at the end of each day against an ideal line', () {
      final b = data(TaskAnalytics.burndown(tasks, p));
      expect(b.map((x) => x.remaining).toList(), [2, 1, 2, 2]);
      // Opening count 2, linear to zero over 4 days: 1.5, 1, 0.5, 0.
      expect(b.map((x) => x.ideal).toList(), [2, 1, 1, 0]);
      expect(b.first.date, d('2026-03-15'));
    });

    test('nothing open is insufficient', () {
      expect(
        TaskAnalytics.burndown([
          task('z', created: '2030-01-01'),
        ], p).isInsufficient,
        isTrue,
      );
      expect(TaskAnalytics.burndown(const [], p).isInsufficient, isTrue);
    });

    test('a board that opens empty uses the day-one count for the ideal', () {
      final b = data(
        TaskAnalytics.burndown([
          task('n', created: '2026-03-15'),
          task('m', created: '2026-03-15'),
        ], p),
      );
      expect(b.first.remaining, 2);
      expect(b.first.ideal, 2); // 1.5 rounds up
      expect(b.last.ideal, 0);
    });
  });

  group('time per project and area', () {
    final entries = [
      AnalyticsTimeEntry(
        date: d('2026-03-16'),
        minutes: 60,
        projectId: 'p1',
        areaId: 'a1',
      ),
      AnalyticsTimeEntry(
        date: d('2026-03-17'),
        minutes: 30,
        projectId: 'p2',
        areaId: 'a1',
      ),
      AnalyticsTimeEntry(date: d('2026-03-17'), minutes: 30, projectId: 'p1'),
      AnalyticsTimeEntry(date: d('2026-03-18'), minutes: 30),
      AnalyticsTimeEntry(date: d('2026-01-01'), minutes: 999, projectId: 'p9'),
      AnalyticsTimeEntry(date: d('2026-03-18'), minutes: 0, projectId: 'p9'),
    ];

    test('minutes by project, biggest first, with a row for none', () {
      final r = data(TaskAnalytics.timePerProject(entries, p7));
      expect(r.map((x) => (x.id, x.minutes, x.percent)).toList(), [
        ('p1', 90, 60),
        ('p2', 30, 20),
        (null, 30, 20),
      ]);
    });

    test('minutes by area', () {
      final r = data(TaskAnalytics.timePerArea(entries, p7));
      expect(r.map((x) => (x.id, x.minutes)).toList(), [
        ('a1', 90),
        (null, 60),
      ]);
    });

    test('no tracked time in the period', () {
      expect(
        needs(TaskAnalytics.timePerProject(entries, p7.previous.previous)),
        contains('tracked time'),
      );
    });
  });

  group('focus totals', () {
    final sessions = [
      AnalyticsFocus(date: d('2026-03-16'), minutes: 25),
      AnalyticsFocus(date: d('2026-03-16'), minutes: 50),
      AnalyticsFocus(date: d('2026-03-18'), minutes: 90),
      AnalyticsFocus(date: d('2026-03-19'), minutes: 90),
      AnalyticsFocus(date: d('2026-01-01'), minutes: 500),
    ];

    test('totals, best day, weekday split and a zero-filled daily series', () {
      final f = data(ActivityAnalytics.focusTotals(sessions, p7));
      expect(f.totalMinutes, 255);
      expect(f.sessions, 4);
      expect(f.activeDays, 3);
      expect(f.bestDayMinutes, 90);
      expect(f.bestDay, d('2026-03-18')); // tie with the 19th goes earlier
      expect(f.averageSessionMinutes, 64); // 63.75
      expect(f.averageActiveDayMinutes, 85);
      expect(f.daily.length, 7);
      expect(f.daily.first, (date: d('2026-03-14'), minutes: 0));
      expect(f.minutesByWeekday[0], 75); // Monday
      expect(ActivityAnalytics.bestFocusWeekday(f), 3);
    });

    test('empty', () {
      expect(
        ActivityAnalytics.focusTotals(const [], p7).isInsufficient,
        isTrue,
      );
      expect(ActivityAnalytics.focusMinutes(const [], p7), 0);
    });
  });

  group('habit rates', () {
    final days = [
      AnalyticsHabitDay(habitId: 'h1', date: d('2026-03-16'), done: true),
      AnalyticsHabitDay(habitId: 'h1', date: d('2026-03-17'), done: true),
      AnalyticsHabitDay(habitId: 'h1', date: d('2026-03-18'), done: false),
      AnalyticsHabitDay(habitId: 'h2', date: d('2026-03-16'), done: false),
      AnalyticsHabitDay(
        habitId: 'h2',
        date: d('2026-03-17'),
        done: false,
        skipped: true,
      ),
      AnalyticsHabitDay(habitId: 'h2', date: d('2026-03-18'), done: true),
      AnalyticsHabitDay(habitId: 'h1', date: d('2026-01-01'), done: true),
    ];

    test('per habit and overall rates, skips excluded', () {
      final r = data(ActivityAnalytics.habitRates(days, p7));
      expect(r.done, 3);
      expect(r.eligible, 5);
      expect(r.percent, 60);
      expect(r.perHabit.map((h) => (h.habitId, h.done, h.eligible)).toList(), [
        ('h1', 2, 3),
        ('h2', 1, 2),
      ]);
      expect(r.perHabit.first.percent, 67);
      expect(r.dailyPercent.map((x) => x.percent).toList(), [50, 100, 50]);
    });

    test('only skipped days is insufficient', () {
      expect(
        ActivityAnalytics.habitRates([
          AnalyticsHabitDay(
            habitId: 'h',
            date: d('2026-03-16'),
            done: false,
            skipped: true,
          ),
        ], p7).isInsufficient,
        isTrue,
      );
    });
  });

  group('mood versus productivity', () {
    test('daily productivity is the old formula', () {
      expect(
        ActivityAnalytics.dailyProductivity(focusMinutes: 0, tasksDone: 0),
        0,
      );
      expect(
        ActivityAnalytics.dailyProductivity(focusMinutes: 60, tasksDone: 3),
        11,
      );
      expect(
        ActivityAnalytics.dailyProductivity(focusMinutes: 90, tasksDone: 0),
        8,
      ); // 7.5
      expect(
        ActivityAnalytics.dailyProductivity(focusMinutes: 25, tasksDone: 1),
        4,
      ); // 4.08
    });

    test('pearson on known series', () {
      expect(
        ActivityAnalytics.pearson([1, 2, 3], [2, 4, 6]),
        closeTo(1, 1e-12),
      );
      expect(
        ActivityAnalytics.pearson([1, 2, 3], [6, 4, 2]),
        closeTo(-1, 1e-12),
      );
      expect(ActivityAnalytics.pearson([1, 2, 3], [5, 5, 5]), 0);
      expect(
        ActivityAnalytics.pearson([1, 2, 3, 4], [2, 1, 4, 3]),
        closeTo(0.6, 1e-12),
      );
      expect(() => ActivityAnalytics.pearson([1], [1]), throwsArgumentError);
      expect(() => ActivityAnalytics.pearson([1, 2], [1]), throwsArgumentError);
    });

    ChartResult<MoodCorrelation> run(
      int days,
      int Function(int) moodOf,
      int Function(int) doneOf,
    ) {
      final moods = <AnalyticsMood>[];
      final tasks = <AnalyticsTask>[];
      for (var i = 0; i < days; i++) {
        final date = d('2026-03-14').addDays(i);
        moods.add(AnalyticsMood(date: date, mood: moodOf(i)));
        for (var k = 0; k < doneOf(i); k++) {
          tasks.add(task('t$i-$k', done: date.toString()));
        }
      }
      return ActivityAnalytics.moodVsProductivity(
        moods: moods,
        focus: const [],
        tasks: tasks,
        period: p7,
      );
    }

    test('n below 3 returns insufficient', () {
      expect(needs(run(2, (i) => i + 1, (i) => i + 1)), contains('3 days'));
      expect(run(0, (i) => 1, (i) => 1).isInsufficient, isTrue);
    });

    test('days with a mood but no activity do not count', () {
      expect(run(5, (i) => i + 1, (i) => i < 2 ? 1 : 0).isInsufficient, isTrue);
    });

    test('strong positive, weak, and strong negative labels', () {
      final pos = data(run(5, (i) => i + 1, (i) => i + 1));
      expect(pos.r, closeTo(1, 1e-12));
      expect(pos.strength, CorrelationStrength.strongPositive);
      final neg = data(run(5, (i) => i + 1, (i) => 5 - i));
      expect(neg.strength, CorrelationStrength.strongNegative);
      final flat = data(run(5, (i) => 3, (i) => i + 1));
      expect(flat.r, 0);
      expect(flat.strength, CorrelationStrength.weak);
      expect(pos.points.length, 5);
    });

    test('strength thresholds', () {
      MoodCorrelation m(double r) => MoodCorrelation(points: const [], r: r);
      expect(m(0.61).strength, CorrelationStrength.strongPositive);
      expect(m(0.6).strength, CorrelationStrength.moderatePositive);
      expect(m(0.31).strength, CorrelationStrength.moderatePositive);
      expect(m(0.3).strength, CorrelationStrength.weak);
      expect(m(-0.3).strength, CorrelationStrength.moderateNegative);
      expect(m(-0.6).strength, CorrelationStrength.strongNegative);
    });
  });

  group('goal pace', () {
    final goal = AnalyticsGoal(
      id: 'g',
      name: 'Q1',
      start: d('2026-01-01'),
      end: d('2026-03-31'),
      keyResults: const [(current: 50, target: 100), (current: 30, target: 60)],
    );

    test('halfway through with half the work is on pace', () {
      final r = data(ActivityAnalytics.goalPace(goal, d('2026-02-14')));
      // 90 days; 45 days left: time 50%.
      expect(r.timePercent, 50);
      expect(r.progressPercent, 50);
      expect(r.velocity, 1.0);
      expect(r.projectedPercent, 100);
      expect(r.onTrack, isTrue);
      expect(r.daysLeft, 45);
    });

    test('behind pace is not on track', () {
      final slow = AnalyticsGoal(
        id: 'g',
        name: 'Q1',
        start: d('2026-01-01'),
        end: d('2026-03-31'),
        keyResults: const [(current: 10, target: 100)],
      );
      final r = data(ActivityAnalytics.goalPace(slow, d('2026-03-01')));
      expect(r.onTrack, isFalse);
      expect(r.projectedPercent, lessThan(75));
    });

    test('a zero target counts as no progress, and pace is capped at 100', () {
      final g = AnalyticsGoal(
        id: 'g',
        name: 'x',
        start: d('2026-01-01'),
        end: d('2026-01-10'),
        keyResults: const [
          (current: 5, target: 0),
          (current: 300, target: 100),
        ],
      );
      final r = data(ActivityAnalytics.goalPace(g, d('2026-01-05')));
      expect(r.progressPercent, 150);
      expect(r.projectedPercent, 100);
    });

    test('after the end there are no days left', () {
      final r = data(ActivityAnalytics.goalPace(goal, d('2026-05-01')));
      expect(r.daysLeft, 0);
      expect(r.timePercent, 100);
    });

    test('no key results, or not started, is insufficient', () {
      expect(
        ActivityAnalytics.goalPace(
          AnalyticsGoal(
            id: 'g',
            name: 'x',
            start: d('2026-01-01'),
            end: d('2026-02-01'),
            keyResults: const [],
          ),
          today,
        ).isInsufficient,
        isTrue,
      );
      expect(
        ActivityAnalytics.goalPace(goal, d('2025-12-31')).isInsufficient,
        isTrue,
      );
    });
  });

  group('streak summary and daily heatmap', () {
    test('current run counts back from today, or from yesterday', () {
      final s = ActivityAnalytics.streakSummary({
        d('2026-03-17'),
        d('2026-03-18'),
        d('2026-03-19'),
      }, today: today);
      expect(s.current, 3); // today (20th) is open
      expect(s.longest, 3);
      expect(s.lastActive, d('2026-03-19'));
      final withToday = ActivityAnalytics.streakSummary({
        d('2026-03-18'),
        d('2026-03-19'),
        d('2026-03-20'),
      }, today: today);
      expect(withToday.current, 3);
    });

    test('a gap of a day breaks the run', () {
      final s = ActivityAnalytics.streakSummary({
        d('2026-03-10'),
        d('2026-03-11'),
        d('2026-03-12'),
        d('2026-03-15'),
        d('2026-03-16'),
      }, today: today);
      expect(s.current, 0);
      expect(s.longest, 3);
      expect(s.activeDaysInPeriod, 5);
      expect(
        ActivityAnalytics.streakSummary(
          {d('2026-03-10'), d('2026-03-16')},
          today: today,
          period: p7,
        ).activeDaysInPeriod,
        1,
      );
    });

    test('empty and future dates', () {
      final e = ActivityAnalytics.streakSummary(const {}, today: today);
      expect((e.current, e.longest, e.lastActive), (0, 0, null));
      final f = ActivityAnalytics.streakSummary({
        d('2026-04-01'),
      }, today: today);
      expect(f.lastActive, isNull);
    });

    test('the run crosses a month end and a leap day', () {
      final s = ActivityAnalytics.streakSummary({
        d('2028-02-28'),
        d('2028-02-29'),
        d('2028-03-01'),
      }, today: d('2028-03-01'));
      expect(s.current, 3);
    });

    test('heatmap levels by share of the busiest day', () {
      final cells = ActivityAnalytics.dailyHeatmap({
        d('2026-03-14'): 1,
        d('2026-03-15'): 2,
        d('2026-03-16'): 3,
        d('2026-03-17'): 4,
      }, p7);
      expect(cells.length, 7);
      expect(cells.map((c) => c.level).toList(), [2, 3, 4, 4, 0, 0, 0]);
      expect(
        ActivityAnalytics.dailyHeatmap(const {}, p7).every((c) => c.level == 0),
        isTrue,
      );
    });
  });

  group('productivity score', () {
    test('combines the three components with their weights', () {
      final tasks = [
        task('a', created: '2026-03-16', due: '2026-03-18', done: '2026-03-17'),
        task('b', created: '2026-03-16', due: '2026-03-16', done: '2026-03-18'),
        task('c', created: '2026-03-16'),
        task('d', created: '2026-03-16', status: TaskStatus.cancelled),
      ];
      final focus = [
        AnalyticsFocus(date: d('2026-03-16'), minutes: 30),
        AnalyticsFocus(date: d('2026-03-17'), minutes: 10),
        AnalyticsFocus(date: d('2026-03-18'), minutes: 25),
      ];
      final s = data(
        ActivityAnalytics.productivityScore(
          tasks: tasks,
          focus: focus,
          period: p7,
        ),
      );
      expect(s.completionPercent, 67); // 2 of 3
      expect(s.onTimePercent, 50); // a on time, b late
      expect(s.focusDaysPercent, 29); // 2 focus days of 7
      // (67*50 + 50*20 + 29*30) / 100 = 52.2
      expect(s.score, 52);
    });

    test(
      'a component with nothing to measure is dropped and weights rescale',
      () {
        final s = data(
          ActivityAnalytics.productivityScore(
            tasks: [task('a', created: '2026-03-16', done: '2026-03-17')],
            focus: const [],
            period: p7,
          ),
        );
        expect(s.completionPercent, 100);
        expect(s.onTimePercent, isNull); // no due date
        expect(s.focusDaysPercent, isNull);
        expect(s.score, 100);
      },
    );

    test('nothing at all is insufficient', () {
      expect(
        ActivityAnalytics.productivityScore(
          tasks: const [],
          focus: const [],
          period: p7,
        ).isInsufficient,
        isTrue,
      );
    });
  });

  group('monthly report', () {
    final month = LocalMonth(2026, 3);
    test('summarises the month', () {
      final r = data(
        ActivityAnalytics.monthlyReport(
          month: month,
          tasks: [
            task(
              'a',
              created: '2026-03-02',
              done: '2026-03-05',
              category: 'work',
            ),
            task(
              'b',
              created: '2026-03-02',
              done: '2026-03-06',
              category: 'work',
            ),
            task(
              'c',
              created: '2026-03-03',
              done: '2026-03-09',
              category: 'home',
            ),
            task(
              'd',
              created: '2026-03-03',
              done: '2026-03-09',
              category: 'growth',
            ),
            task(
              'e',
              created: '2026-03-04',
              done: '2026-04-02',
              category: 'work',
            ),
            task('f', created: '2026-02-27', status: TaskStatus.cancelled),
          ],
          focus: [
            AnalyticsFocus(date: d('2026-03-05'), minutes: 25),
            AnalyticsFocus(date: d('2026-03-06'), minutes: 50),
            AnalyticsFocus(date: d('2026-04-06'), minutes: 90),
          ],
          moods: [
            AnalyticsMood(date: d('2026-03-05'), mood: 4),
            AnalyticsMood(date: d('2026-03-06'), mood: 5),
          ],
          habitDays: [
            AnalyticsHabitDay(habitId: 'h', date: d('2026-03-05'), done: true),
            AnalyticsHabitDay(habitId: 'h', date: d('2026-03-06'), done: false),
            AnalyticsHabitDay(
              habitId: 'h',
              date: d('2026-03-07'),
              done: false,
              skipped: true,
            ),
          ],
        ),
      );
      expect(r.tasksCreated, 5);
      expect(r.tasksCompleted, 4);
      expect(r.focusMinutes, 75);
      expect(r.focusSessions, 2);
      expect(r.averageMood, 4.5);
      expect(r.moodDays, 2);
      expect(r.habitPercent, 50);
      expect(r.topCategories.map((c) => (c.category, c.count)).toList(), [
        ('work', 2),
        ('growth', 1),
        ('home', 1),
      ]);
    });

    test('an empty month is insufficient', () {
      expect(
        ActivityAnalytics.monthlyReport(
          month: month,
          tasks: const [],
          focus: const [],
          moods: const [],
          habitDays: const [],
        ).isInsufficient,
        isTrue,
      );
    });

    test('mood and habit are null when not logged', () {
      final r = data(
        ActivityAnalytics.monthlyReport(
          month: month,
          tasks: [task('a', created: '2026-03-02')],
          focus: const [],
          moods: const [],
          habitDays: const [],
        ),
      );
      expect(r.averageMood, isNull);
      expect(r.habitPercent, isNull);
      expect(r.topCategories, isEmpty);
    });
  });
}
