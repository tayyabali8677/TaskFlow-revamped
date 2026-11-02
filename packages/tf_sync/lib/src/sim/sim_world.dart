/// The simulated group: devices, network, time, and the script runner.
library;

import 'dart:math';

import '../core/in_memory_replica_store.dart';
import '../core/schema_descriptor.dart';
import '../transport/in_memory_mailbox.dart';
import '../transport/mailbox.dart';
import 'direct_sync_driver.dart';
import 'sim_clock.dart';
import 'sim_device.dart';
import 'sim_network.dart';
import 'sim_ops.dart';
import 'sim_schema.dart';

/// How to build a world.
final class SimConfig {
  const SimConfig({
    this.deviceCount = 3,
    this.driver = DirectSyncDriver.new,
    this.merge,
    this.schemaVersion = 1,
    this.maxClockOffsetMs = 10000,
    this.maxDriftPpm = 1000,
    this.resolvesDuplicates = false,
    this.deviceIds,
    this.nodeFactory,
    this.schema,
  });

  /// The schema the oracles reason with; the toy schema when null.
  final SyncSchemaDescriptor? schema;

  /// Ids of the devices (sync id and clock discriminator, 16 lowercase hex
  /// characters), one per device; [deviceIdFor] when null.
  final List<String>? deviceIds;

  /// Builds the devices; the in-memory [SimDevice] when null.
  final SimNodeFactory? nodeFactory;

  final int deviceCount;

  /// The syncer under test.
  final SimDriverFactory driver;

  /// Replaces the merge in every store (only to prove the oracles bite).
  final MergeFn? merge;

  /// Starting shape version of every device.
  final int schemaVersion;

  /// Largest absolute starting error of a device's wall clock.
  final int maxClockOffsetMs;

  /// Largest absolute drift of a device's wall clock.
  final int maxDriftPpm;

  /// Whether the syncer under test resolves duplicate tag names (the engine
  /// does, the direct driver does not), which the tag checks then demand.
  final bool resolvesDuplicates;
}

/// Everything a [SimNode] is built from.
final class SimNodeSpec {
  const SimNodeSpec({
    required this.index,
    required this.id,
    required this.schema,
    required this.wall,
    required this.mailbox,
    required this.schemaVersion,
    required this.driver,
    required this.merge,
    required this.onWrite,
    required this.time,
  });

  final int index;
  final String id;
  final SyncSchemaDescriptor schema;
  final SimClock wall;
  final Mailbox mailbox;
  final int schemaVersion;
  final SimDriverFactory driver;
  final MergeFn? merge;
  final void Function(WriteRecord) onWrite;
  final SimTime time;
}

typedef SimNodeFactory = SimNode Function(SimNodeSpec spec);

final class SimWorld {
  SimWorld(this.config, {required this.seed})
      : time = SimTime(),
        schema = config.schema ?? buildSimSchema() {
    final rng = Random(seed);
    network = SimNetwork(time, Random(seed ^ 0x5eed));
    hub = InMemoryMailboxHub(nowMs: () => time.nowMs);
    for (var i = 0; i < config.deviceCount; i++) {
      final id = config.deviceIds?[i] ?? deviceIdFor(i);
      final clock = SimClock(
        time,
        offsetMs: config.maxClockOffsetMs == 0
            ? 0
            : rng.nextInt(2 * config.maxClockOffsetMs + 1) -
                config.maxClockOffsetMs,
        driftPpm: config.maxDriftPpm == 0
            ? 0
            : rng.nextInt(2 * config.maxDriftPpm + 1) - config.maxDriftPpm,
      );
      final Mailbox mailbox = SimMailbox(hub, hub.mailbox(id), network);
      final spec = SimNodeSpec(
        index: i,
        id: id,
        schema: schema,
        wall: clock,
        mailbox: mailbox,
        schemaVersion: config.schemaVersion,
        driver: config.driver,
        merge: config.merge,
        onWrite: writes.add,
        time: time,
      );
      devices.add(
        config.nodeFactory?.call(spec) ??
            SimDevice(
              index: i,
              id: id,
              schema: schema,
              wall: clock,
              mailbox: mailbox,
              schemaVersion: config.schemaVersion,
              driver: config.driver,
              merge: config.merge,
              onWrite: writes.add,
            ),
      );
    }
  }

  /// Device [i]'s id: sixteen copies of one hex digit, so it is both a valid
  /// sync id and a valid clock discriminator.
  static String deviceIdFor(int i) => 'abcdef012345'[i] * 16;

