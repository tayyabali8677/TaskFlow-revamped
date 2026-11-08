/// P2-T11: the capture triggers and the database-level hardening, against real
/// SQLite and the real repositories (plan section 2.3).
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import '../support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late AreaRepository areas;
  late ProjectRepository projects;
  late TaskRepository tasks;
  late SubtaskRepository subtasks;
  late TagRepository tags;
  late TaskTagRepository taskTags;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    tombstones = TombstoneService(db, fixture.sync);
    areas = AreaRepository(db, fixture.sync, tombstones);
    projects = ProjectRepository(db, fixture.sync, tombstones);
    tasks = TaskRepository(db, fixture.sync, tombstones);
    subtasks = SubtaskRepository(db, fixture.sync, tombstones);
    tags = TagRepository(db, fixture.sync, tombstones);
    taskTags = TaskTagRepository(db, fixture.sync, tombstones);
  });

  tearDown(() => db.close());

  /// column -> (hlc, prev_hlc) for one row.
  Future<Map<String, (String, String?)>> clocks(String table, String id) async {
    final rows = await db.customSelect(
      'SELECT column_name, hlc, prev_hlc FROM sync_field_clock '
      'WHERE entity_table = ? AND row_id = ?',
      variables: [Variable<String>(table), Variable<String>(id)],
    ).get();
    return {
      for (final r in rows)
        r.read<String>('column_name'): (
          r.read<String>('hlc'),
          r.read<String?>('prev_hlc'),
        ),
    };
  }

  Future<List<String>> outbox() async => [
        for (final r in await db
            .customSelect('SELECT entity_table, row_id FROM sync_outbox '
                'ORDER BY seq')
            .get())
          '${r.read<String>('entity_table')}/${r.read<String>('row_id')}',
      ];

  Future<String> hlcOf(String table, String id) async =>
      (await fixture.read<String>(table, id, 'hlc'))!;

  Future<void> expectCaptured(String table, String id) async {
    final row = await hlcOf(table, id);
    final tracked = await db.trackedColumns(table);
    final got = await clocks(table, id);
    expect(got.keys.toSet(), tracked.toSet(),
        reason: '$table: a clock for every tracked column, no other');
    for (final e in got.entries) {
      expect(e.value.$1, row, reason: '$table.${e.key} clock = stamp hlc');
      expect(e.value.$2, isNull,
          reason: '$table.${e.key} has no prev on insert');
    }
    expect(await outbox(), contains('$table/$id'));
  }

  group('capture on insert', () {
    test('each repository insert records every column at the stamp', () async {
      final area = await areas.create(name: 'Work');
      final project = await projects.create(name: 'P', areaId: area.id);
      final task = await tasks.create(
        title: 'T',
        projectId: project.id,
        notes: 'body',
      );
      final sub = await subtasks.create(taskId: task.id, title: 'S');
      final tag = await tags.create(name: 'urgent');
      final link = await taskTags.add(taskId: task.id, tagId: tag.id);

      await expectCaptured('areas', area.id);
      await expectCaptured('projects', project.id);
      await expectCaptured('tasks', task.id);
      await expectCaptured('subtasks', sub.id);
      await expectCaptured('tags', tag.id);
      await expectCaptured('task_tags', link.id);

      // The envelope is not a field, the tombstone is.
      final taskClocks = await clocks('tasks', task.id);
      for (final envelope in ['id', 'hlc', 'updated_at', 'last_device_id']) {
        expect(taskClocks.keys, isNot(contains(envelope)));
      }
      expect(taskClocks.keys, containsAll(<String>['title', 'deleted_at']));
    });

    test('a different stamp per write, one clock per row write', () async {
      final a = await areas.create(name: 'A');
      final b = await areas.create(name: 'B');
      expect((await clocks('areas', a.id))['name']!.$1,
          isNot((await clocks('areas', b.id))['name']!.$1));
    });
  });

  group('capture on update', () {
    test('changing one column moves only that column clock and sets prev',
        () async {
      final task = await tasks.create(title: 'T', notes: 'n');
      final before = await clocks('tasks', task.id);
      final oldHlc = await hlcOf('tasks', task.id);

      await tasks.update(task.id, title: const Value('Renamed'));
      final after = await clocks('tasks', task.id);
      final newHlc = await hlcOf('tasks', task.id);
      expect(newHlc.compareTo(oldHlc), greaterThan(0));

      expect(after['title'], (newHlc, oldHlc));
      for (final c in after.keys.where((c) => c != 'title')) {
        expect(after[c], before[c], reason: 'tasks.$c must not move');
      }
    });

    test('a second change keeps the clock the field had as prev', () async {
      final area = await areas.create(name: 'A');
      await areas.update(area.id, name: const Value('B'));
      final mid = await hlcOf('areas', area.id);
      await areas.update(area.id, name: const Value('C'));
      final last = await hlcOf('areas', area.id);
      expect((await clocks('areas', area.id))['name'], (last, mid));
    });

    test('an update that changes nothing but the stamp moves no field clock',
        () async {
      final area = await areas.create(name: 'A');
      final before = await clocks('areas', area.id);
      final stamp = fixture.sync.stamp();
      await db.customStatement(
        'UPDATE areas SET hlc = ?, updated_at = ?, last_device_id = ? '
        'WHERE id = ?',
        [stamp.hlcSql, stamp.updatedAt, stamp.deviceSql, area.id],
      );
      expect(await clocks('areas', area.id), before);
      expect(
          (await outbox()).where((o) => o == 'areas/${area.id}'), hasLength(2),
          reason: 'still queued: the row envelope changed');
    });

    test('soft deleting a subtree writes one deleted_at clock for every row',
        () async {
      final area = await areas.create(name: 'A');
      final project = await projects.create(name: 'P', areaId: area.id);
      final task = await tasks.create(title: 'T', projectId: project.id);
      final sub = await subtasks.create(taskId: task.id, title: 'S');
      final tag = await tags.create(name: 'x');
      final link = await taskTags.add(taskId: task.id, tagId: tag.id);

      final tagClockBefore = await clocks('tags', tag.id);
      final counts = await tombstones.softDelete('areas', area.id);
      final deleteHlc = counts.deleteHlc!;

      for (final (table, id) in [
        ('areas', area.id),
        ('projects', project.id),
        ('tasks', task.id),
        ('subtasks', sub.id),
        ('task_tags', link.id),
      ]) {
        final c = (await clocks(table, id))['deleted_at']!;
        expect(c.$1, deleteHlc, reason: '$table deleted_at clock');
        expect(c.$2, isNotNull, reason: '$table deleted_at has a prev');
      }
      // The tag is not under the area: untouched.
      expect(await clocks('tags', tag.id), tagClockBefore);
    });

    test('a restore (revive) moves deleted_at again with the previous clock',
        () async {
      final area = await areas.create(name: 'A');
      final deleted = await tombstones.softDelete('areas', area.id);
      await tombstones.restore('areas', area.id,
          expectedHlc: deleted.deleteHlc!);
      final c = (await clocks('areas', area.id))['deleted_at']!;
      expect(c.$1, await hlcOf('areas', area.id));
      expect(c.$2, deleted.deleteHlc);
    });
  });

  group('applying switch', () {
    test(
        'with applying = 1 nothing is captured and the stamp guard stands '
        'down', () async {
      final area = await areas.create(name: 'A');
      final clocksBefore = await clocks('areas', area.id);
      final outboxBefore = await outbox();

      await db.withCaptureSuspended(() async {
        // A merged remote row: arrives with someone else's clock, lower than
        // the local one is allowed (it simply loses/merges elsewhere).
        await db.customStatement(
          "UPDATE areas SET name = 'remote' WHERE id = ?",
          [area.id],
        );
        await fixture.insert('areas', {
          'name': 'remote row',
          'position': 0,
          'archived': 0,
        });
      });

      expect(await clocks('areas', area.id), clocksBefore);
      expect(await outbox(), outboxBefore);
      expect(
        (await db
                .customSelect('SELECT applying FROM sync_apply_state')
                .getSingle())
            .read<int>('applying'),
        0,
        reason: 'the switch is released afterwards',
      );
      // And capture works again.
      await areas.update(area.id, name: const Value('local'));
      expect((await outbox()).length, outboxBefore.length + 1);
    });

    test('the switch is released even when the body throws', () async {
      await expectLater(
        db.withCaptureSuspended(() async => throw StateError('boom')),
        throwsStateError,
      );
      expect(
        (await db
                .customSelect('SELECT applying FROM sync_apply_state')
                .getSingle())
            .read<int>('applying'),
        0,
      );
    });
  });

  group('hardening: unstamped writes', () {
    test('changing a column without raising hlc aborts and changes nothing',
        () async {
      final area = await areas.create(name: 'A');
      await expectLater(
        db.customStatement(
            "UPDATE areas SET name = 'sneaky' WHERE id = ?", [area.id]),
        throwsA(isA<SqliteException>().having(
          (e) => e.message,
          'message',
          contains('unstamped write to areas'),
        )),
      );
      expect(await fixture.read<String>('areas', area.id, 'name'), 'A');
    });

    test('a write with a LOWER hlc aborts too', () async {
      final area = await areas.create(name: 'A');
      await expectLater(
        db.customStatement(
          "UPDATE areas SET name = 'old', hlc = ? WHERE id = ?",
          ['00000000000000-0000-0000000000000000', area.id],
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('a stamped write passes, as does a stamp-only write', () async {
      final area = await areas.create(name: 'A');
      await areas.update(area.id, name: const Value('B'));
      final stamp = fixture.sync.stamp();
      await db.customStatement(
        'UPDATE areas SET hlc = ? WHERE id = ?',
        [stamp.hlcSql, area.id],
      );
      expect(await fixture.read<String>('areas', area.id, 'name'), 'B');
    });

    test('rows of tables that do not sync are not guarded', () async {
      // Every replicating table syncs from schema v8 on, so the example is a
      // local-only one: no tracking columns, no triggers.
      await db.customStatement(
          "INSERT INTO sync_state (key, value) VALUES ('probe', 'a')");
      await db.customStatement(
          "UPDATE sync_state SET value = 'b' WHERE key = 'probe'");
      final row = await db
          .customSelect("SELECT value FROM sync_state WHERE key = 'probe'")
          .getSingle();
      expect(row.read<String>('value'), 'b');
    });

    test('the finance tables sync: an account edit is captured and guarded',
        () async {
      final id = await fixture.insert('accounts', {
        'name': 'Cash',
        'kind': 'cash',
        'currency': 'PKR',
        'opening_balance_minor': 0,
      });
      expect(await clocks('accounts', id), isNotEmpty);
      await expectLater(
        db.customStatement(
            "UPDATE accounts SET name = 'Wallet' WHERE id = ?", [id]),
        throwsA(isA<SqliteException>()),
        reason: 'an unstamped write is refused',
      );
    });
  });

  group('hardening: physical delete', () {
    test('a hard DELETE on a replicating, enabled table aborts', () async {
      final tag = await tags.create(name: 'x');
      await expectLater(
        db.customStatement('DELETE FROM tags WHERE id = ?', [tag.id]),
        throwsA(isA<SqliteException>().having(
          (e) => e.message,
          'message',
          contains('outside garbage collection'),
        )),
      );
      expect(await fixture.exists('tags', tag.id), isTrue);
    });

    test('garbage collection may delete, and the flag never leaks', () async {
      final tag = await tags.create(name: 'x');
      await tombstones.softDelete('tags', tag.id);
      final removed = await TombstoneCollector(db).purge(
        now: DateTime.fromMillisecondsSinceEpoch(
          fixture.clock.millis + const Duration(days: 91).inMilliseconds,
        ),
      );
      expect(removed['tags'], 1);
      expect(await fixture.exists('tags', tag.id), isFalse);
      expect(
        await db
            .customSelect(
                "SELECT COUNT(*) AS n FROM sync_state WHERE key = 'gc_running'")
            .getSingle()
            .then((r) => r.read<int>('n')),
        0,
      );
      // Guard is back on.
      final other = await tags.create(name: 'y');
      await expectLater(
        db.customStatement('DELETE FROM tags WHERE id = ?', [other.id]),
        throwsA(isA<SqliteException>()),
      );
    });

    test('a purge that fails halfway leaves the guard on', () async {
      final tag = await tags.create(name: 'x');
      await expectLater(
        db.withPhysicalDeleteAllowed<void>(() async {
          throw StateError('purge failed');
        }),
        throwsStateError,
      );
      await expectLater(
        db.customStatement('DELETE FROM tags WHERE id = ?', [tag.id]),
        throwsA(isA<SqliteException>()),
      );
    });

    test('local-only tables are not guarded', () async {
      await db.customStatement(
        "INSERT INTO sync_state (key, value) VALUES ('k', 'v')",
      );
      await db.customStatement("DELETE FROM sync_state WHERE key = 'k'");
    });
  });

  group('installer', () {
    Future<Set<String>> triggersOn(String table) async => {
          for (final r in await db.customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'trigger' "
            'AND tbl_name = ?',
            variables: [Variable<String>(table)],
          ).get())
            r.read<String>('name'),
        };

    test('every enabled table has all four triggers, no other table has any',
        () async {
      expect(syncEnabledTables, isNotEmpty);
      for (final spec in schemaTables) {
        final got = {
          for (final n in await triggersOn(spec.name))
            if (n.startsWith('tf_sync_')) n,
        };
        if (spec.syncEnabled) {
          expect(
            got,
            {
              for (final k in ['ai', 'au', 'bu', 'bd'])
                'tf_sync_${spec.name}_$k',
            },
            reason: spec.name,
          );
        } else {
          expect(got, isEmpty, reason: '${spec.name} does not sync');
        }
      }
    });

    test(
        'the enabled set is tasks, time, P4 life, P5 notes and P6 finance tables, all replicating',
        () {
      expect(
        {for (final s in syncEnabledTables) s.name},
        {
          'areas',
          'projects',
          'tasks',
          'subtasks',
          'tags',
          'task_tags',
          'recurrence_rules',
          'recurrence_overrides',
          'reminders',
          // Schema v5 (P3).
          'focus_sessions',
          'energy_zones',
          // Schema v6 (P4).
          'habits',
          'habit_completions',
          'habit_skips',
          'habit_challenges',
          'routine_items',
          'routine_logs',
          'mood_logs',
          'sleep_logs',
          'wellness_days',
          'gratitude_entries',
          'goals',
          'key_results',
          'goal_links',
          'milestones',
          'ritual_logs',
          'weekly_reviews',
          // Schema v7 (P5).
          'note_folders',
          'notes',
          'note_versions',
          'note_tags',
          'note_task_links',
          'reading_items',
          'reading_item_tags',
          'templates',
          'template_items',
          // Schema v8 (P6).
          'accounts',
          'finance_categories',
          'transactions',
          'transfers',
          'savings_goals',
          'savings_contributions',
          'debts',
          'debt_repayments',
          'budgets',
          'files',
          'transaction_receipts',
          // Schema v9 (P7).
          'custom_field_defs',
          'custom_field_values',
          'assignees',
          'task_votes',
          'task_relations',
          'sprints',
          'sprint_tasks',
          'whiteboards',
          'whiteboard_elements',
          'xp_events',
          'badges',
          'rpg_cards',
          'rpg_profiles',
          'rpg_programs',
          'rpg_program_days',
          'automation_rules',
          'automation_logs',
          'scheduled_triggers',
          'activity_log',
          'subjects',
          'assignments',
          'exams',
          'study_logs',
          'dashboard_widgets',
        },
      );
      for (final s in syncEnabledTables) {
        expect(s.replicates, isTrue);
      }
      // Class 6 columns are declared where the plan says.
      expect(specFor('tasks').longTextColumns, ['notes']);
      expect(specFor('projects').longTextColumns, ['description']);
      expect(specFor('notes').longTextColumns, ['body']);
      // The derived indexes are per install: no triggers, no clocks.
      expect(specFor('notes_fts').syncEnabled, isFalse);
      expect(specFor('note_link_index').syncEnabled, isFalse);
      // The timer's running state is per install: no triggers, no clocks.
      expect(specFor('focus_timer_state').syncEnabled, isFalse);
    });

    test('install is idempotent and hash-gated', () async {
      final installer = SyncTriggerInstaller(db);
      expect(await installer.install(), isFalse,
          reason: 'beforeOpen already installed them');
      expect(await installer.install(), isFalse);
    });

    test('a missing trigger is put back', () async {
      await db.customStatement('DROP TRIGGER tf_sync_tags_bd');
      expect(await SyncTriggerInstaller(db).install(), isTrue);
      expect(await triggersOn('tags'), contains('tf_sync_tags_bd'));
    });

    test('a column added by a later schema is captured after reinstall',
        () async {
      await db.customStatement('ALTER TABLE areas ADD COLUMN extra TEXT');
      expect(await SyncTriggerInstaller(db).install(), isTrue,
          reason: 'the live column list changed, so the hash did');
      final area = await areas.create(name: 'A');
      expect((await clocks('areas', area.id)).keys, contains('extra'));
      await areas.update(area.id, name: const Value('B'));
    });

    test(
        'hardenUnstampedWrites: false leaves capture but drops the stamp '
        'guard', () async {
      final loose = SyncTriggerInstaller(db, hardenUnstampedWrites: false);
      expect(await loose.install(), isTrue);
      addTearDown(() => SyncTriggerInstaller(db).install());
      expect(await triggersOn('areas'), isNot(contains('tf_sync_areas_bu')));
      final area = await areas.create(name: 'A');
      await db.customStatement(
          "UPDATE areas SET name = 'loose' WHERE id = ?", [area.id]);
      // Still captured, with the (unchanged) row clock.
      expect((await clocks('areas', area.id))['name']!.$1,
          await hlcOf('areas', area.id));
      // The delete guard is not optional.
      await expectLater(
        db.customStatement('DELETE FROM areas WHERE id = ?', [area.id]),
        throwsA(isA<SqliteException>()),
      );
    });

    test('tracked columns exclude the envelope and local columns', () async {
      for (final spec in syncEnabledTables) {
        final cols = await db.trackedColumns(spec.name);
        expect(cols, isNot(contains('id')), reason: spec.name);
        expect(cols, isNot(contains('hlc')), reason: spec.name);
        expect(cols, isNot(contains('updated_at')), reason: spec.name);
        expect(cols, isNot(contains('last_device_id')), reason: spec.name);
        expect(cols, contains('deleted_at'), reason: spec.name);
        for (final local in spec.localColumns) {
          expect(cols, isNot(contains(local)));
        }
      }
    });
  });

  group('whole-schema behaviour with capture on', () {
    test('foreign keys stay clean and the outbox lists every touched row',
        () async {
      final area = await areas.create(name: 'A');
      final project = await projects.create(name: 'P', areaId: area.id);
      final task = await tasks.create(title: 'T', projectId: project.id);
      await tombstones.softDelete('projects', project.id);
      expect(await db.foreignKeyViolations(), isEmpty);
      final queue = (await outbox()).toSet();
      expect(
          queue,
          containsAll(<String>[
            'areas/${area.id}',
            'projects/${project.id}',
            'tasks/${task.id}',
          ]));
    });
  });
}
