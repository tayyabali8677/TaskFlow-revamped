import 'dart:io';
import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

/// Golden test: one fixed 120-day dataset, every calculator rendered to text,
/// compared with `test/golden/analytics_report.txt`.
///
/// The dataset is built from formulas, not a random generator, so it can never
/// drift with a Dart release. To regenerate after an intended change:
///
///     UPDATE_GOLDENS=1 dart test test/analytics_golden_test.dart
///
/// and review the diff by hand. The report must be identical whatever the
/// machine's timezone: nothing here may read a clock or a zone.
LocalDate d(String iso) => LocalDate.parse(iso);

final today = d('2026-06-15'); // a Monday
final first = d('2026-02-16'); // 120 days earlier

List<AnalyticsTask> tasks() {
  final out = <AnalyticsTask>[];
  for (var i = 0; i < 120; i++) {
    final created = first.addDays(i);
    for (var k = 0; k < 1 + i % 3; k++) {
      final n = i * 3 + k;
      final done = n % 4 != 0 && n % 7 != 3;
      final cancelled = n % 11 == 0;
      final due = created.addDays(2 + n % 5);
      final completedOn = created.addDays(n % 6);
      out.add(
        AnalyticsTask(
          id: 't$n',
          status: cancelled
              ? TaskStatus.cancelled
              : done
                  ? TaskStatus.completed
                  : (n % 2 == 0 ? TaskStatus.pending : TaskStatus.inProgress),
          priority: Priority.values[n % 5],
          createdOn: created,
          dueDate: n % 5 == 4 ? null : due,
          completedOn: done && !cancelled && !completedOn.isAfter(today)
              ? completedOn
              : null,
          completedHour: done ? (7 + (n * 5) % 15) : null,
          estimateMinutes: n % 3 == 0 ? 30 + (n % 4) * 15 : null,
          loggedMinutes: n % 2 == 0 ? 20 + (n * 7) % 70 : 0,
          projectId: ['alpha', 'beta', 'gamma'][n % 3],
          areaId: n % 4 == 0 ? null : ['work', 'home'][n % 2],
          category: ['work', 'home', 'growth', 'health'][n % 4],
        ),
      );
    }
  }
  return out;
}

List<AnalyticsFocus> focus() => [
      for (var i = 0; i < 120; i++)
        if (i % 3 != 2)
          for (var k = 0; k <= i % 2; k++)
            AnalyticsFocus(
              date: first.addDays(i),
              minutes: 25 + (i * 11 + k * 17) % 50,
              projectId: ['alpha', 'beta', 'gamma'][(i + k) % 3],
            ),
    ];

List<AnalyticsMood> moods() => [
      for (var i = 0; i < 120; i += 2)
        AnalyticsMood(date: first.addDays(i), mood: 1 + (i * 3) % 5),
    ];

List<AnalyticsHabitDay> habitDays() => [
      for (var i = 0; i < 120; i++)
        for (final h in ['h1', 'h2', 'h3'])
          if ((i + h.codeUnitAt(1)) % 5 != 0)
            AnalyticsHabitDay(
              habitId: h,
              date: first.addDays(i),
              done: (i * 7 + h.codeUnitAt(1)) % 4 != 0,
              skipped: (i + h.codeUnitAt(1)) % 13 == 0,
            ),
    ];

