/// The template host's lifecycle: deleting a rule ("stop repeating, keep the
/// task") makes the host a normal task again in the same transaction, Undo
/// hides it again, and nothing half-happens when a write fails.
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
  late SubtaskRepository subtasks;
  late TagRepository tags;
  late TaskTagRepository links;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    tombstones = TombstoneService(fixture.db, fixture.sync);
    rules = RecurrenceRuleRepository(fixture.db, fixture.sync, tombstones);
    overrides =
        RecurrenceOverrideRepository(fixture.db, fixture.sync, tombstones);
    tasks = TaskRepository(fixture.db, fixture.sync, tombstones);
    subtasks = SubtaskRepository(fixture.db, fixture.sync, tombstones);
    tags = TagRepository(fixture.db, fixture.sync, tombstones);
    links = TaskTagRepository(fixture.db, fixture.sync, tombstones);
  });

  tearDown(() => fixture.db.close());

  final start = LocalDate(2026, 1, 1);
  final today = LocalDate(2026, 3, 1);
  final d1 = LocalDate(2026, 1, 2);
  RecurrenceRule daily() =>
      RecurrenceRule(frequency: Frequency.daily, startDate: start);

  /// A task with notes, a subtask and a tag, hosting a rule with one override.
  Future<({TaskRow task, RecurrenceRuleEntry rule})> hosted({
    bool hostTask = true,
  }) async {
    final task = await tasks.create(title: 'Pay rent', notes: 'Bank details');
    await subtasks.create(taskId: task.id, title: 'Check amount');
    final tag = await tags.create(name: 'money');
    await links.add(taskId: task.id, tagId: tag.id);
    final rule =
        await rules.create(taskId: task.id, rule: daily(), hostTask: hostTask);
    await overrides.apply(
      rule.id,
      d1,
      (c) => c.copyWith(priority: const Value(Priority.high)),
    );
    return (task: task, rule: rule);
  }

  Future<List<String>> visibleIds() async => [
        for (final t
            in await tasks.watchSmartView(SmartView.all, today: today).first)
          t.id,
      ];

  Future<int> liveCount(String table) async => (await fixture.db
          .customSelect(
              'SELECT COUNT(*) AS n FROM $table WHERE deleted_at IS NULL')
          .getSingle())
      .read<int>('n');

  Future<void> failOnTasksUpdate() => fixture.db.customStatement(
        'CREATE TRIGGER injected BEFORE UPDATE ON tasks '
        "BEGIN SELECT RAISE(ABORT, 'injected'); END",
      );

  group('deleting a rule un-hosts the task', () {
    test('the host is a visible task again with all its data intact', () async {
      final h = await hosted();
      expect(await visibleIds(), isNot(contains(h.task.id)));
      final before = (await tasks.find(h.task.id))!;

      final removal = await rules.delete(h.rule.id);

      expect(removal.hostCleared, isTrue);
      final host = (await tasks.find(h.task.id))!;
      expect(host.isTemplate, isFalse);
      expect(host.hlc, isNot(before.hlc), reason: 'a stamped write');
      expect(host.title, 'Pay rent');
      expect(host.notes, 'Bank details');
      expect(await visibleIds(), contains(h.task.id));
      expect(await liveCount('subtasks'), 1);
      expect(await liveCount('task_tags'), 1);
      expect(await rules.forTask(h.task.id), isNull);
      expect(await liveCount('recurrence_overrides'), 0);
    });

    test('the removal reports the overrides that went with the rule', () async {
      final h = await hosted();
      final counts = await rules.deleteCounts(h.rule.id);
      expect(counts.byTable['recurrence_rules'], 1);
      expect(counts.byTable['recurrence_overrides'], 1);
      expect(counts.byTable.containsKey('tasks'), isFalse);
      final removal = await rules.delete(h.rule.id);
      expect(removal.counts.byTable, counts.byTable);
    });

    test('a rule on a task that was never hidden leaves it alone', () async {
      final h = await hosted(hostTask: false);
      final before = (await tasks.find(h.task.id))!;
      final removal = await rules.delete(h.rule.id);
      expect(removal.hostCleared, isFalse);
      expect((await tasks.find(h.task.id))!.hlc, before.hlc);
    });

    test('deleting a rule that is already gone throws and writes nothing',
        () async {
      final h = await hosted();
      await rules.delete(h.rule.id);
      final host = (await tasks.find(h.task.id))!;
      await expectLater(
          rules.delete(h.rule.id), throwsA(isA<RecurrenceRuleGone>()));
      expect((await tasks.find(h.task.id))!.hlc, host.hlc);
    });

    test('a failing host write leaves rule, overrides and host unchanged',
        () async {
      final h = await hosted();
      await failOnTasksUpdate();
      await expectLater(rules.delete(h.rule.id), throwsA(anything));
      await fixture.db.customStatement('DROP TRIGGER injected');
      expect(await rules.forTask(h.task.id), isNotNull);
      expect(await liveCount('recurrence_overrides'), 1);
      expect((await tasks.find(h.task.id))!.isTemplate, isTrue);
      expect(await visibleIds(), isNot(contains(h.task.id)));
    });

    test('pause and resume leave the host hidden and unwritten', () async {
      final h = await hosted();
      final before = (await tasks.find(h.task.id))!;
      await rules.pause(h.rule.id);
      expect((await tasks.find(h.task.id))!.hlc, before.hlc);
      expect((await tasks.find(h.task.id))!.isTemplate, isTrue);
      await rules.resume(h.rule.id);
      expect((await tasks.find(h.task.id))!.isTemplate, isTrue);
      expect(await visibleIds(), isNot(contains(h.task.id)));
    });
  });

  group('undoing a rule deletion', () {
    test('revives the rule and its overrides and hides the host again',
        () async {
      final h = await hosted();
      final removal = await rules.delete(h.rule.id);
      await rules.restore(removal);

      expect(await rules.forTask(h.task.id), isNotNull);
      expect(await liveCount('recurrence_overrides'), 1);
      expect((await tasks.find(h.task.id))!.isTemplate, isTrue);
      expect(await visibleIds(), isNot(contains(h.task.id)));
      expect((await tasks.find(h.task.id))!.notes, 'Bank details');
    });

    test('does not hide a task that was never hidden', () async {
      final h = await hosted(hostTask: false);
      final removal = await rules.delete(h.rule.id);
      await rules.restore(removal);
      expect((await tasks.find(h.task.id))!.isTemplate, isFalse);
    });

    test('is refused when the task has a new rule since; nothing changes',
        () async {
      final h = await hosted();
      final removal = await rules.delete(h.rule.id);
      final fresh =
          await rules.create(taskId: h.task.id, rule: daily(), hostTask: true);

      await expectLater(rules.restore(removal), throwsA(isA<RestoreRefused>()));
      expect((await rules.forTask(h.task.id))!.id, fresh.id);
      expect(await liveCount('recurrence_overrides'), 0);
    });

    test('a second undo is refused', () async {
      final h = await hosted();
      final removal = await rules.delete(h.rule.id);
      await rules.restore(removal);
      await expectLater(rules.restore(removal), throwsStateError);
    });

    test('is refused when the task was deleted since', () async {
      final h = await hosted();
      final removal = await rules.delete(h.rule.id);
      await tasks.delete(h.task.id);
      await expectLater(rules.restore(removal), throwsA(isA<RestoreBlocked>()));
      expect(await liveCount('recurrence_rules'), 0);
    });

    test('a failing host write rolls the revival back', () async {
      final h = await hosted();
      final removal = await rules.delete(h.rule.id);
      await failOnTasksUpdate();
      await expectLater(rules.restore(removal), throwsA(anything));
      await fixture.db.customStatement('DROP TRIGGER injected');
      expect(await rules.forTask(h.task.id), isNull);
      expect(await liveCount('recurrence_overrides'), 0);
      expect((await tasks.find(h.task.id))!.isTemplate, isFalse);
    });
  });

  group('changes to a paused rule', () {
    test('apply refuses with a typed error and writes nothing', () async {
      final h = await hosted();
      await rules.pause(h.rule.id);
      await expectLater(
        overrides.apply(
          h.rule.id,
          LocalDate(2026, 1, 5),
          (c) => c.copyWith(status: const Value(TaskStatus.completed)),
        ),
        throwsA(isA<RecurrenceRulePaused>()),
      );
      expect(await overrides.find(h.rule.id, LocalDate(2026, 1, 5)), isNull);
      await rules.resume(h.rule.id);
      final ok = await overrides.apply(
        h.rule.id,
        LocalDate(2026, 1, 5),
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      expect(ok.changed, isTrue);
    });

    test('applyAll refuses too', () async {
      final h = await hosted();
      await rules.pause(h.rule.id);
      await expectLater(
        overrides.applyAll(h.rule.id, [LocalDate(2026, 1, 5)],
            (d, c) => c.copyWith(status: const Value(TaskStatus.cancelled))),
        throwsA(isA<RecurrenceRulePaused>()),
      );
    });
  });

  test('watchById resolves a template host (the task detail route)', () async {
    final h = await hosted();
    final row = await tasks.watchById(h.task.id).first;
    expect(row?.isTemplate, isTrue);
    expect(row?.title, 'Pay rent');
  });
}
