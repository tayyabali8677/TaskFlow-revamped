/// P7 audit: analytics reader consistency and dashboard layout after a merge.
library;

import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

FocusRecord work(
  String id, {
  required LocalDate on,
  required DateTime at,
  required int seconds,
  String? taskId,
}) =>
    FocusRecord(
      id: id,
      kind: FocusPhase.work,
      taskId: taskId,
      taskTitle: null,
      startedAtMs: at.millisecondsSinceEpoch,
      endedAtMs: at.millisecondsSinceEpoch + seconds * 1000,
      plannedSeconds: 1500,
      actualSeconds: seconds,
      completed: true,
      localDate: on,
    );

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late TaskRepository tasks;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    db = fixture.db;
    tombstones = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, tombstones);
  });
  tearDown(() => db.close());

  test('minutes logged on a task add up to the tracked time on screen',
      () async {
    final rnd = Random(20261109);
    final sessions = FocusSessionRepository(db, fixture.sync, tombstones);
    final ids = [
      for (var i = 0; i < 4; i++) (await tasks.create(title: 't$i')).id,
    ];
    for (var i = 0; i < 40; i++) {
      await sessions.append(work(
        's$i',
        on: LocalDate(2026, 3, 1 + rnd.nextInt(20)),
        at: DateTime(2026, 3, 1, 9).add(Duration(hours: i)),
        seconds: 20 + rnd.nextInt(2400),
        taskId: ids[rnd.nextInt(ids.length)],
      ));
    }
    final reader = AnalyticsReader(db);
    final focus = await reader.focus();
    final logged = {
      for (final t in await reader.tasks()) t.id: t.loggedMinutes,
    };
    for (final id in ids) {
      final shown = focus.sessions
          .where((s) => s.taskId == id)
          .fold<int>(0, (a, s) => a + s.minutes);
      expect(logged[id], shown, reason: 'task $id');
    }
  });

  group('dashboard layout', () {
    late DashboardWidgetRepository repo;
    setUp(() => repo = DashboardWidgetRepository(db, fixture.sync, tombstones));

    test(
        'two widgets that two devices gave the same slot can still be '
        'reordered', () async {
      final a = await repo.add(kind: 'a');
      final b = await repo.add(kind: 'b');
      final c = await repo.add(kind: 'c');
      // What a merge of two devices that each moved a widget into the same gap
      // leaves behind: two rows with one key.
      final stamp = fixture.sync.stamp();
      await db.customStatement(
        'UPDATE dashboard_widgets SET position = ?, hlc = ?, updated_at = ?, '
        'last_device_id = ? WHERE id = ?',
        [a.position, stamp.hlcSql, stamp.updatedAt, stamp.deviceSql, b.id],
      );
      final listed = await repo.list();
      expect(listed.length, 3);
      final first = listed[0];
      final second = listed[1];
      expect(first.position, second.position);
      // Drag the last widget between the two that tie.
      await repo.move(c.id, afterId: first.id, beforeId: second.id);
      final order = [for (final w in await repo.list()) w.id];
      expect(order.indexOf(c.id), 1,
          reason: 'c sits between the two former neighbours');
      expect(order.toSet().length, 3);
      // Positions are distinct again, so the order no longer rests on ids.
      final keys = [for (final w in await repo.list()) w.position];
      expect(keys.toSet().length, 3);
    });

    test('adding after a tied widget does not fail', () async {
      final a = await repo.add(kind: 'a');
      final b = await repo.add(kind: 'b');
      final stamp = fixture.sync.stamp();
      await db.customStatement(
        'UPDATE dashboard_widgets SET position = ?, hlc = ?, updated_at = ?, '
        'last_device_id = ? WHERE id = ?',
        [a.position, stamp.hlcSql, stamp.updatedAt, stamp.deviceSql, b.id],
      );
      final first = (await repo.list()).first;
      await repo.add(kind: 'c', afterId: first.id);
      expect((await repo.list()).length, 3);
    });
  });
}