  final SimConfig config;
  final int seed;
  final SimTime time;
  final SyncSchemaDescriptor schema;
  late final SimNetwork network;
  late final InMemoryMailboxHub hub;
  final List<SimNode> devices = [];

  /// Device [i] as the in-memory device (tests of the toy world).
  SimDevice device(int i) => devices[i] as SimDevice;

  /// Every acknowledged local write, in the order made.
  final List<WriteRecord> writes = [];

  /// Ops that actually changed data, and ops skipped.
  int applied = 0;
  int skipped = 0;

  /// Each change of a device's shape version, with the number of hub events
  /// that had happened by then (so a check can tell what shape a device ran
  /// when it published).
  final List<({int atEvent, String device, int version})> schemaLog = [];

  /// Raises or lowers a device's shape version, as an app update would.
  void setSchemaVersion(int device, int version) {
    devices[device].schemaVersion = version;
    schemaLog.add(
      (
        atEvent: hub.events.length,
        device: devices[device].id,
        version: version
      ),
    );
  }

  /// The shape [device] ran when hub event number [event] happened.
  int schemaAt(String device, int event) {
    var v = config.schemaVersion;
    for (final e in schemaLog) {
      if (e.device == device && e.atEvent <= event) v = e.version;
    }
    return v;
  }

  bool _started = false;

  /// Opens every node. Idempotent; [run] and [settle] call it.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    for (final d in devices) {
      await d.open();
    }
  }

  /// Closes every node. The world cannot be used afterwards.
  Future<void> stop() async {
    for (final d in devices) {
      await d.close();
    }
  }

  /// Runs one op.
  Future<void> step(SimOp op) async {
    switch (op) {
      case SyncOp():
        await devices[op.device].sync();
      case AdvanceOp():
        time.advance(op.ms);
      case OfflineOp():
        final id = devices[op.device].id;
        if (op.offline) {
          network.offline.add(id);
        } else {
          network.offline.remove(id);
        }
      case PartitionOp():
        network.cut(devices[op.a].id, devices[op.b].id, cut: op.cut);
      case ClockJumpOp():
        devices[op.device].wall.jump(op.deltaMs);
      case ClockFreezeOp():
        final c = devices[op.device].wall;
        if (op.frozen) {
          c.freeze();
        } else {
          c.unfreeze();
        }
      case CreateOp():
        _count(await devices[op.device].exec(op));
      case EditOp():
        _count(await devices[op.device].exec(op));
      case DeleteOp():
        _count(await devices[op.device].exec(op));
      case ReviveOp():
        _count(await devices[op.device].exec(op));
      case MemberAddOp():
        _count(await devices[op.device].exec(op));
      case MemberRemoveOp():
        _count(await devices[op.device].exec(op));
      case LedgerAppendOp():
        _count(await devices[op.device].exec(op));
      case ExtOp():
        _count(await devices[op.device].exec(op));
    }
  }

  void _count(bool done) {
    if (done) {
      applied++;
    } else {
      skipped++;
    }
  }

  Future<void> run(Iterable<SimOp> ops) async {
    await start();
    for (final op in ops) {
      await step(op);
    }
  }

  /// Removes every fault and syncs round after round until no device has
  /// anything left to publish and all show the same data, twice running. Returns the number
  /// of rounds it took, or -1 if it never settled within [maxRounds].
  Future<int> settle({int maxRounds = 40}) async {
    await start();
    network.heal();
    // A device whose clock is days off parks everything newer than a day
    // (the skew guard), so convergence needs the clocks fixed, which is what
    // the guard's diagnostics tell the user to do.
    for (final d in devices) {
      d.wall.setRight();
    }
    var quiet = 0;
    for (var round = 1; round <= maxRounds; round++) {
      time.advance(120000);
      for (final d in devices) {
        await d.sync();
      }
      // Two quiet rounds in a row: the first can hide a device that has not
      // yet read what another published in the same round.
      quiet = await _quiet() ? quiet + 1 : 0;
      if (quiet == 2) return round;
    }
    return -1;
  }

  Future<bool> _quiet() async {
    String? first;
    for (final d in devices) {
      if (await d.pendingLocal() != 0) return false;
      if ((await d.store.readParked()).isNotEmpty) return false;
      final dg = await d.store.digest();
      first ??= dg;
      if (dg != first) return false;
    }
    return true;
  }
}
