/// Generates and installs the capture and hardening triggers, implementing
/// plan section 2.3.
///
/// Capture happens inside SQLite, so a repository path that forgets something
/// cannot bypass it. Repositories already stamp `hlc` on every write (04-SR
/// 11); the stamp IS the field clock, so nothing in the repositories changes.
///
/// Per enabled table, four triggers named `tf_sync_<table>_<kind>`:
///
/// * `ai` AFTER INSERT: a field clock (`NEW.hlc`) for every tracked column,
///   and an outbox row.
/// * `au` AFTER UPDATE: for each CHANGED tracked column, its clock becomes
///   `NEW.hlc` and `prev_hlc` the clock it had; an outbox row.
/// * `bu` BEFORE UPDATE (hardening): a write that changes a tracked column
///   without raising `hlc` aborts. This is 04-SR 9's "stamping" test as a
///   database guarantee.
/// * `bd` BEFORE DELETE (hardening): a physical delete aborts unless
///   `sync_state.gc_running = '1'` (04-SR 5.3.5 "no hard delete path").
///
/// `ai` and `au` are inert while `sync_apply_state.applying = 1`, which is how
/// remote changes are applied without echoing back into the outbox. `bu` is
/// inert then too, since a merged remote row legitimately arrives with the
/// remote's clock.
///
/// The set is rebuilt idempotently in `beforeOpen`. A hash of the generated SQL
/// is stored, so an unchanged schema costs one lookup per launch.
library;

import 'package:crypto/crypto.dart';

import '../database.dart';
import '../registry/table_registry.dart';
import 'sync_capture.dart';

/// Installs the sync triggers for the enabled tables.
final class SyncTriggerInstaller {
  const SyncTriggerInstaller(this._db, {this.hardenUnstampedWrites = true});

  final TaskFlowDatabase _db;

  /// Whether the BEFORE UPDATE "unstamped write" guard is installed. The
  /// other hardening (hard delete) is not optional.
  final bool hardenUnstampedWrites;

  static const String prefix = 'tf_sync_';

  /// The trigger kinds, in installation order.
  static const List<String> kinds = ['ai', 'au', 'bu', 'bd'];

  /// The trigger names [tables] must have when installed.
  List<String> expectedNames([Iterable<String>? tables]) => [
        for (final t in tables ?? [for (final s in syncEnabledTables) s.name])
          for (final k in kinds)
            if (k != 'bu' || hardenUnstampedWrites) triggerName(t, k),
      ];

  static String triggerName(String table, String kind) =>
      '$prefix${table}_$kind';

  /// The full CREATE TRIGGER statements, from the registry and the live
  /// column lists.
  Future<List<String>> buildStatements() async {
    final out = <String>[];
    for (final name in await _presentTables()) {
      final cols = await _db.trackedColumns(name);
      out.addAll(_forTable(name, cols));
    }
    return out;
  }

  /// The enabled tables that exist in the database right now.
  ///
  /// A table enabled by a later schema version does not exist while an
  /// earlier step is being validated (`migrateAndValidate(db, 4)`) or while
  /// the upgrade is still running; it gets its triggers on the open after it
  /// is created.
  Future<List<String>> _presentTables() async {
    final rows = await _db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    final present = {for (final r in rows) r.read<String>('name')};
    return [
      for (final spec in syncEnabledTables)
        if (present.contains(spec.name)) spec.name,
    ];
  }