String render() {
  final b = StringBuffer();
  final t = tasks();
  final f = focus();
  final p30 = AnalyticsPeriod.preset(PeriodKind.last30, today: today);
  final p90 = AnalyticsPeriod.preset(PeriodKind.last90, today: today);
  final p7 = AnalyticsPeriod.preset(PeriodKind.last7, today: today);
  void h(String s) => b.writeln('\n== $s');
  void line(Object? s) => b.writeln(s);

  h('period');
  line(
      '30D ${p30.start}..${p30.end}; previous ${p30.previous.start}..${p30.previous.end}');

  h('completion rate 30D / previous');
  for (final p in [p30, p30.previous]) {
    final r = TaskAnalytics.completionRate(t, p);
    line(switch (r) {
      ChartData(:final data) =>
        '${data.completed}/${data.total} = ${data.percent}%',
      ChartInsufficient(:final needs) => 'needs $needs',
    });
  }

  h('completion trend 90D weekly');
  final trend = TaskAnalytics.completionTrend(t, p90).dataOrNull!;
  for (final p in trend) {
    line('${p.bucket.start}..${p.bucket.end}${p.bucket.isPartial ? '*' : ''} '
        'created ${p.created} done ${p.completed} rate ${p.ratePercent}%');
  }

  h('weekly velocity (12 weeks)');
  final v = TaskAnalytics.weeklyVelocity(t, today: today);
  line(v.map((x) => x.count).join(' '));
  line('average ${TaskAnalytics.averageVelocity(v).toStringAsFixed(2)}');

  h('status and priority 90D');
  for (final s in TaskAnalytics.statusDistribution(t, p90).dataOrNull!) {
    line('${s.key.dbValue} ${s.count} ${s.percent}%');
  }
  for (final s in TaskAnalytics.priorityDistribution(t, p90).dataOrNull!) {
    line('${s.key.dbValue} ${s.count} ${s.percent}%');
  }

  h('time per priority 90D');
  for (final s in TaskAnalytics.timePerPriority(t, p90).dataOrNull!) {
    line(
        '${s.priority.dbValue} avg ${s.avgMinutes} n ${s.taskCount} total ${s.totalMinutes}');
  }

  h('estimate accuracy 90D');
  final e = TaskAnalytics.estimateAccuracy(t, p90).dataOrNull!;
  line('n ${e.total} over ${e.over} on ${e.onTrack} under ${e.under} '
      'score ${e.accuracyScore} variance ${e.varianceMinutes}');

  h('late completion 90D');
  final late = TaskAnalytics.lateCompletionRate(t, p90).dataOrNull!;
  line('${late.completed}/${late.total} = ${late.percent}%');

  h('hourly heatmap 90D');
  final hm = TaskAnalytics.hourlyHeatmap(t, p90).dataOrNull!;
  line(
      'total ${hm.total} max ${hm.max} peak hour ${hm.peakHour} peak weekday ${hm.peakWeekday}');
  for (var w = 0; w < 7; w++) {
    line(hm.grid[w].join(','));
  }

  h('burndown 7D');
  for (final x in TaskAnalytics.burndown(t, p7).dataOrNull!) {
    line('${x.date} remaining ${x.remaining} ideal ${x.ideal}');
  }

  h('time per project / area 30D');
  final entries = [
    for (final s in f)
      AnalyticsTimeEntry(
        date: s.date,
        minutes: s.minutes,
        projectId: s.projectId,
        areaId: s.projectId == 'gamma' ? null : 'work',
      ),
  ];
  for (final s in TaskAnalytics.timePerProject(entries, p30).dataOrNull!) {
    line('project ${s.id} ${s.minutes} ${s.percent}%');
  }
  for (final s in TaskAnalytics.timePerArea(entries, p30).dataOrNull!) {
    line('area ${s.id} ${s.minutes} ${s.percent}%');
  }

  h('focus totals 30D');
  final ft = ActivityAnalytics.focusTotals(f, p30).dataOrNull!;
  line(
      'total ${ft.totalMinutes} sessions ${ft.sessions} active ${ft.activeDays} '
      'best ${ft.bestDayMinutes} on ${ft.bestDay} avg session ${ft.averageSessionMinutes}');
  line('by weekday ${ft.minutesByWeekday.join(' ')}');
  line(
      'vs previous ${ActivityAnalytics.compare(p30, (p) => ActivityAnalytics.focusMinutes(f, p)).percentChange?.toStringAsFixed(1)}%');

  h('habit rates 30D');
  final hr = ActivityAnalytics.habitRates(habitDays(), p30).dataOrNull!;
  line('overall ${hr.done}/${hr.eligible} = ${hr.percent}%');
  for (final x in hr.perHabit) {
    line('${x.habitId} ${x.done}/${x.eligible} ${x.percent}%');
  }

  h('mood vs productivity 90D');
  final mc = ActivityAnalytics.moodVsProductivity(
    moods: moods(),
    focus: f,
    tasks: t,
    period: p90,
  ).dataOrNull!;
  line(
      'points ${mc.points.length} r ${mc.r.toStringAsFixed(4)} ${mc.strength.name}');

  h('goal pace');
  final gp = ActivityAnalytics.goalPace(
    AnalyticsGoal(
      id: 'g',
      name: 'Q2',
      start: d('2026-04-01'),
      end: d('2026-06-30'),
      keyResults: const [
        (current: 40, target: 100),
        (current: 7, target: 12),
        (current: 0, target: 5),
      ],
    ),
    today,
  ).dataOrNull!;
  line('progress ${gp.progressPercent}% time ${gp.timePercent}% velocity '
      '${gp.velocity.toStringAsFixed(3)} projected ${gp.projectedPercent}% '
      'onTrack ${gp.onTrack} left ${gp.daysLeft}');

  h('streaks');
  final active = <LocalDate>{
    for (final x in t)
      if (x.completedOn != null) x.completedOn!,
  };
  final ss = ActivityAnalytics.streakSummary(active, today: today, period: p30);
  line(
      'current ${ss.current} longest ${ss.longest} last ${ss.lastActive} in30 ${ss.activeDaysInPeriod}');

  h('daily heatmap 7D');
  final counts = <LocalDate, int>{};
  for (final x in t) {
    if (x.completedOn != null) {
      counts[x.completedOn!] = (counts[x.completedOn!] ?? 0) + 1;
    }
  }
  line(ActivityAnalytics.dailyHeatmap(counts, p7)
      .map((c) => '${c.count}:${c.level}')
      .join(' '));

  h('productivity score 30D');
  final ps =
      ActivityAnalytics.productivityScore(tasks: t, focus: f, period: p30)
          .dataOrNull!;
  line(
      'score ${ps.score} completion ${ps.completionPercent} onTime ${ps.onTimePercent} focusDays ${ps.focusDaysPercent}');

  h('monthly report May 2026');
  final mr = ActivityAnalytics.monthlyReport(
    month: LocalMonth(2026, 5),
    tasks: t,
    focus: f,
    moods: moods(),
    habitDays: habitDays(),
  ).dataOrNull!;
  line(
      'created ${mr.tasksCreated} completed ${mr.tasksCompleted} focus ${mr.focusMinutes}/${mr.focusSessions} '
      'mood ${mr.averageMood?.toStringAsFixed(2)} (${mr.moodDays}) habit ${mr.habitPercent}% '
      'top ${mr.topCategories.map((c) => '${c.category}:${c.count}').join(',')}');
  return b.toString();
}

