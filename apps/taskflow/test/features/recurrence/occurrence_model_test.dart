/// Which occurrences each list shows, and that counts equal lists.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/recurrence/occurrence_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'series_fixture.dart';

void main() {
  late SeriesWorld w;
  final today = LocalDate(2026, 11, 2); // a Monday

  setUp(() async => w = await SeriesWorld.open());
  tearDown(() => w.close());

  RecurrenceRule daily(LocalDate start) =>
      RecurrenceRule(frequency: Frequency.daily, startDate: start);

  test('Today lists open occurrences up to today, Upcoming the next 30 days',
      () async {
    await w.add('Water plants', daily(today.addDays(-2)));
    final t = await w.list(SmartView.today, today);
    expect(t.items.map((i) => i.effectiveDate), [
      today.addDays(-2),
      today.addDays(-1),
      today,
    ]);
    final u = await w.list(SmartView.upcoming, today);
    expect(u.items, hasLength(30));
    expect(u.items.first.effectiveDate, today.addDays(1));
    expect(u.items.last.effectiveDate, today.addDays(30));
    // Nothing for the views that are about sorting, not dates.
    for (final v in [SmartView.inbox, SmartView.anytime, SmartView.someday]) {
      expect((await w.list(v, today)).isEmpty, isTrue, reason: '$v');
    }
  });

  test('completing leaves the next; skipping removes only that one', () async {
    final rule = await w.add('Standup', daily(today));
    await w.overrides.apply(
      rule.id,
      today,
      (c) => c.copyWith(status: const Value(TaskStatus.completed)),
    );
    expect((await w.list(SmartView.today, today)).isEmpty, isTrue);
    final upcoming = await w.list(SmartView.upcoming, today);
    expect(upcoming.items.first.effectiveDate, today.addDays(1));

    await w.overrides.apply(
      rule.id,
      today.addDays(1),
      (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
    );
    final after = await w.list(SmartView.upcoming, today);
    expect(after.items.first.effectiveDate, today.addDays(2));
  });

  test('a rescheduled occurrence lands on the new day, identity unchanged',
      () async {
    final rule = await w.add('Review', daily(today));
    await w.overrides.apply(
      rule.id,
      today,
      (c) => c.copyWith(rescheduledTo: Value(today.addDays(3))),
    );
    final todays = await w.list(SmartView.today, today);
    expect(todays.isEmpty, isTrue);
    final up = await w.list(SmartView.upcoming, today);
    final moved = up.items.firstWhere((i) => i.scheduledDate == today);
    expect(moved.effectiveDate, today.addDays(3));
    expect(moved.isRescheduled, isTrue);
    expect(moved.hasOverride, isTrue);
    expect(moved.key, '${rule.id}|$today');
  });

  test('a paused rule shows nothing; resuming brings it back', () async {
    final rule = await w.add('Pay rent', daily(today));
    await w.rules.pause(rule.id);
    expect((await w.list(SmartView.today, today)).isEmpty, isTrue);
    await w.rules.resume(rule.id);
    expect((await w.list(SmartView.today, today)).items, hasLength(1));
  });

  test('the template host never appears as a task', () async {
    await w.add('Template only', daily(today));
    final counts = await w.tasks.countsBySmartView(today);
    expect(counts.values.fold<int>(0, (a, b) => a + b), 0);
  });

  test('old open occurrences collapse into one overdue row', () async {
    // Daily since 100 days ago, never touched.
    final rule = await w.add('Stretch', daily(today.addDays(-100)));
    final list = await w.list(SmartView.today, today);
    // 31 rows (30 days back through today), the other 70 are collapsed.
    expect(list.items, hasLength(31));
    expect(list.older.count, 70);
    expect(list.older.datesByRule[rule.id]!.first, today.addDays(-100));
    expect(list.older.datesByRule[rule.id]!.last, today.addDays(-31));
    expect(list.openCount, 101);
  });

  test('a skipped or completed old occurrence is not counted as overdue',
      () async {
    final rule = await w.add('Stretch', daily(today.addDays(-40)));
    await w.overrides.apply(
      rule.id,
      today.addDays(-40),
      (c) => c.copyWith(status: const Value(TaskStatus.completed)),
    );
    await w.overrides.apply(
      rule.id,
      today.addDays(-35),
      (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
    );
    final list = await w.list(SmartView.today, today);
    // Older: -40..-31 is 10 days, minus the two closed ones.
    expect(list.older.count, 8);
  });

  test(
      'an old occurrence rescheduled into the window is listed, not '
      'collapsed', () async {
    final rule = await w.add('Stretch', daily(today.addDays(-40)));
    await w.overrides.apply(
      rule.id,
      today.addDays(-40),
      (c) => c.copyWith(rescheduledTo: Value(today)),
    );
    final list = await w.list(SmartView.today, today);
    expect(
      list.items.where((i) => i.scheduledDate == today.addDays(-40)),
      hasLength(1),
    );
    expect(
        list.older.datesByRule[rule.id], isNot(contains(today.addDays(-40))));
  });

  test('a filter narrows rows and drops the collapsed row', () async {
    await w.add('Stretch', daily(today.addDays(-100)));
    await w.add('Read', daily(today));
    final list = await w.list(
      SmartView.today,
      today,
      filter: const OccurrenceFilter(text: 'read'),
    );
    expect(list.items.map((i) => i.title), ['Read']);
    expect(list.older.isEmpty, isTrue);
    final byPriority = await w.list(
      SmartView.today,
      today,
      filter: const OccurrenceFilter(priorities: {Priority.high}),
    );
    expect(byPriority.items, isEmpty);
  });

  test('an occurrence priority override changes its priority only', () async {
    final rule = await w.add('Read', daily(today), priority: Priority.low);
    await w.overrides.apply(
      rule.id,
      today,
      (c) => c.copyWith(priority: const Value(Priority.high)),
    );
    final list = await w.list(SmartView.today, today);
    expect(list.items.single.priority, Priority.high);
    final tomorrow = (await w.list(SmartView.upcoming, today)).items.first;
    expect(tomorrow.priority, Priority.low);
  });

  test('month-end: monthly on the 31st lands on the last day of short months',
      () async {
    await w.add(
      'Report',
      RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: LocalDate(2026, 1, 31),
      ),
    );
    final feb = await w.list(SmartView.upcoming, LocalDate(2026, 2, 1));
    expect(feb.items.map((i) => i.effectiveDate), [LocalDate(2026, 2, 28)]);
  });

  test('Feb 29: a rule anchored on a leap day clamps in other years', () async {
    await w.add(
      'Leap',
      RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: LocalDate(2028, 2, 29),
      ),
    );
    final y = await w.list(SmartView.upcoming, LocalDate(2029, 1, 31));
    expect(y.items.map((i) => i.effectiveDate), [LocalDate(2029, 2, 28)]);
  });

  test('a floating local time is not shifted by the projection', () async {
    final entry = await w.add('Call', daily(today));
    await w.tasks.update(entry.taskId, dueTimeMinute: const Value(9 * 60 + 30));
    final list = await w.list(SmartView.today, today);
    expect(list.items.single.dueTimeMinute, 9 * 60 + 30);
  });

  test('100 rules over the Today window build quickly', () async {
    for (var i = 0; i < 100; i++) {
      await w.add(
        'Rule $i',
        RecurrenceRule(
          frequency: Frequency.values[i % 6],
          startDate: today.addDays(-200),
        ),
      );
    }
    final series = await w.series();
    // Best of five, like the other timing tests: a loaded machine slows one
    // run, not all five. Two full builds including the collapsed-overdue count.
    var best = 1 << 30;
    late OccurrenceList today1;
    late OccurrenceList all;
    for (var run = 0; run < 5; run++) {
      final sw = Stopwatch()..start();
      today1 = occurrencesFor(
        series: series,
        view: SmartView.today,
        today: today,
      );
      all = occurrencesFor(
        series: series,
        view: SmartView.all,
        today: today,
      );
      sw.stop();
      if (sw.elapsedMilliseconds < best) best = sw.elapsedMilliseconds;
    }
    expect(today1.openCount, greaterThan(100));
    expect(all.openCount, greaterThan(today1.openCount));
    // Typical best is about 24 ms; the regression this guards (an unoptimised
    // scan) was 78 ms. 60 ms leaves room for a slow machine.
    expect(best, lessThan(60), reason: 'best of five builds: $best ms');
  });
}
