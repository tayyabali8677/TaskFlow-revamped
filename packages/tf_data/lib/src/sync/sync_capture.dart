/// Helpers around the sync bookkeeping tables: which columns are tracked, the
/// backfill that seeds field clocks and the outbox, and the two switches the
/// capture triggers respect. Implements plan section 2.3.
library;

import '../database.dart';
import '../registry/table_registry.dart';

/// `sync_state` key that lifts the BEFORE DELETE guard (garbage collection and
/// restore-replace-all only).
const String gcRunningKey = 'gc_running';

/// `sync_state` key set by a backup restore: JSON `{"horizon": <newest clock
/// of the restored data>, "at": <millis>}`. While it is present, a remote
/// value that replaces a restored value is recorded in `sync_conflict`.
/// `SyncService` removes it after the first clean sync (it also clears the
/// per-peer read positions at restore time, so every log is read again).
const String restoreReconcileKey = 'restore.reconcile';

/// `sync_state` key holding the hash of the installed triggers.
const String triggerHashKey = 'trigger_hash';

/// Columns that describe the row rather than carry a replicated value.
///
/// `hlc`, `updated_at` and `last_device_id` are the per-row envelope (rebuilt
/// from the winning field when a row is merged); `id` is the identity. Every
/// other column, `deleted_at` included, is a field with its own clock.
const Set<String> rowEnvelopeColumns = {
  'id',
  'hlc',
  'updated_at',
  'last_device_id',
};

String _q(String name) => '"${name.replaceAll('"', '""')}"';

extension SyncCaptureOps on TaskFlowDatabase {
  /// The replicated field columns of [table], in declaration order: every
  /// column except the row envelope and the spec's `localColumns`.
  Future<List<String>> trackedColumns(String table) async {
    final local = specFor(table).localColumns.toSet();
    final rows = await customSelect('PRAGMA table_info(${_q(table)})').get();
    return [
      for (final r in rows)
        if (!rowEnvelopeColumns.contains(r.read<String>('name')) &&
            !local.contains(r.read<String>('name')))
          r.read<String>('name'),
    ];
  }

  /// Makes sure the single `sync_apply_state` row exists.
  Future<void> seedSyncApplyState() => customStatement(
        'INSERT OR IGNORE INTO sync_apply_state (id, applying) VALUES (1, 0)',
      );

  /// Rebuilds every field clock and every outbox row of the enabled tables
  /// from the rows themselves: each tracked column's clock is the row's `hlc`,
  /// and every row (tombstones included) is queued.
  ///
  /// Used by the v3 -> v4 migration (the initial sync payload) and after a
  /// restore (the restored content is new to every peer). Clears the previous
  /// clocks and queue of the enabled tables first, so it is idempotent. Call
  /// it inside a transaction; the triggers do not fire for this (they only
  /// watch the entity tables).
  ///
  /// [only] narrows it to those tables, for a migration step that must stay
  /// frozen at the set of tables that synced in ITS version (a table enabled
  /// by a later version is backfilled by that version's own step).
  Future<void> rebuildSyncCapture({Set<String>? only}) async {
    await customStatement('DELETE FROM sync_field_clock');
    await customStatement('DELETE FROM sync_outbox');
    final present = {
      for (final r in await customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      ).get())
        r.read<String>('name'),
    };
    for (final spec in syncEnabledTables) {
      final t = spec.name;
      if (only != null && !only.contains(t)) continue;
      // A table enabled by a later schema version does not exist yet when the
      // v3 -> v4 step runs on its way to a newer version.
      if (!present.contains(t)) continue;
      for (final c in await trackedColumns(t)) {
        await customStatement(
          'INSERT INTO sync_field_clock '
          '(entity_table, row_id, column_name, hlc, prev_hlc) '
          "SELECT '$t', id, '$c', hlc, NULL FROM ${_q(t)}",
        );
      }
      await customStatement(
        'INSERT INTO sync_outbox (entity_table, row_id) '
        "SELECT '$t', id FROM ${_q(t)} ORDER BY id",
      );
    }
  }

  /// Runs [body] with the capture triggers inert (`applying = 1`), restoring
  /// the previous value afterwards. For applying remote changes, bulk loads
  /// and migrations that must not be captured.
  ///
  /// Runs in its own transaction (a savepoint when already inside one), for
  /// two reasons. The switch is a persistent row, so outside a transaction a
  /// kill mid-body would leave capture off for good, and any other write
  /// that interleaves on the connection meanwhile would be silently
  /// uncaptured; a transaction rolls the flag back with the work and makes
  /// other writers wait. And it nests: the inner call hands the switch back
  /// as it found it (still on), not off.
  Future<T> withCaptureSuspended<T>(Future<T> Function() body) {
    return transaction(() async {
      await seedSyncApplyState();
      final before = (await customSelect(
        'SELECT applying FROM sync_apply_state WHERE id = 1',
      ).getSingle())
          .read<int>('applying');
      await customStatement('UPDATE sync_apply_state SET applying = 1');
      try {
        return await body();
      } finally {
        await customStatement(
          'UPDATE sync_apply_state SET applying = ?',
          [before],
        );
      }
    });
  }

  /// Runs [body] with the hard-delete guard lifted. Garbage collection and
  /// restore-replace-all are the only legitimate physical deleters of
  /// replicating rows. Transactional and re-entrant, like
  /// [withCaptureSuspended].
  Future<T> withPhysicalDeleteAllowed<T>(Future<T> Function() body) {
    return transaction(() async {
      final held = (await customSelect(
            "SELECT COUNT(*) AS n FROM sync_state WHERE key = '$gcRunningKey'",
          ).getSingle())
              .read<int>('n') >
          0;
      await customStatement(
        'INSERT INTO sync_state (key, value) VALUES (\'$gcRunningKey\', \'1\') '
        'ON CONFLICT (key) DO UPDATE SET value = excluded.value',
      );
      try {
        return await body();
      } finally {
        if (!held) {
          await customStatement(
            "DELETE FROM sync_state WHERE key = '$gcRunningKey'",
          );
        }
      }
    });
  }
}
