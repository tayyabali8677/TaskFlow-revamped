/// The sync loop: handshake, pull, resolve, push, publish meta; plus garbage
/// collection. Pure Dart over [ReplicaStore] and [Mailbox].
library;

import 'dart:convert';

import '../codec/segment.dart';
import '../codec/segment_codec.dart';
import '../transport/mailbox.dart';
import 'derive.dart';
import 'gc_policy.dart';
import 'handshake.dart';
import 'merger.dart';
import 'peer_meta.dart';
import 'replica_store.dart';
import 'row_state.dart';
import 'schema_descriptor.dart' show DescriptorException;
import 'skew_guard.dart';
import 'unique_resolver.dart';

/// Settings of one device's engine.
final class EngineConfig {
  const EngineConfig({
    required this.deviceId,
    this.label = '',
    this.platform = 'unknown',
    required this.schemaVersion,
    this.protocolVersion = syncProtocolVersion,
    this.skewGuard = const SkewGuard(),
    this.gc = const GcPolicy(),
    this.shims = const {},
    this.resolvers = const [],
  });

  /// Sync id and clock discriminator of this device (16 lowercase hex
  /// characters from `DeviceId.hlcDiscriminator`). The two are one value on
  /// purpose: garbage collection matches a clock to the log it came from.
  final String deviceId;
  final String label;
  final String platform;

  /// Drift `schemaVersion` this build runs.
  final int schemaVersion;
  final int protocolVersion;
  final SkewGuard skewGuard;
  final GcPolicy gc;

  /// Upgrades for older-shape segments, by source `schemaVersion`.
  final Map<int, SchemaShim> shims;

  /// Unique-key resolvers, one per guarded table.
  final List<UniqueResolver> resolvers;
}

enum SyncStatus {
  /// Synced (some peers may have failed, see [SyncResult.errors]).
  ok,

  /// The mailbox could not be reached at all.
  unreachable,

  /// This device runs an older shape or protocol than the group; it did
  /// nothing. [SyncResult.updateRequired] says what to update to.
  blocked,

  /// This device is behind the group's garbage-collection epoch and has not
  /// found a snapshot to catch up from; it pulled but did not push.
  quarantined,
}

/// What one [SyncEngine.sync] did.
final class SyncResult {
  SyncResult._(this.status);

  SyncStatus status;

  /// The shape version to update to, when [status] is blocked by schema.
  int? updateRequiredSchema;
  SyncBlock? block;

  /// Segments applied.
  int pulledSegments = 0;

  /// Rows that changed local data.
  int changedRows = 0;

  /// Segments left in the mailbox for a later version of this app.
  int heldSegments = 0;

  /// Segments dropped for good (wrong key, corrupt, unknown tables).
  int rejectedSegments = 0;

  /// Reads that failed their hash (half-synced files); retried next time.
  int incompleteReads = 0;

  /// Rows held back for a clock too far in the future.
  int parkedSkew = 0;

  /// Rows held back from a device behind the epoch.
  int parkedQuarantine = 0;

  /// The segment this sync published, if any.
  int? pushedSeq;

  /// Whether this sync caught up from a snapshot after a GC epoch.
  bool resynced = false;

  final List<ConflictRecord> conflicts = [];
  final List<MergeAnomaly> anomalies = [];
  final List<String> errors = [];

  @override
  String toString() => 'SyncResult(${status.name} pulled $pulledSegments '
      'changed $changedRows pushed $pushedSeq errors ${errors.length})';
}

/// What one [SyncEngine.runGc] did.
final class GcResult {
  const GcResult({
    required this.purged,
    required this.excludedStale,
    required this.epoch,
    required this.skippedReason,
  });

  /// Tombstones physically removed.
  final int purged;

  /// Peers that did not count because they have been silent too long.
  final List<String> excludedStale;

  /// This device's epoch afterwards.
  final int epoch;

  /// Why nothing ran, or null.
  final String? skippedReason;
}

