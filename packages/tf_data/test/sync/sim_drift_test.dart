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
import 'package:tf_domain/tf_domain.dart';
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

/// One random P3 time op: a block on the calendar, a focus session, an energy
/// zone edit. Task ids are the generator's symbolic `t1`..`t12`; an op on a
/// task that does not exist (yet, or any more) is skipped by the device.
ExtOp _timeOp(Random t, int devices, int n) {
  final device = t.nextInt(devices);
  String task() => 't${1 + t.nextInt(12)}';
  const levels = ['peak', 'good', 'low'];
  final roll = t.nextInt(100);
  if (roll < 28) {
    return ExtOp(device, 'sched', {
      'task': task(),
      'day': t.nextInt(14),
      'start': t.nextInt(1440),
      'est': const [null, 15, 30, 60, 90][t.nextInt(5)],
    });
  }
  if (roll < 40) {
    return ExtOp(device, 'move', {
      'task': task(),
      'day': t.nextInt(14),
      'start': t.nextInt(1440),
    });
  }
  if (roll < 48) {
    return ExtOp(
        device, 'resize', {'task': task(), 'est': 15 + t.nextInt(100)});
  }
  if (roll < 54) return ExtOp(device, 'unsched', {'task': task()});
  if (roll < 76) {
    return ExtOp(device, 'focus', {
      // Unique per op: two ops never describe the same phase.
      'at': 1767225600000 + n * 1700000,
      'task': t.nextBool() ? task() : null,
      'kind': t.nextInt(100) < 85 ? 'work' : 'shortBreak',
      'secs': 300 + t.nextInt(1500),
    });
  }
  if (roll < 82) return ExtOp(device, 'focus-del', {'n': t.nextInt(1000)});
  if (roll < 88) return ExtOp(device, 'zones-seed', {});
  return ExtOp(device, 'zones-cut', {
    'cut': 240 + 30 * t.nextInt(33),
    'a': levels[t.nextInt(3)],
    'b': levels[t.nextInt(3)],
  });
}

