/// Creating, inspecting and restoring backups.
///
/// Pure Dart: bytes in, bytes out. Where the bytes live is `BackupStorage`'s
/// business, so every rule here is testable without a filesystem.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/tf_sync.dart' show SyncEngine;

import '../database.dart';
import '../repository/note_indexer.dart';
import '../sync/membership_ids.dart';
import '../sync/sync_capture.dart';
import 'backup_format.dart';
import '../repository/sync_context.dart';
import 'canonical_dump.dart';

/// How a restore treats what is already in the database.
enum RestoreMode {
  /// The database ends up holding exactly the backup's content.
  replaceAll,
}

/// What a finished restore did.
final class RestoreReport {
  const RestoreReport(this.manifest, this.restoredCounts);
  final BackupManifest manifest;
  final Map<String, int> restoredCounts;
}

/// Upgrades the decoded tables of schema version N to version N + 1, in place.
typedef BackupTableMigration = void Function(
  Map<String, List<Map<String, Object?>>> tables,
);

/// One step per schema version, forever, mirroring `MigrationStrategy`.
///
/// To change the Drift schema from N to N + 1, add an entry keyed N here that
/// reshapes an N-era backup into the N + 1 shape. A test fails if
/// `schemaVersion` outruns this table.
final Map<int, BackupTableMigration> backupMigrations = {
  // v1 had no import ledger. An older backup simply has no ledger rows.
  1: (tables) {
    tables.putIfAbsent('import_runs', () => []);
    tables.putIfAbsent('import_records', () => []);
  },
  // v2 -> v3: new columns take the defaults the SQL migration gives existing
  // rows, and `reminders` is empty (`reminder_registrations` is never backed up). Keep in step with
  // `TaskFlowDatabase._migrateV2ToV3`.
  2: (tables) {
    void addAll(
      String table,
      Map<String, Object?> Function(Map<String, Object?> row) fill,
    ) {
      for (final row in tables[table] ?? const <Map<String, Object?>>[]) {
        for (final e in fill(row).entries) {
          row.putIfAbsent(e.key, () => e.value);
        }
      }
    }

    addAll('areas', (_) => {'description': null, 'legacy_json': null});
    addAll(
      'projects',
      (row) => {
        // Mirrors the SQL backfill: status follows the archived flag.
        'status': row['archived'] == 1 ? 'archived' : 'active',
        'icon': null,
        'legacy_json': null,
      },
    );
    // Mirrors the SQL backfill: hosts are the ledger's recurringTasks.host
    // targets (the backup carries its own import_records rows).
    final hostIds = {
      for (final r
          in tables['import_records'] ?? const <Map<String, Object?>>[])
        if (r['legacy_collection'] == 'recurringTasks.host' &&
            r['target_table'] == 'tasks')
          r['target_id'],
    };
    addAll(
      'tasks',
      (row) => {
        'start_date': null,
        'due_time_minute': null,
        'estimate_minutes': null,
        'is_someday': 0,
        'is_pinned': 0,
        'is_archived': 0,
        'is_template': hostIds.contains(row['id']) ? 1 : 0,
        'category': null,
        'legacy_json': null,
      },
    );
    addAll('subtasks', (_) => {'legacy_json': null});
    addAll('recurrence_rules', (_) => {'paused_at': null, 'legacy_json': null});

    final runVersion = {
      for (final r in tables['import_runs'] ?? const <Map<String, Object?>>[])
        r['id']: r['mapping_version'],
    };
    addAll(
      'import_records',
      (row) => {'mapping_version': runVersion[row['run_id']] ?? 0},
    );

    tables.putIfAbsent('reminders', () => []);
  },
  // v3 -> v4: the sync tables are local and never in a backup. The one data
  // change is the deterministic `task_tags` id, computed by the same function
  // the SQL migration uses (`TaskFlowDatabase._migrateV3ToV4`).
  3: (tables) {
    final memberships = tables['task_tags'] ?? const <Map<String, Object?>>[];
    final rewrites = membershipIdRewrites([
      for (final r in memberships)
        MembershipRow(
          id: r['id']! as String,
          taskId: r['task_id']! as String,
          tagId: r['tag_id']! as String,
          isLive: r['deleted_at'] == null,
          hlc: r['hlc']! as String,
        ),
    ]);
    if (rewrites.isEmpty) return;
    for (final r in memberships) {
      final to = rewrites[r['id']];
      if (to != null) r['id'] = to;
    }
    for (final r
        in tables['import_records'] ?? const <Map<String, Object?>>[]) {
      if (r['target_table'] != 'task_tags') continue;
      final to = rewrites[r['target_id']];
      if (to != null) r['target_id'] = to;
    }
  },
  // v4 -> v5 (P3): `tasks.scheduled_start_minute` is null, as the SQL
  // migration leaves it, and the focus session and energy zone tables are
  // empty (`focus_timer_state` is local and never in a backup). Keep in step
  // with `TaskFlowDatabase._migrateV4ToV5`.
  4: (tables) {
    for (final row in tables['tasks'] ?? const <Map<String, Object?>>[]) {
      row.putIfAbsent('scheduled_start_minute', () => null);
    }
    tables.putIfAbsent('focus_sessions', () => []);
    tables.putIfAbsent('energy_zones', () => []);
  },
  // v5 -> v6 (P4): the four new `habits` columns take the defaults the SQL
  // migration gives existing rows, `tasks.milestone_id` is null, and the
  // thirteen P4 tables are empty. Keep in step with
  // `TaskFlowDatabase._migrateV5ToV6`.
  5: (tables) {
    for (final row in tables['habits'] ?? const <Map<String, Object?>>[]) {
      row.putIfAbsent('description', () => null);
      row.putIfAbsent('reminder_time', () => null);
      row.putIfAbsent('position', () => 0);
      row.putIfAbsent('stack_after_habit_id', () => null);
    }
    for (final row in tables['tasks'] ?? const <Map<String, Object?>>[]) {
      row.putIfAbsent('milestone_id', () => null);
    }
    for (final t in const [
      'habit_challenges',
      'routine_items',
      'routine_logs',
      'mood_logs',
      'sleep_logs',
      'gratitude_entries',
      'wellness_days',
      'goals',
      'key_results',
      'goal_links',
      'milestones',
      'ritual_logs',
      'weekly_reviews',
    ]) {
      tables.putIfAbsent(t, () => []);
    }
  },
  // v6 -> v7 (P5): the nine synced P5 tables are empty; the two derived
  // indexes (`note_link_index`, `notes_fts`) are never in a backup. No
  // existing table gained a column. Keep in step with
  // `TaskFlowDatabase._migrateV6ToV7`.
  6: (tables) {
    for (final t in const [
      'note_folders',
      'notes',
      'note_versions',
      'note_tags',
      'note_task_links',
      'reading_items',
      'reading_item_tags',
      'templates',
      'template_items',
    ]) {
      tables.putIfAbsent(t, () => []);
    }
  },
  // v7 -> v8 (P6): the seven new finance tables are empty; `accounts` gained
  // `icon` and `colour` (null) and `finance_categories` gained `position`
  // (0), the values the SQL migration gives existing rows. The money rows of
  // an older backup are kept as they are: they must satisfy the new CHECKs
  // (a positive amount, a known type), and a restore that finds one that does
  // not is refused whole. Keep in step with `TaskFlowDatabase._migrateV7ToV8`.
  7: (tables) {
    for (final row in tables['accounts'] ?? const <Map<String, Object?>>[]) {
      row.putIfAbsent('icon', () => null);
      row.putIfAbsent('colour', () => null);
    }
    for (final row
        in tables['finance_categories'] ?? const <Map<String, Object?>>[]) {
      row.putIfAbsent('position', () => 0);
    }
    for (final t in const [
      'savings_goals',
      'savings_contributions',
      'debts',
      'debt_repayments',
      'budgets',
      'files',
      'transaction_receipts',
    ]) {
      tables.putIfAbsent(t, () => []);
    }
  },
  // v8 -> v9 (P7): `tasks` gained `assignee_id` and `story_points` (null, as
  // the SQL migration leaves them) and the twenty-four P7 tables are empty.
  // Keep in step with `TaskFlowDatabase._migrateV8ToV9`.
  8: (tables) {
    for (final row in tables['tasks'] ?? const <Map<String, Object?>>[]) {
      row.putIfAbsent('assignee_id', () => null);
      row.putIfAbsent('story_points', () => null);
    }
    for (final t in const [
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
    ]) {
      tables.putIfAbsent(t, () => []);
    }
  },
  // v9 -> v10 (P9-T05): no table or column changed; only the derived search
  // index `notes_fts` (never in a backup) holds folded text. A restore
  // rebuilds it with `NoteIndexer.rebuildAll`, which writes the folded form.
  // Keep in step with `TaskFlowDatabase._migrateV9ToV10`.
  9: (tables) {},
};