/// Progress through one peer's log.
final class _PeerLog {
  _PeerLog(this.cursor, this.ack, this.pending);

  factory _PeerLog.decode(String? s) {
    if (s == null) return _PeerLog(0, null, {});
    final j = jsonDecode(s) as Map<String, Object?>;
    final pending = (j['pending']! as Map<String, Object?>).map(
      (k, v) => MapEntry(int.parse(k), v as String?),
    );
    return _PeerLog(j['cursor']! as int, j['ack'] as String?, pending);
  }

  /// Every segment with `seq <= cursor` is applied.
  int cursor;

  /// Newest clock written by the peer itself in the applied prefix. This is
  /// what this device acknowledges; it can only rise.
  String? ack;

  /// Applied segments above a gap (seq to the peer's newest own clock in it).
  final Map<int, String?> pending;

  String encode() => jsonEncode({
        'cursor': cursor,
        'ack': ack,
        'pending': pending.map((k, v) => MapEntry('$k', v)),
      });

  void _raise(String? clock) {
    if (clock != null && (ack == null || clock.compareTo(ack!) > 0)) {
      ack = clock;
    }
  }

  void markApplied(int seq, String? ownClock) {
    if (seq <= cursor) return;
    final held = pending[seq];
    pending[seq] = held == null
        ? ownClock
        : (ownClock == null || held.compareTo(ownClock) > 0 ? held : ownClock);
    while (pending.containsKey(cursor + 1)) {
      cursor++;
      _raise(pending.remove(cursor));
    }
  }

  /// A snapshot holds everything the writer knew up to its seq, so earlier
  /// segments (including ones held for their shape) are no longer needed.
  void markSnapshot(int seq, String? ownClock) {
    if (seq > cursor) {
      cursor = seq;
      pending.removeWhere((s, _) => s <= seq);
      _raise(ownClock);
      while (pending.containsKey(cursor + 1)) {
        cursor++;
        _raise(pending.remove(cursor));
      }
    }
  }
}

final class SyncEngine {
  SyncEngine({
    required this.config,
    required this.store,
    required this.mailbox,
    required int Function() wallMs,
    this.codec = const SegmentCodec(),
  })  : _wallMs = wallMs,
        _resolvers = {for (final r in config.resolvers) r.table: r} {
    if (mailbox.ownDeviceId != config.deviceId) {
      throw ArgumentError.value(
        mailbox.ownDeviceId,
        'mailbox',
        'writes as a different device than ${config.deviceId}',
      );
    }
    if (!isSafeDeviceId(config.deviceId)) {
      throw ArgumentError.value(config.deviceId, 'deviceId', 'is not safe');
    }
  }

  final EngineConfig config;
  final ReplicaStore store;
  final Mailbox mailbox;
  final SegmentCodec codec;
  final int Function() _wallMs;
  final Map<String, UniqueResolver> _resolvers;

  /// Prefix of the store keys that hold how far each peer's log has been read.
  /// A store that is replaced wholesale (a backup restore) clears them so
  /// every log is read again.
  static const String peerLogKeyPrefix = 'sync.peer.';

  static const String _kSeq = 'sync.seq';
  static const String _kEpoch = 'sync.epoch';
  static const String _kForgotten = 'sync.forgotten';
  static const String _kKnown = 'sync.knownPeers';
  static const String _kOwnMax = 'sync.ownMax';
  static const String _kPubSchema = 'sync.pubSchema';
  // Set when a GC epoch bump needs a snapshot that is not yet published.
  static const String _kSnapOwed = 'sync.snapshotOwed';
  static String _kPeer(String id) => '$peerLogKeyPrefix$id';

  Future<int> _epoch() async =>
      int.tryParse(await store.getState(_kEpoch) ?? '') ?? 0;

  Future<Set<String>> _forgotten() async {
    final s = await store.getState(_kForgotten);
    if (s == null) return {};
    return {for (final x in jsonDecode(s) as List<Object?>) x! as String};
  }

