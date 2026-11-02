/// Test support for tf_sync consumers: the deterministic simulation harness.
///
/// N simulated devices with skewed clocks, a faulty in-memory network, seeded
/// scenarios, a reference model as oracle, reusable invariants and a shrinker
/// that prints a failing script as Dart. Set `SIM_SEED=n` to replay one seed
/// and `SIM_RUNS=n` to scale a suite.
library;

export 'tf_sync.dart';
export 'src/core/in_memory_replica_store.dart';
export 'src/sim/direct_sync_driver.dart';
export 'src/sim/engine_driver.dart';
export 'src/sim/invariants.dart';
export 'src/sim/op_generator.dart';
export 'src/sim/reference_model.dart';
export 'src/sim/replica_store_contract.dart';
export 'src/sim/sim_clock.dart';
export 'src/sim/sim_device.dart';
export 'src/sim/sim_network.dart';
export 'src/sim/sim_ops.dart';
export 'src/sim/sim_runner.dart';
export 'src/sim/sim_schema.dart';
export 'src/sim/sim_world.dart';
export 'src/transport/in_memory_mailbox.dart';