/// Upper bound on the decompressed size, so a hostile or damaged file cannot
/// exhaust memory on a phone.
///
/// Memory model: backup and restore hold the whole document in memory (the
/// row maps, the canonical JSON string and the encoded bytes coexist, roughly
/// 3-4x the JSON size). A 20,000-task database is a few tens of MB, so 256 MiB
/// of JSON is far beyond any real database yet still survivable on a 2-4 GB
/// Android device. Past that, a streaming format is the right answer, not a
/// bigger constant.
const int maxBackupBytes = 256 * 1024 * 1024;

final class BackupService {
  BackupService(
    this.db, {
    required this.appVersion,
    DateTime Function()? now,
    this.onTableRestored,
    this.syncContext,
  }) : _now = now ?? DateTime.now;

  final TaskFlowDatabase db;
  final String appVersion;
  final DateTime Function() _now;

  /// Called after each table is written during [restore], inside the
  /// transaction. Progress for the UI; tests also throw from it to prove a
  /// mid-restore failure rolls back.
  final void Function(String table)? onTableRestored;

  /// The running clock of this install. After a committed restore it observes
  /// the newest restored HLC, so the next local write sorts after every
  /// restored row even when the backup came from a device whose clock ran ahead.
  final SyncContext? syncContext;

  /// Serialises the whole database into backup bytes.
  ///
  /// Reads inside one transaction so every table comes from the same
  /// snapshot, even while the app keeps writing.
  Future<Uint8List> createBackup() async {
    final tables = await db.transaction(db.dumpAll);
    final counts = {for (final e in tables.entries) e.key: e.value.length};
    final deviceRows = await db.customSelect('SELECT id FROM device').get();
    final deviceId =
        deviceRows.isEmpty ? null : deviceRows.first.read<String>('id');

    final doc = <String, Object?>{
      'format': backupFormatName,
      'formatVersion': backupFormatVersion,
      'schemaVersion': db.schemaVersion,
      'appVersion': appVersion,
      'createdAt': _now().toUtc().toIso8601String(),
      'deviceId': deviceId,
      'tables': tables,
      'counts': counts,
      'sha256': _sha(canonicalJson(tables)),
    };
    return Uint8List.fromList(gzip.encode(utf8.encode(canonicalJson(doc))));
  }