  /// Removes [peerId] from the garbage-collection floor for good and stops
  /// reading its log. Used when a device is lost or retired.
  Future<void> forgetPeer(String peerId) async {
    final f = await _forgotten()
      ..add(peerId);
    await store.setState(_kForgotten, jsonEncode(f.toList()..sort()));
  }

  /// The newest meta this device has seen of every peer. Garbage collection
  /// must count a peer that is unreachable right now, so it works from these
  /// and not only from the metas the mailbox shows at this moment.
  Future<Map<String, PeerMeta>> _known() async {
    final s = await store.getState(_kKnown);
    if (s == null) return {};
    return {
      for (final e in (jsonDecode(s) as Map<String, Object?>).entries)
        e.key: PeerMeta.fromJson(e.value),
    };
  }

  Future<void> _remember(List<PeerMeta> metas) async {
    final known = await _known();
    var changed = false;
    for (final m in metas) {
      if (m.deviceId == config.deviceId) continue;
      final held = known[m.deviceId];
      if (held == null || m != held) {
        known[m.deviceId] = m;
        changed = true;
      }
    }
    if (changed) {
      await store.setState(
        _kKnown,
        jsonEncode({for (final e in known.entries) e.key: e.value.toJson()}),
      );
    }
  }

  Future<_PeerLog> _log(String peerId) async =>
      _PeerLog.decode(await store.getState(_kPeer(peerId)));

  Future<void> _saveLog(String peerId, _PeerLog l) =>
      store.setState(_kPeer(peerId), l.encode());

  /// One round: handshake, pull every peer, resolve collisions, publish what
  /// changed here, publish the meta.
  Future<SyncResult> sync() async {
    final List<PeerMeta> metas;
    try {
      metas = await mailbox.listPeers();
    } on MailboxException catch (e) {
      return SyncResult._(SyncStatus.unreachable)..errors.add(e.message);
    }
    await _remember(metas);
    final forgotten = await _forgotten();
    final peers = [
      for (final m in metas)
        if (m.deviceId != config.deviceId && !forgotten.contains(m.deviceId)) m,
    ];
    var epoch = await _epoch();
    final hs = evaluateHandshake(
      ownId: config.deviceId,
      ownSchema: config.schemaVersion,
      ownProtocol: config.protocolVersion,
      ownEpoch: epoch,
      peers: peers,
    );
    if (hs.blocked) {
      return SyncResult._(SyncStatus.blocked)
        ..block = hs.block
        ..updateRequiredSchema = hs.groupSchemaMax;
    }

    final res = SyncResult._(SyncStatus.ok);
    final quarantined = epoch < hs.groupEpoch;
    final rs = quarantined ? SyncStatus.quarantined : SyncStatus.ok;

    for (final p in peers) {
      try {
        await _pull(p, hs, res);
      } on MailboxException catch (e) {
        res.errors.add('${p.deviceId}: ${e.message}');
      }
    }
    await _retrySkewed(res);
    await _retryAwaiting(res);

    var behind = quarantined;
    if (behind) {
      try {
        if (await _resync(peers, hs, res)) {
          epoch = hs.groupEpoch;
          behind = false;
          res.resynced = true;
        }
      } on MailboxException catch (e) {
        res.errors.add('resync: ${e.message}');
      }
    }

    if (!behind) {
      try {
        await _push(res);
      } on MailboxException catch (e) {
        res.errors.add('push: ${e.message}');
      }
    }

    try {
      await _publishMeta(epoch, metas);
    } on MailboxException catch (e) {
      res.errors.add('meta: ${e.message}');
    }
    if (behind) res.status = rs;
    return res;
  }