void main() {
  final goldenFile = File('test/golden/analytics_report.txt');

  test('the report matches the golden file', () {
    final actual = render();
    if (Platform.environment['UPDATE_GOLDENS'] == '1') {
      goldenFile.createSync(recursive: true);
      goldenFile.writeAsStringSync(actual);
    }
    expect(
      actual,
      goldenFile.readAsStringSync(),
      reason: 'run UPDATE_GOLDENS=1 dart test test/analytics_golden_test.dart '
          'if the change is intended',
    );
  });

  group('property: periods and buckets (seeded)', () {
    for (var seed = 0; seed < 40; seed++) {
      test('seed $seed', () {
        final rnd = Random(seed);
        final start = LocalDate(2024, 1, 1).addDays(rnd.nextInt(900));
        final len = 1 + rnd.nextInt(400);
        final p = AnalyticsPeriod.custom(start, start.addDays(len - 1));
        expect(p.days, len);
        // The previous period is adjacent and equally long.
        expect(p.previous.end.addDays(1), p.start);
        expect(p.previous.days, len);
        for (final size in BucketSize.values) {
          for (final ws in [WeekStart.monday, WeekStart.sunday]) {
            final buckets = bucketsFor(p, size, weekStart: ws);
            // Buckets tile the period exactly: contiguous, no gap, no overlap.
            expect(buckets.first.start, p.start);
            expect(buckets.last.end, p.end);
            for (var i = 1; i < buckets.length; i++) {
              expect(buckets[i - 1].end.addDays(1), buckets[i].start);
            }
            final covered = buckets.fold<int>(
                0, (s, b) => s + b.start.daysUntil(b.end) + 1);
            expect(covered, len);
          }
        }
      });
    }
  });
}
