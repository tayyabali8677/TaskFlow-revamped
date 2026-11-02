/// The engine under the simulator: every seed, every invariant.
library;

import 'package:test/test.dart';
import 'package:tf_sync/testing.dart';

SimConfig engineConfig({int devices = 3}) => SimConfig(
      deviceCount: devices,
      driver: EngineDriver.factory(),
      resolvesDuplicates: true,
    );

void main() {
  group('engine convergence', () {
    for (final n in [2, 3, 5]) {
      test('invariants hold for every seed with $n devices', () async {
        for (final seed in simSeeds(fallback: n == 3 ? 150 : 40)) {
          final f = await checkSeed(seed, engineConfig(devices: n));
          if (f != null) fail(f.report());
        }
      });
    }

    test('long scenarios with heavy faults', () async {
      for (final seed in simSeeds(fallback: 25, start: 9000)) {
        final f = await checkSeed(seed, engineConfig(), length: 250);
        if (f != null) fail(f.report());
      }
    });

    test('without faults the same scenarios converge too', () async {
      for (final seed in simSeeds(fallback: 40, start: 500)) {
        final f = await checkSeed(seed, engineConfig(), faults: false);
        if (f != null) fail(f.report());
      }
    });
  });

  group('the engine under the oracles with a broken merge', () {
    test('row-level last-writer-wins is caught', () async {
      MergeOutcome rowLevel(RowState a, RowState b, TableDescriptor t) =>
          MergeOutcome(a.hlc.compareTo(b.hlc) >= 0 ? a : b, const [], const []);
      SimFailure? found;
      for (var seed = 1; seed <= 50 && found == null; seed++) {
        found = await checkSeed(
          seed,
          SimConfig(
            driver: EngineDriver.factory(),
            resolvesDuplicates: true,
            merge: rowLevel,
          ),
          length: 60,
        );
      }
      expect(found, isNotNull);
    });
  });
}
