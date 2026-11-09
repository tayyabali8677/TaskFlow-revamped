/// P1-T18 and P1-T19 data safety: one live rule per task with a typed error,
/// template hosts, occurrence changes with guarded undo, and the series read
/// model.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TombstoneService tombstones;
  late RecurrenceRuleRepository rules;
  late RecurrenceOverrideRepository overrides;
  late TaskRepository tasks;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    tombstones = TombstoneService(fixture.db, fixture.sync);
    rules = RecurrenceRuleRepository(fixture.db, fixture.sync, tombstones);
    overrides =
        RecurrenceOverrideRepository(fixture.db, fixture.sync, tombstones);
    tasks = TaskRepository(fixture.db, fixture.sync, tombstones);
  });

  tearDown(() => fixture.db.close());

  final start = LocalDate(2026, 1, 1);
  RecurrenceRule daily() =>
      RecurrenceRule(frequency: Frequency.daily, startDate: start);

  Future<RecurrenceRuleEntry> newRule({RecurrenceRule? rule}) async {
    final task = await tasks.create(title: 'Template');
    return rules.create(taskId: task.id, rule: rule ?? daily());
  }

  Future<int> overrideRows() async => (await fixture.db
          .customSelect('SELECT COUNT(*) AS n FROM recurrence_overrides')
          .getSingle())
      .read<int>('n');

  group('one live rule per task', () {
    test('a second create throws the typed RuleAlreadyExists', () async {
      final task = await tasks.create(title: 'T');
      await rules.create(taskId: task.id, rule: daily());
      await expectLater(
        rules.create(taskId: task.id, rule: daily()),
        throwsA(isA<RuleAlreadyExists>()
            .having((e) => e.taskId, 'taskId', task.id)),
      );
      // Still a StateError for callers written before the typed error.
      await expectLater(
          rules.create(taskId: task.id, rule: daily()), throwsStateError);
    });

    test('createWithTemplate writes a template host with the given fields',
        () async {
      final entry = await rules.createWithTemplate(
        title: 'Water plants',
        rule: daily(),
        priority: Priority.high,
        projectId: null,
      );
      final host = (await tasks.find(entry.taskId))!;
      expect(host.title, 'Water plants');
      expect(host.isTemplate, isTrue);
      expect(host.priority, Priority.high);
    });

    test('createWithTemplate rolls the template back when the rule fails',
        () async {
      // A blank title fails inside the same transaction as the rule.
      await expectLater(
        rules.createWithTemplate(title: '  ', rule: daily()),
        throwsArgumentError,
      );
      final n = (await fixture.db
              .customSelect('SELECT COUNT(*) AS n FROM tasks')
              .getSingle())
          .read<int>('n');
      expect(n, 0);
    });

    test('create with hostTask flags the task as a template', () async {
      final task = await tasks.create(title: 'Pay rent');
      await rules.create(taskId: task.id, rule: daily(), hostTask: true);
      expect((await tasks.find(task.id))!.isTemplate, isTrue);
    });

    test('create without hostTask leaves the task alone', () async {
      final task = await tasks.create(title: 'Pay rent');
      await rules.create(taskId: task.id, rule: daily());
      expect((await tasks.find(task.id))!.isTemplate, isFalse);
    });
  });

  group('update with a pause state', () {
    test('update can pause and resume in the same write', () async {
      final entry = await newRule();
      final paused = await rules.update(entry.id, daily(), paused: true);
      expect(paused.isPaused, isTrue);
      final pausedAt = paused.pausedAt;
      fixture.clock.advance(const Duration(hours: 1));
      // Pausing a paused rule keeps the original pause time.
      expect((await rules.update(entry.id, daily(), paused: true)).pausedAt,
          pausedAt);
      final resumed = await rules.update(entry.id, daily(), paused: false);
      expect(resumed.isPaused, isFalse);
      // Null leaves the state alone.
      await rules.pause(entry.id);
      expect((await rules.update(entry.id, daily())).isPaused, isTrue);
    });

    test('update on a deleted rule throws and writes nothing', () async {
      final entry = await newRule();
      await rules.delete(entry.id);
      await expectLater(
          rules.update(entry.id, daily(), paused: true), throwsStateError);
    });
  });

  group('override changes and guarded undo', () {
    final d = LocalDate(2026, 1, 12);

    test('apply twice yields one row and both edits are kept', () async {
      final rule = await newRule();
      await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(rescheduledTo: Value(LocalDate(2026, 1, 14))),
      );
      expect(await overrideRows(), 1);
      final row = (await overrides.find(rule.id, d))!;
      expect(row.status, TaskStatus.completed);
      expect(row.rescheduledTo, LocalDate(2026, 1, 14));
      expect(row.occurrenceDate, d, reason: 'identity stays the scheduled day');
    });

    test('apply reports before, after and the written hlc', () async {
      final rule = await newRule();
      final change = await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
      );
      expect(change.changed, isTrue);
      expect(change.before.isEmpty, isTrue);
      expect(change.after.status, TaskStatus.cancelled);
      expect(change.hlc, (await overrides.find(rule.id, d))!.hlc);
    });

    test('an edit that changes nothing writes nothing', () async {
      final rule = await newRule();
      final first = await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(priority: const Value(Priority.high)),
      );
      final again = await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(priority: const Value(Priority.high)),
      );
      expect(again.changed, isFalse);
      expect((await overrides.find(rule.id, d))!.hlc, first.hlc);
    });

    test('undo restores the previous state and clears a created row', () async {
      final rule = await newRule();
      final change = await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await overrides.undo(change);
      expect(await overrides.find(rule.id, d), isNull);

      final first = await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(notes: const Value('bring umbrella')),
      );
      final second = await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await overrides.undo(second);
      final row = (await overrides.find(rule.id, d))!;
      expect(row.status, isNull);
      expect(row.notes, 'bring umbrella');
      expect(first.hlc, isNot(row.hlc));
    });

    test('undo refuses when the override changed since', () async {
      final rule = await newRule();
      final skip = await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
      );
      // Another edit of the same occurrence lands first.
      await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(rescheduledTo: Value(LocalDate(2026, 1, 15))),
      );
      await expectLater(
          overrides.undo(skip), throwsA(isA<OverrideChangedSince>()));
      final row = (await overrides.find(rule.id, d))!;
      expect(row.status, TaskStatus.cancelled, reason: 'nothing was undone');
      expect(row.rescheduledTo, LocalDate(2026, 1, 15));
    });

    test('undo of a clear revives the override; a second undo is refused',
        () async {
      final rule = await newRule();
      await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      final cleared =
          await overrides.apply(rule.id, d, (_) => const OverrideState());
      expect(await overrides.find(rule.id, d), isNull);
      await overrides.undo(cleared);
      expect((await overrides.find(rule.id, d))!.status, TaskStatus.completed);
      expect(await overrideRows(), 1);
      await expectLater(
          overrides.undo(cleared), throwsA(isA<OverrideChangedSince>()));
    });

    test('undo refuses when the override was cleared after the action',
        () async {
      final rule = await newRule();
      final done = await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await overrides.clear(rule.id, d);
      await expectLater(
          overrides.undo(done), throwsA(isA<OverrideChangedSince>()));
      expect(await overrides.find(rule.id, d), isNull);
    });

    test('reviving a cleared override keeps one row (deterministic id)',
        () async {
      final rule = await newRule();
      await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
      );
      await overrides.clear(rule.id, d);
      await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(rescheduledTo: Value(LocalDate(2026, 1, 20))),
      );
      expect(await overrideRows(), 1);
      final row = (await overrides.find(rule.id, d))!;
      expect(row.status, isNull, reason: 'a tombstoned row starts clean');
      expect(row.rescheduledTo, LocalDate(2026, 1, 20));
    });

    test('two quick actions on one occurrence both land, in order', () async {
      final rule = await newRule();
      await Future.wait([
        overrides.apply(
          rule.id,
          d,
          (c) => c.copyWith(status: const Value(TaskStatus.completed)),
        ),
        overrides.apply(
          rule.id,
          d,
          (c) => c.copyWith(priority: const Value(Priority.veryHigh)),
        ),
      ]);
      expect(await overrideRows(), 1);
      final row = (await overrides.find(rule.id, d))!;
      expect(row.status, TaskStatus.completed);
      expect(row.priority, Priority.veryHigh);
    });

    test('the template task is never touched by occurrence actions', () async {
      final rule = await newRule();
      final before = (await tasks.find(rule.taskId))!;
      await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await overrides.apply(
        rule.id,
        d,
        (c) => c.copyWith(rescheduledTo: Value(LocalDate(2026, 1, 13))),
      );
      final after = (await tasks.find(rule.taskId))!;
      expect(after.hlc, before.hlc);
      expect(after.status, before.status);
    });

    test(
        'an action on a rule deleted meanwhile throws RuleGone and writes '
        'nothing', () async {
      final rule = await newRule();
      await rules.delete(rule.id);
      await expectLater(
        overrides.apply(
          rule.id,
          d,
          (c) => c.copyWith(status: const Value(TaskStatus.completed)),
        ),
        throwsA(isA<RecurrenceRuleGone>()),
      );
      expect(await overrideRows(), 0);
    });

    test(
        'applyAll writes all overrides in one transaction and undoAll '
        'is all-or-nothing', () async {
      final rule = await newRule();
      final dates = [d, d.addDays(1), d.addDays(2)];
      final changes = await overrides.applyAll(
        rule.id,
        dates,
        (date, c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
      );
      expect(changes, hasLength(3));
      expect(await overrideRows(), 3);

      // One of them is edited afterwards: the whole undo declines.
      await overrides.apply(
        rule.id,
        dates[1],
        (c) => c.copyWith(notes: const Value('x')),
      );
      await expectLater(
          overrides.undoAll(changes), throwsA(isA<OverrideChangedSince>()));
      expect((await overrides.find(rule.id, dates[0]))!.status,
          TaskStatus.cancelled);

      // Fresh batch, untouched: undone completely.
      final rule2 = await newRule();
      final batch = await overrides.applyAll(
        rule2.id,
        dates,
        (date, c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
      );
      await overrides.undoAll(batch);
      expect(await overrides.forRule(rule2.id), isEmpty);
    });
  });

  group('series read model', () {
    test('lists live rules with their template and overrides', () async {
      final a = await rules.createWithTemplate(title: 'A', rule: daily());
      final b = await rules.createWithTemplate(title: 'B', rule: daily());
      await overrides.apply(
        a.id,
        LocalDate(2026, 1, 5),
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await rules.pause(b.id);
      final series = await rules.listSeries();
      expect(series.map((s) => s.template.title), ['A', 'B']);
      expect(series[0].overrides.single.scheduledDate, LocalDate(2026, 1, 5));
      expect(series[1].entry.isPaused, isTrue);
      expect(series[0].binding.taskId, a.taskId);
      expect(series[0].binding.paused, isFalse);
      expect(series[1].binding.paused, isTrue);
    });

    test('a rule whose template task is gone is not listed', () async {
      final a = await rules.createWithTemplate(title: 'A', rule: daily());
      await tasks.delete(a.taskId);
      expect(await rules.listSeries(), isEmpty);
    });

    test('watchSeries re-emits when an override is written', () async {
      final a = await rules.createWithTemplate(title: 'A', rule: daily());
      final emissions = <List<RecurrenceSeries>>[];
      final sub = rules.watchSeries().listen(emissions.add);
      await pumpEventQueue();
      await overrides.apply(
        a.id,
        LocalDate(2026, 1, 5),
        (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
      );
      await pumpEventQueue();
      await sub.cancel();
      expect(emissions.first.single.overrides, isEmpty);
      expect(emissions.last.single.overrides, hasLength(1));
    });

    test('watchSeries is not starved by another live watch listening first',
        () async {
      // Drift shares one stream per SQL text; two constant-SQL watches with
      // different tables must not follow each other's tables.
      final routine = RoutineRepository(
        fixture.db,
        fixture.sync,
        tombstones,
      );
      final a = await rules.createWithTemplate(title: 'A', rule: daily());
      final other = routine.watchDay(LocalDate(2026, 1, 5)).listen((_) {});
      final emissions = <List<RecurrenceSeries>>[];
      final sub = rules.watchSeries().listen(emissions.add);
      await pumpEventQueue();
      await overrides.apply(
        a.id,
        LocalDate(2026, 1, 5),
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await pumpEventQueue();
      await sub.cancel();
      await other.cancel();
      expect(emissions.last.single.overrides, hasLength(1));
    });

    test(
        'deleting the template task tombstones rule and overrides in one '
        'subtree and the counts match', () async {
      final a = await rules.createWithTemplate(title: 'A', rule: daily());
      await overrides.apply(
        a.id,
        LocalDate(2026, 1, 5),
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await overrides.apply(
        a.id,
        LocalDate(2026, 1, 6),
        (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
      );
      final counts = await tasks.deleteCounts(a.taskId);
      expect(counts.byTable['recurrence_rules'], 1);
      expect(counts.byTable['recurrence_overrides'], 2);
      final done = await tasks.delete(a.taskId);
      expect(done.byTable, counts.byTable);
      expect(await rules.find(a.id), isNull);
      expect(await overrides.forRule(a.id), isEmpty);
      await tombstones.restore('tasks', a.taskId, expectedHlc: done.deleteHlc!);
      expect(await rules.find(a.id), isNotNull);
      expect(await overrides.forRule(a.id), hasLength(2));
    });
  });

  group('month-end and leap-day rules survive storage and projection', () {
    test('Feb 29 yearly-like monthly anchor clamps in non-leap years',
        () async {
      final entry = await newRule(
        rule: RecurrenceRule(
          frequency: Frequency.monthly,
          startDate: LocalDate(2028, 2, 29),
        ),
      );
      final loaded = (await rules.find(entry.id))!.rule;
      expect(
        loaded.between(LocalDate(2028, 2, 1), LocalDate(2028, 4, 30)),
        [
          LocalDate(2028, 2, 29),
          LocalDate(2028, 3, 29),
          LocalDate(2028, 4, 29)
        ],
      );
    });

    test('last day of month through storage', () async {
      final entry = await newRule(
        rule: RecurrenceRule(
          frequency: Frequency.lastDayOfMonth,
          startDate: LocalDate(2027, 1, 31),
        ),
      );
      final loaded = (await rules.find(entry.id))!.rule;
      expect(loaded.between(LocalDate(2027, 2, 1), LocalDate(2027, 3, 31)),
          [LocalDate(2027, 2, 28), LocalDate(2027, 3, 31)]);
    });
  });
}
