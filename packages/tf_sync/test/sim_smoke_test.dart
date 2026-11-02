import 'package:test/test.dart';
import 'package:tf_sync/testing.dart';

/// Row-level last-writer-wins: the bug P2 exists to prevent. Used to prove the
/// oracles can fail.
MergeOutcome rowLevelLww(RowState a, RowState b, TableDescriptor t) {
  final newer = a.hlc.compareTo(b.hlc) >= 0 ? a : b;
  return MergeOutcome(newer, const [], const []);
}

/// Merge that forgets tombstones: a delete loses to any live copy.
MergeOutcome reviveOnEdit(RowState a, RowState b, TableDescriptor t) {
  final m = const Merger().merge(a, b, t);
  final live = a.isDeleted ? b : a;
  if (m.state.isDeleted &&
      !live.isDeleted &&
      live.hlc.compareTo(m.state.hlc) >= 0) {
    return MergeOutcome(live, m.conflicts, m.anomalies);
  }
  return m;
}

void main() {
  const config = SimConfig();

  group('determinism', () {
    test('one seed gives the same writes and the same final state', () async {
      Future<(List<String>, List<String>)> once() async {
        final ops = generateScenario(7, length: 120);
        final o = await runScenario(ops, config, seed: 7);
        final w = o.world;
        return (
          [for (final r in w.writes) r.toString()],
          [for (final r in await w.devices.first.store.readAll()) viewOf(r)],
        );
      }

      final a = await once();
      final b = await once();
      expect(a.$1, b.$1);
      expect(a.$2, b.$2);
      expect(a.$1, isNotEmpty);
    });

    test('different seeds give different scenarios', () {
      expect(
        generateScenario(1).map((o) => o.toDart()).join(),
        isNot(generateScenario(2).map((o) => o.toDart()).join()),
      );
    });
  });

  group('hand written scenarios', () {
    test('different fields edited offline on two devices both survive',
        () async {
      final ops = <SimOp>[
        const CreateOp(0, 'tasks', 't1', {'title': 'a', 'notes': 'n'}),
        const SyncOp(0),
        const SyncOp(1),
        const OfflineOp(0, true),
        const OfflineOp(1, true),
        const EditOp(0, 'tasks', 't1', {'title': 'from 0'}),
        const EditOp(1, 'tasks', 't1', {'due': 9}),
      ];
      final o = await runScenario(ops, config, seed: 1);
      expect(o.violations, isEmpty);
      final row = await o.world.devices[2].store.read('tasks', 't1');
      expect(row!.fields['title']!.value, 'from 0');
      expect(row.fields['due']!.value, 9);
    });

    test('a concurrent notes edit is kept as a conflict, not lost', () async {
      final ops = <SimOp>[
        const CreateOp(0, 'tasks', 't1', {'title': 'a', 'notes': 'n'}),
        const SyncOp(0),
        const SyncOp(1),
        const OfflineOp(0, true),
        const OfflineOp(1, true),
        const EditOp(0, 'tasks', 't1', {'notes': 'zero wrote this'}),
        const AdvanceOp(1000),
        const EditOp(1, 'tasks', 't1', {'notes': 'one wrote that'}),
      ];
      final o = await runScenario(ops, config, seed: 1);
      expect(o.violations, isEmpty);
      final lost = [
        for (final d in o.world.devices) ...await d.store.readConflicts(),
      ];
      expect(lost.map((c) => c.lostValue), contains('zero wrote this'));
    });

    test('a child added under a parent another device deleted is tombstoned',
        () async {
      final ops = <SimOp>[
        const CreateOp(0, 'tasks', 't1', {'title': 'a'}),
        const SyncOp(0),
        const SyncOp(1),
        const OfflineOp(0, true),
        const OfflineOp(1, true),
        const DeleteOp(0, 'tasks', 't1'),
        const CreateOp(1, 'subtasks', 's1', {'title': 'x', 'task_id': 't1'}),
      ];
      final o = await runScenario(ops, config, seed: 1);
      expect(o.violations, isEmpty);
      for (final d in o.world.devices) {
        expect((await d.store.read('subtasks', 's1'))!.isDeleted, isTrue);
      }
    });

    test('two devices creating the same tag name end with one live tag',
        () async {
      final ops = <SimOp>[
        const OfflineOp(0, true),
        const OfflineOp(1, true),
        const CreateOp(0, 'tags', 'g1', {'name': 'work'}),
        const CreateOp(1, 'tags', 'g2', {'name': 'work'}),
      ];
      // Resolving duplicates is the engine's job (P2-T05); the direct driver
      // leaves both live, which the tag check reports once it is told the
      // syncer is supposed to resolve them.
      final o = await runScenario(
        ops,
        const SimConfig(resolvesDuplicates: true),
        seed: 1,
      );
      expect(o.violations.join(), contains('"work" is live twice'));
    });
  });

  group('faults', () {
    test('duplicated listings, half-synced reads and delays change nothing',
        () async {
      final world = SimWorld(config, seed: 3)
        ..network.duplicateRate = 0.5
        ..network.partialReadRate = 0.3
        ..network.maxDelayMs = 90000;
      final ops = generateScenario(3, length: 100, faults: false);
      await world.run(ops);
      // settle() heals, so check the faulty phase did not break anything by
      // syncing under the faults a while longer first.
      for (var i = 0; i < 6; i++) {
        world.time.advance(30000);
        for (final d in world.devices) {
          await d.sync();
        }
      }
      expect(await world.settle(), greaterThan(0));
      expect(await checkAllInvariants(world), isEmpty);
    });

    test('a partition that heals converges', () async {
      final ops = <SimOp>[
        const PartitionOp(0, 1, true),
        const PartitionOp(0, 2, true),
        const CreateOp(0, 'areas', 'a1', {'name': 'alone'}),
        const SyncOp(0),
        const SyncOp(1),
        const SyncOp(2),
        const CreateOp(1, 'areas', 'a2', {'name': 'together'}),
        const SyncOp(1),
        const SyncOp(2),
      ];
      final o = await runScenario(ops, config, seed: 2);
      expect(o.violations, isEmpty);
      expect(await o.world.devices[2].store.read('areas', 'a1'), isNotNull);
    });

    test('clock skew, jumps back and frozen clocks keep stamps increasing',
        () async {
      final ops = <SimOp>[
        const CreateOp(0, 'areas', 'a1', {'name': 'x'}),
        const ClockJumpOp(0, -3600000),
        const EditOp(0, 'areas', 'a1', {'name': 'y'}),
        const ClockFreezeOp(0, true),
        const EditOp(0, 'areas', 'a1', {'name': 'z'}),
        const EditOp(0, 'areas', 'a1', {'name': 'w'}),
        const ClockFreezeOp(0, false),
        const EditOp(0, 'areas', 'a1', {'name': 'v'}),
      ];
      final o = await runScenario(ops, config, seed: 5);
      expect(o.violations, isEmpty);
      expect(o.world.devices[0].stamps.length, 5);
    });
  });

  group('random scenarios', () {
    test('invariants hold for every seed', () async {
      for (final seed in simSeeds(fallback: 60)) {
        final f = await checkSeed(seed, config, length: 90);
        if (f != null) fail(f.report());
      }
    });

    test('also with two and with five devices', () async {
      for (final n in [2, 5]) {
        for (final seed in simSeeds(fallback: 15)) {
          final f = await checkSeed(seed, SimConfig(deviceCount: n));
          if (f != null) fail(f.report());
        }
      }
    });
  });

  group('the oracles have teeth', () {
    Future<SimFailure?> firstFailure(MergeFn merge, {int seeds = 50}) async {
      for (var seed = 1; seed <= seeds; seed++) {
        final f = await checkSeed(seed, SimConfig(merge: merge), length: 60);
        if (f != null) return f;
      }
      return null;
    }

    test('row-level last-writer-wins is caught within 50 seeds', () async {
      final f = await firstFailure(rowLevelLww);
      expect(f, isNotNull);
      // The shrinker found a small script and the report is replayable.
      expect(f!.minimal.length, lessThan(f.original.length));
      expect(f.minimal.length, lessThanOrEqualTo(12));
      expect(f.report(), contains('SIM_SEED=${f.seed}'));
      expect(f.report(), contains('Op('));
    });

    test('a merge that revives deleted rows is caught within 50 seeds',
        () async {
      expect(await firstFailure(reviveOnEdit), isNotNull);
    });
  });

  group('shrinker', () {
    test('keeps only the ops the failure needs', () async {
      final ops = <SimOp>[
        for (var i = 0; i < 20; i++) AdvanceOp(i + 1),
        const SyncOp(0),
        for (var i = 0; i < 20; i++) AdvanceOp(100 + i),
        const SyncOp(2),
      ];
      final min = await shrinkScenario(
        ops,
        (c) async =>
            c.any((o) => o is SyncOp && o.device == 0) &&
            c.any((o) => o is SyncOp && o.device == 2),
      );
      expect(min.map((o) => o.toDart()), ['SyncOp(0)', 'SyncOp(2)']);
    });
  });

  group('sim clock', () {
    test('offset, drift, freeze and jump', () {
      final t = SimTime(1000);
      final c = SimClock(t, offsetMs: 50, driftPpm: 1000000);
      expect(c.now(), 1050);
      t.advance(100);
      expect(c.now(), 1250); // runs at double speed
      c.freeze();
      t.advance(500);
      expect(c.now(), 1250);
      c.jump(-250);
      expect(c.now(), 1000);
      c.unfreeze();
      expect(c.now(), 1000);
      t.advance(10);
      expect(c.now(), greaterThan(1000));
      expect(() => t.advance(-1), throwsArgumentError);
    });
  });
}
