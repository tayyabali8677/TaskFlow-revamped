/// Runs scenarios against the invariants, reports and shrinks failures, and
/// reads the `SIM_SEED` / `SIM_RUNS` knobs.
library;

import 'dart:io' show Platform;

import 'invariants.dart';
import 'op_generator.dart';
import 'sim_ops.dart';
import 'sim_world.dart';

/// How a scenario ended.
final class SimOutcome {
  const SimOutcome(this.violations, this.world, this.settledRounds);
  final List<String> violations;
  final SimWorld world;

  /// Rounds the final settle took, -1 when it never settled.
  final int settledRounds;

  bool get ok => violations.isEmpty;
}

/// Hook for checks beyond [checkAllInvariants], run on the settled world.
typedef ExtraChecks = Future<List<String>> Function(SimWorld world);

/// Runs [ops] on a fresh world, settles, and checks everything.
Future<SimOutcome> runScenario(
  List<SimOp> ops,
  SimConfig config, {
  required int seed,
  ExtraChecks? extra,
  bool reference = true,
  bool order = true,
  bool close = false,
}) async {
  final world = SimWorld(config, seed: seed);
  try {
    await world.run(ops);
    final rounds = await world.settle();
    final v = <String>[];
    if (rounds < 0) v.add('never settled: devices kept finding work to do');
    v.addAll(
      await checkAllInvariants(world, reference: reference, order: order),
    );
    if (extra != null) v.addAll(await extra(world));
    return SimOutcome(v, world, rounds);
  } finally {
    // Only for worlds whose nodes hold resources (a database); the caller
    // must be done with the world by then.
    if (close) await world.stop();
  }
}

/// A failing seed with its minimal script.
final class SimFailure {
  const SimFailure(this.seed, this.original, this.minimal, this.violations);
  final int seed;
  final List<SimOp> original;
  final List<SimOp> minimal;
  final List<String> violations;

  String report() => 'simulation failed, seed $seed '
      '(replay with SIM_SEED=$seed)\n'
      'violations:\n  ${violations.take(8).join('\n  ')}\n'
      'minimal script (${minimal.length} of ${original.length} ops):\n'
      '${scenarioToDart(minimal)}';
}

/// Generates the scenario for [seed], runs it, and shrinks it if it fails.
/// Returns null when every invariant held.
Future<SimFailure?> checkSeed(
  int seed,
  SimConfig config, {
  int length = 80,
  bool faults = true,
  ExtraChecks? extra,
  bool reference = true,
  bool order = true,
}) async {
  final ops = generateScenario(
    seed,
    devices: config.deviceCount,
    length: length,
    faults: faults,
  );
  final first = await runScenario(
    ops,
    config,
    seed: seed,
    extra: extra,
    reference: reference,
    order: order,
    close: true,
  );
  if (first.ok) return null;
  final minimal = await shrinkScenario(
    ops,
    (c) async => !(await runScenario(
      c,
      config,
      seed: seed,
      extra: extra,
      reference: reference,
      order: order,
      close: true,
    ))
        .ok,
  );
  final last = await runScenario(
    minimal,
    config,
    seed: seed,
    extra: extra,
    reference: reference,
    order: order,
    close: true,
  );
  return SimFailure(seed, ops, minimal, last.violations);
}

/// Seeds to run: `SIM_SEED=n` replays one, otherwise `SIM_RUNS` (default
/// [fallback]) seeds starting at [start].
List<int> simSeeds({int fallback = 100, int start = 1}) {
  final env = Platform.environment;
  final one = int.tryParse(env['SIM_SEED'] ?? '');
  if (one != null) return [one];
  final runs = int.tryParse(env['SIM_RUNS'] ?? '') ?? fallback;
  return [for (var i = 0; i < runs; i++) start + i];
}
