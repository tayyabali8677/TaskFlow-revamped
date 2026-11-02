/// The running sync of this install, as the screen and the scheduler see it:
/// run a round, report health, list what needs attention, export a comparison
/// fingerprint. Feature code never sees a row state, an engine or a store.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/proof.dart';
import 'package:tf_sync/tf_sync.dart';

import 'sync_settings.dart';
import 'sync_transport.dart';

/// How a round ended, in the terms the screen uses.
enum SyncRunStatus {
  /// Everything reachable was read and published.
  upToDate,

  /// Done, but at least one device did not answer.
  partial,

  /// Nobody could be reached (folder missing, no network, other devices off).
  unreachable,

  /// This device runs an older build than the group.
  updateRequired,

  /// This device was away longer than the group keeps deletions and must
  /// catch up from a snapshot first.
  catchingUp,

  /// Something unexpected broke; details were not shown to the user.
  failed,
}

/// The outcome of one round.
final class SyncRunSummary {
  const SyncRunSummary({
    required this.status,
    required this.atMs,
    this.pulledSegments = 0,
    this.changedRows = 0,
    this.heldSegments = 0,
    this.rejectedSegments = 0,
    this.incompleteReads = 0,
    this.parkedSkew = 0,
    this.unreachableDevices = const [],
  });

  final SyncRunStatus status;
  final int atMs;
  final int pulledSegments;
  final int changedRows;

  /// Left in place for a newer or older build to read.
  final int heldSegments;

  /// Could not be opened at all (wrong code, damaged, unknown data).
  final int rejectedSegments;

  /// Cut off mid-copy by the sync tool; tried again next time.
  final int incompleteReads;

  /// Rows held back because a device's clock is far ahead.
  final int parkedSkew;

  /// Addresses that did not answer (network only).
  final List<String> unreachableDevices;

  bool get ok =>
      status == SyncRunStatus.upToDate || status == SyncRunStatus.partial;
}

/// A value that lost a concurrent edit; kept so it can be copied back.
final class ConflictItem {
  const ConflictItem({
    required this.table,
    required this.column,
    required this.rowLabel,
    required this.lostText,
  });

  final String table;
  final String column;

  /// The title or name of the record, when it still exists here.
  final String? rowLabel;

  /// The replaced value as text.
  final String lostText;
}

/// A change from another device that could not be applied (yet).
final class ParkedItem {
  const ParkedItem({
    required this.table,
    required this.reason,
    required this.rowLabel,
    required this.parkedAtMs,
  });

  final String table;
  final ParkReason reason;
  final String? rowLabel;
  final int parkedAtMs;
}

/// What needs a look.
final class SyncDiagnostics {
  const SyncDiagnostics({required this.conflicts, required this.parked});

  static const SyncDiagnostics empty =
      SyncDiagnostics(conflicts: [], parked: []);

  final List<ConflictItem> conflicts;
  final List<ParkedItem> parked;

  int get clockProblems =>
      parked.where((p) => p.reason == ParkReason.clockSkew).length;
}

/// The running sync. The real implementation is [ServiceSyncRuntime]; widget
/// tests substitute a fake.
abstract interface class SyncRuntime {
  String get deviceId;
  SyncTransportKind get kind;
  List<NearbyDevice> get nearby;
  List<String> get addresses;

  /// One round: bring news in, merge, publish, hand over.
  Future<SyncRunSummary> run();

  /// The daily clean-up and digest check, when due. Null when not due.
  Future<DigestCheck?> maintainIfDue();

  Future<SyncHealth> health();
  Future<SyncDiagnostics> diagnostics();

  /// Fingerprint of the visible data for the real-device comparison.
  Future<DigestReport> exportDigest();

  /// Stops waiting for [peerId] before deleting old deletions.
  Future<void> forgetPeer(String peerId);

  Future<void> close();
}

/// [SyncRuntime] over the real service, maintenance job and transport.
final class ServiceSyncRuntime implements SyncRuntime {
  ServiceSyncRuntime({
    required this.service,
    required this.transport,
    required this.maintenance,
    required this.kind,
    required this.nowMs,
    required this.label,
    required this.platform,
    required SyncSettingsStore settings,
  }) : _settings = settings;

  final SyncService service;
  final SyncTransport transport;
  final SyncMaintenance maintenance;
  final String label;
  final String platform;
  final int Function() nowMs;
  final SyncSettingsStore _settings;

