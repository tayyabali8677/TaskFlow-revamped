/// Tests for the P1-T02 additions to `task_repository.dart`: smart views,
/// filters, search, bulk edit, reorder, duplicate and delete counts.
///
/// Written against the rules in `tf_domain`'s `smart_view.dart` and the plan
/// (docs/superpowers/plans/2026-11-01-P1-P3-daily-driver-time.md, P1-T02), by
/// listing the expected members of each view by hand.
library;

import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskRepository repo;
  late DateTime now;
  var counter = 0;

  final today = LocalDate(2026, 6, 15);

  setUp(() async {
    now = DateTime.now();
    fixture = Fixture(
      openTestDatabase(),
      clock: TestClock(now.millisecondsSinceEpoch),
    );
    await fixture.installDevice();
    repo = TaskRepository(
      fixture.db,
      fixture.sync,
      TombstoneService(fixture.db, fixture.sync),
    );
    counter = 0;
  });

  tearDown(() => fixture.db.close());

  /// Inserts a task row directly so every column, including the ones no
  /// public API sets (template, archived, legacy json, deleted_at, an
  /// arbitrary id), can be pinned.
  Future<String> row(
    String title, {
    String? id,
    Duration age = const Duration(days: 3),
    String? due,
    String? scheduled,
    String? projectId,
    TaskStatus status = TaskStatus.notStarted,
    Priority priority = Priority.medium,
    bool someday = false,
    bool archived = false,
    bool template = false,
    bool deleted = false,
    String? category,
    String? legacyJson,
    String? notes,
    int position = 0,
  }) {
    counter++;
    return fixture.insert(
      'tasks',
      {
        'project_id': projectId,
        'task_number': 'T-$counter',
        'title': title,
        'notes': notes,
        'status': status.dbValue,
        'priority': priority.dbValue,
        'due_date': due,
        'scheduled_date': scheduled,
        'position': position,
        'is_someday': someday ? 1 : 0,
        'is_archived': archived ? 1 : 0,
        'is_template': template ? 1 : 0,
        'category': category,
        'legacy_json': legacyJson,
        'deleted_at': deleted ? fixture.clock.millis : null,
      },
      id: id ?? Uuid.v7(at: now.subtract(age)).toString(),
    );
  }

  Future<List<String>> titles(SmartView v, {TaskFilter? f, TaskSort? s}) async {
    final rows = await repo
        .watchSmartView(
          v,
          today: today,
          filter: f ?? TaskFilter.none,
          sort: s,
        )
        .first;
    return [for (final r in rows) r.title];
  }

  /// The fixture matrix. Every task is named for what it exercises.
  Future<String> seedMatrix() async {
    final project = await fixture.insert('projects', {
      'name': 'P',
      'position': 0,
      'archived': 0,
    });
    await row('overdue', due: '2026-06-10');
    await row('dueToday', due: '2026-06-15');
    await row('scheduledToday', scheduled: '2026-06-15');
    await row('upcoming', due: '2026-06-20');
    await row('anytimeDated', due: '2026-08-15');
    await row('anytimeProject', projectId: project);
    await row('inboxUndated');
    await row('freshDated', due: '2026-06-30', age: const Duration(hours: 1));
    await row('somedayFlag', due: '2026-06-15', someday: true);
    await row('onHold', due: '2026-06-16', status: TaskStatus.onHold);
    await row('farFuture', due: '2028-01-01');
    await row('completed', due: '2026-06-15', status: TaskStatus.completed);
    await row('cancelled', due: '2026-06-15', status: TaskStatus.cancelled);
    await row('tombstoned', due: '2026-06-10', deleted: true);
    await row('template', due: '2026-06-10', template: true);
    await row('archived', due: '2026-06-10', archived: true);
    // Imported: legacy (non-v7) id and a fresh updated_at, but a createdAt
    // 40 days ago in legacy_json. It must not look new.
    await row(
      'imported',
      id: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
      due: '2026-06-30',
      legacyJson: jsonEncode({
        'createdAt':
            now.subtract(const Duration(days: 40)).toUtc().toIso8601String(),
      }),
    );
    return project;
  }

  group('smart views against the fixture matrix', () {
    setUp(seedMatrix);

    Future<Set<String>> view(SmartView v) async => (await titles(v)).toSet();

    test('all: every live open non-template non-archived task', () async {
      expect(
        await view(SmartView.all),
        {
          'overdue',
          'dueToday',
          'scheduledToday',
          'upcoming',
          'anytimeDated',
          'anytimeProject',
          'inboxUndated',
          'freshDated',
          'somedayFlag',
          'onHold',
          'farFuture',
          'imported',
        },
      );
    });

    test('today: overdue, due today and scheduled today; not parked', () async {
      expect(
        await view(SmartView.today),
        {'overdue', 'dueToday', 'scheduledToday'},
      );
    });

    test('inbox: unfiled undated, plus fresh dated; imported age respected',
        () async {
      expect(
        await view(SmartView.inbox),
        {'scheduledToday', 'inboxUndated', 'freshDated'},
      );
    });

    test('upcoming: due in the next 30 days', () async {
      expect(
        await view(SmartView.upcoming),
        {'upcoming', 'freshDated', 'onHold', 'imported'},
      );
    });

    test('anytime: far-dated plus filed undated', () async {
      expect(
        await view(SmartView.anytime),
        {'anytimeDated', 'anytimeProject'},
      );
    });

    test('someday: flagged, on hold, or beyond a year', () async {
      expect(
        await view(SmartView.someday),
        {'somedayFlag', 'onHold', 'farFuture'},
      );
    });

    test('SQL agrees with the domain oracle for every view', () async {
      final rows = await fixture.db.select(fixture.db.tasks).get();
      final at = DateTime.fromMillisecondsSinceEpoch(fixture.clock.millis);
      for (final v in SmartView.values) {
        final expected = {
          for (final r in rows)
            if (r.deletedAt == null &&
                v.rule.matches(snapshotOf(r), today: today, now: at))
              r.title,
        };
        expect((await titles(v)).toSet(), expected, reason: v.name);
      }
    });

    test('counts are derived and match the lists', () async {
      final counts = await repo.countsBySmartView(today);
      for (final v in SmartView.values) {
        expect(counts[v], (await titles(v)).length, reason: v.name);
      }
      expect(counts[SmartView.today], 3);
    });

    test('imported task is not in the inbox because of legacy createdAt',
        () async {
      final rows =
          await repo.watchSmartView(SmartView.inbox, today: today).first;
      expect(rows.map((r) => r.title), isNot(contains('imported')));
    });

    test('an imported task with no legacy date falls back to updated_at',
        () async {
      await row(
        'importedFresh',
        id: 'bbbbbbbb-bbbb-4ccc-8ddd-eeeeeeeeeeee',
        due: '2026-06-30',
      );
      expect(await titles(SmartView.inbox), contains('importedFresh'));
    });

    test('filters narrow a view', () async {
      expect(
        await titles(
          SmartView.all,
          f: const TaskFilter(statuses: {TaskStatus.onHold}),
        ),
        ['onHold'],
      );
      expect(
        await titles(SmartView.all, f: const TaskFilter(text: 'ANYTIME')),
        unorderedEquals(['anytimeDated', 'anytimeProject']),
      );
    });

    test('sort by due date puts undated last; descending reverses the dates',
        () async {
      final asc = await titles(SmartView.all);
      expect(asc.first, 'overdue');
      expect(asc.sublist(asc.length - 3).toSet(), {
        'anytimeProject',
        'inboxUndated',
        'scheduledToday',
      });
      final desc = await titles(
        SmartView.all,
        s: const TaskSort(TaskSortField.dueDate, descending: true),
      );
      expect(desc.first, 'farFuture');
    });
  });

  group('tag filter and streams', () {
    test('tag filter uses live memberships and re-emits on change', () async {
      final a = await repo.create(title: 'tagged');
      await repo.create(title: 'plain');
      final tagId = await fixture.insert('tags', {'name': 'x'});

      final seen = <List<String>>[];
      final sub = repo
          .watchSmartView(
            SmartView.all,
            today: today,
            filter: TaskFilter(tagId: tagId),
          )
          .listen((rows) => seen.add([for (final r in rows) r.title]));
      await pumpEventQueue();
      expect(seen.last, isEmpty);

      final linkId = await fixture.insert(
        'task_tags',
        {'task_id': a.id, 'tag_id': tagId},
      );
      // The fixture inserts with raw SQL, which Drift cannot see.
      fixture.db.markTablesUpdated({fixture.db.taskTags});
      await pumpEventQueue();
      expect(seen.last, ['tagged']);

      await TombstoneService(fixture.db, fixture.sync)
          .softDelete('task_tags', linkId);
      await pumpEventQueue();
      expect(seen.last, isEmpty);
      await sub.cancel();
    });

    test('smart view re-emits on create, complete and soft delete', () async {
      final seen = <List<String>>[];
      final sub = repo
          .watchSmartView(SmartView.today, today: today)
          .listen((rows) => seen.add([for (final r in rows) r.title]));
      await pumpEventQueue();
      expect(seen.last, isEmpty);

      final t = await repo.create(title: 'a', dueDate: today);
      await pumpEventQueue();
      expect(seen.last, ['a']);

      await repo.complete(t.id);
      await pumpEventQueue();
      expect(seen.last, isEmpty);

      await repo.reopen(t.id);
      await pumpEventQueue();
      expect(seen.last, ['a']);

      await repo.delete(t.id);
      await pumpEventQueue();
      expect(seen.last, isEmpty);
      await sub.cancel();
    });

    test('watchById emits the row, updates, then null after soft delete',
        () async {
      final t = await repo.create(title: 'one');
      final seen = <String?>[];
      final sub = repo.watchById(t.id).listen((r) => seen.add(r?.title));
      await pumpEventQueue();
      await repo.update(t.id, title: const Value('two'));
      await pumpEventQueue();
      await repo.delete(t.id);
      await pumpEventQueue();
      expect(seen, ['one', 'two', null]);
      await sub.cancel();
    });

    test('watchCountsBySmartView re-emits after writes and soft delete',
        () async {
      final seen = <int>[];
      final sub = repo
          .watchCountsBySmartView(today, coalesce: Duration.zero)
          .listen((c) => seen.add(c[SmartView.all]!));
      await pumpEventQueue();
      final t = await repo.create(title: 'a');
      await pumpEventQueue();
      await repo.delete(t.id);
      await pumpEventQueue();
      expect(seen.first, 0);
      expect(seen, contains(1));
      expect(seen.last, 0);
      await sub.cancel();
    });
  });

  group('existing Today queries hide templates, archived and someday', () {
    test('listDueOrOverdue / watchHasAnyTask', () async {
      await row('tpl', due: '2026-06-10', template: true);
      await row('arch', due: '2026-06-10', archived: true);
      await row('parked', due: '2026-06-10', someday: true);
      expect(await repo.listDueOrOverdue(today), isEmpty);
      expect(await repo.watchHasAnyTask().first, isTrue,
          reason: 'archived and parked are still tasks');
    });

    test('watchHasAnyTask is false with only a template', () async {
      await row('tpl', template: true);
      expect(await repo.watchHasAnyTask().first, isFalse);
    });
  });

  group('watchForProject', () {
    test('lists one project, hides closed unless asked, skips template',
        () async {
      final p = await fixture.insert(
        'projects',
        {'name': 'P', 'position': 0, 'archived': 0},
      );
      await row('a', projectId: p, position: 2);
      await row('b', projectId: p, position: 1);
      await row('done', projectId: p, status: TaskStatus.completed);
      await row('tpl', projectId: p, template: true);
      await row('other');

      expect(
        [for (final r in await repo.watchForProject(p).first) r.title],
        ['b', 'a'],
      );
      expect(
        {
          for (final r in await repo
              .watchForProject(p, filter: const TaskFilter(includeClosed: true))
              .first)
            r.title,
        },
        {'a', 'b', 'done'},
      );
    });
  });

  group('create / update fields', () {
    test('round-trips the new fields and validates them', () async {
      final t = await repo.create(
        title: 'x',
        startDate: LocalDate(2026, 6, 1),
        dueTimeMinute: 540,
        estimateMinutes: 90,
        isSomeday: true,
        isPinned: true,
        category: 'home',
      );
      expect(t.startDate, LocalDate(2026, 6, 1));
      expect(t.dueTimeMinute, 540);
      expect(t.estimateMinutes, 90);
      expect(t.isSomeday && t.isPinned, isTrue);
      expect(t.category, 'home');

      final u = await repo.update(
        t.id,
        dueTimeMinute: const Value(null),
        isArchived: const Value(true),
      );
      expect(u.dueTimeMinute, isNull);
      expect(u.isArchived, isTrue);
      expect(u.estimateMinutes, 90);

      expect(() => repo.create(title: 'y', dueTimeMinute: 1440),
          throwsArgumentError);
      expect(
        () => repo.update(t.id, estimateMinutes: const Value(-1)),
        throwsArgumentError,
      );
    });
  });

  group('complete / reopen / someday', () {
    test('complete stamps completed_at with status; reopen clears both',
        () async {
      final t = await repo.create(title: 'x');
      final done = await repo.complete(t.id);
      expect(done.status, TaskStatus.completed);
      expect(done.completedAt, fixture.clock.millis);

      fixture.clock.advance(const Duration(hours: 1));
      final again = await repo.complete(t.id);
      expect(again.completedAt, done.completedAt, reason: 'not rewritten');

      final open = await repo.reopen(t.id);
      expect(open.status, TaskStatus.notStarted);
      expect(open.completedAt, isNull);
      expect((await repo.reopen(t.id)).status, TaskStatus.notStarted);
    });

    test('update(status:) keeps completed_at in step too', () async {
      final t = await repo.create(title: 'x');
      final done =
          await repo.update(t.id, status: const Value(TaskStatus.completed));
      expect(done.completedAt, isNotNull);
      final back =
          await repo.update(t.id, status: const Value(TaskStatus.inProgress));
      expect(back.completedAt, isNull);
    });

    test('missing or deleted tasks throw', () async {
      expect(() => repo.complete('nope'), throwsStateError);
      expect(() => repo.reopen('nope'), throwsStateError);
      final t = await repo.create(title: 'x');
      await repo.delete(t.id);
      expect(() => repo.setSomeday(t.id), throwsStateError);
    });

    test('setSomeday moves a task between Anytime-ish and Someday', () async {
      final t = await repo.create(title: 'x', dueDate: today);
      await repo.setSomeday(t.id);
      expect(await titles(SmartView.today), isEmpty);
      expect(await titles(SmartView.someday), ['x']);
      await repo.setSomeday(t.id, false);
      expect(await titles(SmartView.today), ['x']);
    });
  });

  group('search', () {
    test('escapes % _ backslash and quotes; excludes template/archived/deleted',
        () async {
      await row('100% done');
      await row('1000 done');
      await row('a_b');
      await row('axb');
      await row("it's a \"quote\"");
      await row(r'back\slash');
      await row('hidden %', template: true);
      await row('gone %', deleted: true);
      await row('old %', archived: true);
      await row('in notes', notes: '50% off');

      Future<List<String>> s(String q) async =>
          [for (final r in await repo.search(q)) r.title]..sort();

      expect(await s('%'), ['100% done', 'in notes']);
      expect(await s('_'), ['a_b']);
      expect(await s("'s a"), ["it's a \"quote\""]);
      expect(await s('"quote"'), ["it's a \"quote\""]);
      expect(await s(r'\'), [r'back\slash']);
      expect(await s('DONE'), ['100% done', '1000 done']);
      expect(await s('   '), isEmpty);
      expect(await repo.search('done', limit: 1), hasLength(1));
      expect(
        [
          for (final r in await repo.search('old', includeArchived: true))
            r.title
        ],
        ['old %'],
      );
    });
  });

  group('bulkUpdate', () {
    test('applies one patch to many tasks in one transaction', () async {
      final a = await repo.create(title: 'a');
      final b = await repo.create(title: 'b');
      final result = await repo.bulkUpdate(
        {a.id, b.id, 'ghost'},
        TaskPatch(
          priority: const Value(Priority.high),
          dueDate: Value(today),
          status: const Value(TaskStatus.completed),
        ),
      );
      expect(result.updated, unorderedEquals([a.id, b.id]));
      expect(result.failed.single.id, 'ghost');
      expect(result.failed.single.reason, BulkFailureReason.notFound);
      for (final id in [a.id, b.id]) {
        final r = (await repo.find(id))!;
        expect(r.priority, Priority.high);
        expect(r.completedAt, isNotNull);
      }
    });

    test('an injected failure rolls everything back', () async {
      final ids = <String>[];
      for (var i = 0; i < 4; i++) {
        ids.add((await repo.create(title: 't$i')).id);
      }
      final before = {
        for (final id in ids) id: (await repo.find(id))!,
      };
      var writes = 0;
      final result = await repo.bulkUpdate(
        ids.toSet(),
        const TaskPatch(priority: Value(Priority.veryHigh)),
        onBeforeWrite: (_) {
          if (++writes == 3) throw StateError('boom');
        },
      );
      expect(result.updated, isEmpty);
      expect(result.failed, hasLength(4));
      expect(
        result.failed.every((f) => f.reason == BulkFailureReason.rolledBack),
        isTrue,
      );
      for (final id in ids) {
        expect(await repo.find(id), before[id]);
      }
    });

    test('a missing project fails every id before writing', () async {
      final a = await repo.create(title: 'a');
      final result = await repo.bulkUpdate(
        {a.id},
        const TaskPatch(projectId: Value('no-such-project')),
      );
      expect(result.updated, isEmpty);
      expect(result.failed.single.reason, BulkFailureReason.projectNotFound);
      expect((await repo.find(a.id))!.projectId, isNull);
    });

    test('empty input and invalid patches', () async {
      expect((await repo.bulkUpdate({}, const TaskPatch())).isComplete, isTrue);
      expect(
        () => repo.bulkUpdate({'x'}, const TaskPatch(title: Value(' '))),
        throwsArgumentError,
      );
    });
  });

  group('reorder', () {
    Future<List<String>> order() async => [
          for (final r in await repo.watchForProject(null).first) r.title,
        ];

    test('moves between neighbours, rebalancing tied positions', () async {
      // Tight positions (no room between neighbours) force a rebalance.
      final a = await repo.create(title: 'a', position: 1);
      final b = await repo.create(title: 'b', position: 2);
      final c = await repo.create(title: 'c', position: 3);
      expect(await order(), ['a', 'b', 'c']);

      await repo.reorder(c.id, beforeId: a.id);
      expect(await order(), ['c', 'a', 'b']);
      await repo.reorder(c.id, afterId: b.id);
      expect(await order(), ['a', 'b', 'c']);
      await repo.reorder(a.id);
      expect(await order(), ['b', 'c', 'a']);
      await repo.reorder(b.id, afterId: c.id, beforeId: a.id);
      expect(await order(), ['c', 'b', 'a']);
    });

    test('tied positions (all 0) are resolved by a rebalance', () async {
      final a = await repo.create(title: 'a');
      await repo.create(title: 'b');
      final c = await repo.create(title: 'c');
      await repo.reorder(c.id, beforeId: a.id);
      expect((await order()).first, 'c');
      final positions = [
        for (final r in await repo.watchForProject(null).first) r.position,
      ];
      expect(Position.needsRebalance(positions), isFalse);
    });

    test('a midpoint insert restamps exactly one row', () async {
      final a = await repo.create(title: 'a', position: 1024);
      final b = await repo.create(title: 'b', position: 2048);
      final c = await repo.create(title: 'c', position: 4096);
      final hlcA = (await repo.find(a.id))!.hlc;
      final hlcB = (await repo.find(b.id))!.hlc;
      await repo.reorder(c.id, afterId: a.id, beforeId: b.id);
      expect((await repo.find(c.id))!.position, 1536);
      expect((await repo.find(a.id))!.hlc, hlcA);
      expect((await repo.find(b.id))!.hlc, hlcB);
    });

    test('exhausted gaps trigger a rebalance and keep the order', () async {
      final a = await repo.create(title: 'a', position: 10);
      final b = await repo.create(title: 'b', position: 11);
      final c = await repo.create(title: 'c', position: 500);
      await repo.reorder(c.id, afterId: a.id, beforeId: b.id);
      expect(await order(), ['a', 'c', 'b']);
      final positions = [
        for (final id in [a.id, c.id, b.id]) (await repo.find(id))!.position,
      ];
      expect(Position.needsRebalance(positions), isFalse);
    });

    test('rejects a neighbour from another list', () async {
      final p = await fixture.insert(
        'projects',
        {'name': 'P', 'position': 0, 'archived': 0},
      );
      final a = await repo.create(title: 'a');
      final other = await repo.create(title: 'o', projectId: p);
      expect(
        () => repo.reorder(a.id, afterId: other.id),
        throwsArgumentError,
      );
    });
  });

  group('duplicate', () {
    test('copies fields, subtasks and tag memberships atomically', () async {
      final src = await repo.create(
        title: 'src',
        notes: 'n',
        priority: Priority.high,
        dueDate: today,
        estimateMinutes: 30,
        category: 'c',
      );
      await repo.complete(src.id);
      final other = await repo.create(title: 'other');
      final tag = await fixture.insert('tags', {'name': 't'});
      await fixture.insert('task_tags', {'task_id': src.id, 'tag_id': tag});
      await fixture.insert('subtasks', {
        'task_id': src.id,
        'title': 's1',
        'done': 1,
        'position': 1,
      });
      final dead = await fixture.insert('subtasks', {
        'task_id': src.id,
        'title': 'dead',
        'done': 0,
        'position': 2,
        'deleted_at': fixture.clock.millis,
      });
      expect(dead, isNotEmpty);

      final copy = await repo.duplicate(src.id);
      expect(copy.id, isNot(src.id));
      expect(copy.taskNumber, isNot(src.taskNumber));
      expect(copy.title, 'src');
      expect(copy.status, TaskStatus.notStarted);
      expect(copy.completedAt, isNull);
      expect(copy.estimateMinutes, 30);
      expect(copy.dueDate, today);

      final subs = await (fixture.db.select(fixture.db.subtasks)
            ..where((s) => s.taskId.equals(copy.id)))
          .get();
      expect(subs.map((s) => (s.title, s.done)), [('s1', false)]);
      final links = await (fixture.db.select(fixture.db.taskTags)
            ..where((l) => l.taskId.equals(copy.id)))
          .get();
      expect(links.map((l) => l.tagId), [tag]);

      final order = [
        for (final r in await repo.watchForProject(null).first) r.id,
      ];
      expect(order.indexOf(copy.id), order.indexOf(src.id) + 1);
      expect(order, contains(other.id));
    });

    test('refuses a template host and a missing task', () async {
      final id = await row('tpl', template: true);
      expect(() => repo.duplicate(id), throwsStateError);
      expect(() => repo.duplicate('nope'), throwsStateError);
    });
  });

  group('deleteCounts', () {
    test('matches what delete then tombstones', () async {
      final tree = await fixture.seedTree();
      final counts = await repo.deleteCounts(tree.taskId);
      expect(counts.byTable['tasks'], 1);
      expect(counts.byTable['subtasks'], 1);
      expect(counts.byTable['task_tags'], 1);
      final deleted = await repo.delete(tree.taskId);
      expect(deleted.byTable, counts.byTable);
      expect((await repo.deleteCounts(tree.taskId)).isEmpty, isTrue);
    });
  });

  group('scale', () {
    test('a 10,000 row smart view and counts stay fast', () async {
      final batch = fixture.db.batch((b) {
        for (var i = 0; i < 10000; i++) {
          final stamp = fixture.sync.stamp();
          b.insert(
            fixture.db.tasks,
            TasksCompanion.insert(
              id: Uuid.v7(at: now.subtract(const Duration(days: 5))).toString(),
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              taskNumber: 'Z-$i',
              title: 'task $i',
              status: TaskStatus.notStarted,
              priority: Priority.medium,
              dueDate: Value(today.addDays((i % 400) - 200)),
              position: Value(i),
            ),
          );
        }
      });
      await batch;

      final sw = Stopwatch()..start();
      final all = await repo.watchSmartView(SmartView.all, today: today).first;
      final todayRows =
          await repo.watchSmartView(SmartView.today, today: today).first;
      final counts = await repo.countsBySmartView(today);
      sw.stop();

      expect(all, hasLength(10000));
      expect(todayRows.length, counts[SmartView.today]);
      expect(sw.elapsed, lessThan(const Duration(seconds: 10)));
    });
  });
}
