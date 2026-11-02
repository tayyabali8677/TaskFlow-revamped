/// The properties a correct sync must keep, as reusable checks. Each returns
/// the list of violations, empty when the property holds.
library;

import 'dart:math';

import 'package:tf_domain/tf_domain.dart';

import '../codec/segment_codec.dart';
import '../core/canonical_json.dart';
import '../core/in_memory_replica_store.dart';
import '../core/replica_store.dart';
import '../core/row_state.dart';
import 'reference_model.dart';
import 'sim_world.dart';

/// What a user could see of a row plus the clocks that decide it. Two replicas
/// that agree on every view hold the same state.
String viewOf(RowState r) => canonicalJson({
      'f': {
        for (final e in r.fields.entries) e.key: [e.value.value, e.value.hlc],
      },
      'd': [r.deletedAt.value, r.deletedAt.hlc],
    });

/// Like [viewOf] but a tombstone is only "deleted", without its clock. Which
/// of several equivalent tombstones a replica holds (the real one or one the
/// orphan guard derived) depends on arrival order, but every replica ends
/// with the same one because derived writes are published like any other.
String visibleViewOf(RowState r) => canonicalJson({
      'f': {
        for (final e in r.fields.entries) e.key: [e.value.value, e.value.hlc],
      },
      'x': r.isDeleted,
    });

Future<Map<RowRef, String>> _views(
  ReplicaStore s, {
  String Function(RowState) view = viewOf,
}) async =>
    {for (final r in await s.readAll()) RowRef(r.table, r.id): view(r)};

List<String> _diff(String name, Map<RowRef, String> a, Map<RowRef, String> b) {
  final out = <String>[];
  for (final k in {...a.keys, ...b.keys}.toList()
    ..sort((x, y) => x.toString().compareTo(y.toString()))) {
    if (a[k] != b[k]) {
      out.add('$name differs at $k:\n    a: ${a[k]}\n    b: ${b[k]}');
      if (out.length >= 5) break;
    }
  }
  return out;
}

/// I1: after a full quiet sync every device holds identical rows and clocks.
Future<List<String>> checkConvergence(SimWorld w) async {
  final out = <String>[];
  final base = await _views(w.devices.first.store);
  for (final d in w.devices.skip(1)) {
    out.addAll(_diff(
        'I1 ${w.devices.first.id} vs ${d.id}', base, await _views(d.store)));
  }
  return out;
}

/// I2: applying what a device already holds changes nothing.
Future<List<String>> checkIdempotent(SimWorld w) async {
  final out = <String>[];
  for (final d in w.devices) {
    final before = await _views(d.store);
    final rows = await d.store.readAll();
    for (var i = 0; i < 2; i++) {
      final rep = await d.store.applyBatch(rows, nowMs: w.time.nowMs);
      if (rep.changed.isNotEmpty) {
        out.add('I2 ${d.id}: re-applying its own rows changed '
            '${rep.changed.length} rows, first ${rep.changed.first}');
      }
    }
    out.addAll(_diff('I2 ${d.id}', before, await _views(d.store)));
  }
  return out;
}

/// I3: every row state ever published, applied in a shuffled order and in
/// random batch sizes to an empty replica, gives the converged state.
Future<List<String>> checkOrderIndependence(
  SimWorld w, {
  int shuffles = 2,
}) async {
  const codec = SegmentCodec();
  final history = <RowState>[];
  for (final ref in w.hub.allRefs()) {
    history.addAll(codec.decode(w.hub.bytes(ref)!, expect: ref).rows);
  }
  final want = await _views(w.devices.first.store, view: visibleViewOf);
  final out = <String>[];
  for (var k = 0; k < shuffles; k++) {
    final rng = Random(w.seed * 31 + k);
    final rows = [...history]..shuffle(rng);
    final store = InMemoryReplicaStore(
      schema: w.schema,
      clock: HlcClock(
        deviceId: 'f' * 16,
        wallClock: () => w.time.nowMs,
      ),
    );
    var i = 0;
    while (i < rows.length) {
      final n = 1 + rng.nextInt(5);
      await store.applyBatch(
        rows.sublist(i, min(i + n, rows.length)),
        nowMs: w.time.nowMs,
      );
      i += n;
    }
    out.addAll(
      _diff('I3 shuffle $k', want, await _views(store, view: visibleViewOf)),
    );
    if ((await store.readParked()).isNotEmpty) {
      out.add('I3 shuffle $k: rows still parked after the full history');
    }
  }
  return out;
}

