/// A seeded generator of a LARGE TaskFlow database (P9-T09, ST-11).
///
/// Used by the budget tests (`test/perf/`), by the app's lazy-list test and
/// from the command line (`tool/large_data.dart` is the thin launcher):
///
/// ```bash
/// dart tool/make_large_db.dart /tmp/taskflow-large.sqlite      # repo root
/// dart run tool/large_data.dart /tmp/large.sqlite [seed]       # this package
/// ```
///
/// The same seed always writes the same rows (the ids carry their creation
/// time like real UUIDv7 ids, so the analytics reader's "created on" works),
/// with the default sizes:
///
/// * 10,000 tasks (about 55 percent completed over five years, the rest open
///   with due dates around today, a few archived, cancelled, someday, deleted),
///   40 projects in 6 areas, 30 tags and about 15,000 tag links;
/// * 5 years of ledger entries (20,000 income and expense records over six
///   accounts and twenty categories, a few voided), in two currencies;
/// * 25 habits with about 70 percent of their scheduled days completed over
///   five years;
/// * 2,000 notes (English, Chinese, Spanish, Arabic and Urdu text) with the
///   search index built, and 5,000 focus sessions.
///
/// Rows are written with raw SQL inside one transaction with change capture
/// suspended (as an import does), so nothing is queued for sync and the
/// generator takes seconds, not minutes. The database it makes is a normal
/// database of its version in every other respect.
///
/// [LargeDataGenerator.populate] also fills an OLD schema: a table that does
/// not exist yet is skipped and a column that does not exist yet is left out,
/// so a v1 database (tasks, projects, tags, habits, ledger) can be made large
/// and migrated to the latest version (`test/perf/large_migration_test.dart`).
library;

import 'dart:math';

import 'package:drift/drift.dart';
import 'src/database.dart';
import 'src/repository/note_indexer.dart';
import 'src/sync/sync_capture.dart';
import 'package:tf_domain/tf_domain.dart';

/// How much to generate.
final class LargeDataSpec {
  const LargeDataSpec({
    this.tasks = 10000,
    this.projects = 40,
    this.areas = 6,
    this.tags = 30,
    this.accounts = 6,
    this.transactions = 20000,
    this.habits = 25,
    this.notes = 2000,
    this.focusSessions = 5000,
    this.years = 5,
  });

  /// The ST-11 size.
  static const LargeDataSpec standard = LargeDataSpec();

  /// A hundredth of it, for tests of the generator itself.
  static const LargeDataSpec small = LargeDataSpec(
    tasks: 100,
    projects: 4,
    areas: 2,
    tags: 5,
    accounts: 2,
    transactions: 200,
    habits: 3,
    notes: 20,
    focusSessions: 50,
    years: 1,
  );

  final int tasks;
  final int projects;
  final int areas;
  final int tags;
  final int accounts;
  final int transactions;
  final int habits;
  final int notes;
  final int focusSessions;

  /// The span of history before [LargeDataGenerator.today].
  final int years;
}

/// What was written.
final class LargeDataSummary {
  const LargeDataSummary(this.counts, this.today);

  final Map<String, int> counts;
  final LocalDate today;

  @override
  String toString() =>
      counts.entries.map((e) => '${e.key}=${e.value}').join(' ');
}

/// Writes a [LargeDataSpec] into a database.
final class LargeDataGenerator {
  LargeDataGenerator({
    this.seed = 20261109,
    this.spec = LargeDataSpec.standard,
    LocalDate? today,
  }) : today = today ?? LocalDate(2026, 11, 9);

  final int seed;
  final LargeDataSpec spec;

  /// "Today" of the generated data (the budget tests use it too).
  final LocalDate today;

  late final Random _r = Random(seed);
  static const String _hlc = '0000000001700000000000-0000-aaaa';
  static const String _device = 'large-data';
  var _counter = 0;

  static const _words = [
    'plan',
    'review',
    'draft',
    'send',
    'call',
    'fix',
    'write',
    'buy',
    'book',
    'update',
    'clean',
    'prepare',
    'check',
    'read',
    'schedule',
    'finish',
    'report',
    'invoice',
    'budget',
    'meeting',
    'design',
    'test',
    'deploy',
    'refactor',
    'email',
    'groceries',
    'taxes',
    'workout',
    'essay',
    'slides',
  ];
  static const _other = [
    '购物清单', '写周报', '预约医生', '买牛奶', '整理房间', //
    'Comprar leche', 'Canción de cuna', 'Llamar a María', 'Reunión mañana',
    'شراء الحليب', 'كِتَابٌ جديد', 'موعد الطبيب', //
    'دودھ خریدیں', 'ہماری کتابیں', 'ڈاکٹر کا وقت',
  ];

