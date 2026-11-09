/// Counts, creation-time derivation, Unicode search and coalescing for the
/// task repository (P1-T02 follow-ups).
library;

import 'dart:convert';
import 'dart:math';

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

  Future<String> row(
    String title, {
    String? id,
    String? due,
    String? scheduled,
    String? projectId,
    String status = 'not_started',
    bool someday = false,
    bool archived = false,
    bool template = false,
    bool deleted = false,
    String? category,
    String? legacyJson,
    String? notes,
    int? updatedAt,
  }) async {
    counter++;
    final rowId = await fixture.insert(
      'tasks',
      {
        'project_id': projectId,
        'task_number': 'T-$counter',
        'title': title,
        'notes': notes,
        'status': status,
        'priority': 'medium',
        'due_date': due,
        'scheduled_date': scheduled,
        'position': 0,
        'is_someday': someday ? 1 : 0,
        'is_archived': archived ? 1 : 0,
        'is_template': template ? 1 : 0,
        'category': category,
        'legacy_json': legacyJson,
        'deleted_at': deleted ? fixture.clock.millis : null,
      },
      id: id,
    );
    if (updatedAt != null) {
      await fixture.db.customStatement(
        'UPDATE tasks SET updated_at = ? WHERE id = ?',
        [updatedAt, rowId],
      );
    }
    return rowId;
  }

  group('counts equal list lengths on a 300-row randomized matrix', () {
    test('all six views', () async {
      final rng = Random(42);
      final project = await fixture.insert(
        'projects',
        {'name': 'P', 'position': 0, 'archived': 0},
      );
      const statuses = [
        'not_started',
        'in_progress',
        'on_hold',
        'completed',
        'cancelled',
      ];
      const categories = [null, null, '', '  ', '\t ', 'work', ' home '];
      for (var i = 0; i < 300; i++) {
        final ageHours = [1, 5, 30, 24 * 40][rng.nextInt(4)];
        final dueOffset = rng.nextInt(5) == 0 ? null : rng.nextInt(800) - 100;
        final created = now.subtract(Duration(hours: ageHours));
        final imported = rng.nextInt(5) == 0;
        await row(
          't$i',
          id: imported
              ? '${(10000000 + i).toRadixString(16).padLeft(8, '0')}'
                  '-0000-4000-8000-000000000000'
              : Uuid.v7(at: created).toString(),
          due: dueOffset == null ? null : today.addDays(dueOffset).toString(),
          scheduled: rng.nextInt(10) == 0 ? today.toString() : null,
          projectId: rng.nextInt(4) == 0 ? project : null,
          status: statuses[rng.nextInt(statuses.length)],
          someday: rng.nextInt(8) == 0,
          archived: rng.nextInt(15) == 0,
          template: rng.nextInt(15) == 0,
          deleted: rng.nextInt(15) == 0,
          category: categories[rng.nextInt(categories.length)],
          legacyJson: imported
              ? jsonEncode({'createdAt': created.toUtc().toIso8601String()})
              : null,
        );
      }
      final counts = await repo.countsBySmartView(today);
      for (final v in SmartView.values) {
        final list = await repo.watchSmartView(v, today: today).first;
        expect(counts[v], list.length, reason: v.name);
      }
      expect(counts[SmartView.all], greaterThan(50));
      expect(counts[SmartView.inbox], greaterThan(0));
      expect(counts[SmartView.anytime], greaterThan(0));
    });
  });

  group('createdAt derivation', () {
    test('a future v7 id and a future legacy createdAt are ignored', () async {
      final future = now.add(const Duration(days: 30));
      // Dated, unfiled, edited long ago: must not look new forever.
      final id = await row(
        'future v7',
        id: Uuid.v7(at: future).toString(),
        due: '2026-06-30',
        updatedAt:
            now.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
      );
      final id2 = await row(
        'future legacy',
        id: 'cccccccc-bbbb-4ccc-8ddd-eeeeeeeeeeee',
        due: '2026-06-30',
        legacyJson: jsonEncode({'createdAt': future.toIso8601String()}),
        updatedAt:
            now.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
      );
      for (final i in [id, id2]) {
        final r = (await repo.find(i))!;
        expect(taskCreatedAt(r, now: now).isAfter(now), isFalse);
      }
      final inbox =
          await repo.watchSmartView(SmartView.inbox, today: today).first;
      expect(inbox, isEmpty);
      expect((await repo.countsBySmartView(today))[SmartView.inbox], 0);
    });

    test('createdAt never exceeds updated_at', () async {
      final old = now.subtract(const Duration(days: 9));
      final id = await row(
        'edited',
        id: Uuid.v7(at: now.subtract(const Duration(hours: 1))).toString(),
        updatedAt: old.millisecondsSinceEpoch,
      );
      final r = (await repo.find(id))!;
      expect(taskCreatedAt(r, now: now).millisecondsSinceEpoch,
          old.millisecondsSinceEpoch);
    });

    test('malformed ids are not read as v7', () async {
      final at = now.subtract(const Duration(days: 4));
      final hex = at.millisecondsSinceEpoch.toRadixString(16).padLeft(12, '0');
      final head = '${hex.substring(0, 8)}-${hex.substring(8)}';
      final good = '$head-7abc-8def-0123456789ab';
      final badVariant = '$head-7abc-cdef-0123456789ab';
      final notHex = '$head-7abc-8def-0123456789zz';
      final badVersion = '$head-4abc-8def-0123456789ab';
      final upd = now.millisecondsSinceEpoch;
      DateTime of(String id) => createdAtFrom(
            id: id,
            legacyJson: null,
            updatedAtMillis: upd,
            now: now,
          );
      expect(of(good).millisecondsSinceEpoch, at.millisecondsSinceEpoch);
      for (final bad in [badVariant, notHex, badVersion, 'short']) {
        expect(of(bad).millisecondsSinceEpoch, upd, reason: bad);
      }
    });
  });

  group('unicode search', () {
    test('Cyrillic, accented Latin and Urdu/Arabic variants', () async {
      await row('Привет Мир');
      await row('Café olé', notes: 'résumé');
      await row('كتاب جديد'); // Arabic kaf, yeh
      await row('کتاب'); // Persian kaf
      await row('مدرسہ ہے'); // Urdu heh forms
      await row('plain ascii');
      await row('Привет', template: true);

      Future<List<String>> s(String q) async =>
          [for (final r in await repo.search(q)) r.title]..sort();

      expect(await s('привет'), ['Привет Мир']);
      expect(await s('ПРИВЕТ'), ['Привет Мир']);
      // Accents are optional (P9-T05): an ASCII query finds an accented title.
      expect(await s('cafe'), ['Café olé']);
      expect(await s('resume'), ['Café olé']);
      expect(await s('café'), ['Café olé']);
      expect(await s('CAFÉ'), ['Café olé']);
      expect(await s('resume é'), isEmpty);
      expect(await s('résumé'), ['Café olé']);
      expect(await s('كتاب'), ['كتاب جديد', 'کتاب']);
      expect(await s('کتاب'), ['كتاب جديد', 'کتاب']);
      expect(await s('مدرسه'), ['مدرسہ ہے']);
      expect(await s('plain'), ['plain ascii']);
    });

    test('text filter and title sort fold too', () async {
      await row('éclair');
      await row('Zebra');
      await row('apple');
      await row('Éclat');
      final all = await repo
          .watchSmartView(
            SmartView.all,
            today: today,
            sort: const TaskSort(TaskSortField.title),
          )
          .first;
      expect([for (final r in all) r.title],
          ['apple', 'éclair', 'Éclat', 'Zebra']);
      final filtered = await repo
          .watchSmartView(
            SmartView.all,
            today: today,
            filter: const TaskFilter(text: 'ÉCL'),
            sort: const TaskSort(TaskSortField.title, descending: true),
          )
          .first;
      expect([for (final r in filtered) r.title], ['Éclat', 'éclair']);
    });
  });

  group('coalescing', () {
    test('a write burst re-runs counts at most a few times, ends correct',
        () async {
      final seen = <int>[];
      final sub = repo
          .watchCountsBySmartView(
            today,
            coalesce: const Duration(milliseconds: 300),
          )
          .listen((c) => seen.add(c[SmartView.all]!));
      await pumpEventQueue();
      for (var i = 0; i < 12; i++) {
        await repo.create(title: 't$i');
      }
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(seen.last, 12);
      expect(seen.length, lessThanOrEqualTo(3), reason: '$seen');
      await sub.cancel();
    });

    test('a coalesced list ends on the final state', () async {
      final seen = <int>[];
      final sub = repo
          .watchSmartView(
            SmartView.all,
            today: today,
            coalesce: const Duration(milliseconds: 100),
          )
          .listen((rows) => seen.add(rows.length));
      await pumpEventQueue();
      for (var i = 0; i < 6; i++) {
        await repo.create(title: 't$i');
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(seen.last, 6);
      expect(seen.length, lessThan(6));
      await sub.cancel();
    });
  });

  group('performance at 10,000 rows', () {
    test('lists and counts stay well inside their budgets', () async {
      final project = await fixture.insert(
        'projects',
        {'name': 'P', 'position': 0, 'archived': 0},
      );
      await fixture.db.batch((b) {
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
              projectId: Value(i % 3 == 0 ? project : null),
              dueDate: i % 5 == 0
                  ? const Value(null)
                  : Value(today.addDays((i % 400) - 20)),
              position: Value(i),
            ),
          );
        }
      });

      // Best of five after a warm-up, so a busy machine (shared CI runner, other
      // test processes) cannot fail the test on one slow sample. The bound sits
      // above typical numbers (counts ~50 ms, Today ~30 ms on a quiet box) and
      // below the 162 ms the old load-every-row implementation took.
      Future<int> bestMs(Future<void> Function() run) async {
        await run();
        var best = 1 << 30;
        for (var i = 0; i < 5; i++) {
          final sw = Stopwatch()..start();
          await run();
          if (sw.elapsedMilliseconds < best) best = sw.elapsedMilliseconds;
        }
        return best;
      }

      final counts = await repo.countsBySmartView(today);
      final countsMs = await bestMs(() => repo.countsBySmartView(today));
      final todayRows =
          await repo.watchSmartView(SmartView.today, today: today).first;
      final todayMs = await bestMs(
        () => repo.watchSmartView(SmartView.today, today: today).first,
      );
      printOnFailure('counts ${countsMs}ms, today ${todayMs}ms');
      // ignore: avoid_print
      print('10k rows: counts ${countsMs}ms, today ${todayMs}ms');

      expect(todayRows.length, counts[SmartView.today]);
      expect(countsMs, lessThan(150));
      expect(todayMs, lessThan(150));
    });
  });
}