/// I6: no live row under a dead parent, no row whose parent does not exist,
/// nothing left parked.
Future<List<String>> checkNoOrphans(SimWorld w) async {
  final out = <String>[];
  for (final d in w.devices) {
    final rows = await d.store.readAll();
    final byRef = {for (final r in rows) RowRef(r.table, r.id): r};
    for (final r in rows) {
      for (final e in w.schema.enabled(r.table).cascadeFrom.entries) {
        final pid = r.fields[e.key]?.value;
        if (pid is! String) continue;
        final p = byRef[RowRef(e.value, pid)];
        if (p == null) {
          out.add(
              'I6 ${d.id}: ${r.table}/${r.id} has no parent ${e.value}/$pid');
        } else if (p.isDeleted && !r.isDeleted) {
          out.add('I6 ${d.id}: live ${r.table}/${r.id} under dead '
              '${e.value}/$pid');
        }
      }
    }
    final parked = await d.store.readParked(reason: ParkReason.missingParent);
    if (parked.isNotEmpty) {
      out.add('I6 ${d.id}: ${parked.length} rows still wait for a parent');
    }
  }
  return out;
}

/// I7: every device's own stamps strictly increase.
List<String> checkMonotonicStamps(SimWorld w) => [
      for (final d in w.devices) ...d.problems,
    ];

/// I8: a device whose shape version is below the highest any device has
/// published never pushes a segment.
List<String> checkOlderSchemaNeverPushed(SimWorld w) {
  final out = <String>[];
  var groupMax = 0;
  for (var i = 0; i < w.hub.events.length; i++) {
    final e = w.hub.events[i];
    if (e.kind == 'meta') {
      if (e.meta!.schemaVersion > groupMax) groupMax = e.meta!.schemaVersion;
    } else {
      final v = w.schemaAt(e.deviceId, i);
      if (v < groupMax) {
        out.add('I8 ${e.deviceId} pushed seq ${e.seq} at shape $v while the '
            'group is at $groupMax');
      }
    }
  }
  return out;
}

/// I5: rows that were garbage collected somewhere are not live anywhere.
Future<List<String>> checkNoResurrection(
  SimWorld w,
  Iterable<RowRef> purged,
) async {
  final out = <String>[];
  for (final d in w.devices) {
    for (final ref in purged) {
      final r = await d.store.read(ref.table, ref.id);
      if (r != null && !r.isDeleted) {
        out.add('I5 ${d.id}: purged $ref is live again');
      }
    }
  }
  return out;
}

const _exactTables = ['areas', 'projects', 'tasks', 'subtasks', 'ledger'];

/// I4: the zero-loss oracle. Compares the converged state with the reference
/// model, checks that every concurrent long text loser is recoverable, and
/// checks the tag rules (unique live names, no lost memberships).
Future<List<String>> checkZeroLoss(SimWorld w) async {
  final out = <String>[];
  final model = ReferenceModel(w.schema, w.writes);
  final store = w.devices.first.store;

  for (final table in _exactTables) {
    final expected = model.rows[table] ?? const {};
    final actual = {
      for (final r in await store.readAll())
        if (r.table == table) r.id: r,
    };
    for (final e in expected.values) {
      final a = actual[e.id];
      if (a == null) {
        out.add('I4 $table/${e.id} is missing');
        continue;
      }
      if (a.isDeleted != e.dead) {
        out.add('I4 $table/${e.id} should be ${e.dead ? 'deleted' : 'live'} '
            'but is ${a.isDeleted ? 'deleted' : 'live'}');
      }
      for (final c in e.values.entries) {
        final got = a.fields[c.key]?.value;
        if (canonicalJson(got) != canonicalJson(c.value)) {
          out.add('I4 $table/${e.id}.${c.key} should be ${c.value} but is '
              '$got');
        }
      }
    }
    for (final id in actual.keys) {
      if (!expected.containsKey(id)) out.add('I4 $table/$id was never written');
    }
  }

  // Class 6: a concurrent loser must survive somewhere.
  final recorded = <String>{};
  for (final d in w.devices) {
    for (final c in await d.store.readConflicts()) {
      recorded.add('${c.table}/${c.rowId}/${c.column}/${c.lostHlc}');
    }
  }
  for (final table in w.schema.enabledTables) {
    for (final col in table.longTextColumns) {
      for (final e in (model.rows[table.name] ?? const {}).values) {
        final chain = model.ancestry(table.name, e.id, col);
        final live = e.values[col];
        final all = model.writesTo(table.name, e.id, col);
        // A version its own author replaced before it ever left the device
        // (a later write names it as `prev`) is ordinary editing, not a
        // conflict loss. Only the last version on each device ("tip") has to
        // be live or recoverable.
        final superseded = {
          for (final x in all)
            if (x.prev != null) x.prev
        };
        for (final wr in all) {
          if (superseded.contains(wr.hlc)) continue;
          if (chain.contains(wr.hlc)) continue;
          if (canonicalJson(wr.value) == canonicalJson(live)) continue;
          if (recorded.contains('${table.name}/${e.id}/$col/${wr.hlc}')) {
            continue;
          }
          out.add('I4 lost text: ${wr.table}/${wr.id}.$col "${wr.value}" '
              'is neither live nor recorded as a conflict');
        }
      }
    }
  }

  out.addAll(await _tagChecks(w, model));
  return out;
}

