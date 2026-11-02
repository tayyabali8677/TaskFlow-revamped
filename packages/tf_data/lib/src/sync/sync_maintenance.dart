/// The daily maintenance job of sync (P2-T15): tombstone garbage collection,
/// clean-up of bookkeeping about rows that no longer exist, and the health
/// numbers the diagnostics screen shows.
library;

import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:tf_sync/tf_sync.dart';

import '../database.dart';
import '../registry/table_registry.dart';
import '../repository/note_indexer.dart';
import '../repository/tombstones.dart';
import 'sync_service.dart';

/// One peer as this device last saw it.
final class PeerHealth {
  const PeerHealth({
    required this.deviceId,
    required this.label,
    required this.platform,
    required this.schemaVersion,
    required this.lastSeenMs,
    required this.stale,
    required this.gcEpoch,
  });

  final String deviceId;
  final String label;
  final String platform;
  final int schemaVersion;

  /// When the peer last published its meta (its own wall clock).
  final int lastSeenMs;

  /// Silent for so long that it no longer holds back garbage collection.
  final bool stale;
  final int gcEpoch;
}

/// A snapshot of what sync is holding, for diagnostics.
final class SyncHealth {
  const SyncHealth({
    required this.outboxRows,
    required this.fieldClockRows,
    required this.orphanClockRows,
    required this.tombstones,
    required this.mergedAway,
    required this.parked,
    required this.conflicts,
    required this.peers,
    required this.gcEpoch,
  });

  /// Rows waiting to be published (distinct).
  final int outboxRows;

  /// Field clocks stored.
  final int fieldClockRows;

  /// Field clocks of rows that no longer exist. Zero unless something deleted
  /// rows behind the collector's back.
  final int orphanClockRows;

  /// Tombstones per table (tables without any are absent).
  final Map<String, int> tombstones;

  /// Of those, the ones that record a duplicate merge (`deleted_at = 0`).
  final int mergedAway;

  /// Remote rows held back, by reason (`missingParent`, `clockSkew`,
  /// `quarantine`, ...).
  final Map<String, int> parked;

  /// Unresolved entries in `sync_conflict`.
  final int conflicts;

  /// Empty when no service is attached or nothing was ever seen.
  final List<PeerHealth> peers;
  final int gcEpoch;

  int get tombstoneTotal => tombstones.values.fold(0, (a, b) => a + b);
  int get parkedTotal => parked.values.fold(0, (a, b) => a + b);
}

/// What one maintenance run did.
final class MaintenanceReport {
  const MaintenanceReport({
    required this.atMs,
    required this.purged,
    required this.gc,
    required this.clocksRemoved,
    required this.queueRemoved,
    required this.health,
    this.indexesRepaired = 0,
  });

  final int atMs;

  /// Tombstones physically removed, per table.
  final Map<String, int> purged;

  /// The engine's answer when a sync service is attached: stale peers left
  /// out, the epoch, or why nothing ran. Null for a database not in a group.
  final GcResult? gc;

  /// Bookkeeping rows removed because their row is gone.
  final int clocksRemoved;
  final int queueRemoved;

  /// Notes whose search and backlink entries were out of step with the note
  /// and were rewritten (the derived indexes' safety net; normally 0).
  final int indexesRepaired;

  /// The state after the run.
  final SyncHealth health;

  int get purgedTotal => purged.values.fold(0, (a, b) => a + b);

  Map<String, Object?> toJson() => {
        'at': atMs,
        'purged': purged,
        'purgedTotal': purgedTotal,
        'clocksRemoved': clocksRemoved,
        'queueRemoved': queueRemoved,
        'indexesRepaired': indexesRepaired,
        'skipped': gc?.skippedReason,
        'staleExcluded': gc?.excludedStale ?? const <String>[],
        'epoch': health.gcEpoch,
        'tombstonesLeft': health.tombstoneTotal,
        'outbox': health.outboxRows,
      };
}

/// Runs the daily job. Construct one per app run and call [runIfDue] at
/// start-up and then at least once an hour (it is cheap when nothing is due),
/// or [run] from a "clean up now" button.
///
/// The clock is injected so tests can move months in a moment.
final class SyncMaintenance {
  SyncMaintenance({
    required this.db,
    this.service,
    required this.nowMs,
    this.interval = const Duration(hours: 24),
  });

  final TaskFlowDatabase db;

  /// The sync service of this database, or null when the device is not in a
  /// group (then only the retention window applies, as before sync existed).
  final SyncService? service;
  final int Function() nowMs;
  final Duration interval;

  /// `sync_state` key holding the millis of the last run.
  static const String lastRunKey = 'maintenance.last_run_ms';

  /// `sync_state` key holding the last report as JSON, for diagnostics.
  static const String lastReportKey = 'maintenance.last_report';

  /// Runs now if the last run is older than [interval] (or there was none).
  Future<MaintenanceReport?> runIfDue() async {
    final last = await _state(lastRunKey);
    final at = int.tryParse(last ?? '');
    if (at != null && nowMs() - at < interval.inMilliseconds) return null;
    return run();
  }