  List<String> _forTable(String t, List<String> cols) {
    final tq = _quote(t);
    const idle = 'COALESCE((SELECT applying FROM sync_apply_state LIMIT 1), 0) '
        '= 0';
    const upsert = 'ON CONFLICT (entity_table, row_id, column_name) DO UPDATE '
        'SET prev_hlc = CASE WHEN excluded.hlc <> hlc THEN hlc ELSE prev_hlc '
        'END, hlc = excluded.hlc';
    final insertSql = StringBuffer(
      'CREATE TRIGGER ${triggerName(t, 'ai')} AFTER INSERT ON $tq\n'
      'WHEN $idle\nBEGIN\n',
    );
    for (final c in cols) {
      insertSql.writeln(
        'INSERT INTO sync_field_clock '
        '(entity_table, row_id, column_name, hlc, prev_hlc) '
        "SELECT '$t', NEW.id, '$c', NEW.hlc, NULL WHERE true $upsert;",
      );
    }
    insertSql.writeln(
      "INSERT INTO sync_outbox (entity_table, row_id) VALUES ('$t', NEW.id);",
    );
    insertSql.write('END');

    final updateSql = StringBuffer(
      'CREATE TRIGGER ${triggerName(t, 'au')} AFTER UPDATE ON $tq\n'
      'WHEN $idle\nBEGIN\n',
    );
    for (final c in cols) {
      final cq = _quote(c);
      updateSql.writeln(
        'INSERT INTO sync_field_clock '
        '(entity_table, row_id, column_name, hlc, prev_hlc) '
        "SELECT '$t', NEW.id, '$c', NEW.hlc, OLD.hlc "
        'WHERE OLD.$cq IS NOT NEW.$cq $upsert;',
      );
    }
    updateSql.writeln(
      "INSERT INTO sync_outbox (entity_table, row_id) VALUES ('$t', NEW.id);",
    );
    updateSql.write('END');

    final changed = [
      for (final c in cols) 'OLD.${_quote(c)} IS NOT NEW.${_quote(c)}'
    ].join(' OR ');
    final guardUpdate = 'CREATE TRIGGER ${triggerName(t, 'bu')} '
        'BEFORE UPDATE ON $tq\n'
        'WHEN $idle AND NEW.hlc <= OLD.hlc AND ($changed)\nBEGIN\n'
        "SELECT RAISE(ABORT, 'tf_sync: unstamped write to $t "
        "(hlc not advanced)');\nEND";

    final guardDelete = 'CREATE TRIGGER ${triggerName(t, 'bd')} '
        'BEFORE DELETE ON $tq\n'
        'WHEN COALESCE((SELECT value FROM sync_state '
        "WHERE key = '$gcRunningKey'), '0') <> '1'\nBEGIN\n"
        "SELECT RAISE(ABORT, 'tf_sync: physical delete of $t outside "
        "garbage collection');\nEND";

    return [
      insertSql.toString(),
      updateSql.toString(),
      if (hardenUnstampedWrites) guardUpdate,
      guardDelete,
    ];
  }

  static String _quote(String name) => '"${name.replaceAll('"', '""')}"';

  /// Names of the `tf_sync_` triggers currently in the database.
  Future<Set<String>> installedNames() async {
    final rows = await _db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'trigger' "
          "AND name LIKE '${prefix.replaceAll('_', r'\_')}%' ESCAPE '\\'",
        )
        .get();
    return {for (final r in rows) r.read<String>('name')};
  }

  /// Makes the installed triggers match the registry and the live schema.
  /// Returns true when it (re)installed, false when the stored hash and the
  /// installed names already matched. Safe to call on every open.
  Future<bool> install() async {
    final statements = await buildStatements();
    final hash = sha256.convert(statements.join('\n;\n').codeUnits).toString();
    final stored = await _db
        .customSelect(
          "SELECT value FROM sync_state WHERE key = '$triggerHashKey'",
        )
        .getSingleOrNull();
    final installed = await installedNames();
    final expected = expectedNames(await _presentTables());
    if (stored?.read<String>('value') == hash &&
        installed.length == expected.length &&
        installed.containsAll(expected)) {
      return false;
    }
    await _db.transaction(() async {
      // Take the write lock BEFORE looking at the installed set. Another
      // connection (a background isolate opening the same file) can have
      // installed the triggers since the read above; dropping only the stale
      // list would then fail with "trigger already exists" and the open with
      // it. The first write of a transaction also reads the newest snapshot.
      await _db.customStatement(
        'INSERT INTO sync_state (key, value) '
        "VALUES ('$triggerHashKey', ?) "
        'ON CONFLICT (key) DO UPDATE SET value = excluded.value',
        [hash],
      );
      for (final name in await installedNames()) {
        await _db.customStatement('DROP TRIGGER IF EXISTS "$name"');
      }
      for (final s in statements) {
        await _db.customStatement(s);
      }
    });
    return true;
  }
}
