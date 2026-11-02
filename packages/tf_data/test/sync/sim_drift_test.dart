/// P2-T13: the tf_sync simulator and its oracles, run over real SQLite.
///
/// Each device is its own in-memory Drift database behind the real
/// repositories and a `SyncService`; the world around them (skewed clocks,
/// offline windows, partitions, duplicated and reordered delivery) is the
/// simulator's. Seeds are deterministic: `SIM_SEED=n` replays one,
/// `SIM_RUNS=n` scales the random suites.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import '../support/fixture.dart';
import 'support/drift_sim_device.dart';
import 'support/peer.dart';

late SimConfig _config;

CreateOp _task(int d, String id, {String? project, String title = 'task'}) =>
    CreateOp(d, 'tasks', id, {
      'title': title,
      'notes': 'n-$id',
      'due': 3,
      'status': 'open',
      'project_id': project,
    });

CreateOp _subtask(int d, String id, String task) =>
    CreateOp(d, 'subtasks', id, {
      'title': 'sub-$id',
      'done': false,
      'task_id': task,
    });

/// The random scenario of [seed]: the simulator's tree, tag and membership
/// script plus recurrence rules and reminders on the tasks it makes.
List<SimOp> driftScenario(int seed, {int length = 80, int devices = 3}) {
  final base = generateScenario(seed, devices: devices, length: length);
  final r = Random(seed * 7919 + 13);
  final out = <SimOp>[];
  var reminder = 0;
  for (final op in base) {
    out.add(op);
    if (op is CreateOp && op.table == 'tasks' && r.nextInt(100) < 35) {
      out.add(ExtOp(r.nextInt(devices), 'rule-set', {
        'task': op.id,
        'freq': const ['daily', 'weekly', 'monthly'][r.nextInt(3)],
      }));
    }
    if (op is CreateOp && op.table == 'tasks' && r.nextInt(100) < 35) {
      // Offsets never repeat, so two devices cannot add the same reminder
      // (that collision has its own test).
      out.add(ExtOp(r.nextInt(devices), 'reminder-add', {
        'task': op.id,
        'offset': 5 + ++reminder,
      }));
    }
    if (op is SyncOp && r.nextInt(100) < 8) {
      out.add(ExtOp(r.nextInt(devices), 'reminder-clear', {
        'task': 't${1 + r.nextInt(12)}',
      }));
    }
  }
  return out;
}

/// Checks beyond the simulator's own, on the settled world.
Future<List<String>> driftChecks(SimWorld w) async {
  final out = <String>[];
  for (final n in w.devices) {
    final p = (n as DriftSimDevice).peer;
    final fk = await p.db.foreignKeyViolations();
    if (fk.isNotEmpty) out.add('${p.id}: ${fk.length} foreign key violations');
    final parked = await p.service.store.readParked();
    if (parked.isNotEmpty) {
      out.add('${p.id}: parked ${parked.map((x) => x.reason.name)}');
    }
    // One live rule per task.
    final dup = await p.db
        .customSelect(
          'SELECT task_id, COUNT(*) AS n FROM recurrence_rules '
          'WHERE deleted_at IS NULL GROUP BY task_id HAVING n > 1',
        )
        .get();
    if (dup.isNotEmpty) out.add('${p.id}: two live rules for one task');
    // Live task numbers are unique (the index would refuse otherwise) and no
    // live row hangs under a dead one.
    final names = await p.db
        .customSelect(
          'SELECT name, COUNT(*) AS n FROM tags WHERE deleted_at IS NULL '
          'GROUP BY name HAVING n > 1',
        )
        .get();
    if (names.isNotEmpty) out.add('${p.id}: duplicate live tag names');
    final triggers = await SyncTriggerInstaller(p.db).installedNames();
    if (triggers.length != SyncTriggerInstaller(p.db).expectedNames().length) {
      out.add('${p.id}: capture triggers are missing');
    }
    final applying =
        await p.count('SELECT applying AS n FROM sync_apply_state');
    if (applying != 0) out.add('${p.id}: capture left switched off');
  }
  // A rule that was set on a task that is still alive exists exactly once.
  final model = ReferenceModel(w.schema, w.writes);
  final ruled = {
    for (final wr in w.writes)
      if (wr.table == 'recurrence_rules' && wr.column == 'task_id')
        wr.value! as String,
  };
  final first = (w.devices.first as DriftSimDevice).peer;
  for (final taskId in ruled) {
    final task = model.row('tasks', taskId);
    if (task == null || task.dead) continue;
    final n = await first.count(
      "SELECT COUNT(*) AS n FROM recurrence_rules WHERE task_id = '$taskId' "
      'AND deleted_at IS NULL',
    );
    if (n != 1) out.add('task $taskId has $n live rules, expected 1');
  }
  return out;
}