Future<List<String>> _tagChecks(SimWorld w, ReferenceModel model) async {
  final out = <String>[];
  final store = w.devices.first.store;
  final all = await store.readAll();
  final tagRows = {
    for (final r in all)
      if (r.table == 'tags') r.id: r,
  };
  final seen = <String, String>{};
  for (final t in tagRows.values.where((t) => !t.isDeleted)) {
    final name = t.fields['name']!.value as String;
    final other = seen[name];
    if (other != null && w.config.resolvesDuplicates) {
      out.add('I4 tag name "$name" is live twice: $other, ${t.id}');
    }
    seen[name] = t.id;
  }
  for (final t in (model.rows['tags'] ?? const {}).values) {
    final name = t.values['name'];
    if (!seen.containsKey(name)) out.add('I4 tag name "$name" has no live tag');
  }
  final pairs = <String>{};
  for (final r in all.where((r) => r.table == 'task_tags' && !r.isDeleted)) {
    final tag = tagRows[r.fields['tag_id']!.value];
    if (tag == null || tag.isDeleted) {
      out.add('I4 live membership ${r.id} points at a dead tag');
      continue;
    }
    pairs.add('${r.fields['task_id']!.value}|${tag.fields['name']!.value}');
  }
  // A tagging is a (task, tag name) pair. Its fate is decided by the newest
  // add or removal anyone made to any membership row of that pair, whichever
  // duplicate tag the row pointed at: a person who removes a tag from a task
  // removes it, even if the row they saw was one the merge had created.
  final latest = <String, ({String hlc, bool live})>{};
  for (final wr in model.writes) {
    if (wr.table != 'task_tags' || wr.column != 'deleted_at') continue;
    final parts = wr.id.split('|');
    final tag = model.row('tags', parts[1]);
    if (tag == null) continue;
    final pair = '${parts[0]}|${tag.values['name']}';
    final held = latest[pair];
    if (held == null || wr.hlc.compareTo(held.hlc) > 0) {
      latest[pair] = (hlc: wr.hlc, live: wr.value == null);
    }
  }
  for (final e in latest.entries) {
    if (!e.value.live) continue;
    final task = model.row('tasks', e.key.split('|').first);
    if (task == null || task.dead) continue;
    if (!pairs.contains(e.key)) out.add('I4 lost tagging ${e.key}');
  }
  return out;
}

/// Runs every check that does not need engine-specific history.
Future<List<String>> checkAllInvariants(
  SimWorld w, {
  bool reference = true,
  bool order = true,
}) async {
  final out = <String>[
    ...await checkConvergence(w),
    ...await checkIdempotent(w),
    ...await checkNoOrphans(w),
    ...checkMonotonicStamps(w),
    ...checkOlderSchemaNeverPushed(w),
  ];
  if (order) out.addAll(await checkOrderIndependence(w));
  if (reference) out.addAll(await checkZeroLoss(w));
  return out;
}
