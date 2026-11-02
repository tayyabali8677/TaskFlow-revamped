/// Reading every backed-up table out of the database in a stable order.
library;

import '../database.dart';
import 'package:tf_domain/tf_domain.dart';

import '../registry/table_registry.dart';

/// Tables that belong to this install and never travel in a backup.
///
/// A restore onto a new machine must keep that machine's own device identity;
/// carrying the old one would make two installs claim to be the same device,
/// which is the one thing the HLC tie-break cannot survive.
///
/// `reminder_registrations` is this device's cache of what it told the OS
/// notification service. Restoring another device's "registered" rows would
/// claim notifications exist that this OS does not have. The reminder
/// reconciler re-registers from `reminders` on launch.
///
/// The seven `sync_*` tables (schema v4) are this install's bookkeeping: what
/// it has queued, seen and parked. A restore rebuilds the field clocks and the
/// outbox from the restored rows (`rebuildSyncCapture`); peers, cursors and
/// conflicts are about THIS device's relationship with the others and must not
/// travel to another machine.
///
/// `focus_timer_state` (schema v5) is where THIS install's focus timer stood.
/// Restoring it would bring back a timer that is not running here; the finished
/// sessions it produced are in `focus_sessions` and do travel.
///
/// `note_link_index` and `notes_fts` (schema v7) are DERIVED from the note
/// bodies: the backlink index and the search index. They are rebuilt after a
/// restore (`NoteIndexer.rebuildAll`) instead of travelling, so a backup can
/// never carry an index that disagrees with the notes it holds.
const Set<String> backupExcludedTables = {
  'device',
  'device_preferences',
  'reminder_registrations',
  'focus_timer_state',
  'note_link_index',
  'notes_fts',
  ...syncBookkeepingTables,
};

/// Every table a backup contains, parents before children (insert order).
///
/// Derived from [schemaTables] and [purgeOrder], so a table added to the
/// registry is backed up automatically. Tombstones are ordinary rows here, and
/// the local-only import ledger is included (it is the only record of what an
/// import did, and it is immutable once written).
List<String> backupTablesInInsertOrder() => [
      for (final t in purgeOrder().reversed)
        if (!backupExcludedTables.contains(t)) t,
    ];

/// One column of a table, as SQLite reports it.
final class ColumnInfo {
  const ColumnInfo(this.name, this.primaryKeyPosition);
  final String name;

  /// 1-based position in the primary key, or 0 when not part of it.
  final int primaryKeyPosition;
}

/// Quotes an SQL identifier. Names come from the registry and SQLite itself,
/// never from backup content, but quoting costs nothing.
String quoteIdent(String name) => '"${name.replaceAll('"', '""')}"';

extension BackupIntrospection on TaskFlowDatabase {
  /// Columns of [table] in declaration order.
  Future<List<ColumnInfo>> columnsOf(String table) async {
    final rows =
        await customSelect('PRAGMA table_info(${quoteIdent(table)})').get();
    return [
      for (final r in rows)
        ColumnInfo(r.read<String>('name'), r.read<int>('pk')),
    ];
  }

  /// Rows of [table] ordered by primary key, as raw column values.
  Future<List<Map<String, Object?>>> rawRows(
    String table, [
    List<ColumnInfo>? columns,
  ]) async {
    final cols = columns ?? await columnsOf(table);
    final pk = cols.where((c) => c.primaryKeyPosition > 0).toList()
      ..sort((a, b) => a.primaryKeyPosition.compareTo(b.primaryKeyPosition));
    final order = (pk.isEmpty ? cols : pk).map((c) => quoteIdent(c.name));
    final rows = await customSelect(
      'SELECT * FROM ${quoteIdent(table)} ORDER BY ${order.join(', ')}',
    ).get();
    return [for (final r in rows) Map<String, Object?>.of(r.data)];
  }

  /// Every backed-up table, sorted by primary key.
  ///
  /// The single definition of "the database's content" shared by the backup
  /// checksum and the identical-restore tests.
  Future<Map<String, List<Map<String, Object?>>>> dumpAll() async {
    final out = <String, List<Map<String, Object?>>>{};
    for (final t in backupTablesInInsertOrder()) {
      out[t] = await rawRows(t);
    }
    return out;
  }

  /// The greatest `hlc` stored in any replicating table, or null if none.
  ///
  /// `Hlc.toString` is fixed-width lowercase hex (`millis-counter-device`) and
  /// `Hlc.compareTo` is documented and tested to agree exactly with comparing
  /// those strings, so SQL `MAX(hlc)` (BINARY collation, per column
  /// declaration) is the HLC maximum. The per-table results are then compared
  /// with `Hlc.compareTo` anyway.
  Future<Hlc?> maxHlc() async {
    Hlc? best;
    for (final spec in schemaTables) {
      if (!spec.replicates) continue;
      final row = await customSelect(
        'SELECT MAX(hlc) AS m FROM ${quoteIdent(spec.name)}',
      ).getSingle();
      final text = row.read<String?>('m');
      if (text == null) continue;
      final h = Hlc.parse(text);
      if (best == null || h.compareTo(best) > 0) best = h;
    }
    return best;
  }
}