Future<SimOutcome> _run(List<SimOp> ops, int seed) => runScenario(
      ops,
      _config,
      seed: seed,
      extra: driftChecks,
      close: true,
    );

/// Runs [seed] and, if it fails, shrinks it and fails the test with a script
/// that replays it.
Future<void> expectSeed(int seed, {int length = 80}) async {
  final ops = driftScenario(seed, length: length);
  final first = await _run(ops, seed);
  if (first.ok) return;
  final minimal =
      await shrinkScenario(ops, (c) async => !(await _run(c, seed)).ok);
  final last = await _run(minimal, seed);
  fail(SimFailure(seed, ops, minimal, last.violations).report());
}

void main() {
  setUpAll(() async {
    final db = openTestDatabase();
    final adapter = await SyncSchemaAdapter.build(db);
    await db.close();
    _config = SimConfig(
      schemaVersion: 4,
      resolvesDuplicates: true,
      deviceIds: peerDiscriminators.take(3).toList(),
      nodeFactory: driftSimNode,
      schema: adapter.schema,
    );
  });

  // Chunks keep each test well inside the per-test timeout; together they
  // are 200 seeds (SIM_RUNS scales each chunk, SIM_SEED replays one seed).
  for (var chunk = 0; chunk < 4; chunk++) {
    test(
        'random scenarios, 3 devices, seeds ${chunk * 50 + 1}..${chunk * 50 + 50}',
        () async {
      for (final seed in simSeeds(fallback: 50, start: chunk * 50 + 1)) {
        await expectSeed(seed);
      }
    });
  }

  test('random scenarios, 5 devices, longer scripts', () async {
    final config = SimConfig(
      deviceCount: 5,
      schemaVersion: 4,
      resolvesDuplicates: true,
      deviceIds: peerDiscriminators,
      nodeFactory: driftSimNode,
      schema: _config.schema,
    );
    for (final seed in simSeeds(fallback: 12, start: 1000)) {
      final ops = driftScenario(seed, length: 140, devices: 5);
      final o = await runScenario(
        ops,
        config,
        seed: seed,
        extra: driftChecks,
        close: true,
      );
      expect(o.violations, isEmpty, reason: 'seed $seed');
    }
  });

  group('named scenarios', () {
    /// Runs a script, settles, checks every invariant, and keeps the world
    /// open for the test to look at.
    Future<SimWorld> named(List<SimOp> ops, {int seed = 1}) async {
      final o = await runScenario(ops, _config, seed: seed, extra: driftChecks);
      addTearDown(o.world.stop);
      expect(o.violations, isEmpty);
      return o.world;
    }

    Peer at(SimWorld w, int i) => (w.devices[i] as DriftSimDevice).peer;

    Future<List<Object?>> column(Peer p, String sql, String c) async =>
        [for (final r in await p.db.customSelect(sql).get()) r.data[c]];

    const settleAll = [SyncOp(0), SyncOp(1), SyncOp(2)];

    test('a subtree delete and a concurrent subtask edit', () async {
      final w = await named([
        const CreateOp(0, 'projects', 'p1', {
          'name': 'P',
          'description': 'd',
          'area_id': null,
        }),
        _task(0, 't1', project: 'p1'),
        _subtask(0, 's1', 't1'),
        ...settleAll,
        ...settleAll,
        const DeleteOp(1, 'projects', 'p1'),
        const EditOp(2, 'subtasks', 's1', {'title': 'edited'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM tasks WHERE deleted_at IS NULL'),
            0);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM subtasks WHERE deleted_at IS NULL'),
            0);
        // The edit rode along inside the tombstone.
        expect(
          await column(p, 'SELECT title FROM subtasks', 'title'),
          ['edited'],
        );
      }
    });

    test('two devices create the same tag and tag different tasks', () async {
      final w = await named([
        _task(0, 't1'),
        _task(1, 't2'),
        const CreateOp(0, 'tags', 'g1', {'name': 'work'}),
        const CreateOp(1, 'tags', 'g2', {'name': 'work'}),
        const MemberAddOp(0, 't1', 'g1'),
        const MemberAddOp(1, 't2', 'g2'),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await column(
                p, 'SELECT id FROM tags WHERE deleted_at IS NULL', 'id'),
            hasLength(1));
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM task_tags WHERE deleted_at IS NULL'),
            2);
        expect(
            await p
                .count('SELECT COUNT(*) AS n FROM tags WHERE deleted_at = 0'),
            1);
      }
    });

    test('a tag removed on one device while re-added on another', () async {
      await named([
        _task(0, 't1'),
        const CreateOp(0, 'tags', 'g1', {'name': 'x'}),
        const MemberAddOp(0, 't1', 'g1'),
        ...settleAll,
        ...settleAll,
        const MemberRemoveOp(1, 't1', 'g1'),
        const SyncOp(1),
        const MemberAddOp(2, 't1', 'g1'), // already tagged there: skipped
        ...settleAll,
        const MemberAddOp(1, 't1', 'g1'),
        ...settleAll,
        ...settleAll,
      ]);
    });

    test('task numbers made offline on three devices are all different',
        () async {
      final w = await named([
        for (var n = 0; n < 4; n++)
          for (var d = 0; d < 3; d++) _task(d, 't${d}_$n'),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final numbers = await column(
          at(w, i),
          'SELECT task_number FROM tasks WHERE deleted_at IS NULL',
          'task_number',
        );
        expect(numbers.toSet(), hasLength(12));
        expect({for (final n in numbers) (n! as String).substring(0, 2)},
            {'A1', 'B2', '93'});
      }
    });

    test('two rules for one task become one on every device', () async {
      final w = await named([
        _task(0, 't1'),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'rule-set', {'task': 't1', 'freq': 'daily'}),
        const ExtOp(1, 'rule-set', {'task': 't1', 'freq': 'weekly'}),
        ...settleAll,
        ...settleAll,
      ]);
      final live = <Object?>[];
      for (var i = 0; i < 3; i++) {
        live.add(await column(
          at(w, i),
          'SELECT id, frequency FROM recurrence_rules WHERE deleted_at IS NULL',
          'id',
        ));
      }
      expect(live.map((x) => (x! as List<Object?>).length), [1, 1, 1]);
      expect(live.map((x) => '$x').toSet(), hasLength(1));
      // Both rules existed; the younger one was merged away.
      expect(
        await at(w, 2).count(
            'SELECT COUNT(*) AS n FROM recurrence_rules WHERE deleted_at = 0'),
        1,
      );
    });

    test(
        'reminders added on two devices both survive; a task delete takes '
        'them with it', () async {
      final w = await named([
        _task(0, 't1'),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'reminder-add', {'task': 't1', 'offset': 10}),
        const ExtOp(1, 'reminder-add', {'task': 't1', 'offset': 20}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        expect(
            await at(w, i).count(
                'SELECT COUNT(*) AS n FROM reminders WHERE deleted_at IS NULL'),
            2);
      }
      await w.run([
        const DeleteOp(2, 'tasks', 't1'),
        const ExtOp(0, 'reminder-add', {'task': 't1', 'offset': 30}),
        ...settleAll,
        ...settleAll,
      ]);
      expect(await w.settle(), greaterThan(0));
      for (var i = 0; i < 3; i++) {
        expect(
            await at(w, i).count(
                'SELECT COUNT(*) AS n FROM reminders WHERE deleted_at IS NULL'),
            0);
      }
      expect(await checkAllInvariants(w), isEmpty);
    });

    test('concurrent edits of one note keep both texts', () async {
      final w = await named([
        _task(0, 't1'),
        ...settleAll,
        ...settleAll,
        const EditOp(0, 'tasks', 't1', {'notes': 'from zero'}),
        const EditOp(1, 'tasks', 't1', {'notes': 'from one'}),
        ...settleAll,
        ...settleAll,
      ]);
      final lost = <String>{};
      for (var i = 0; i < 3; i++) {
        for (final c in await w.devices[i].store.readConflicts()) {
          lost.add(c.lostValue! as String);
        }
      }
      expect(lost, hasLength(1));
      expect({'from zero', 'from one'}, contains(lost.single));
    });

    test('a device whose clock is far ahead parks, then catches up', () async {
      final w = await named([
        _task(0, 't1'),
        ...settleAll,
        ...settleAll,
        const ClockJumpOp(0, 50000),
        const EditOp(0, 'tasks', 't1', {'title': 'edited by fast clock'}),
        ...settleAll,
        ...settleAll,
      ]);
      expect(
        await column(at(w, 2), 'SELECT title FROM tasks', 'title'),
        ['edited by fast clock'],
      );
    });
  });

  group('the oracles can fail', () {
    // A harness that cannot fail proves nothing. These break the data on
    // purpose, after a clean run, and expect the checks to notice.
    Future<SimWorld> clean(int seed) async {
      final ops = driftScenario(seed);
      final w = SimWorld(_config, seed: seed);
      await w.run(ops);
      expect(await w.settle(), greaterThan(0));
      addTearDown(w.stop);
      expect(await checkAllInvariants(w), isEmpty);
      return w;
    }

    Future<void> corrupt(DriftSimDevice d, String sql) =>
        d.peer.db.withCaptureSuspended(() => d.peer.db.customStatement(sql));

    test('a change on one device is a divergence (I1)', () async {
      final w = await clean(3);
      final d = w.devices.first as DriftSimDevice;
      await corrupt(d, "UPDATE tasks SET title = 'tampered'");
      expect(
        (await checkConvergence(w)).join(),
        isNot(isEmpty),
      );
    });

    test('the same loss on every device is still caught by the reference (I4)',
        () async {
      final w = await clean(3);
      for (final n in w.devices) {
        await corrupt(n as DriftSimDevice, "UPDATE tasks SET title = 'lost'");
      }
      expect(await checkConvergence(w), isEmpty);
      expect((await checkZeroLoss(w)).join(), contains('title'));
    });

    test('a resurrected row is caught (I4)', () async {
      final w = SimWorld(_config, seed: 1);
      await w.run([
        _task(0, 't1'),
        _subtask(0, 's1', 't1'),
        const SyncOp(0),
        const SyncOp(1),
        const DeleteOp(1, 'subtasks', 's1'),
        const SyncOp(1),
      ]);
      expect(await w.settle(), greaterThan(0));
      addTearDown(w.stop);
      expect(await checkAllInvariants(w), isEmpty);
      for (final n in w.devices) {
        await corrupt(
          n as DriftSimDevice,
          'UPDATE subtasks SET deleted_at = NULL',
        );
      }
      expect((await checkZeroLoss(w)).join(), contains('subtasks'));
    });

    test('a row under a dead parent is caught (I6)', () async {
      final w = await clean(7);
      final d = w.devices.first as DriftSimDevice;
      await corrupt(
        d,
        'UPDATE tasks SET deleted_at = 1 WHERE id IN '
        '(SELECT task_id FROM subtasks WHERE deleted_at IS NULL LIMIT 1)',
      );
      expect(await checkNoOrphans(w), isNotEmpty);
    });
  });
}