  /// Applies this device's own published log again. After a backup restore the
  /// restored rows can be older than edits this device made and published
  /// since the backup; peers never send those back (each device forwards only
  /// its own writes), so without this the device would stay behind the group
  /// for good. Merging is idempotent: rows that are already current change
  /// nothing.
  Future<SyncResult> reingestOwnLog() async {
    final res = SyncResult._(SyncStatus.ok);
    try {
      final refs = await mailbox.listSegments(config.deviceId);
      for (final ref in refs) {
        final Segment seg;
        try {
          seg = codec.decode(await mailbox.getSegment(ref), expect: ref);
        } on MailboxException catch (e) {
          res.errors.add('${ref.path}: ${e.message}');
          continue;
        } on SegmentFormatException {
          continue;
        }
        final action = classifySegment(
          seg,
          ownSchema: config.schemaVersion,
          ownProtocol: config.protocolVersion,
          shims: config.shims,
        );
        if (action == SegmentAction.hold) continue;
        final rows = action == SegmentAction.ingestWithShim
            ? config.shims[seg.schemaVersion]!(seg.rows)
            : seg.rows;
        try {
          await _applyRemote(rows, behindEpoch: false, res: res);
          res.pulledSegments++;
        } on DescriptorException catch (e) {
          res.errors.add('${ref.path}: ${e.message}');
        }
      }
    } on MailboxException catch (e) {
      res.status = SyncStatus.unreachable;
      res.errors.add(e.message);
    }
    return res;
  }

  // ---------------------------------------------------------------- pull

  Future<void> _pull(PeerMeta peer, HandshakeResult hs, SyncResult res) async {
    final log = await _log(peer.deviceId);
    final behindEpoch = hs.peersBehindEpoch.contains(peer.deviceId);
    final refs = await mailbox.listSegments(
      peer.deviceId,
      afterSeq: log.cursor,
    );
    final done = <int>{};
    for (final ref in refs) {
      if (log.pending.containsKey(ref.seq) || done.contains(ref.seq)) continue;
      final Segment seg;
      try {
        seg = codec.decode(await mailbox.getSegment(ref), expect: ref);
      } on MailboxException catch (e) {
        res.errors.add('${ref.path}: ${e.message}');
        continue;
      } on SegmentFormatException catch (e) {
        switch (e.reason) {
          case SegmentFailure.hashMismatch:
            res.incompleteReads++;
          case SegmentFailure.unsupportedProtocol:
            res.heldSegments++;
          case SegmentFailure.cipher ||
                SegmentFailure.corrupt ||
                SegmentFailure.tooLarge ||
                SegmentFailure.malformed:
            // Will never read better: skip it for good rather than stall
            // this peer's log (and the acknowledgement) behind it.
            res.rejectedSegments++;
            log.markApplied(ref.seq, null);
            done.add(ref.seq);
        }
        continue;
      }

      final action = classifySegment(
        seg,
        ownSchema: config.schemaVersion,
        ownProtocol: config.protocolVersion,
        shims: config.shims,
      );
      if (action == SegmentAction.hold) {
        res.heldSegments++;
        continue;
      }
      var rows = seg.rows;
      if (action == SegmentAction.ingestWithShim) {
        rows = config.shims[seg.schemaVersion]!(rows);
      }
      try {
        await _applyRemote(rows, behindEpoch: behindEpoch, res: res);
      } on DescriptorException catch (e) {
        res.rejectedSegments++;
        res.errors.add('${ref.path}: ${e.message}');
      }
      final own = _newestOwnClock(rows, peer.deviceId);
      if (seg.kind == SegmentKind.snapshot) {
        log.markSnapshot(ref.seq, own);
      } else {
        log.markApplied(ref.seq, own);
      }
      done.add(ref.seq);
      res.pulledSegments++;
      await _saveLog(peer.deviceId, log);
    }
    await _saveLog(peer.deviceId, log);
  }

  static String? _newestOwnClock(List<RowState> rows, String writer) {
    String? best;
    void see(String h) {
      if (clockDevice(h) == writer &&
          (best == null || h.compareTo(best!) > 0)) {
        best = h;
      }
    }

    for (final r in rows) {
      see(r.deletedAt.hlc);
      for (final f in r.fields.values) {
        see(f.hlc);
      }
    }
    return best;
  }