/// The random scenario of [seed]: the simulator's tree, tag and membership
/// script plus recurrence rules and reminders on the tasks it makes, and
/// (from an independent stream, so the older ops of a seed never change) the
/// P3 time ops.
List<SimOp> driftScenario(int seed, {int length = 80, int devices = 3}) {
  final base = generateScenario(seed, devices: devices, length: length);
  final r = Random(seed * 7919 + 13);
  final time = Random(seed * 104729 + 31);
  final out = <SimOp>[];
  var reminder = 0;
  var timeOps = 0;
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
    if (time.nextInt(100) < 14) {
      out.add(_timeOp(time, devices, ++timeOps));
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

    // P3 time tables. The profile a person sees never overlaps, whatever two
    // devices' field edits merged into; a session is never in conflict (it is
    // written once); a block is a real time of day.
    if (EnergyProfile.hasOverlap(await p.energyZones.profile())) {
      out.add('${p.id}: the energy profile overlaps');
    }
    for (final c in await p.service.store.readConflicts()) {
      if (c.table == 'focus_sessions') {
        out.add('${p.id}: focus session ${c.rowId}.${c.column} in conflict');
      }
    }
    final badBlock = await p.count(
      'SELECT COUNT(*) AS n FROM tasks WHERE scheduled_start_minute IS NOT NULL '
      'AND (scheduled_start_minute < 0 OR scheduled_start_minute > 1439)',
    );
    if (badBlock != 0) out.add('${p.id}: a block starts outside the day');
    final dupSession = await p.count(
      'SELECT COUNT(*) AS n FROM (SELECT started_at, kind, task_id, '
      'last_device_id FROM focus_sessions GROUP BY 1, 2, 3, 4 HAVING '
      'COUNT(*) > 1)',
    );
    if (dupSession != 0) out.add('${p.id}: a session exists twice');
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
      schemaVersion: 5,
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
      schemaVersion: 5,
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

  test('the random scenarios reach the time tables', () async {
    var blocks = 0;
    var sessions = 0;
    var zones = 0;
    for (final seed in [1, 2, 3, 4, 5, 6]) {
      final o = await runScenario(
        driftScenario(seed),
        _config,
        seed: seed,
        extra: driftChecks,
      );
      addTearDown(o.world.stop);
      expect(o.violations, isEmpty, reason: 'seed $seed');
      final p = (o.world.devices.first as DriftSimDevice).peer;
      blocks += await p.count('SELECT COUNT(*) AS n FROM tasks WHERE '
          'scheduled_start_minute IS NOT NULL');
      sessions += await p.count('SELECT COUNT(*) AS n FROM focus_sessions');
      zones += await p.count('SELECT COUNT(*) AS n FROM energy_zones');
    }
    expect(blocks, greaterThan(0));
    expect(sessions, greaterThan(0));
    expect(zones, greaterThan(0));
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

    // ── P3 time tables ────────────────────────────────────────────────────

    test('a title edit on one device and a reschedule on another both survive',
        () async {
      final w = await named([
        _task(0, 't1'),
        const ExtOp(0, 'sched', {'task': 't1', 'day': 3, 'start': 540}),
        ...settleAll,
        ...settleAll,
        const EditOp(0, 'tasks', 't1', {'title': 'renamed'}),
        const ExtOp(1, 'move', {'task': 't1', 'day': 4, 'start': 600}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final row = (await at(w, i)
                .db
                .customSelect('SELECT title, scheduled_date, '
                    'scheduled_start_minute FROM tasks')
                .getSingle())
            .data;
        expect(row['title'], 'renamed', reason: 'device $i');
        expect(row['scheduled_date'], '2026-01-05', reason: 'device $i');
        expect(row['scheduled_start_minute'], 600, reason: 'device $i');
      }
    });

    test('a day moved on one device and a time on another: both survive',
        () async {
      final w = await named([
        _task(0, 't1'),
        const ExtOp(0, 'sched', {
          'task': 't1',
          'day': 3,
          'start': 540,
          'est': 30,
        }),
        ...settleAll,
        ...settleAll,
        // Each device changes only one of the block's fields.
        const ExtOp(0, 'move', {'task': 't1', 'day': 6, 'start': 540}),
        const ExtOp(1, 'move', {'task': 't1', 'day': 3, 'start': 840}),
        const ExtOp(2, 'resize', {'task': 't1', 'est': 90}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final row = (await at(w, i)
                .db
                .customSelect('SELECT scheduled_date, scheduled_start_minute, '
                    'estimate_minutes FROM tasks')
                .getSingle())
            .data;
        expect(row['scheduled_date'], '2026-01-07', reason: 'device $i');
        expect(row['scheduled_start_minute'], 840, reason: 'device $i');
        expect(row['estimate_minutes'], 90, reason: 'device $i');
      }
    });

    test('sessions from two devices union without duplicates', () async {
      final w = await named([
        // The same phase text on both devices, and a replay on one.
        const ExtOp(0, 'focus', {
          'at': 1767225600000,
          'kind': 'work',
          'secs': 1500,
          'task': null,
        }),
        const ExtOp(1, 'focus', {
          'at': 1767225600000,
          'kind': 'work',
          'secs': 1500,
          'task': null,
        }),
        const ExtOp(1, 'focus', {
          'at': 1767225600000,
          'kind': 'work',
          'secs': 1500,
          'task': null,
        }),
        const ExtOp(2, 'focus', {
          'at': 1767229200000,
          'kind': 'shortBreak',
          'secs': 300,
          'task': null,
        }),
        ...settleAll,
        ...settleAll,
      ]);
      final shapes = <String>{};
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM focus_sessions '
                'WHERE deleted_at IS NULL'),
            3,
            reason: 'one per device that recorded it, each exactly once');
        shapes.add(
            (await column(p, 'SELECT id FROM focus_sessions ORDER BY id', 'id'))
                .join(','));
      }
      expect(shapes, hasLength(1), reason: 'same rows everywhere');
    });

    test('deleting a task does not delete its sessions', () async {
      final w = await named([
        _task(0, 't1'),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'focus', {
          'at': 1767225600000,
          'kind': 'work',
          'secs': 1500,
          'task': 't1',
        }),
        ...settleAll,
        const DeleteOp(1, 'tasks', 't1'),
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
            await p.count('SELECT COUNT(*) AS n FROM focus_sessions '
                'WHERE deleted_at IS NULL AND task_id IS NOT NULL '
                "AND task_title_snapshot = 'snapshot'"),
            1,
            reason: 'device $i keeps the session and the title it showed');
      }
    });

    test('a session deleted on one device is deleted everywhere', () async {
      final w = await named([
        const ExtOp(0, 'focus', {
          'at': 1767225600000,
          'kind': 'work',
          'secs': 1500,
          'task': null,
        }),
        ...settleAll,
        ...settleAll,
        const ExtOp(2, 'focus-del', {'n': 0}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM focus_sessions '
                'WHERE deleted_at IS NULL'),
            0);
        expect(await p.count('SELECT COUNT(*) AS n FROM focus_sessions'), 1,
            reason: 'the tombstone stays until garbage collection');
      }
    });

    test('default energy zones seeded on two devices are one profile',
        () async {
      final w = await named([
        const ExtOp(0, 'zones-seed', {}),
        const ExtOp(1, 'zones-seed', {}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM energy_zones '
                'WHERE deleted_at IS NULL'),
            3,
            reason: 'device $i');
        expect(await p.energyZones.profile(), hasLength(3));
      }
    });

    test(
        'two devices cut the day differently: rows agree, the profile does not '
        'overlap', () async {
      final w = await named([
        const ExtOp(0, 'zones-cut', {'cut': 600, 'a': 'peak', 'b': 'low'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(1, 'zones-cut', {'cut': 900, 'a': 'peak', 'b': 'good'}),
        const ExtOp(2, 'zones-cut', {'cut': 420, 'a': 'low', 'b': 'low'}),
        ...settleAll,
        ...settleAll,
      ]);
      final dumps = <String>{};
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        final profile = await p.energyZones.profile();
        expect(EnergyProfile.hasOverlap(profile), isFalse);
        dumps.add((await p.dump(envelope: false))
            .where((l) => l.startsWith('energy_zones'))
            .join('\n'));
      }
      expect(dumps, hasLength(1));
    });

    test('an unscheduled task and a deleted task leave other blocks alone',
        () async {
      final w = await named([
        _task(0, 't1'),
        _task(0, 't2'),
        const ExtOp(0, 'sched', {'task': 't1', 'day': 1, 'start': 60}),
        const ExtOp(0, 'sched', {'task': 't2', 'day': 1, 'start': 60}),
        ...settleAll,
        ...settleAll,
        const ExtOp(1, 'unsched', {'task': 't1'}),
        const DeleteOp(2, 'tasks', 't2'),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM tasks WHERE '
                'scheduled_start_minute IS NOT NULL AND deleted_at IS NULL'),
            0);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM tasks WHERE '
                'deleted_at IS NULL'),
            1);
      }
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

    test('a lost block time is caught by the reference (I4)', () async {
      final w = SimWorld(_config, seed: 1);
      await w.run([
        _task(0, 't1'),
        const ExtOp(0, 'sched', {'task': 't1', 'day': 2, 'start': 600}),
        const SyncOp(0),
        const SyncOp(1),
        const SyncOp(2),
      ]);
      expect(await w.settle(), greaterThan(0));
      addTearDown(w.stop);
      expect(await checkAllInvariants(w), isEmpty);
      for (final n in w.devices) {
        await corrupt(
          n as DriftSimDevice,
          'UPDATE tasks SET scheduled_start_minute = NULL',
        );
      }
      expect(await checkConvergence(w), isEmpty);
      expect((await checkZeroLoss(w)).join(), contains('scheduled_start'));
    });

    test('a session changed on one device is a divergence (I1)', () async {
      final w = SimWorld(_config, seed: 1);
      await w.run([
        const ExtOp(0, 'focus', {
          'at': 1767225600000,
          'kind': 'work',
          'secs': 1500,
          'task': null,
        }),
        const SyncOp(0),
        const SyncOp(1),
        const SyncOp(2),
      ]);
      expect(await w.settle(), greaterThan(0));
      addTearDown(w.stop);
      expect(await checkAllInvariants(w), isEmpty);
      await corrupt(
        w.devices.first as DriftSimDevice,
        'UPDATE focus_sessions SET actual_seconds = 1',
      );
      expect((await checkConvergence(w)).join(), isNot(isEmpty));
    });
  });
}