  /// Collects garbage, removes orphaned bookkeeping and reports health.
  Future<MaintenanceReport> run() async {
    final collector = TombstoneCollector(db);
    final before = await collector.tombstoneCounts();

    final Map<String, int> purged;
    GcResult? gc;
    final s = service;
    if (s == null) {
      purged = await collector.purge(
        now: DateTime.fromMillisecondsSinceEpoch(nowMs()),
      );
    } else {
      gc = await s.runGc();
      final after = await collector.tombstoneCounts();
      purged = {
        for (final e in before.entries)
          if (e.value - (after[e.key] ?? 0) > 0)
            e.key: e.value - (after[e.key] ?? 0),
      };
    }

    final orphans = await _removeOrphans();
    final repaired = await NoteIndexer(db).repairStale();

    final at = nowMs();
    final report = MaintenanceReport(
      atMs: at,
      purged: purged,
      gc: gc,
      clocksRemoved: orphans.clocks,
      queueRemoved: orphans.queue,
      health: await health(),
      indexesRepaired: repaired,
    );
    await _setState(lastRunKey, '$at');
    await _setState(lastReportKey, jsonEncode(report.toJson()));
    return report;
  }

  /// The numbers for the diagnostics screen. Reads only.
  Future<SyncHealth> health() async {
    Future<int> n(String sql) async =>
        (await db.customSelect(sql).getSingle()).read<int>('n');

    final merged = <String>[
      for (final spec in syncEnabledTables)
        'SELECT COUNT(*) AS n FROM ${spec.name} WHERE deleted_at = 0',
    ];
    var mergedAway = 0;
    for (final q in merged) {
      mergedAway += await n(q);
    }

    final parked = <String, int>{};
    for (final r in await db
        .customSelect(
          'SELECT reason, COUNT(*) AS n FROM sync_parked GROUP BY reason',
        )
        .get()) {
      parked[r.read<String>('reason')] = r.read<int>('n');
    }

    var orphans = 0;
    for (final spec in syncEnabledTables) {
      orphans += await n(
        'SELECT COUNT(*) AS n FROM sync_field_clock c '
        "WHERE c.entity_table = '${spec.name}' AND NOT EXISTS "
        '(SELECT 1 FROM ${spec.name} t WHERE t.id = c.row_id)',
      );
    }

    final s = service;
    final peers = <PeerHealth>[];
    var epoch = 0;
    if (s != null) {
      final plan = await s.engine.gcPlan();
      final stale = {for (final p in plan.stale) p.deviceId};
      for (final m in await s.engine.knownPeers()) {
        peers.add(
          PeerHealth(
            deviceId: m.deviceId,
            label: m.label,
            platform: m.platform,
            schemaVersion: m.schemaVersion,
            lastSeenMs: m.publishedWallMs,
            stale: stale.contains(m.deviceId),
            gcEpoch: m.gcEpoch,
          ),
        );
      }
      epoch = await s.engine.gcEpoch();
    }

    return SyncHealth(
      outboxRows: await s?.store.outboxLength() ?? await _outboxRows(),
      fieldClockRows: await n('SELECT COUNT(*) AS n FROM sync_field_clock'),
      orphanClockRows: orphans,
      tombstones: await TombstoneCollector(db).tombstoneCounts(),
      mergedAway: mergedAway,
      parked: Map.unmodifiable(parked),
      conflicts: await n(
        'SELECT COUNT(*) AS n FROM sync_conflict WHERE resolved = 0',
      ),
      peers: List.unmodifiable(peers),
      gcEpoch: epoch,
    );
  }

  Future<int> _outboxRows() async => (await db
          .customSelect(
            'SELECT COUNT(*) AS n FROM (SELECT 1 FROM sync_outbox '
            'GROUP BY entity_table, row_id)',
          )
          .getSingle())
      .read<int>('n');

  /// Removes field clocks and queue entries whose entity row is gone.
  Future<({int clocks, int queue})> _removeOrphans() async {
    var clocks = 0;
    var queue = 0;
    await db.transaction(() async {
      for (final spec in syncEnabledTables) {
        clocks += await db.customUpdate(
          'DELETE FROM sync_field_clock WHERE entity_table = ? AND NOT EXISTS '
          '(SELECT 1 FROM ${spec.name} t WHERE t.id = sync_field_clock.row_id)',
          variables: [Variable<String>(spec.name)],
          updates: const {},
        );
        queue += await db.customUpdate(
          'DELETE FROM sync_outbox WHERE entity_table = ? AND NOT EXISTS '
          '(SELECT 1 FROM ${spec.name} t WHERE t.id = sync_outbox.row_id)',
          variables: [Variable<String>(spec.name)],
          updates: const {},
        );
      }
    });
    return (clocks: clocks, queue: queue);
  }

  Future<String?> _state(String key) async {
    final rows = await db.customSelect(
      'SELECT value FROM sync_state WHERE key = ?',
      variables: [Variable<String>(key)],
    ).get();
    return rows.isEmpty ? null : rows.single.read<String>('value');
  }

  Future<void> _setState(String key, String value) => db.customStatement(
        'INSERT INTO sync_state (key, value) VALUES (?, ?) '
        'ON CONFLICT (key) DO UPDATE SET value = excluded.value',
        [key, value],
      );
}