  /// Validates [bytes] completely and describes them. Writes nothing.
  Future<BackupManifest> inspect(Uint8List bytes) async =>
      (await decode(bytes)).manifest;

  /// Fully verified, migrated-to-current content of [bytes].
  ///
  /// Throws [BackupException]; never returns partially trusted data.
  Future<DecodedBackup> decode(Uint8List bytes) async {
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(await _gunzip(bytes)));
    } on BackupException {
      rethrow;
    } on Object catch (_) {
      throw const BackupException(
        BackupErrorKind.corrupt,
        'The file is damaged: it could not be decompressed and read.',
      );
    }
    if (json is! Map<String, Object?>) {
      throw const BackupException(
        BackupErrorKind.corrupt,
        'The file is damaged: it does not contain a backup document.',
      );
    }
    if (json['format'] != backupFormatName) {
      throw const BackupException(
        BackupErrorKind.notABackup,
        'This is not a TaskFlow backup file.',
      );
    }

    final formatVersion = json['formatVersion'];
    final schemaVersion = json['schemaVersion'];
    if (formatVersion is! int || schemaVersion is! int) {
      throw const BackupException(
        BackupErrorKind.corrupt,
        'The backup header is missing its version numbers.',
      );
    }
    if (formatVersion > backupFormatVersion) {
      throw BackupException(
        BackupErrorKind.newerVersion,
        'This backup was made by a newer version of TaskFlow '
        '(file format $formatVersion, this app reads $backupFormatVersion). '
        'Update the app to restore it.',
      );
    }
    if (schemaVersion > db.schemaVersion) {
      throw BackupException(
        BackupErrorKind.newerVersion,
        'This backup was made by a newer version of TaskFlow '
        '(data version $schemaVersion, this app uses ${db.schemaVersion}). '
        'Update the app to restore it.',
      );
    }
    if (formatVersion < 1 || schemaVersion < 1) {
      throw const BackupException(
        BackupErrorKind.corrupt,
        'The backup header has an invalid version number.',
      );
    }

    final rawTables = json['tables'];
    final rawCounts = json['counts'];
    final sha = json['sha256'];
    final createdAtText = json['createdAt'];
    if (rawTables is! Map<String, Object?> ||
        rawCounts is! Map<String, Object?> ||
        sha is! String ||
        createdAtText is! String) {
      throw const BackupException(
        BackupErrorKind.corrupt,
        'The backup is missing required sections.',
      );
    }
    final createdAt = DateTime.tryParse(createdAtText);
    if (createdAt == null) {
      throw const BackupException(
        BackupErrorKind.corrupt,
        'The backup has an unreadable creation date.',
      );
    }

    // The checksum covers exactly what a restore will write, as stored, before
    // any migration touches it.
    final tables = <String, List<Map<String, Object?>>>{};
    for (final e in rawTables.entries) {
      final rows = e.value;
      if (rows is! List<Object?>) {
        throw BackupException(
          BackupErrorKind.corrupt,
          'Table "${e.key}" is not a list of rows.',
        );
      }
      final list = <Map<String, Object?>>[];
      for (final r in rows) {
        if (r is! Map<String, Object?>) {
          throw BackupException(
            BackupErrorKind.corrupt,
            'Table "${e.key}" contains a malformed row.',
          );
        }
        list.add(r);
      }
      tables[e.key] = list;
    }
    if (_sha(canonicalJson(tables)) != sha) {
      throw const BackupException(
        BackupErrorKind.checksumMismatch,
        'The backup failed its integrity check. The file is damaged or was '
        'edited; nothing was changed.',
      );
    }

    // Counts as declared, checked against what is actually there.
    for (final e in rawCounts.entries) {
      if (e.value != (tables[e.key]?.length ?? -1)) {
        throw BackupException(
          BackupErrorKind.inconsistent,
          'Row count for "${e.key}" does not match the file.',
        );
      }
    }
    if (rawCounts.length != tables.length) {
      throw const BackupException(
        BackupErrorKind.inconsistent,
        'The table list and the row counts disagree.',
      );
    }

    for (var v = schemaVersion; v < db.schemaVersion; v++) {
      final step = backupMigrations[v];
      if (step == null) {
        throw BackupException(
          BackupErrorKind.inconsistent,
          'No upgrade path from backup data version $v.',
        );
      }
      step(tables);
    }

    final expected = backupTablesInInsertOrder().toSet();
    for (final t in tables.keys) {
      if (!expected.contains(t)) {
        throw BackupException(
          BackupErrorKind.inconsistent,
          'The backup contains an unknown table "$t".',
        );
      }
    }
    for (final t in expected) {
      if (!tables.containsKey(t)) {
        throw BackupException(
          BackupErrorKind.inconsistent,
          'The backup is missing table "$t".',
        );
      }
    }

    // Column sets must match the live schema exactly, so a restore never
    // silently drops a field or leaves a NOT NULL column unset.
    for (final t in expected) {
      final columns = {for (final c in await db.columnsOf(t)) c.name};
      for (final row in tables[t]!) {
        if (row.length != columns.length || !columns.containsAll(row.keys)) {
          throw BackupException(
            BackupErrorKind.inconsistent,
            'A row in "$t" does not match the current table layout.',
          );
        }
        for (final k in row.keys.toList()) {
          row[k] = decodeCell(row[k]);
        }
      }
    }

    return DecodedBackup(
      BackupManifest(
        formatVersion: formatVersion,
        schemaVersion: schemaVersion,
        appVersion: json['appVersion'] is String
            ? json['appVersion']! as String
            : 'unknown',
        createdAt: createdAt.toUtc(),
        deviceId:
            json['deviceId'] is String ? json['deviceId']! as String : null,
        counts: {for (final e in rawCounts.entries) e.key: e.value! as int},
        sha256: sha,
      ),
      tables,
    );
  }

  /// Replaces the database's content with the backup's, atomically.
  ///
  /// The file is verified completely before the first write. The write itself
  /// is one transaction: any failure, including a foreign key violation found
  /// at the end, rolls everything back and the previous content is untouched.
  ///
  /// This is the one place a physical `DELETE` of replicating rows is
  /// legitimate: replace-all discards the whole database, so there is nothing
  /// left to tombstone for. The backup carries the tombstones of what it holds.
  Future<RestoreReport> restore(
    Uint8List bytes, {
    RestoreMode mode = RestoreMode.replaceAll,
  }) async {
    final decoded = await decode(bytes);
    final order = backupTablesInInsertOrder();
    final columnsByTable = {
      for (final t in order) t: [for (final c in await db.columnsOf(t)) c.name],
    };
    final selfRefs = <String, List<String>>{
      for (final t in order) t: await _selfReferencingColumns(t),
    };

    final restored = <String, int>{};
    Hlc? newest;
    try {
      await db.transaction(() async {
        // Rows may arrive before the rows they reference (the backup is sorted
        // by primary key, not by dependency inside a table); check at commit.
        await db.customStatement('PRAGMA defer_foreign_keys = ON');

        // The content is replaced wholesale: lift the hard-delete guard and
        // keep the capture triggers quiet, then rebuild the field clocks and
        // the outbox from what was restored. All inside this transaction, so
        // a failure restores the flags with everything else.
        await db.seedSyncApplyState();
        await db.customStatement('UPDATE sync_apply_state SET applying = 1');
        await db.customStatement(
          'INSERT INTO sync_state (key, value) '
          "VALUES ('$gcRunningKey', '1') "
          'ON CONFLICT (key) DO UPDATE SET value = excluded.value',
        );

        for (final t in order.reversed) {
          // ON DELETE RESTRICT fires per row, even when deferred, so a table
          // pointing at itself is detached before it is emptied.
          final refs = selfRefs[t]!;
          if (refs.isNotEmpty) {
            await db.customStatement(
              'UPDATE ${quoteIdent(t)} SET '
              '${refs.map((c) => '${quoteIdent(c)} = NULL').join(', ')}',
            );
          }
          await db.customStatement('DELETE FROM ${quoteIdent(t)}');
        }

        for (final t in order) {
          final cols = columnsByTable[t]!;
          final sql = 'INSERT INTO ${quoteIdent(t)} '
              '(${cols.map(quoteIdent).join(', ')}) '
              'VALUES (${List.filled(cols.length, '?').join(', ')})';
          final rows = decoded.tables[t]!;
          for (var start = 0; start < rows.length; start += 1000) {
            final end = start + 1000 < rows.length ? start + 1000 : rows.length;
            await db.batch((b) {
              for (final row in rows.getRange(start, end)) {
                b.customStatement(sql, [for (final c in cols) row[c]]);
              }
            });
          }
          restored[t] = rows.length;
          onTableRestored?.call(t);
        }

        await db.customStatement('UPDATE sync_apply_state SET applying = 0');
        await db.customStatement(
          "DELETE FROM sync_state WHERE key = '$gcRunningKey'",
        );
        await db.rebuildSyncCapture();

        // The search and backlink indexes are derived and never in a backup:
        // rebuild them from the notes just restored.
        await NoteIndexer(db).rebuildAll();

        // Parses every table's newest HLC; a malformed one rolls the restore
        // back rather than seeding the clock from garbage.
        try {
          newest = await db.maxHlc();
        } on FormatException catch (e) {
          throw BackupException(
            BackupErrorKind.rejectedByDatabase,
            'The backup contains a malformed clock value (${e.message}). '
            'Nothing was changed.',
          );
        }

        await _markRestoreForSync(newest);

        final violations = await db.foreignKeyViolations();
        if (violations.isNotEmpty) {
          throw BackupException(
            BackupErrorKind.rejectedByDatabase,
            'The backup points at rows it does not contain '
            '(${violations.length} broken reference'
            '${violations.length == 1 ? '' : 's'}). Nothing was changed.',
          );
        }
        for (final t in order) {
          final n = (await db
                  .customSelect('SELECT COUNT(*) AS n FROM ${quoteIdent(t)}')
                  .getSingle())
              .read<int>('n');
          if (n != restored[t]) {
            throw BackupException(
              BackupErrorKind.rejectedByDatabase,
              'Table "$t" holds $n rows after restore, expected '
              '${restored[t]}. Nothing was changed.',
            );
          }
        }
      });
    } on BackupException {
      rethrow;
    } on Exception catch (e) {
      throw BackupException(
        BackupErrorKind.rejectedByDatabase,
        'The database refused the backup ($e). Nothing was changed.',
      );
    }

    // Raw SQL bypasses Drift's change tracking; tell watchers to reload.
    db.markTablesUpdated(db.allTables);
    final seen = newest;
    if (seen != null) syncContext?.observe(seen);
    return RestoreReport(decoded.manifest, restored);
  }

  /// What a restore means for sync (DECISIONS, "Backup restore and field
  /// clocks"): the restored rows keep their own clocks, so they can never
  /// beat an edit a peer made after the backup; they are queued and published
  /// like a first sync. Two things keep the group from drifting apart
  /// silently. The per-peer read positions are cleared, so every log is read
  /// again from the start (the restored copy missed whatever came after the
  /// backup, and peers do not resend it). And a marker holding the newest
  /// restored clock tells the sync store to record any restored value a remote
  /// edit replaces in `sync_conflict`.
  Future<void> _markRestoreForSync(Hlc? newest) async {
    await db.customStatement(
      'DELETE FROM sync_state WHERE key LIKE ?',
      ['${SyncEngine.peerLogKeyPrefix}%'],
    );
    await db.customStatement(
      "DELETE FROM sync_state WHERE key = '$restoreReconcileKey'",
    );
    if (newest == null) return;
    await db.customStatement(
      'INSERT INTO sync_state (key, value) VALUES (?, ?)',
      [
        restoreReconcileKey,
        jsonEncode({
          'horizon': newest.toString(),
          'at': _now().millisecondsSinceEpoch,
        }),
      ],
    );
  }

  Future<List<String>> _selfReferencingColumns(String table) async {
    final rows = await db
        .customSelect('PRAGMA foreign_key_list(${quoteIdent(table)})')
        .get();
    return [
      for (final r in rows)
        if (r.read<String>('table') == table) r.read<String>('from'),
    ];
  }

  static String _sha(String text) =>
      crypto.sha256.convert(utf8.encode(text)).toString();

  static Future<List<int>> _gunzip(Uint8List bytes) async {
    final out = BytesBuilder(copy: false);
    await for (final chunk in gzip.decoder.bind(Stream.value(bytes))) {
      out.add(chunk);
      if (out.length > maxBackupBytes) {
        throw const BackupException(
          BackupErrorKind.corrupt,
          'The file expands to an implausible size and was rejected.',
        );
      }
    }
    return out.takeBytes();
  }
}