  @override
  final SyncTransportKind kind;

  @override
  String get deviceId => service.deviceId;

  @override
  List<NearbyDevice> get nearby => transport.nearby;

  @override
  List<String> get addresses => transport.addresses;

  @override
  Future<SyncRunSummary> run() async {
    try {
      await transport.beforeSync();
      final r = await service.sync();
      await transport.afterSync();
      return _summary(r);
    } on MailboxException {
      return SyncRunSummary(status: SyncRunStatus.unreachable, atMs: nowMs());
    } on Object {
      return SyncRunSummary(status: SyncRunStatus.failed, atMs: nowMs());
    }
  }

  SyncRunSummary _summary(SyncResult r) {
    final unreachable = transport.unreachable;
    final status = switch (r.status) {
      SyncStatus.ok => r.errors.isNotEmpty || unreachable.isNotEmpty
          ? SyncRunStatus.partial
          : SyncRunStatus.upToDate,
      SyncStatus.unreachable => SyncRunStatus.unreachable,
      SyncStatus.blocked => SyncRunStatus.updateRequired,
      SyncStatus.quarantined => SyncRunStatus.catchingUp,
    };
    return SyncRunSummary(
      status: status,
      atMs: nowMs(),
      pulledSegments: r.pulledSegments,
      changedRows: r.changedRows,
      heldSegments: r.heldSegments,
      rejectedSegments: r.rejectedSegments,
      incompleteReads: r.incompleteReads,
      parkedSkew: r.parkedSkew,
      unreachableDevices: unreachable,
    );
  }

  @override
  Future<DigestCheck?> maintainIfDue() async {
    final report = await maintenance.runIfDue();
    if (report == null) return null;
    final own = await service.store.digest();
    var matched = 0;
    var differing = 0;
    for (final m in await service.engine.knownPeers()) {
      if (m.deviceId == deviceId || m.stateDigest == null) continue;
      if (m.stateDigest == own) {
        matched++;
      } else {
        differing++;
      }
    }
    final check =
        DigestCheck(atMs: nowMs(), matched: matched, differing: differing);
    await _settings.appendDigestCheck(check);
    return check;
  }

  @override
  Future<SyncHealth> health() => maintenance.health();

  Future<String?> _labelOf(String table, String id) async {
    final row = await service.store.read(table, id);
    if (row == null) return null;
    for (final f in const ['title', 'name']) {
      final v = row.fields[f]?.value;
      if (v is String && v.isNotEmpty) return v;
    }
    return null;
  }

  @override
  Future<SyncDiagnostics> diagnostics() async {
    final conflicts = <ConflictItem>[];
    final all = await service.store.readConflicts();
    // Newest first, and not an unbounded list.
    for (final c in all.reversed.take(50)) {
      final v = c.lostValue;
      conflicts.add(
        ConflictItem(
          table: c.table,
          column: c.column,
          rowLabel: await _labelOf(c.table, c.rowId),
          lostText: v == null ? '' : '$v',
        ),
      );
    }
    final parked = <ParkedItem>[];
    for (final p in await service.store.readParked()) {
      parked.add(
        ParkedItem(
          table: p.row.table,
          reason: p.reason,
          rowLabel: await _labelOf(p.row.table, p.row.id) ??
              _fieldText(p.row, const ['title', 'name']),
          parkedAtMs: p.parkedAtMs,
        ),
      );
    }
    return SyncDiagnostics(conflicts: conflicts, parked: parked);
  }

  String? _fieldText(RowState row, List<String> names) {
    for (final f in names) {
      final v = row.fields[f]?.value;
      if (v is String && v.isNotEmpty) return v;
    }
    return null;
  }

  @override
  Future<DigestReport> exportDigest() async {
    final rows = await service.store.readAll();
    final live = <String, int>{};
    for (final r in rows) {
      if (!r.isDeleted) live[r.table] = (live[r.table] ?? 0) + 1;
    }
    return DigestReport(
      deviceId: deviceId,
      label: label,
      platform: platform,
      digest: await service.store.digest(),
      liveRows: live,
      exportedAtMs: nowMs(),
    );
  }

  @override
  Future<void> forgetPeer(String peerId) => service.forgetPeer(peerId);

  @override
  Future<void> close() => transport.close();
}