  Future<void> _applyRemote(
    List<RowState> rows, {
    required bool behindEpoch,
    required SyncResult res,
  }) async {
    final now = _wallMs();
    final split = config.skewGuard.split(rows, now);
    if (split.skewed.isNotEmpty) {
      await store.park([
        for (final r in split.skewed) ParkedRow(r, ParkReason.clockSkew, now),
      ]);
      res.parkedSkew += split.skewed.length;
    }
    await _applyAndResolve(
      split.ok,
      ApplyOptions(parkUnknown: behindEpoch),
      res,
    );
  }

  Future<void> _applyAndResolve(
    List<RowState> rows,
    ApplyOptions options,
    SyncResult res,
  ) async {
    final now = _wallMs();
    // A tombstone for a guarded row that is live here is applied last, after
    // its dependants have been carried over to the survivor: the cascade of
    // the tombstone would kill them first.
    final held = <RowState>[];
    final rest = <RowState>[];
    for (final r in rows) {
      final guarded = _resolvers[r.table] != null && r.isDeleted;
      if (guarded && !options.parkUnknown) {
        final local = await store.read(r.table, r.id);
        if (local != null && !local.isDeleted) {
          held.add(r);
          continue;
        }
      }
      rest.add(r);
    }
    // (held tombstones are sorted out below, once `rest` has been applied)

    var changed = <RowState>[];
    final received = <RowState>[];
    Future<void> apply(List<RowState> batch, ApplyOptions o) async {
      final report = await store.applyBatch(batch, options: o, nowMs: now);
      _collect(report, res);
      changed = report.changed;
      if (!o.capture) received.addAll(report.applied);
    }

    final seen = <RowState>[];
    await apply(rest, options);
    seen.addAll(changed);
    if (held.isNotEmpty) {
      final ready = <RowState>[];
      final waiting = <ParkedRow>[];
      for (final t in held) {
        final merge = t.deletedAt.value == mergedAwayMarker;
        if (merge && !await _resolvers[t.table]!.survivorPresent(t, store)) {
          waiting.add(ParkedRow(t, ParkReason.awaitingSurvivor, now));
        } else {
          ready.add(t);
        }
      }
      if (waiting.isNotEmpty) await store.park(waiting);
      final moves = <RowState>[];
      for (final t in ready) {
        moves.addAll(await _resolvers[t.table]!.rescue(t, store));
      }
      if (moves.isNotEmpty) {
        await apply(moves, const ApplyOptions(capture: true));
        seen.addAll(changed);
      }
      if (ready.isNotEmpty) {
        await apply(ready, options);
        seen.addAll(changed);
      }
    }
    changed = seen;
    for (var round = 0; round < 10 && changed.isNotEmpty; round++) {
      final derived = <RowState>[];
      for (final row in changed) {
        final r = _resolvers[row.table];
        if (r != null) derived.addAll(await r.resolve(row, store));
      }
      if (derived.isEmpty) break;
      await apply(derived, const ApplyOptions(capture: true));
    }
    await _adopt(received, res);
  }

  /// Rows that arrive pointing at a duplicate that was already merged away
  /// here follow the survivor.
  Future<void> _adopt(List<RowState> incoming, SyncResult res) async {
    if (_resolvers.isEmpty) return;
    final moved = <RowState>[];
    for (final row in incoming) {
      for (final r in _resolvers.values) {
        moved.addAll(await r.adopt(row, store));
      }
    }
    if (moved.isEmpty) return;
    final report = await store.applyBatch(
      moved,
      options: const ApplyOptions(capture: true),
      nowMs: _wallMs(),
    );
    _collect(report, res);
  }

  void _collect(ApplyReport report, SyncResult res) {
    res.changedRows += report.changed.length;
    res.conflicts.addAll(report.conflicts);
    res.anomalies.addAll(report.anomalies);
    res.parkedQuarantine +=
        report.parked.where((p) => p.reason == ParkReason.quarantine).length;
  }

