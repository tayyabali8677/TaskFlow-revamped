/// Plugs the real [SyncEngine] into the simulator.
library;

import '../core/engine.dart';
import '../core/gc_policy.dart';
import '../core/handshake.dart';
import '../core/unique_resolver.dart';
import 'sim_device.dart';
import 'sim_schema.dart';

/// The resolvers the toy schema needs: one live tag per name, with the loser's
/// memberships carried over to the winner.
List<UniqueResolver> simResolvers() => [
      KeyedWinnerResolver(
        table: 'tags',
        keyColumns: const ['name'],
        dependents: Dependents(
          table: 'task_tags',
          parentColumn: 'tag_id',
          otherColumn: 'task_id',
          idFor: (task, tag) => membershipId(task! as String, tag),
        ),
      ),
    ];

/// A device driven by the real engine. The engine is rebuilt when the
/// device's shape version changes, as an app restart after an update would.
final class EngineDriver implements SimSyncDriver {
  EngineDriver(
    this.device, {
    this.shims = const {},
    this.gc = const GcPolicy(),
    this.resolvers,
  });

  /// A factory for `SimConfig.driver`.
  static SimDriverFactory factory({
    Map<int, SchemaShim> shims = const {},
    GcPolicy gc = const GcPolicy(),
    List<UniqueResolver> Function()? resolvers,
  }) =>
      (d) => EngineDriver(d, shims: shims, gc: gc, resolvers: resolvers);

  final SimNode device;
  final Map<int, SchemaShim> shims;
  final GcPolicy gc;

  /// The resolvers for the schema under test; the toy schema's by default.
  final List<UniqueResolver> Function()? resolvers;
  SyncEngine? _engine;
  int _shape = -1;

  /// The engine, rebuilt after a shape change.
  SyncEngine get engine {
    if (_engine == null || _shape != device.schemaVersion) {
      _shape = device.schemaVersion;
      _engine = SyncEngine(
        config: EngineConfig(
          deviceId: device.id,
          label: device.id,
          platform: 'sim',
          schemaVersion: device.schemaVersion,
          shims: shims,
          gc: gc,
          resolvers: resolvers?.call() ?? simResolvers(),
        ),
        store: device.store,
        mailbox: device.mailbox,
        wallMs: device.wall.now,
      );
    }
    return _engine!;
  }

  /// The last result, for tests that assert on it.
  SyncResult? last;

  @override
  Future<void> sync() async {
    last = await engine.sync();
  }
}
