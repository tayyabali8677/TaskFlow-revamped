/// The facade the app talks to: one object that owns the sync engine for this
/// database. Feature code never sees a `RowState`, a store or an engine.
library;

import 'package:tf_sync/tf_sync.dart';

import '../database.dart';
import '../repository/sync_context.dart';
import 'drift_replica_store.dart';
import 'sync_capture.dart';
import 'sync_resolvers.dart';
import 'sync_schema_adapter.dart';

/// Sync for one database: the Drift store, the engine and the transport.
///
/// * [sync] is single-flight: a call while another is running returns the
///   running one, so a timer, a resume and a button press cannot interleave.
/// * After a backup restore the first [sync] reads this device's own log
///   again and every peer's log from the start, then forgets the restore
///   marker. See `BackupService` and DECISIONS ("Backup restore and field
///   clocks").
final class SyncService {
  SyncService._({
    required this.db,
    required this.context,
    required this.store,
    required this.engine,
    required this.mailbox,
  });

  /// Builds the store and engine for [db]. [schemaVersion] defaults to the
  /// database's; only tests that model a build lagging behind pass another.
  ///
  /// [mailbox] must write as this device: its `ownDeviceId` is the clock
  /// discriminator of [context.deviceId] (16 lowercase hex characters), the
  /// one value the engine uses both as sync id and as clock tail.
  ///
  /// [codec] seals segments; pass `SegmentCodec(cipher: AesGcmCipher...)` for
  /// every real transport (P2 design D3). The default writes plain segments
  /// and is for tests.
  static Future<SyncService> create({
    required TaskFlowDatabase db,
    required SyncContext context,
    required Mailbox mailbox,
    required int Function() wallMs,
    String label = '',
    String platform = 'unknown',
    GcPolicy gc = const GcPolicy(),
    SkewGuard skewGuard = const SkewGuard(),
    Map<int, SchemaShim> shims = const {},
    int? schemaVersion,
    SegmentCodec codec = const SegmentCodec(),
  }) async {
    final adapter = await SyncSchemaAdapter.build(db);
    final resolvers = taskDomainResolvers();
    final store = DriftReplicaStore(
      db: db,
      adapter: adapter,
      sync: context,
      resolvers: resolvers,
    );
    final engine = SyncEngine(
      config: EngineConfig(
        deviceId: context.deviceId.hlcDiscriminator,
        label: label,
        platform: platform,
        schemaVersion: schemaVersion ?? db.schemaVersion,
        gc: gc,
        skewGuard: skewGuard,
        shims: shims,
        resolvers: resolvers,
      ),
      store: store,
      mailbox: mailbox,
      wallMs: wallMs,
      codec: codec,
    );
    return SyncService._(
      db: db,
      context: context,
      store: store,
      engine: engine,
      mailbox: mailbox,
    );
  }

  final TaskFlowDatabase db;
  final SyncContext context;
  final DriftReplicaStore store;
  final SyncEngine engine;
  final Mailbox mailbox;

  Future<SyncResult>? _running;

  /// The result of the last finished [sync], or null before the first.
  SyncResult? lastResult;

  /// This device's id in the sync group.
  String get deviceId => engine.config.deviceId;

  /// Runs one sync round (handshake, pull, resolve, push, publish meta).
  Future<SyncResult> sync() =>
      _running ??= _sync().whenComplete(() => _running = null);

  Future<SyncResult> _sync() async {
    final restoring = await store.getState(restoreReconcileKey) != null;
    // The marker stays until the own log was read completely: a segment that
    // could not be read this time (a half synced folder) still holds edits
    // the restore discarded.
    final reread = restoring ? await engine.reingestOwnLog() : null;
    final res = await engine.sync();
    if (restoring &&
        reread!.status == SyncStatus.ok &&
        reread.errors.isEmpty &&
        res.status == SyncStatus.ok &&
        res.errors.isEmpty) {
      await store.setState(restoreReconcileKey, null);
    }
    return lastResult = res;
  }

  /// Purges old tombstones every active peer has acknowledged (see
  /// `SyncEngine.runGc`).
  Future<GcResult> runGc() => engine.runGc();

  /// Takes [peerId] out of garbage collection and stops reading its log.
  Future<void> forgetPeer(String peerId) => engine.forgetPeer(peerId);
}