  /// Rows parked for a future clock become applicable once local time catches
  /// up (or the wrong clock is fixed).
  Future<void> _retrySkewed(SyncResult res) async {
    final held = await store.readParked(reason: ParkReason.clockSkew);
    if (held.isEmpty) return;
    final now = _wallMs();
    final ready = [
      for (final p in held)
        if (!config.skewGuard.isSkewed(p.row, now)) p,
    ];
    if (ready.isEmpty) return;
    await store.unpark(ready);
    await _applyAndResolve(
      [for (final p in ready) p.row],
      const ApplyOptions(),
      res,
    );
  }

  /// Merge tombstones held for a survivor that has since arrived.
  Future<void> _retryAwaiting(SyncResult res) async {
    final held = await store.readParked(reason: ParkReason.awaitingSurvivor);
    if (held.isEmpty) return;
    final ready = <ParkedRow>[];
    for (final p in held) {
      if (await _resolvers[p.row.table]!.survivorPresent(p.row, store)) {
        ready.add(p);
      }
    }
    if (ready.isEmpty) return;
    await store.unpark(ready);
    await _applyAndResolve(
      [for (final p in ready) p.row],
      const ApplyOptions(),
      res,
    );
  }

  // -------------------------------------------------------------- resync

  /// Catches up a device that is behind the GC epoch from a snapshot of a
  /// device that is not. Local rows that the snapshot lacks, that are not
  /// waiting to be pushed and that the snapshot's author demonstrably had seen
  /// were purged by the group; they are dropped so they cannot come back.
  Future<bool> _resync(
    List<PeerMeta> peers,
    HandshakeResult hs,
    SyncResult res,
  ) async {
    Segment? snapshot;
    for (final p in peers) {
      if (p.gcEpoch != hs.groupEpoch) continue;
      snapshot = await _latestSnapshot(p.deviceId);
      if (snapshot != null) break;
    }
    if (snapshot == null) return false;

    final inSnapshot = {for (final r in snapshot.rows) RowRef(r.table, r.id)};
    // What the snapshot's writer had seen of each device's log, as it was when
    // it wrote the snapshot.
    final newest = snapshot.acked;
    final dirty = {
      for (final r in (await store.readOutbox()).rows) RowRef(r.table, r.id),
    };
    bool groupHadSeen(String clock) {
      final seen = newest[clockDevice(clock)];
      return seen != null && seen.compareTo(clock) >= 0;
    }

    final drop = <RowRef>[];
    final held = <ParkedRow>[];
    for (final r in await store.readAll()) {
      final ref = RowRef(r.table, r.id);
      if (inSnapshot.contains(ref)) continue;
      if (!dirty.contains(ref)) {
        // Synced before and unchanged: the group purged it.
        if (groupHadSeen(r.hlc)) drop.add(ref);
        continue;
      }
      // Changed here since the last push. If any of its clocks is one the
      // group had already seen, the row existed there and was purged, so
      // pushing this edit would bring a deleted row back to life. Keep the
      // data aside (diagnostics show it) instead of pushing it. A row made
      // offline has only clocks newer than anything the group saw.
      final clocks = [r.deletedAt.hlc, for (final f in r.fields.values) f.hlc];
      if (clocks.any(groupHadSeen)) {
        held.add(ParkedRow(r, ParkReason.quarantine, _wallMs()));
        drop.add(ref);
      }
    }
    if (held.isNotEmpty) await store.park(held);
    await store.dropRows(drop);
    await store.setState(_kEpoch, '${hs.groupEpoch}');
    return true;
  }

