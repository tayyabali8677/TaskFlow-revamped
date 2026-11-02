/// Tests for the goal repository (P4-T11): derived progress, key results,
/// links that are one row per target, the quarter helpers, and the duplicate
/// into the next quarter that is all or nothing.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late GoalRepository goals;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    goals =
        GoalRepository(db, fixture.sync, TombstoneService(db, fixture.sync));
  });

  tearDown(() => db.close());

  Future<int> count(String table, {bool live = false}) async => (await db
          .customSelect('SELECT COUNT(*) AS n FROM $table'
              '${live ? ' WHERE deleted_at IS NULL' : ''}')
          .getSingle())
      .read<int>('n');

  Future<GoalRow> make([String title = 'Ship', String q = '2026-Q4']) =>
      goals.create(title: title, quarter: q);

  group('quarters', () {
    test('of a date, the next quarter, and the shape check', () {
      expect(quarterOf(LocalDate(2026, 1, 1)), '2026-Q1');
      expect(quarterOf(LocalDate(2026, 3, 31)), '2026-Q1');
      expect(quarterOf(LocalDate(2026, 4, 1)), '2026-Q2');
      expect(quarterOf(LocalDate(2026, 12, 31)), '2026-Q4');
      expect(nextQuarter('2026-Q1'), '2026-Q2');
      expect(nextQuarter('2026-Q4'), '2027-Q1');
      expect(() => nextQuarter('2026Q4'), throwsArgumentError);
      expect(isQuarter('2026-Q5'), isFalse);
      expect(isQuarter('2026-Q3'), isTrue);
    });
  });

  group('progress', () {
    test('no key results is zero with a flag, not 100', () async {
      final g = await make();
      final p = await goals.progressOf(g.id);
      expect(p.hasKeyResults, isFalse);
      expect(p.fraction, 0);
      expect(p.keyResultCount, 0);
    });

    test('the mean of the key results, each clamped to 0..1', () async {
      final g = await make();
      await goals.addKeyResult(g.id, title: 'a', target: 10, current: 5);
      await goals.addKeyResult(g.id, title: 'b', target: 4, current: 40);
      await goals.addKeyResult(g.id, title: 'c', target: 8, current: 0);
      final p = await goals.progressOf(g.id);
      expect(p.keyResultCount, 3);
      expect(p.fraction, closeTo((0.5 + 1 + 0) / 3, 1e-9));
    });

    test('a key result with target 0 is guarded, never a division by zero',
        () async {
      final g = await make();
      await goals.addKeyResult(g.id, title: 'z', target: 0, current: 3);
      expect(keyResultFraction(3, 0), 0);
      expect((await goals.progressOf(g.id)).fraction, 0);
    });

    test('listWithProgress covers the quarter', () async {
      final a = await make('A');
      await make('B', '2027-Q1');
      await goals.addKeyResult(a.id, title: 'k', target: 2, current: 1);
      final list = await goals.listWithProgress(quarter: '2026-Q4');
      expect(list, hasLength(1));
      expect(list.single.progress.fraction, 0.5);
      expect(await goals.listWithProgress(), hasLength(2));
    });
  });

  group('goals', () {
    test('create stamps and queues; validation', () async {
      final g = await goals.create(
          title: 'Ship', quarter: '2026-Q4', description: 'd', icon: 'rocket');
      expect(g.status, 'active');
      expect(g.lastDeviceId, fixture.device.toString());
      expect(await count('sync_outbox'), 1);
      expect(() => goals.create(title: ' ', quarter: '2026-Q4'),
          throwsArgumentError);
      expect(() => goals.create(title: 'x', quarter: '2026Q4'),
          throwsArgumentError);
    });

    test('update, status helpers and no-op writes', () async {
      final g = await make();
      expect((await goals.update(g.id, title: const Value('Ship'))).hlc, g.hlc);
      final edited = await goals.update(g.id,
          title: const Value('Launch'), description: const Value('now'));
      expect(edited.title, 'Launch');
      expect((await goals.markAchieved(g.id)).status, 'achieved');
      expect((await goals.abandon(g.id)).status, 'abandoned');
      expect((await goals.reopen(g.id)).status, 'active');
      expect(() => goals.update(g.id, status: const Value('done')),
          throwsArgumentError);
      expect(() => goals.update(g.id, quarter: const Value('x')),
          throwsArgumentError);
      await expectLater(
          goals.update('nope', title: const Value('x')), throwsStateError);
      expect(
        [for (final x in await goals.list(status: 'active')) x.id],
        [g.id],
      );
    });

    test('positions per quarter and reorder', () async {
      final a = await make('A');
      final b = await make('B');
      final c = await make('C', '2027-Q1');
      expect([a.position, b.position, c.position], [0, 1, 0]);
      await goals.reorder([b.id, a.id]);
      expect([for (final g in await goals.list(quarter: '2026-Q4')) g.title],
          ['B', 'A']);
      expect(() => goals.reorder([a.id, a.id]), throwsArgumentError);
      expect(() => goals.reorder(['nope']), throwsArgumentError);
    });
  });

  group('key results', () {
    test('add, edit, set progress, order, validation', () async {
      final g = await make();
      final k = await goals.addKeyResult(g.id,
          title: 'Revenue', target: 100, unit: 'k');
      expect(k.currentValue, 0);
      expect(k.position, 0);
      final k2 = await goals.addKeyResult(g.id, title: 'Users', target: 5);
      expect(k2.position, 1);
      final moved = await goals.setProgress(k.id, 40);
      expect(moved.currentValue, 40);
      expect((await goals.setProgress(k.id, 40)).hlc, moved.hlc,
          reason: 'unchanged value: no write');
      final edited = await goals.updateKeyResult(k.id,
          title: const Value('Revenue k'), target: const Value(200));
      expect(edited.targetValue, 200);
      expect([for (final x in await goals.keyResultsOf(g.id)) x.title],
          ['Revenue k', 'Users']);
      expect(() => goals.addKeyResult(g.id, title: 'x', target: -1),
          throwsArgumentError);
      expect(() => goals.setProgress(k.id, double.nan), throwsArgumentError);
      await expectLater(
          goals.addKeyResult('nope', title: 'x', target: 1), throwsStateError);
    });

    test('delete and restore one key result', () async {
      final g = await make();
      final k = await goals.addKeyResult(g.id, title: 'k', target: 1);
      final del = await goals.deleteKeyResult(k.id);
      expect(await goals.keyResultsOf(g.id), isEmpty);
      await goals.restoreKeyResult(k.id, expectedHlc: del.deleteHlc!);
      expect(await goals.keyResultsOf(g.id), hasLength(1));
    });
  });

  group('links', () {
    Future<(String, String, String)> targets() async {
      final project = await fixture
          .insert('projects', {'name': 'P', 'position': 0, 'archived': 0});
      final task = await fixture.insert('tasks', {
        'project_id': project,
        'task_number': 'A-1',
        'title': 'T',
        'status': TaskStatus.values.first.dbValue,
        'priority': Priority.values.first.dbValue,
        'position': 0,
      });
      final habit = await fixture.insert('habits', {
        'name': 'H',
        'schedule_days': '1234567',
        'start_date': '2026-01-01',
      });
      return (project, task, habit);
    }

    test('linking is one row per goal and target; unlink then link revives',
        () async {
      final (project, task, habit) = await targets();
      final g = await make();
      final a = await goals.link(g.id, 'task', task);
      final again = await goals.link(g.id, 'task', task);
      expect(again.hlc, a.hlc);
      expect(a.id, goalLinkId(g.id, 'task', task));
      await goals.link(g.id, 'habit', habit);
      await goals.link(g.id, 'project', project);
      expect(await goals.linksOf(g.id), hasLength(3));
      expect(await goals.unlink(g.id, 'task', task), isTrue);
      expect(await goals.unlink(g.id, 'task', task), isFalse);
      expect(await goals.linksOf(g.id), hasLength(2));
      final back = await goals.link(g.id, 'task', task);
      expect(back.id, a.id);
      expect(await count('goal_links'), 3);
      expect(await count('goal_links', live: true), 3);
    });

    test('unknown type, missing goal or missing target are refused', () async {
      final (_, task, _) = await targets();
      final g = await make();
      expect(() => goals.link(g.id, 'note', task), throwsArgumentError);
      await expectLater(goals.link('nope', 'task', task), throwsStateError);
      await expectLater(goals.link(g.id, 'task', 'nope'), throwsStateError);
      expect(await count('goal_links'), 0);
    });

    test('goalsServedBy lists the goals of a target', () async {
      final (_, task, _) = await targets();
      final a = await make('A');
      final b = await make('B');
      await goals.link(a.id, 'task', task);
      await goals.link(b.id, 'task', task);
      await goals.unlink(b.id, 'task', task);
      expect([for (final g in await goals.goalsServedBy('task', task)) g.id],
          [a.id]);
    });
  });

  group('delete and duplicate', () {
    test(
        'deleting a goal tombstones its key results and links; restore '
        'returns them', () async {
      final (_, task) = await () async {
        final p = await fixture
            .insert('projects', {'name': 'P', 'position': 0, 'archived': 0});
        final t = await fixture.insert('tasks', {
          'project_id': p,
          'task_number': 'A-1',
          'title': 'T',
          'status': TaskStatus.values.first.dbValue,
          'priority': Priority.values.first.dbValue,
          'position': 0,
        });
        return (p, t);
      }();
      final g = await make();
      await goals.addKeyResult(g.id, title: 'k1', target: 1);
      await goals.addKeyResult(g.id, title: 'k2', target: 1);
      await goals.link(g.id, 'task', task);
      final counts = await goals.delete(g.id);
      expect(counts.byTable, {'goals': 1, 'key_results': 2, 'goal_links': 1});
      expect(await goals.find(g.id), isNull);
      expect(await goals.keyResultsOf(g.id), isEmpty);
      await goals.restore(g.id, expectedHlc: counts.deleteHlc!);
      expect(await goals.keyResultsOf(g.id), hasLength(2));
      expect(await goals.linksOf(g.id), hasLength(1));
      await expectLater(
        goals.restore(g.id, expectedHlc: 'x'),
        throwsStateError,
      );
    });

    test('duplicate copies the goal and its key results with progress reset',
        () async {
      final g = await goals.create(
          title: 'Ship', quarter: '2026-Q4', description: 'd', colour: '#fff');
      await goals.addKeyResult(g.id, title: 'a', target: 10, current: 7);
      await goals.addKeyResult(g.id, title: 'b', target: 3, current: 3);
      await goals.markAchieved(g.id);
      final copy = await goals.duplicateToNextQuarter(g.id);
      expect(copy.id, isNot(g.id));
      expect(copy.quarter, '2027-Q1');
      expect(copy.status, 'active');
      expect(copy.title, 'Ship');
      expect(copy.description, 'd');
      final krs = await goals.keyResultsOf(copy.id);
      expect([for (final k in krs) (k.title, k.currentValue, k.targetValue)],
          [('a', 0.0, 10.0), ('b', 0.0, 3.0)]);
      expect((await goals.find(g.id))!.status, 'achieved');
      expect(
        (await goals.duplicateToNextQuarter(g.id, quarter: '2026-Q4')).quarter,
        '2026-Q4',
      );
    });

    test('an injected failure part-way leaves no half-copied goal', () async {
      final g = await make();
      await goals.addKeyResult(g.id, title: 'a', target: 1);
      await goals.addKeyResult(g.id, title: 'b', target: 1);
      final before = (await count('goals'), await count('key_results'));
      await db.customStatement(
        'CREATE TRIGGER fail_kr BEFORE INSERT ON key_results '
        "WHEN NEW.title = 'b' BEGIN SELECT RAISE(ABORT, 'injected'); END",
      );
      await expectLater(goals.duplicateToNextQuarter(g.id), throwsA(anything));
      await db.customStatement('DROP TRIGGER fail_kr');
      expect((await count('goals'), await count('key_results')), before);
    });
  });
}