  /// A UUIDv7-shaped id whose first 48 bits are [millis].
  String _id(int millis) {
    _counter++;
    String h(int v, int n) => v.toRadixString(16).padLeft(n, '0');
    final rand = _r.nextInt(1 << 30);
    return '${h(millis >> 16, 8)}-${h(millis & 0xFFFF, 4)}-'
        '7${h(_counter & 0xFFF, 3)}-${h(0x8 | (rand & 3), 1)}${h((rand >> 2) & 0xFFF, 3)}-'
        '${h(_counter, 6)}${h(rand & 0xFFFFFF, 6)}';
  }

  int _millisOf(LocalDate d, [int minute = 0]) =>
      DateTime.utc(d.year, d.month, d.day, 0, minute).millisecondsSinceEpoch;

  String _title(int i) {
    if (i % 9 == 0) return _other[_r.nextInt(_other.length)];
    final a = _words[_r.nextInt(_words.length)];
    final b = _words[_r.nextInt(_words.length)];
    return '${a[0].toUpperCase()}${a.substring(1)} $b #$i';
  }

  final Map<String, Set<String>> _present = {};

  Future<Set<String>> _columnsOf(
      DatabaseConnectionUser db, String table) async {
    final cached = _present[table];
    if (cached != null) return cached;
    final rows = await db.customSelect('PRAGMA table_info($table)').get();
    return _present[table] = {for (final r in rows) r.read<String>('name')};
  }

  Future<void> _insert(
    DatabaseConnectionUser db,
    String table,
    List<String> columns,
    List<List<Object?>> rows,
  ) async {
    if (rows.isEmpty) return;
    final have = await _columnsOf(db, table);
    if (have.isEmpty) return; // the table does not exist in this version
    final keep = [
      for (var i = 0; i < columns.length; i++)
        if (have.contains(columns[i])) i,
    ];
    final cols = [for (final i in keep) columns[i]];
    final chunk = 20000 ~/ cols.length;
    final marks = '(${List.filled(cols.length, '?').join(', ')})';
    for (var i = 0; i < rows.length; i += chunk) {
      final part = rows.sublist(i, min(i + chunk, rows.length));
      await db.customStatement(
        'INSERT INTO $table (${cols.join(', ')}) VALUES '
        '${List.filled(part.length, marks).join(', ')}',
        [
          for (final row in part)
            for (final k in keep) row[k],
        ],
      );
    }
  }

  static const _syncCols = ['id', 'hlc', 'updated_at', 'last_device_id'];