  Future<Segment?> _latestSnapshot(String peerId) async {
    final refs = await mailbox.listSegments(peerId);
    for (final ref in refs.reversed.take(30)) {
      try {
        final seg = codec.decode(await mailbox.getSegment(ref), expect: ref);
        if (seg.kind == SegmentKind.snapshot &&
            seg.schemaVersion == config.schemaVersion &&
            seg.protocolVersion == config.protocolVersion) {
          return seg;
        }
      } on SegmentFormatException {
        continue;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------- push

  Future<int> _nextSeq() async {
    final saved = int.tryParse(await store.getState(_kSeq) ?? '') ?? 0;
    // The mailbox is the authority on what this device already published: a
    // crash between publishing and saving the number must not reuse it.
    final own = await mailbox.listSegments(config.deviceId);
    final head = own.isEmpty ? 0 : own.last.seq;
    return (saved > head ? saved : head) + 1;
  }

  Future<void> _push(SyncResult res) async {
    final batch = await store.readOutbox();
    final lastShape = await store.getState(_kPubSchema);
    final owed = await store.getState(_kSnapOwed) != null;
    final reshaped =
        owed || (lastShape != null && lastShape != '${config.schemaVersion}');
    if (batch.isEmpty && !reshaped) {
      // Nothing to publish, but the queue may still name rows that no longer
      // exist (garbage collected, dropped, replaced by a restore). Trim it.
      await store.clearOutbox(batch);
      return;
    }
    final seq = await _nextSeq();
    final snapshot = reshaped;
    final rows = snapshot ? await store.readAll() : batch.rows;
    await _noteOwn(rows);
    final enc = codec.encode(
      Segment(
        protocolVersion: config.protocolVersion,
        schemaVersion: config.schemaVersion,
        deviceId: config.deviceId,
        seq: seq,
        kind: snapshot ? SegmentKind.snapshot : SegmentKind.delta,
        createdWallMs: _wallMs(),
        rows: rows,
        acked: snapshot ? await _ackMap() : const {},
      ),
    );
    await mailbox.putOwnSegment(enc.ref, enc.bytes);
    // Order matters for crashes: published, then remembered, then dequeued. A
    // crash before the last step republishes the same rows under a new seq,
    // which merges to the same state.
    await store.setState(_kSeq, '$seq');
    await store.setState(_kPubSchema, '${config.schemaVersion}');
    await store.clearOutbox(batch);
    if (owed) await store.setState(_kSnapOwed, null);
    res.pushedSeq = seq;
  }

  /// Publishes a full copy of this device's rows. Peers that apply it can skip
  /// everything this device published before.
  Future<int> publishSnapshot() async {
    final batch = await store.readOutbox();
    final seq = await _nextSeq();
    final rows = await store.readAll();
    await _noteOwn(rows);
    final enc = codec.encode(
      Segment(
        protocolVersion: config.protocolVersion,
        schemaVersion: config.schemaVersion,
        deviceId: config.deviceId,
        seq: seq,
        kind: SegmentKind.snapshot,
        createdWallMs: _wallMs(),
        rows: rows,
        acked: await _ackMap(),
      ),
    );
    await mailbox.putOwnSegment(enc.ref, enc.bytes);
    await store.setState(_kSeq, '$seq');
    await store.setState(_kPubSchema, '${config.schemaVersion}');
    await store.clearOutbox(batch);
    return seq;
  }

  /// Remembers the newest clock this device has authored that it has
  /// published. Rows can later be purged; this does not go back.
  Future<void> _noteOwn(List<RowState> rows) async {
    final newest = _newestOwnClock(rows, config.deviceId);
    if (newest == null) return;
    final held = await store.getState(_kOwnMax);
    if (held == null || newest.compareTo(held) > 0) {
      await store.setState(_kOwnMax, newest);
    }
  }

  /// For every device (this one included), the newest clock of its own that
  /// this device holds. Goes into snapshots.
  Future<Map<String, String>> _ackMap() async {
    final out = <String, String>{};
    for (final id in (await _known()).keys) {
      final ack = (await _log(id)).ack;
      if (ack != null) out[id] = ack;
    }
    final own = await store.getState(_kOwnMax);
    if (own != null) out[config.deviceId] = own;
    return out;
  }

  Future<void> _publishMeta(int epoch, List<PeerMeta> peers) async {
    final acked = <String, String>{};
    for (final p in peers) {
      if (p.deviceId == config.deviceId) continue;
      final ack = (await _log(p.deviceId)).ack;
      if (ack != null) acked[p.deviceId] = ack;
    }
    final own = await mailbox.listSegments(config.deviceId);
    await mailbox.putOwnMeta(
      PeerMeta(
        deviceId: config.deviceId,
        label: config.label,
        platform: config.platform,
        schemaVersion: config.schemaVersion,
        protocolVersion: config.protocolVersion,
        gcEpoch: epoch,
        headSeq: own.isEmpty ? 0 : own.last.seq,
        acked: acked,
        stateDigest: await store.digest(),
        publishedWallMs: _wallMs(),
      ),
    );
  }

  // ------------------------------------------------------------------ gc

  /// The garbage-collection plan from the newest meta this device has seen of
  /// every peer: who counts, who is stale, and the rule a tombstone must
  /// satisfy. Reads no mailbox, so it works offline. Forgotten devices are
  /// left out.
  Future<GcPlan> gcPlan() async => planGc(
        ownId: config.deviceId,
        peers: (await _known()).values,
        forgotten: await _forgotten(),
        nowMs: _wallMs(),
        policy: config.gc,
      );

  /// The newest meta this device has seen of every peer it has not forgotten.
  Future<List<PeerMeta>> knownPeers() async {
    final forgotten = await _forgotten();
    return [
      for (final m in (await _known()).values)
        if (!forgotten.contains(m.deviceId)) m,
    ];
  }

  /// This device's garbage-collection epoch.
  Future<int> gcEpoch() => _epoch();

  /// Purges tombstones that are old enough and acknowledged by every active
  /// peer. When a stale peer was left out, the group epoch advances and a
  /// snapshot is published, so that peer cannot resurrect what was purged.
  Future<GcResult> runGc() async {
    final epoch = await _epoch();
    final List<PeerMeta> metas;
    try {
      metas = await mailbox.listPeers();
    } on MailboxException catch (e) {
      return GcResult(
        purged: 0,
        excludedStale: const [],
        epoch: epoch,
        skippedReason: 'unreachable: ${e.message}',
      );
    }
    // A forgotten device takes no part in any decision (sync() leaves it out
    // too): its old schema or epoch must not stop collection for good.
    final forgotten = await _forgotten();
    final hs = evaluateHandshake(
      ownId: config.deviceId,
      ownSchema: config.schemaVersion,
      ownProtocol: config.protocolVersion,
      ownEpoch: epoch,
      peers: [
        for (final m in metas)
          if (!forgotten.contains(m.deviceId)) m,
      ],
    );
    if (hs.blocked || epoch < hs.groupEpoch) {
      return GcResult(
        purged: 0,
        excludedStale: const [],
        epoch: epoch,
        skippedReason: hs.blocked ? 'blocked' : 'behind the gc epoch',
      );
    }
    await _remember(metas);
    final known = await _known();
    final plan = planGc(
      ownId: config.deviceId,
      peers: known.values,
      forgotten: await _forgotten(),
      nowMs: _wallMs(),
      policy: config.gc,
    );
    final purged = await store.purgeTombstones(plan.canPurge);
    var newEpoch = epoch;
    if (purged > 0 && plan.hasStalePeers) {
      newEpoch = hs.groupEpoch + 1;
      await store.setState(_kEpoch, '$newEpoch');
      // A snapshot that fails to publish here is retried by the next push;
      // without it every device behind the epoch stays quarantined.
      await store.setState(_kSnapOwed, '$newEpoch');
      try {
        await publishSnapshot();
        await store.setState(_kSnapOwed, null);
        await _publishMeta(newEpoch, metas);
      } on MailboxException {
        // The epoch is saved; the next sync publishes the meta.
      }
    }
    return GcResult(
      purged: purged,
      excludedStale: [for (final p in plan.stale) p.deviceId],
      epoch: newEpoch,
      skippedReason: null,
    );
  }
}
