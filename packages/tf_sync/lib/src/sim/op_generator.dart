/// Seeded random scenarios.
library;

import 'dart:math';

import 'sim_ops.dart';

const List<String> _tagNames = ['work', 'home', 'urgent', 'later'];
const List<String> _statuses = ['open', 'done', 'waiting'];

/// A scenario for [devices] devices, [length] ops long, fully determined by
/// [seed]. With [faults] it also takes devices offline, cuts links, jumps and
/// freezes clocks and lets long stretches of time pass.
List<SimOp> generateScenario(
  int seed, {
  int devices = 3,
  int length = 80,
  bool faults = true,
}) {
  final r = Random(seed);
  final ops = <SimOp>[];
  final ids = <String, List<String>>{
    'areas': [],
    'projects': [],
    'tasks': [],
    'subtasks': [],
    'tags': [],
    'ledger': [],
  };
  const prefix = {
    'areas': 'a',
    'projects': 'p',
    'tasks': 't',
    'subtasks': 's',
    'tags': 'g',
    'ledger': 'l',
  };
  var n = 0;
  var text = 0;

  int dev() => r.nextInt(devices);
  String? pick(String table) {
    final l = ids[table]!;
    return l.isEmpty ? null : l[r.nextInt(l.length)];
  }

  String fresh(String table) {
    final id = '${prefix[table]}${++n}';
    ids[table]!.add(id);
    return id;
  }

  Map<String, Object?> editValues(String table) {
    final out = <String, Object?>{};
    final cols = switch (table) {
      'areas' => ['name'],
      'projects' => ['name', 'description'],
      'tasks' => ['title', 'notes', 'due', 'status'],
      'subtasks' => ['title', 'done'],
      _ => <String>[],
    };
    final k = 1 + r.nextInt(min(3, cols.length));
    for (final c in ([...cols]..shuffle(r)).take(k)) {
      out[c] = switch (c) {
        'due' => r.nextInt(30),
        'status' => _statuses[r.nextInt(_statuses.length)],
        'done' => r.nextBool(),
        _ => '$c-${++text}',
      };
    }
    return out;
  }

  void create() {
    final d = dev();
    final roll = r.nextInt(100);
    if (roll < 8) {
      ops.add(CreateOp(d, 'areas', fresh('areas'), {'name': 'name-${++text}'}));
    } else if (roll < 22) {
      final area = r.nextInt(4) == 0 ? null : pick('areas');
      ops.add(CreateOp(d, 'projects', fresh('projects'), {
        'name': 'name-${++text}',
        'description': 'desc-${++text}',
        'area_id': area,
      }));
    } else if (roll < 56) {
      final project = r.nextInt(3) == 0 ? null : pick('projects');
      ops.add(CreateOp(d, 'tasks', fresh('tasks'), {
        'title': 'title-${++text}',
        'notes': 'note-${++text}',
        'due': r.nextInt(30),
        'status': _statuses[r.nextInt(_statuses.length)],
        'project_id': project,
      }));
    } else if (roll < 78) {
      final task = pick('tasks');
      if (task == null) return;
      ops.add(CreateOp(d, 'subtasks', fresh('subtasks'), {
        'title': 'title-${++text}',
        'done': false,
        'task_id': task,
      }));
    } else if (roll < 92) {
      ops.add(CreateOp(d, 'tags', fresh('tags'), {
        'name': _tagNames[r.nextInt(_tagNames.length)],
      }));
    } else {
      ops.add(LedgerAppendOp(
        d,
        fresh('ledger'),
        100 * (1 + r.nextInt(50)),
        'acct${r.nextInt(3)}',
        'cat${r.nextInt(4)}',
      ));
    }
  }

  for (var i = 0; i < length; i++) {
    final roll = r.nextInt(100);
    if (roll < 28) {
      create();
    } else if (roll < 50) {
      const tables = ['areas', 'projects', 'tasks', 'tasks', 'subtasks'];
      final table = tables[r.nextInt(tables.length)];
      final id = pick(table);
      if (id != null) ops.add(EditOp(dev(), table, id, editValues(table)));
    } else if (roll < 56) {
      const tables = ['projects', 'tasks', 'tasks', 'subtasks', 'subtasks'];
      final table = tables[r.nextInt(tables.length)];
      final id = pick(table);
      if (id != null) ops.add(DeleteOp(dev(), table, id));
    } else if (roll < 60) {
      final id = pick('subtasks');
      if (id != null) ops.add(ReviveOp(dev(), 'subtasks', id));
    } else if (roll < 68) {
      final task = pick('tasks');
      final tag = pick('tags');
      if (task != null && tag != null) ops.add(MemberAddOp(dev(), task, tag));
    } else if (roll < 72) {
      final task = pick('tasks');
      final tag = pick('tags');
      if (task != null && tag != null) {
        ops.add(MemberRemoveOp(dev(), task, tag));
      }
    } else if (roll < 86) {
      ops.add(SyncOp(dev()));
    } else if (!faults) {
      ops.add(AdvanceOp(1 + r.nextInt(5000)));
    } else if (roll < 90) {
      ops.add(AdvanceOp(r.nextInt(8) == 0
          ? 86400000 * (1 + r.nextInt(3))
          : 1 + r.nextInt(60000)));
    } else if (roll < 93) {
      ops.add(OfflineOp(dev(), r.nextBool()));
    } else if (roll < 96 && devices > 1) {
      final a = dev();
      final b = (a + 1 + r.nextInt(devices - 1)) % devices;
      ops.add(PartitionOp(a, b, r.nextBool()));
    } else if (roll < 98) {
      ops.add(ClockJumpOp(dev(), r.nextInt(120000) - 60000));
    } else {
      ops.add(ClockFreezeOp(dev(), r.nextBool()));
    }
  }
  return ops;
}

/// Delta-debugging: the smallest sub-list of [ops] that still makes [fails]
/// return true. Tries to drop large chunks first, then single ops.
Future<List<SimOp>> shrinkScenario(
  List<SimOp> ops,
  Future<bool> Function(List<SimOp>) fails,
) async {
  var current = [...ops];
  var chunk = current.length ~/ 2;
  while (chunk >= 1) {
    var removedAny = false;
    var start = 0;
    while (start < current.length) {
      final end = min(start + chunk, current.length);
      final candidate = [...current.sublist(0, start), ...current.sublist(end)];
      if (candidate.isNotEmpty && await fails(candidate)) {
        current = candidate;
        removedAny = true;
      } else {
        start = end;
      }
    }
    if (removedAny) continue; // same size again: removals can unlock more
    if (chunk == 1) break;
    chunk ~/= 2;
  }
  return current;
}