  /// Writes everything into [db], which must be empty and fully migrated.
  Future<LargeDataSummary> populate(DatabaseConnectionUser db) async {
    final counts = <String, int>{};
    // Capture triggers exist from v4 on; before that there is nothing to
    // suspend.
    final capture = db is TaskFlowDatabase &&
        (await _columnsOf(db, 'sync_apply_state')).isNotEmpty;
    Future<void> run(Future<void> Function() body) =>
        capture ? db.withCaptureSuspended(body) : body();
    final nowMs = _millisOf(today, 12 * 60);
    final startDay = today.addDays(-365 * spec.years);
    final totalDays = 365 * spec.years;

    await run(() async {
      await db.transaction(() async {
        // ── areas, projects, tags ────────────────────────────────────────
        final areaIds = [
          for (var i = 0; i < spec.areas; i++) _id(_millisOf(startDay))
        ];
        await _insert(db, 'areas', [
          ..._syncCols,
          'name',
          'position'
        ], [
          for (final (i, id) in areaIds.indexed)
            [id, _hlc, nowMs, _device, 'Area $i', i],
        ]);
        final projectIds = [
          for (var i = 0; i < spec.projects; i++) _id(_millisOf(startDay))
        ];
        await _insert(db, 'projects', [
          ..._syncCols,
          'area_id',
          'name',
          'position'
        ], [
          for (final (i, id) in projectIds.indexed)
            [
              id,
              _hlc,
              nowMs,
              _device,
              areaIds[i % areaIds.length],
              'Project ${i + 1}',
              i,
            ],
        ]);
        final tagIds = [
          for (var i = 0; i < spec.tags; i++) _id(_millisOf(startDay))
        ];
        await _insert(db, 'tags', [
          ..._syncCols,
          'name'
        ], [
          for (final (i, id) in tagIds.indexed)
            [id, _hlc, nowMs, _device, 'tag${i + 1}'],
        ]);
        counts['areas'] = areaIds.length;
        counts['projects'] = projectIds.length;
        counts['tags'] = tagIds.length;

        // ── tasks ────────────────────────────────────────────────────────
        final taskIds = <String>[];
        final taskRows = <List<Object?>>[];
        final linkRows = <List<Object?>>[];
        for (var i = 0; i < spec.tasks; i++) {
          final createdDay = startDay.addDays(_r.nextInt(totalDays));
          final created = _millisOf(createdDay, _r.nextInt(1440));
          final id = _id(created);
          taskIds.add(id);
          final roll = _r.nextInt(100);
          String status;
          int? completedAt;
          String? due;
          if (roll < 55) {
            status = 'completed';
            final doneDay = createdDay.addDays(_r.nextInt(30));
            final done = doneDay.isAfter(today) ? today : doneDay;
            completedAt = _millisOf(done, 6 * 60 + _r.nextInt(16 * 60));
            if (_r.nextInt(3) > 0)
              due = done.addDays(_r.nextInt(5) - 2).toString();
          } else if (roll < 60) {
            status = 'cancelled';
          } else {
            status = const [
              'not_started',
              'not_started',
              'not_started',
              'in_progress',
              'in_progress',
              'pending',
              'on_hold',
            ][_r.nextInt(7)];
            if (_r.nextInt(10) < 7) {
              due = today.addDays(_r.nextInt(180) - 60).toString();
            }
          }
          final archived = status == 'completed' && _r.nextInt(25) == 0;
          final deleted = _r.nextInt(100) == 0;
          final scheduled = status != 'completed' && _r.nextInt(100) < 2
              ? today.toString()
              : null;
          final notes = _r.nextInt(5) == 0
              ? 'Notes for task $i: ${_words[_r.nextInt(_words.length)]}'
              : null;
          taskRows.add([
            id, _hlc, nowMs, _device,
            deleted ? nowMs : null,
            _r.nextInt(100) < 80
                ? projectIds[_r.nextInt(projectIds.length)]
                : null,
            'TF-${i + 1}', _title(i), notes, status,
            const [
              'very_high',
              'high',
              'medium',
              'medium',
              'low',
              'very_low'
            ][_r.nextInt(6)],
            due, scheduled, completedAt, i,
            _r.nextInt(100) < 3 ? 1 : 0, // is_someday
            archived ? 1 : 0,
            _r.nextInt(5) == 0 ? 30 + _r.nextInt(120) : null,
          ]);
          final links = _r.nextInt(3); // 0 to 2, about one per task
          for (var k = 0; k < links; k++) {
            linkRows.add([
              _id(created),
              _hlc,
              nowMs,
              _device,
              id,
              tagIds[(i + k * 7) % tagIds.length],
            ]);
          }
        }
        await _insert(
          db,
          'tasks',
          [
            ..._syncCols,
            'deleted_at',
            'project_id',
            'task_number',
            'title',
            'notes',
            'status',
            'priority',
            'due_date',
            'scheduled_date',
            'completed_at',
            'position',
            'is_someday',
            'is_archived',
            'estimate_minutes',
          ],
          taskRows,
        );
        await _insert(
            db, 'task_tags', [..._syncCols, 'task_id', 'tag_id'], linkRows);
        counts['tasks'] = taskRows.length;
        counts['task_tags'] = linkRows.length;

        // ── ledger ───────────────────────────────────────────────────────
        final accountIds = [
          for (var i = 0; i < spec.accounts; i++) _id(_millisOf(startDay))
        ];
        await _insert(
          db,
          'accounts',
          [
            ..._syncCols,
            'name',
            'kind',
            'currency',
            'opening_balance_minor',
            'position',
          ],
          [
            for (final (i, id) in accountIds.indexed)
              [
                id,
                _hlc,
                nowMs,
                _device,
                'Account ${i + 1}',
                const ['cash', 'bank', 'card', 'wallet'][i % 4],
                i == accountIds.length - 1 && accountIds.length > 2
                    ? 'USD'
                    : 'PKR',
                100000 * (i + 1),
                i,
              ],
          ],
        );
        final catIds = [for (var i = 0; i < 20; i++) _id(_millisOf(startDay))];
        await _insert(db, 'finance_categories', [
          ..._syncCols,
          'name',
          'kind',
          'position'
        ], [
          for (final (i, id) in catIds.indexed)
            [
              id,
              _hlc,
              nowMs,
              _device,
              'Category $i',
              i < 15 ? 'expense' : 'income',
              i
            ],
        ]);
        final txRows = <List<Object?>>[];
        for (var i = 0; i < spec.transactions; i++) {
          final day = startDay.addDays(_r.nextInt(totalDays + 1));
          final accIndex = _r.nextInt(accountIds.length);
          final usd =
              accIndex == accountIds.length - 1 && accountIds.length > 2;
          final income = _r.nextInt(10) < 2;
          final voided = _r.nextInt(100) < 3;
          txRows.add([
            _id(_millisOf(day, _r.nextInt(1440))),
            _hlc,
            nowMs,
            _device,
            voided ? nowMs : null,
            voided ? 'duplicate' : null,
            accountIds[accIndex],
            income ? catIds[15 + _r.nextInt(5)] : catIds[_r.nextInt(15)],
            income ? 'income' : 'expense',
            income ? 50000 + _r.nextInt(300000) : 100 + _r.nextInt(40000),
            usd ? 'USD' : 'PKR',
            day.toString(),
            'Entry ${_words[_r.nextInt(_words.length)]} $i',
          ]);
        }
        await _insert(
          db,
          'transactions',
          [
            ..._syncCols,
            'voided_at',
            'void_reason',
            'account_id',
            'category_id',
            'entry_type',
            'amount_minor',
            'currency',
            'date',
            'description',
          ],
          txRows,
        );
        counts['accounts'] = accountIds.length;
        counts['transactions'] = txRows.length;

        // ── habits ───────────────────────────────────────────────────────
        final habitIds = [
          for (var i = 0; i < spec.habits; i++) _id(_millisOf(startDay))
        ];
        await _insert(
          db,
          'habits',
          [..._syncCols, 'name', 'schedule_days', 'start_date', 'position'],
          [
            for (final (i, id) in habitIds.indexed)
              [
                id,
                _hlc,
                nowMs,
                _device,
                'Habit ${i + 1}',
                '1234567',
                startDay.toString(),
                i
              ],
          ],
        );
        final completionRows = <List<Object?>>[];
        for (final h in habitIds) {
          for (var d = 0; d <= totalDays; d++) {
            if (_r.nextInt(100) >= 70) continue;
            final day = startDay.addDays(d);
            completionRows.add([
              _id(_millisOf(day, 480)),
              _hlc,
              nowMs,
              _device,
              h,
              day.toString(),
              _millisOf(day, 480),
            ]);
          }
        }
        await _insert(db, 'habit_completions',
            [..._syncCols, 'habit_id', 'date', 'recorded_at'], completionRows);
        counts['habits'] = habitIds.length;
        counts['habit_completions'] = completionRows.length;

        // ── focus sessions ───────────────────────────────────────────────
        final focusRows = <List<Object?>>[];
        for (var i = 0; i < spec.focusSessions; i++) {
          final day = startDay.addDays(_r.nextInt(totalDays + 1));
          final start = _millisOf(day, 8 * 60 + _r.nextInt(600));
          final secs = 600 + _r.nextInt(2400);
          focusRows.add([
            _id(start),
            _hlc,
            nowMs,
            _device,
            taskIds[_r.nextInt(taskIds.length)],
            'work',
            start,
            start + secs * 1000,
            1500,
            secs,
            secs >= 1500 ? 1 : 0,
            day.toString(),
          ]);
        }
        await _insert(
          db,
          'focus_sessions',
          [
            ..._syncCols,
            'task_id',
            'kind',
            'started_at',
            'ended_at',
            'planned_seconds',
            'actual_seconds',
            'completed',
            'local_date',
          ],
          focusRows,
        );
        counts['focus_sessions'] = focusRows.length;

        // ── notes ────────────────────────────────────────────────────────
        final noteRows = <List<Object?>>[];
        const bodies = [
          'Milestones and the budget for the quarter',
          '牛奶 鸡蛋 面包 和一些水果',
          'El niño duerme; más tarde, mañana por la canción',
          'كِتَابٌ جديد في المَكْتَبَةِ',
          'ہماری کتابیں بہت اچھی ہیں',
          'Meeting notes: action items and owners',
        ];
        for (var i = 0; i < spec.notes; i++) {
          final day = startDay.addDays(_r.nextInt(totalDays + 1));
          final created = _millisOf(day, _r.nextInt(1440));
          final text =
              '${bodies[i % bodies.length]} ${_words[_r.nextInt(_words.length)]} '
              '${List.generate(20, (_) => _words[_r.nextInt(_words.length)]).join(' ')}';
          noteRows.add([
            _id(created),
            _hlc,
            created,
            _device,
            _title(i),
            deltaFromPlainText(text),
            created,
          ]);
        }
        await _insert(
          db,
          'notes',
          [..._syncCols, 'title', 'body', 'created_at'],
          noteRows,
        );
        counts['notes'] = noteRows.length;
      });
    });
    // The derived search index is rebuilt through the real indexer.
    if (db is TaskFlowDatabase && (await _columnsOf(db, 'notes')).isNotEmpty) {
      await NoteIndexer(db).rebuildAll();
    }
    return LargeDataSummary(counts, today);
  }
}
