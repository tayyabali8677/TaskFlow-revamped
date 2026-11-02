/// Schema assertions, implementing the checks required by
/// `docs/specs/04-SYNC-READINESS.md` sections 5.1.2, 5.3.5 and 9.
///
/// Every assertion here runs against **real SQLite**, reading the schema the
/// database actually built, not the Dart source that describes it. That is the
/// whole point of the file. A comment saying a column collates BINARY and a
/// column that actually does are different things, and only one of them is
/// still true after somebody edits the table.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

void main() {
  late TaskFlowDatabase db;

  setUp(() async {
    db = openTestDatabase();
    // Force the connection open so beforeOpen runs.
    await db.customSelect('SELECT 1').get();
  });

  tearDown(() => db.close());

  group('pragmas', () {
    test('foreign key enforcement is actually on', () async {
      // SQLite ships with this OFF. Without it every FOREIGN KEY in the schema
      // is decoration: RESTRICT restricts nothing and orphans accumulate in
      // silence. This is the single most important assertion in the file.
      expect(await db.foreignKeysEnabled(), isTrue);
    });

    test('a restricted delete is genuinely refused', () async {
      // The pragma being on is necessary but not sufficient — this proves the
      // constraint fires.
      final fixture = Fixture(db);
      await fixture.installDevice();
      final tree = await fixture.seedTree();

      expect(
        () => db.customStatement(
          'DELETE FROM areas WHERE id = ?',
          [tree.areaId],
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('the database starts with no foreign key violations', () async {
      expect(await db.foreignKeyViolations(), isEmpty);
    });
  });

  group('sync class coverage', () {
    test('every table in the database is assigned a class', () async {
      // The check section 9 calls "the one that keeps this honest over time".
      // Without it, table forty-one is added in Phase 6 with no class, nobody
      // notices, and the strategy has lapsed years before anyone tries to sync.
      final tables = await _tableNames(db);
      for (final table in tables) {
        expect(
          () => specFor(table),
          returnsNormally,
          reason: '$table has no SyncClass in schemaTables',
        );
      }
    });

    test('the registry names no table that does not exist', () async {
      final tables = await _tableNames(db);
      for (final spec in schemaTables) {
        expect(tables, contains(spec.name));
      }
    });

    test('every replicating table carries the four tracking columns', () async {
      for (final spec in schemaTables) {
        if (!spec.replicates) continue;
        final columns = await _columnNames(db, spec.name);
        expect(
          columns,
          containsAll(
              <String>['hlc', 'updated_at', 'last_device_id', 'deleted_at']),
          reason: '${spec.name} is missing a tracking column',
        );
      }
    });

    test('no local-only table pretends to be synchronisable', () async {
      // A local-only table with a deleted_at column invites someone to write a
      // tombstone that will never replicate anywhere.
      for (final spec in schemaTables) {
        if (spec.replicates) continue;
        final columns = await _columnNames(db, spec.name);
        // `sync_field_clock.hlc` is the clock OF a replicated field of another
        // table, not a tracking column of its own row: it has no `updated_at`,
        // no `last_device_id` and no tombstone.
        //
        // `notes_fts.hlc` is the clock of the NOTE it indexes (an unindexed
        // column of a derived search index), not a tracking column.
        if (spec.name != 'sync_field_clock' && spec.name != 'notes_fts') {
          expect(columns, isNot(contains('hlc')), reason: spec.name);
        }
        expect(columns, isNot(contains('updated_at')), reason: spec.name);
        expect(columns, isNot(contains('last_device_id')), reason: spec.name);
        expect(columns, isNot(contains('deleted_at')), reason: spec.name);
      }
    });

    test('no replicating table stores a derived value', () async {
      // Class 3. Syncing one of these guarantees corruption: two devices each
      // apply a delta to the same total and one is lost silently. The old app
      // managed to hit this with no sync at all.
      const forbidden = {
        'accounts': ['balance', 'current_balance'],
        'habits': ['streak', 'longest_streak', 'current_streak'],
        // Schema v6: all derived from the history or the key results.
        'habit_challenges': ['days_completed', 'days_remaining', 'progress'],
        'goals': ['progress', 'progress_pct'],
        'milestones': ['days_remaining', 'is_missed', 'progress'],
        'sleep_logs': ['duration_minutes', 'duration'],
        'gratitude_entries': ['word_count'],
        'weekly_reviews': ['completion_rate', 'summary'],
        // Schema v7: all computed from the body or the links.
        'notes': [
          'word_count',
          'excerpt',
          'backlink_count',
          'link_count',
          'task_count',
          'plain_text',
        ],
        'reading_items': ['is_overdue', 'queue_minutes'],
        'templates': ['task_count', 'item_count'],
      };
      for (final entry in forbidden.entries) {
        final columns = await _columnNames(db, entry.key);
        for (final column in entry.value) {
          expect(
            columns,
            isNot(contains(column)),
            reason: '${entry.key}.$column is derived and must not be stored',
          );
        }
      }
    });
  });

  group('foreign key actions', () {
    test('no synchronisable table is the target of ON DELETE CASCADE',
        () async {
      // Section 5.3.5. A physical cascade removes child rows without leaving
      // tombstones, so the other device never learns and the rows come back as
      // orphans pointing at a parent that no longer exists.
      //
      // Read from PRAGMA foreign_key_list, which reports the action SQLite
      // parsed, rather than by matching the schema text.
      for (final table in await _tableNames(db)) {
        for (final fk in await _foreignKeys(db, table)) {
          final target = fk['table']! as String;
          if (!specFor(target).replicates) continue;
          expect(
            fk['on_delete'],
            isNot('CASCADE'),
            reason: '$table.${fk['from']} cascades from $target, '
                'which replicates',
          );
        }
      }
    });

    test('the only cascade in the schema is between local-only tables',
        () async {
      final cascades = <String>[];
      for (final table in await _tableNames(db)) {
        for (final fk in await _foreignKeys(db, table)) {
          if (fk['on_delete'] == 'CASCADE') {
            cascades.add('$table.${fk['from']} -> ${fk['table']}');
          }
        }
      }
      expect(cascades, ['device_preferences.device_id -> device']);
    });

    test('every foreign key has a declared dependency edge', () async {
      // Section 5.3.3: the dependency graph must be declared, not discovered.
      // A child table with no declared edge is silently left out of its
      // parent's subtree walk, producing exactly the orphan state tombstoning
      // exists to prevent.
      for (final table in await _tableNames(db)) {
        for (final fk in await _foreignKeys(db, table)) {
          final target = fk['table']! as String;
          final column = fk['from']! as String;

          // A correction chain points a money table at itself. It is not a
          // parent-child edge and has no place in the deletion graph.
          if (target == table) continue;

          final declared = dependencyGraph.any((e) =>
              e.parent == target &&
              e.child == table &&
              e.childColumn == column);
          expect(
            declared,
            isTrue,
            reason: 'undeclared edge: $table.$column -> $target',
          );
        }
      }
    });

    test('every declared edge exists in the database', () async {
      for (final edge in dependencyGraph) {
        final keys = await _foreignKeys(db, edge.child);
        final found = keys.any(
          (fk) => fk['table'] == edge.parent && fk['from'] == edge.childColumn,
        );
        expect(found, isTrue, reason: 'declared but absent: $edge');
      }
    });
  });

  group('collation', () {
    test('hlc and id collate BINARY explicitly', () async {
      // Section 5.1.2. SQLite's default for TEXT is already BINARY, so this
      // changes nothing today; it is stated so that an inherited or accidental
      // NOCASE cannot silently make ordering case-insensitive and break the
      // tie-break component. Indexes inherit the column collation.
      //
      // Collation is not exposed by PRAGMA table_info, so this reads the stored
      // CREATE TABLE text, which is the only place SQLite keeps it.
      for (final spec in schemaTables) {
        // A virtual table: no columns of its own to state a collation on.
        if (spec.name == 'notes_fts') continue;
        final sql = await _createSql(db, spec.name);
        if (spec.name == 'note_link_index') {
          // Composite key, no `id`.
          for (final column in ['source_note_id', 'target_id']) {
            expect(
              RegExp('\\b$column\\b[^,]*COLLATE BINARY').hasMatch(sql),
              isTrue,
              reason: 'note_link_index.$column must state COLLATE BINARY',
            );
          }
          continue;
        }
        if (spec.name == 'import_records') {
          // Composite natural key, no `id` column. Every column that is
          // compared as an identifier states the collation instead.
          for (final column in [
            'legacy_collection',
            'legacy_id',
            'target_id',
            'target_hlc',
          ]) {
            expect(
              RegExp('\\b$column\\b[^,]*COLLATE BINARY').hasMatch(sql),
              isTrue,
              reason: 'import_records.$column must state COLLATE BINARY',
            );
          }
          continue;
        }
        if (spec.name.startsWith('sync_') && spec.name != 'sync_conflict') {
          // Bookkeeping tables are keyed by (table, row, ...) or a key, not
          // an `id`: every text column compared as an identifier says BINARY.
          final identifiers = {
            'sync_field_clock': [
              'entity_table',
              'row_id',
              'column_name',
              'hlc'
            ],
            'sync_outbox': ['entity_table', 'row_id'],
            'sync_apply_state': <String>[],
            'sync_state': ['key'],
            'sync_peer': ['peer_id'],
            'sync_parked': ['entity_table', 'row_id'],
          }[spec.name]!;
          for (final column in identifiers) {
            expect(
              RegExp('\\b$column\\b[^,]*COLLATE BINARY').hasMatch(sql),
              isTrue,
              reason: '${spec.name}.$column must state COLLATE BINARY',
            );
          }
          continue;
        }
        expect(
          RegExp(r'\bid\b[^,]*COLLATE BINARY').hasMatch(sql),
          isTrue,
          reason: '${spec.name}.id must state COLLATE BINARY',
        );
        if (spec.replicates) {
          expect(
            RegExp(r'\bhlc\b[^,]*COLLATE BINARY').hasMatch(sql),
            isTrue,
            reason: '${spec.name}.hlc must state COLLATE BINARY',
          );
        }
      }
    });

    test('no column collates NOCASE', () async {
      // One NOCASE column would make ordering case-insensitive, and an HLC or
      // UUID compared case-insensitively silently returns the wrong winner.
      for (final spec in schemaTables) {
        final sql = await _createSql(db, spec.name);
        expect(sql.toUpperCase(), isNot(contains('NOCASE')), reason: spec.name);
      }
    });
  });

  group('natural keys', () {
    test('every naturally-keyed table has the matching UNIQUE constraint',
        () async {
      // Section 7. The unique constraint and the deterministic primary key must
      // describe the same fact, or two devices logging the same thing produce
      // either a violation or two rows that should be one.
      for (final spec in schemaTables) {
        final naturalKey = spec.naturalKey;
        if (naturalKey == null) continue;

        final indexes = await _uniqueIndexColumns(db, spec.name);
        // orderedEquals, not the bare list: Dart lists compare by identity, so
        // `contains(naturalKey)` would never match an equal-but-distinct list.
        expect(
          indexes,
          contains(orderedEquals(naturalKey)),
          reason: '${spec.name} needs UNIQUE (${naturalKey.join(', ')})',
        );
      }
    });

    test('a duplicate natural key is refused', () async {
      final fixture = Fixture(db);
      await fixture.installDevice();
      final habitId = await fixture.insert('habits', {
        'name': 'Read',
        'schedule_days': '1234567',
        'start_date': '2026-01-01',
        'shields_available': 0,
        'archived': 0,
      });

      await fixture.insert('habit_completions', {
        'habit_id': habitId,
        'date': '2026-03-03',
        'recorded_at': 0,
      });

      expect(
        () => fixture.insert('habit_completions', {
          'habit_id': habitId,
          'date': '2026-03-03',
          'recorded_at': 0,
        }),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('indexes', () {
    test('every foreign key column is indexed', () async {
      // SQLite does not index foreign keys automatically, unlike most
      // databases. Without these, every RESTRICT check and every subtree walk
      // is a full table scan, so tombstoning a project would cost the size of
      // the tasks table rather than the size of the project.
      for (final edge in dependencyGraph) {
        final indexed = await _indexedColumns(db, edge.child);
        expect(
          indexed.any((cols) => cols.first == edge.childColumn),
          isTrue,
          reason: '${edge.child}.${edge.childColumn} is a foreign key with no '
              'index, so checking it scans the whole table',
        );
      }
    });

    test('deleted_at is indexed on every replicating table', () async {
      // Filtered on every read of every replicating table.
      for (final spec in schemaTables) {
        if (!spec.replicates) continue;
        final indexed = await _indexedColumns(db, spec.name);
        expect(
          indexed.any((cols) => cols.contains('deleted_at')),
          isTrue,
          reason: spec.name,
        );
      }
    });
  });

  group('money columns', () {
    test('no money column is stored as REAL', () async {
      // A float balance drifts, and a drifting balance stops matching the
      // transactions that produced it. Money is integer minor units everywhere.
      for (final table in ['accounts', 'transactions', 'transfers']) {
        final rows = await db.customSelect('PRAGMA table_info($table)').get();
        for (final row in rows) {
          final name = row.read<String>('name');
          if (!name.contains('minor') && !name.contains('balance')) continue;
          expect(
            row.read<String>('type').toUpperCase(),
            'INTEGER',
            reason: '$table.$name holds money and must be an integer',
          );
        }
      }
    });

    test('the money tables carry the correction and void columns', () async {
      // Section 6.1. Edit is a correction, Delete is a void, and neither
      // mutates a money-bearing field.
      for (final table in ['transactions', 'transfers']) {
        final columns = await _columnNames(db, table);
        expect(
          columns,
          containsAll(<String>[
            'supersedes_id',
            'superseded_by_id',
            'reverses_id',
            'voided_at',
            'void_reason',
          ]),
          reason: table,
        );
      }
    });

    test('voided_at is separate from deleted_at', () async {
      // They mean different things and are never conflated: deleted_at means
      // gone and will be purged; voided_at means this fact does not count but
      // the record of it does, because reconciling against a bank statement
      // months later needs to see what was voided and when.
      final columns = await _columnNames(db, 'transactions');
      expect(columns, contains('voided_at'));
      expect(columns, contains('deleted_at'));
    });
  });

  group('purge order', () {
    test('every child precedes its parent', () async {
      final order = purgeOrder();
      for (final edge in dependencyGraph) {
        expect(
          order.indexOf(edge.child),
          lessThan(order.indexOf(edge.parent)),
          reason: '${edge.child} must be purged before ${edge.parent}',
        );
      }
    });

    test('covers every table exactly once', () {
      final order = purgeOrder();
      expect(order.toSet(), hasLength(order.length));
      expect(order.toSet(), schemaTables.map((s) => s.name).toSet());
    });

    test('a subtree walk is deepest first', () {
      final order = tombstoneOrderFrom('areas');
      expect(order.last, 'areas');
      expect(order.indexOf('subtasks'), lessThan(order.indexOf('tasks')));
      expect(order.indexOf('tasks'), lessThan(order.indexOf('projects')));
      expect(order.indexOf('projects'), lessThan(order.indexOf('areas')));
    });

    test('a table reachable by two parents appears once', () {
      // task_tags hangs off both tasks and tags.
      final order = tombstoneOrderFrom('tasks');
      expect(order.where((t) => t == 'task_tags'), hasLength(1));
    });
  });

  group('schema v4 (P2 sync bookkeeping)', () {
    test('schemaVersion is at least 4', () {
      expect(db.schemaVersion, greaterThanOrEqualTo(4));
    });

    test('the seven sync tables are local-only, unreferenced and uncascaded',
        () async {
      expect(syncBookkeepingTables, hasLength(7));
      for (final t in syncBookkeepingTables) {
        expect(specFor(t).syncClass, SyncClass.localOnly, reason: t);
        expect(await _foreignKeys(db, t), isEmpty,
            reason: '$t must not be able to block a tombstone or a purge');
      }
      for (final table in await _tableNames(db)) {
        for (final fk in await _foreignKeys(db, table)) {
          expect(syncBookkeepingTables, isNot(contains(fk['table'])),
              reason: '$table references a bookkeeping table');
        }
      }
    });

    test('the registry flags make sense', () async {
      for (final spec in schemaTables) {
        if (spec.syncEnabled) {
          expect(spec.replicates, isTrue, reason: '${spec.name} enabled');
        }
        final columns = await _columnNames(db, spec.name);
        for (final c in [
          ...spec.immutableColumns,
          ...spec.longTextColumns,
          ...spec.localColumns,
        ]) {
          expect(columns, contains(c), reason: '${spec.name}.$c');
        }
        if (!spec.replicates) {
          expect(spec.longTextColumns, isEmpty);
          expect(spec.immutableColumns, isEmpty);
        }
      }
    });

    test('sync_field_clock is keyed by (table, row, column)', () async {
      await db.customStatement(
        "INSERT INTO sync_field_clock (entity_table, row_id, column_name, hlc) "
        "VALUES ('tasks', 'r', 'title', 'h')",
      );
      await expectLater(
        db.customStatement(
          "INSERT INTO sync_field_clock (entity_table, row_id, column_name, "
          "hlc) VALUES ('tasks', 'r', 'title', 'h2')",
        ),
        throwsA(isA<SqliteException>()),
      );
      // Case matters: identifiers collate BINARY.
      await db.customStatement(
        "INSERT INTO sync_field_clock (entity_table, row_id, column_name, hlc) "
        "VALUES ('tasks', 'R', 'title', 'h')",
      );
    });

    test('sync_outbox numbers its entries and keeps duplicates', () async {
      for (var i = 0; i < 3; i++) {
        await db.customStatement(
          "INSERT INTO sync_outbox (entity_table, row_id) VALUES ('tasks', 'r')",
        );
      }
      final seqs = [
        for (final r in await db
            .customSelect('SELECT seq FROM sync_outbox ORDER BY seq')
            .get())
          r.read<int>('seq'),
      ];
      expect(seqs, [1, 2, 3]);
    });

    test('sync_apply_state is a single row', () async {
      expect(
        (await db
                .customSelect('SELECT id, applying FROM sync_apply_state')
                .get())
            .map((r) => r.data),
        [
          {'id': 1, 'applying': 0},
        ],
        reason: 'seeded by onCreate',
      );
      await expectLater(
        db.customStatement(
            'INSERT INTO sync_apply_state (id, applying) VALUES (2, 0)'),
        throwsA(isA<SqliteException>()),
      );
    });

    test('hlc-bearing sync columns state COLLATE BINARY', () async {
      for (final (table, column) in [
        ('sync_field_clock', 'hlc'),
        ('sync_field_clock', 'prev_hlc'),
        ('sync_conflict', 'lost_hlc'),
        ('sync_conflict', 'kept_hlc'),
      ]) {
        expect(
          RegExp('\\b$column\\b[^,]*COLLATE BINARY')
              .hasMatch(await _createSql(db, table)),
          isTrue,
          reason: '$table.$column',
        );
      }
    });
  });

  group('schema v5 (P3 time)', () {
    test('schemaVersion is at least 5', () {
      expect(db.schemaVersion, greaterThanOrEqualTo(5));
    });

    test('registry: classes and sync flags of the three new tables', () {
      final sessions = specFor('focus_sessions');
      expect(sessions.syncClass, SyncClass.appendOnly);
      expect(sessions.syncEnabled, isTrue);
      expect(sessions.immutableColumns, isNotEmpty);
      expect(sessions.immutableColumns, isNot(contains('deleted_at')));
      expect(sessions.naturalKey, isNull, reason: 'id is a hash incl. device');

      final zones = specFor('energy_zones');
      expect(zones.syncClass, SyncClass.fieldLevelLww);
      expect(zones.syncEnabled, isTrue);

      final timer = specFor('focus_timer_state');
      expect(timer.syncClass, SyncClass.localOnly);
      expect(timer.syncEnabled, isFalse);
    });

    test('focus_sessions keeps history: no foreign key, no edge', () async {
      expect(await _foreignKeys(db, 'focus_sessions'), isEmpty,
          reason: 'a deleted task must neither block nor erase history');
      expect(
        dependencyGraph.where(
            (e) => e.child == 'focus_sessions' || e.parent == 'focus_sessions'),
        isEmpty,
      );
      expect(tombstoneOrderFrom('tasks'), isNot(contains('focus_sessions')));
    });

    test('energy_zones is standalone', () async {
      expect(await _foreignKeys(db, 'energy_zones'), isEmpty);
      expect(
        dependencyGraph.where(
            (e) => e.child == 'energy_zones' || e.parent == 'energy_zones'),
        isEmpty,
      );
    });

    test('focus_timer_state is local-only, unreferenced, a singleton',
        () async {
      expect(await _foreignKeys(db, 'focus_timer_state'), isEmpty);
      final columns = await _columnNames(db, 'focus_timer_state');
      expect(
          columns,
          containsAll(<String>[
            'id',
            'status',
            'phase',
            'task_id',
            'phase_started_at',
            'phase_ends_at',
            'phase_planned_ms',
            'paused_remaining_ms',
            'cycle_index',
            'last_seen_at',
            'settings_json',
          ]));
      await db.customStatement(
        "INSERT INTO focus_timer_state (id, status, phase, phase_started_at, "
        "phase_ends_at, phase_planned_ms, paused_remaining_ms, cycle_index, "
        "last_seen_at, settings_json) "
        "VALUES ('singleton', 'idle', 'work', 0, 0, 0, 0, 0, 0, '{}')",
      );
      await expectLater(
        db.customStatement(
          "INSERT INTO focus_timer_state (id, status, phase, phase_started_at, "
          "phase_ends_at, phase_planned_ms, paused_remaining_ms, cycle_index, "
          "last_seen_at, settings_json) "
          "VALUES ('second', 'idle', 'work', 0, 0, 0, 0, 0, 0, '{}')",
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('tasks.scheduled_start_minute is nullable and limited to 0..1439',
        () async {
      final fixture = Fixture(db);
      await fixture.installDevice();
      Future<String> withMinute(int? m) => fixture.insert('tasks', {
            'task_number': 'S-${m ?? 'null'}',
            'title': 't',
            'status': TaskStatus.values.first.dbValue,
            'priority': Priority.values.first.dbValue,
            'scheduled_start_minute': m,
          });
      await withMinute(0);
      await withMinute(1439);
      await withMinute(null);
      for (final bad in [-1, 1440]) {
        await expectLater(withMinute(bad), throwsA(isA<SqliteException>()));
      }
    });

    test('energy_zones refuses an impossible range', () async {
      final fixture = Fixture(db);
      await fixture.installDevice();
      Future<String> zone(int s, int e) => fixture.insert('energy_zones', {
            'start_minute': s,
            'end_minute': e,
            'level': 'peak',
            'position': 0,
          });
      await zone(0, 1440);
      for (final (s, e) in [(-1, 10), (10, 10), (20, 10), (0, 1441)]) {
        await expectLater(zone(s, e), throwsA(isA<SqliteException>()),
            reason: '$s-$e');
      }
    });

    test(
        'focus_sessions refuses negative durations and an end before the start',
        () async {
      final fixture = Fixture(db);
      await fixture.installDevice();
      Future<String> session(
              {int planned = 60, int actual = 60, int end = 2}) =>
          fixture.insert('focus_sessions', {
            'kind': 'work',
            'started_at': 1,
            'ended_at': end,
            'planned_seconds': planned,
            'actual_seconds': actual,
            'completed': 1,
            'local_date': '2026-11-02',
          });
      await session();
      await expectLater(session(planned: -1), throwsA(isA<SqliteException>()));
      await expectLater(session(actual: -1), throwsA(isA<SqliteException>()));
      await expectLater(session(end: 0), throwsA(isA<SqliteException>()));
    });

    test('list indexes exist on the new tables and are partial on live rows',
        () async {
      for (final name in [
        'idx_focus_sessions_local_date',
        'idx_focus_sessions_task_id',
        'idx_tasks_scheduled_date',
      ]) {
        final row = await db.customSelect(
          "SELECT sql FROM sqlite_master WHERE type = 'index' AND name = ?",
          variables: [Variable<String>(name)],
        ).getSingleOrNull();
        expect(row, isNotNull, reason: name);
        expect(row!.read<String>('sql'), contains('deleted_at IS NULL'),
            reason: name);
      }
    });

    test('a focus session survives a hard task purge order (no edge)', () {
      final order = purgeOrder();
      expect(order, contains('focus_sessions'));
      expect(order, contains('energy_zones'));
    });
  });

  group('schema v6 (P4 habits, routine, wellness, goals, reflection)', () {
    const classes = <String, SyncClass>{
      'habits': SyncClass.fieldLevelLww,
      'habit_challenges': SyncClass.fieldLevelLww,
      'habit_completions': SyncClass.appendOnly,
      'habit_skips': SyncClass.appendOnly,
      'routine_items': SyncClass.fieldLevelLww,
      'routine_logs': SyncClass.fieldLevelLww,
      'mood_logs': SyncClass.fieldLevelLww,
      'sleep_logs': SyncClass.fieldLevelLww,
      'wellness_days': SyncClass.fieldLevelLww,
      'gratitude_entries': SyncClass.longText,
      'goals': SyncClass.fieldLevelLww,
      'key_results': SyncClass.fieldLevelLww,
      'goal_links': SyncClass.setMembership,
      'milestones': SyncClass.fieldLevelLww,
      'ritual_logs': SyncClass.longText,
      'weekly_reviews': SyncClass.longText,
    };

    test('schemaVersion is at least 6', () {
      expect(db.schemaVersion, greaterThanOrEqualTo(6));
    });

    test('every P4 table has its class and takes part in sync', () {
      for (final e in classes.entries) {
        final spec = specFor(e.key);
        expect(spec.syncClass, e.value, reason: e.key);
        expect(spec.syncEnabled, isTrue, reason: e.key);
      }
    });

    test('the natural keys are registered where the id is derived', () {
      expect(specFor('habit_completions').naturalKey, ['habit_id', 'date']);
      expect(specFor('habit_skips').naturalKey, ['habit_id', 'date']);
      expect(specFor('routine_logs').naturalKey, ['item_id', 'date']);
      expect(specFor('mood_logs').naturalKey, ['date']);
      expect(specFor('sleep_logs').naturalKey, ['date']);
      expect(specFor('wellness_days').naturalKey, ['date']);
      expect(specFor('gratitude_entries').naturalKey, ['date', 'position']);
      expect(specFor('ritual_logs').naturalKey, ['kind', 'date']);
      expect(specFor('weekly_reviews').naturalKey, ['week_start']);
      expect(specFor('goal_links').naturalKey,
          ['goal_id', 'target_type', 'target_id']);
      expect(specFor('habits').naturalKey, isNull);
      expect(specFor('goals').naturalKey, isNull);
    });

    test('completions and skips fix their key columns, nothing else', () {
      for (final t in ['habit_completions', 'habit_skips']) {
        expect(specFor(t).immutableColumns, ['habit_id', 'date'], reason: t);
      }
    });

    test('Class 6 prose is named in the registry', () {
      expect(specFor('habits').longTextColumns, ['description']);
      expect(specFor('goals').longTextColumns, ['description']);
      expect(specFor('milestones').longTextColumns, ['description']);
      expect(specFor('mood_logs').longTextColumns, ['note']);
      expect(specFor('sleep_logs').longTextColumns, ['notes']);
      expect(specFor('gratitude_entries').longTextColumns, ['body']);
      expect(specFor('ritual_logs').longTextColumns,
          ['intention', 'reflection', 'wins']);
      expect(specFor('weekly_reviews').longTextColumns, ['reflection']);
    });

    test('the new edges are declared; soft references have none', () {
      bool has(String p, String c, String col, bool cascades) =>
          dependencyGraph.any((e) =>
              e.parent == p &&
              e.child == c &&
              e.childColumn == col &&
              e.cascadesTombstone == cascades);
      expect(has('habits', 'habit_challenges', 'habit_id', true), isTrue);
      expect(has('routine_items', 'routine_logs', 'item_id', true), isTrue);
      expect(has('goals', 'key_results', 'goal_id', true), isTrue);
      expect(has('goals', 'goal_links', 'goal_id', true), isTrue);
      expect(has('projects', 'milestones', 'project_id', true), isTrue);
      expect(
        dependencyGraph.where(
            (e) => e.child == 'tasks' && e.childColumn == 'milestone_id'),
        isEmpty,
        reason: 'tasks.milestone_id is a soft reference',
      );
      // The self reference and the polymorphic link target have no edge.
      expect(dependencyGraph.where((e) => e.child == e.parent), isEmpty);
      expect(
          dependencyGraph.where((e) => e.child == 'goal_links'), hasLength(1));
    });

    test('purge order puts each P4 child before its parent', () {
      final order = purgeOrder();
      expect(order.indexOf('milestones'), lessThan(order.indexOf('projects')));
      expect(
          order.indexOf('habit_challenges'), lessThan(order.indexOf('habits')));
      expect(order.indexOf('key_results'), lessThan(order.indexOf('goals')));
    });

    test(
        'habits and tasks gained their columns; both new references are '
        'soft (no foreign key)', () async {
      final columns = await _columnNames(db, 'habits');
      expect(
        columns,
        containsAll([
          'description',
          'reminder_time',
          'position',
          'stack_after_habit_id',
        ]),
      );
      expect(await _foreignKeys(db, 'habits'), isEmpty,
          reason: 'a stack naming a habit that has not arrived must not fail '
              'a sync batch');
      expect(await _columnNames(db, 'tasks'), contains('milestone_id'));
      final tasksFks = await _foreignKeys(db, 'tasks');
      expect(tasksFks.where((f) => f['from'] == 'milestone_id'), isEmpty);
      final index = await db
          .customSelect(
            "SELECT sql FROM sqlite_master WHERE name = 'idx_tasks_milestone_id'",
          )
          .getSingle();
      expect(index.read<String>('sql'), contains('deleted_at IS NULL'));
    });

    test(
        'the new children are RESTRICT and the natural-key indexes are '
        'partial on live rows', () async {
      for (final t in [
        'habit_challenges',
        'routine_logs',
        'key_results',
        'goal_links',
        'milestones',
      ]) {
        for (final fk in await _foreignKeys(db, t)) {
          expect(fk['on_delete'], 'RESTRICT', reason: '$t.${fk['from']}');
        }
      }
      for (final name in [
        'uq_routine_logs_item_date',
        'uq_mood_logs_date',
        'uq_sleep_logs_date',
        'uq_wellness_days_date',
        'uq_gratitude_entries_slot',
        'uq_ritual_logs_kind_date',
        'uq_weekly_reviews_week',
        'uq_goal_links_target',
      ]) {
        final row = await db.customSelect(
          "SELECT sql FROM sqlite_master WHERE type = 'index' AND name = ?",
          variables: [Variable<String>(name)],
        ).getSingleOrNull();
        expect(row, isNotNull, reason: name);
        expect(row!.read<String>('sql'), contains('UNIQUE'), reason: name);
        expect(row.read<String>('sql'), contains('deleted_at IS NULL'),
            reason: name);
      }
    });

    group('constraints refuse impossible rows', () {
      late Fixture f;
      setUp(() async {
        f = Fixture(db);
        await f.installDevice();
      });

      Future<void> refuses(String table, Map<String, Object?> v) async {
        await expectLater(
          f.insert(table, v),
          throwsA(isA<SqliteException>()),
          reason: '$table $v',
        );
      }

      test('mood, sleep, routine, wellness', () async {
        for (final bad in [0, 6]) {
          await refuses('mood_logs', {'date': '2026-11-02', 'level': bad});
        }
        await f.insert('mood_logs', {'date': '2026-11-02', 'level': 3});
        for (final (b, w) in [
          ('7:30', '08:00'),
          ('23:30', '7am'),
        ]) {
          await refuses('sleep_logs',
              {'date': '2026-11-02', 'bedtime': b, 'wake_time': w});
        }
        await refuses('sleep_logs', {
          'date': '2026-11-03',
          'bedtime': '23:30',
          'wake_time': '07:00',
          'quality': 6,
        });
        final item = await f.insert('routine_items', {'name': 'Stretch'});
        await refuses('routine_items', {'name': 'x', 'target': 0});
        await refuses('routine_items', {'name': 'x', 'kind': 'timer'});
        await refuses('routine_logs',
            {'item_id': item, 'date': '2026-11-02', 'value': -1});
        await refuses(
            'wellness_days', {'date': '2026-11-02', 'water_count': -1});
        await refuses('gratitude_entries',
            {'date': '2026-11-02', 'position': -1, 'body': 'x'});
      });

      test('goals, links, milestones, challenges, rituals', () async {
        for (final q in ['2026Q4', '2026-Q5', '26-Q1']) {
          await refuses('goals', {'title': 'g', 'quarter': q});
        }
        await refuses(
            'goals', {'title': 'g', 'quarter': '2026-Q4', 'status': 'done'});
        final goal =
            await f.insert('goals', {'title': 'g', 'quarter': '2026-Q4'});
        await refuses(
            'key_results', {'goal_id': goal, 'title': 'k', 'target_value': -1});
        await refuses('goal_links',
            {'goal_id': goal, 'target_type': 'note', 'target_id': 'x'});
        final project = await f
            .insert('projects', {'name': 'P', 'position': 0, 'archived': 0});
        await refuses('milestones',
            {'project_id': project, 'name': 'm', 'status': 'late'});
        final habit = await f.insert('habits', {
          'name': 'Read',
          'schedule_days': '1234567',
          'start_date': '2026-01-01',
        });
        await refuses('habit_challenges', {
          'habit_id': habit,
          'title': 'c',
          'target_days': 0,
          'start_date': '2026-11-01',
          'end_date': '2026-11-30',
        });
        await refuses('habit_challenges', {
          'habit_id': habit,
          'title': 'c',
          'target_days': 5,
          'start_date': '2026-11-30',
          'end_date': '2026-11-01',
        });
        await refuses('ritual_logs', {'kind': 'noon', 'date': '2026-11-02'});
        await refuses(
            'weekly_reviews', {'week_start': '2026-11-02', 'step': -1});
      });

      test('a live twin of a natural key is refused, a tombstoned one is not',
          () async {
        final mood = await f
            .insert('mood_logs', {'date': '2026-11-02', 'level': 3}, id: 'm1');
        await expectLater(
          f.insert('mood_logs', {'date': '2026-11-02', 'level': 4}, id: 'm2'),
          throwsA(isA<SqliteException>()),
        );
        await db.withCaptureSuspended(() => db.customStatement(
            'UPDATE mood_logs SET deleted_at = 1 WHERE id = ?', [mood]));
        await f.insert('mood_logs', {'date': '2026-11-02', 'level': 4},
            id: 'm3');
      });
    });
  });

  group('schema v7 (P5 notes, reading list, templates)', () {
    const classes = <String, SyncClass>{
      'note_folders': SyncClass.fieldLevelLww,
      'notes': SyncClass.fieldLevelLww,
      'note_versions': SyncClass.appendOnly,
      'note_tags': SyncClass.setMembership,
      'note_task_links': SyncClass.setMembership,
      'reading_items': SyncClass.fieldLevelLww,
      'reading_item_tags': SyncClass.setMembership,
      'templates': SyncClass.fieldLevelLww,
      'template_items': SyncClass.fieldLevelLww,
    };

    test('schemaVersion is at least 7', () {
      expect(db.schemaVersion, greaterThanOrEqualTo(7));
    });

    test('every synced P5 table has its class and takes part in sync', () {
      for (final e in classes.entries) {
        final spec = specFor(e.key);
        expect(spec.syncClass, e.value, reason: e.key);
        expect(spec.syncEnabled, isTrue, reason: e.key);
      }
    });

    test('the derived indexes are local-only and never sync', () {
      for (final t in ['note_link_index', 'notes_fts']) {
        final spec = specFor(t);
        expect(spec.syncClass, SyncClass.localOnly, reason: t);
        expect(spec.syncEnabled, isFalse, reason: t);
        expect(spec.replicates, isFalse, reason: t);
        expect(backupExcludedTables, contains(t), reason: t);
        expect(syncEnabledTables.map((s) => s.name), isNot(contains(t)));
        expect(backupTablesInInsertOrder(), isNot(contains(t)));
      }
    });

    test('the note body is Class 6 text inside a Class 1 row', () {
      expect(specFor('notes').longTextColumns, ['body']);
      expect(specFor('reading_items').longTextColumns, ['notes']);
      expect(specFor('templates').longTextColumns, ['description', 'body']);
      expect(specFor('note_folders').longTextColumns, isEmpty);
    });

    test('memberships carry their natural key, versions are immutable', () {
      expect(specFor('note_tags').naturalKey, ['note_id', 'tag_id']);
      expect(specFor('note_task_links').naturalKey, ['note_id', 'task_id']);
      expect(specFor('reading_item_tags').naturalKey,
          ['reading_item_id', 'tag_id']);
      expect(specFor('note_versions').immutableColumns, [
        'note_id',
        'title',
        'body',
        'body_format',
        'saved_at',
        'reason',
      ]);
    });

    test('the edges are declared; the soft references have none', () {
      bool has(String p, String c, String col) => dependencyGraph.any((e) =>
          e.parent == p &&
          e.child == c &&
          e.childColumn == col &&
          e.cascadesTombstone);
      expect(has('notes', 'note_versions', 'note_id'), isTrue);
      expect(has('notes', 'note_tags', 'note_id'), isTrue);
      expect(has('notes', 'note_task_links', 'note_id'), isTrue);
      expect(has('tags', 'note_tags', 'tag_id'), isTrue);
      expect(has('tasks', 'note_task_links', 'task_id'), isTrue);
      expect(
          has('reading_items', 'reading_item_tags', 'reading_item_id'), isTrue);
      expect(has('tags', 'reading_item_tags', 'tag_id'), isTrue);
      expect(has('templates', 'template_items', 'template_id'), isTrue);
      for (final (table, column) in const [
        ('note_folders', 'parent_id'),
        ('notes', 'folder_id'),
        ('reading_items', 'converted_task_id'),
      ]) {
        expect(
          dependencyGraph
              .where((e) => e.child == table && e.childColumn == column),
          isEmpty,
          reason: '$table.$column is a soft reference',
        );
      }
      expect(dependencyGraph.where((e) => e.child == e.parent), isEmpty);
    });

    test(
        'soft references have no foreign key, so a late parent cannot fail '
        'a batch', () async {
      for (final t in ['note_folders', 'notes', 'reading_items']) {
        expect(await _foreignKeys(db, t), isEmpty, reason: t);
      }
      expect(await _foreignKeys(db, 'note_link_index'), isEmpty);
    });

    test(
        'the children are RESTRICT and the pair indexes are partial on '
        'live rows', () async {
      for (final t in [
        'note_versions',
        'note_tags',
        'note_task_links',
        'reading_item_tags',
        'template_items',
      ]) {
        final fks = await _foreignKeys(db, t);
        expect(fks, isNotEmpty, reason: t);
        for (final fk in fks) {
          expect(fk['on_delete'], 'RESTRICT', reason: '$t.${fk['from']}');
        }
      }
      for (final name in [
        'uq_note_tags_pair',
        'uq_note_task_links_pair',
        'uq_reading_item_tags_pair',
        'uq_templates_builtin_key',
      ]) {
        final row = await db.customSelect(
          "SELECT sql FROM sqlite_master WHERE type = 'index' AND name = ?",
          variables: [Variable<String>(name)],
        ).getSingleOrNull();
        expect(row, isNotNull, reason: name);
        expect(row!.read<String>('sql'), contains('UNIQUE'), reason: name);
        expect(row.read<String>('sql'), contains('deleted_at IS NULL'),
            reason: name);
      }
    });

    test('the purge order puts each P5 child before its parent', () {
      final order = purgeOrder();
      for (final (child, parent) in const [
        ('note_versions', 'notes'),
        ('note_tags', 'notes'),
        ('note_tags', 'tags'),
        ('note_task_links', 'notes'),
        ('note_task_links', 'tasks'),
        ('reading_item_tags', 'reading_items'),
        ('reading_item_tags', 'tags'),
        ('template_items', 'templates'),
      ]) {
        expect(order.indexOf(child), lessThan(order.indexOf(parent)),
            reason: '$child before $parent');
      }
    });

    test(
        'notes_fts is an FTS5 trigram table and the link index is keyed by '
        'the link', () async {
      final fts = await _createSql(db, 'notes_fts');
      expect(fts.toLowerCase(), contains('fts5'));
      expect(fts.toLowerCase(), contains('trigram'));
      expect(await _columnNames(db, 'notes_fts'),
          ['title', 'body', 'note_id', 'hlc']);
      final keys = await _uniqueIndexColumns(db, 'note_link_index');
      expect(keys.any((c) => c.length == 3), isTrue,
          reason: 'one row per (source, kind, target)');
    });

    group('constraints refuse impossible rows', () {
      late Fixture f;
      setUp(() async {
        f = Fixture(db);
        await f.installDevice();
      });

      Future<void> refuses(String table, Map<String, Object?> v) async {
        await expectLater(
          f.insert(table, v),
          throwsA(isA<SqliteException>()),
          reason: '$table $v',
        );
      }

      test('folders, notes, versions', () async {
        await refuses('note_folders', {'name': 'x', 'position': -1});
        await expectLater(
          f.insert('note_folders', {'name': 'x', 'parent_id': 'self'},
              id: 'self'),
          throwsA(isA<SqliteException>()),
          reason: 'a folder cannot be its own parent',
        );
        await refuses('notes', {'created_at': 1, 'body_format': ''});
        final note = await f.insert('notes', {'created_at': 1});
        expect(
            await f.read<String>('notes', note, 'body'), '[{"insert":"\\n"}]');
        expect(await f.read<String>('notes', note, 'body_format'), 'delta_v1');
        expect(await f.read<String>('notes', note, 'title'), '');
        await refuses('note_versions', {
          'note_id': note,
          'body': 'b',
          'saved_at': 1,
          'reason': 'whenever',
        });
        await refuses('note_versions', {
          'note_id': note,
          'body': 'b',
          'saved_at': -1,
          'reason': 'manual',
        });
        for (final reason in [
          'autosave',
          'manual',
          'pre_restore',
          'conflict_loser',
        ]) {
          await f.insert('note_versions', {
            'note_id': note,
            'body': 'b',
            'saved_at': 1,
            'reason': reason,
          });
        }
      });

      test('reading items and templates', () async {
        for (final bad in <Map<String, Object?>>[
          {'status': 'done'},
          {'rating': 0},
          {'rating': 6},
          {'est_minutes': -5},
        ]) {
          await refuses('reading_items', {'title': 't', 'added_at': 1, ...bad});
        }
        // A malformed URL is accepted: the screen flags it (SI S-57).
        await f.insert('reading_items',
            {'title': 't', 'added_at': 1, 'url': 'not a url at all'});
        await refuses('templates', {'kind': 'habit', 'name': 'x'});
        await refuses(
            'templates', {'kind': 'task', 'name': 'x', 'estimated_days': -1});
        await refuses(
            'templates', {'kind': 'task', 'name': 'x', 'is_builtin': 1});
        final t = await f.insert('templates', {'kind': 'task', 'name': 'x'});
        await refuses('template_items',
            {'template_id': t, 'title': 'i', 'item_kind': 'habit'});
        await refuses('template_items',
            {'template_id': t, 'title': 'i', 'day_offset': -1});
        await refuses('template_items',
            {'template_id': t, 'title': 'i', 'estimate_minutes': -1});
      });

      test(
          'a live twin of a pair or built-in key is refused, a tombstoned '
          'one is not', () async {
        final note = await f.insert('notes', {'created_at': 1});
        final tag = await f.insert('tags', {'name': 'idea'});
        final first = await f
            .insert('note_tags', {'note_id': note, 'tag_id': tag}, id: 'nt1');
        await expectLater(
          f.insert('note_tags', {'note_id': note, 'tag_id': tag}, id: 'nt2'),
          throwsA(isA<SqliteException>()),
        );
        await db.withCaptureSuspended(() => db.customStatement(
            'UPDATE note_tags SET deleted_at = 1 WHERE id = ?', [first]));
        await f.insert('note_tags', {'note_id': note, 'tag_id': tag},
            id: 'nt3');

        await f.insert(
            'templates',
            {
              'kind': 'task',
              'name': 'a',
              'is_builtin': 1,
              'builtin_key': 'k1',
            },
            id: 'tp1');
        await expectLater(
          f.insert(
              'templates',
              {
                'kind': 'task',
                'name': 'b',
                'is_builtin': 1,
                'builtin_key': 'k1',
              },
              id: 'tp2'),
          throwsA(isA<SqliteException>()),
        );
      });
    });
  });

  group('schema v3 (P1)', () {
    test('schemaVersion is at least 3', () {
      expect(db.schemaVersion, greaterThanOrEqualTo(3));
    });

    test('reminders is Class 1, a tombstoning child of tasks', () async {
      expect(specFor('reminders').syncClass, SyncClass.fieldLevelLww);
      expect(
        dependencyGraph.any((e) =>
            e.parent == 'tasks' &&
            e.child == 'reminders' &&
            e.childColumn == 'task_id' &&
            e.cascadesTombstone),
        isTrue,
      );
      final fk = (await _foreignKeys(db, 'reminders')).single;
      expect(fk['table'], 'tasks');
      expect(fk['on_delete'], 'RESTRICT');
    });

    test('reminder_registrations is local-only with no foreign key', () async {
      expect(specFor('reminder_registrations').syncClass, SyncClass.localOnly);
      expect(await _foreignKeys(db, 'reminder_registrations'), isEmpty);
      expect(
        dependencyGraph.where((e) => e.child == 'reminder_registrations'),
        isEmpty,
      );
    });

    test('a tombstoned task can be purged only after its reminders', () {
      final order = purgeOrder();
      expect(order.indexOf('reminders'), lessThan(order.indexOf('tasks')));
      expect(tombstoneOrderFrom('tasks'), contains('reminders'));
    });

    test('new task columns default sensibly and are not derived', () async {
      final fixture = Fixture(db);
      await fixture.installDevice();
      final tree = await fixture.seedTree();
      final row = await db.customSelect('SELECT * FROM tasks WHERE id = ?',
          variables: [Variable<String>(tree.taskId)]).getSingle();
      expect(row.data['is_someday'], 0);
      expect(row.data['is_pinned'], 0);
      expect(row.data['is_archived'], 0);
      expect(row.data['is_template'], 0);
      for (final c in [
        'start_date',
        'due_time_minute',
        'estimate_minutes',
        'category',
        'legacy_json',
      ]) {
        expect(row.data[c], isNull, reason: c);
      }
      final project = await db.customSelect(
          'SELECT status FROM projects WHERE id = ?',
          variables: [Variable<String>(tree.projectId)]).getSingle();
      expect(project.data['status'], 'active');
    });

    test('due_time_minute is limited to 0..1439', () async {
      final fixture = Fixture(db);
      await fixture.installDevice();
      Future<String> withMinute(int? m) => fixture.insert('tasks', {
            'task_number': 'M-${m ?? 'null'}',
            'title': 't',
            'status': TaskStatus.values.first.dbValue,
            'priority': Priority.values.first.dbValue,
            'due_time_minute': m,
          });
      await withMinute(0);
      await withMinute(1439);
      await withMinute(null);
      for (final bad in [-1, 1440]) {
        await expectLater(withMinute(bad), throwsA(isA<SqliteException>()));
      }
    });

    test('an identical live reminder is refused, a tombstoned twin is not',
        () async {
      final fixture = Fixture(db);
      await fixture.installDevice();
      final tree = await fixture.seedTree();
      Future<String> reminder({int? deletedAt}) => fixture.insert('reminders', {
            'task_id': tree.taskId,
            'mode': 'before_due',
            'offset_minutes': 15,
            'deleted_at': deletedAt,
          });
      await reminder(deletedAt: 1700000000001);
      await reminder();
      await expectLater(reminder(), throwsA(isA<SqliteException>()));
      // A different offset is a different reminder.
      await fixture.insert('reminders', {
        'task_id': tree.taskId,
        'mode': 'before_due',
        'offset_minutes': 60,
      });
    });

    test('a task with reminders cannot be hard-deleted', () async {
      final fixture = Fixture(db);
      await fixture.installDevice();
      final tree = await fixture.seedTree();
      await fixture.insert('reminders', {
        'task_id': tree.taskId,
        'mode': 'at_due',
      });
      // Raw physical deletes are refused by the sync guard outside garbage
      // collection (T11), so lift it: this test is about the FOREIGN KEY.
      await db.withPhysicalDeleteAllowed(() async {
        await db.customStatement('DELETE FROM subtasks');
        await db.customStatement('DELETE FROM task_tags');
        await expectLater(
          db.customStatement('DELETE FROM tasks WHERE id = ?', [tree.taskId]),
          throwsA(isA<SqliteException>().having(
            (e) => e.message,
            'message',
            contains('FOREIGN KEY'),
          )),
        );
      });
    });

    test('registrations do not block anything and OS ids are unique when live',
        () async {
      Future<void> reg(String id, int os, String status) => db.customInsert(
            'INSERT INTO reminder_registrations (id, reminder_id, '
            'fire_at_utc_ms, os_id, status, registered_at) '
            "VALUES ('$id', 'gone', 1, $os, '$status', 1)",
          );
      await reg('a', 7, 'registered');
      await expectLater(
        reg('b', 7, 'registered'),
        throwsA(isA<SqliteException>()),
      );
      await reg('c', 7, 'cancelled');
    });

    test('list-query indexes exist and are partial on live rows', () async {
      for (final name in [
        'idx_tasks_due_date',
        'idx_tasks_project_position',
        'idx_tasks_status',
      ]) {
        final row = await db.customSelect(
          "SELECT sql FROM sqlite_master WHERE type = 'index' AND name = ?",
          variables: [Variable<String>(name)],
        ).getSingleOrNull();
        expect(row, isNotNull, reason: name);
        expect(row!.read<String>('sql'), contains('deleted_at IS NULL'));
      }
    });
  });
}

// ─── SQLite introspection helpers ─────────────────────────────────────────

Future<List<String>> _tableNames(TaskFlowDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' "
        // The five shadow tables SQLite keeps for the notes_fts virtual table.
        "AND name NOT LIKE 'notes\\_fts\\_%' ESCAPE '\\'",
      )
      .get();
  return [for (final row in rows) row.read<String>('name')]..sort();
}

Future<List<String>> _columnNames(TaskFlowDatabase db, String table) async {
  final rows = await db.customSelect('PRAGMA table_info($table)').get();
  return [for (final row in rows) row.read<String>('name')];
}

Future<List<Map<String, Object?>>> _foreignKeys(
  TaskFlowDatabase db,
  String table,
) async {
  final rows = await db.customSelect('PRAGMA foreign_key_list($table)').get();
  return [
    for (final row in rows)
      {
        'table': row.read<String>('table'),
        'from': row.read<String>('from'),
        'on_delete': row.read<String>('on_delete'),
      },
  ];
}

Future<String> _createSql(TaskFlowDatabase db, String table) async {
  final row = await db.customSelect(
    "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
    variables: [Variable<String>(table)],
  ).getSingle();
  return row.read<String>('sql');
}

/// The column lists of every index on [table], unique ones only.
Future<List<List<String>>> _uniqueIndexColumns(
  TaskFlowDatabase db,
  String table,
) async {
  final result = <List<String>>[];
  final indexes = await db.customSelect('PRAGMA index_list($table)').get();
  for (final index in indexes) {
    if (index.read<int>('unique') != 1) continue;
    final name = index.read<String>('name');
    final info = await db.customSelect('PRAGMA index_info("$name")').get();
    result.add([for (final row in info) row.read<String?>("name") ?? "<expr>"]);
  }
  return result;
}

/// The column lists of every index on [table], unique or not.
Future<List<List<String>>> _indexedColumns(
  TaskFlowDatabase db,
  String table,
) async {
  final result = <List<String>>[];
  final indexes = await db.customSelect('PRAGMA index_list($table)').get();
  for (final index in indexes) {
    final name = index.read<String>('name');
    final info = await db.customSelect('PRAGMA index_info("$name")').get();
    result.add([for (final row in info) row.read<String?>("name") ?? "<expr>"]);
  }
  return result;
}
