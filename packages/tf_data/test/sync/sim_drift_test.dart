/// P2-T13: the tf_sync simulator and its oracles, run over real SQLite.
///
/// Each device is its own in-memory Drift database behind the real
/// repositories and a `SyncService`; the world around them (skewed clocks,
/// offline windows, partitions, duplicated and reordered delivery) is the
/// simulator's. Seeds are deterministic: `SIM_SEED=n` replays one,
/// `SIM_RUNS=n` scales the random suites.
library;

import 'dart:math';

import 'package:drift/drift.dart' show QueryRow, Variable;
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

/// The P4 life ops of one scenario: habits, routine, wellness, goals,
/// milestones, rituals and reviews. Symbolic ids `hb`, `ri`, `gl`, `kr`, `ms`
/// are minted here; an op on an id the device does not hold yet (or any more)
/// is skipped by the device, as with the base script's `t1`..`t12`.
///
/// There is deliberately no restore op for habits or goals: restoring a parent
/// with its children is not a synchronised operation (design D13), so a
/// random script that did it would diverge by design. The delete is generated;
/// its local undo is tested in the repository tests.
final class _LifeGen {
  _LifeGen(this.r, this.devices);

  final Random r;
  final int devices;
  var hb = 0, ri = 0, gl = 0, kr = 0, ms = 0, n = 0;

  /// Which device minted each symbolic id. A person mostly works on the device
  /// where the thing was made, so most follow-up ops go there; the rest go to
  /// a random device, which only has the row once a sync has delivered it.
  final Map<String, int> _maker = {};

  /// What the base script has made so far, so milestone and link ops name rows
  /// that exist: projects, tasks, and each project's tasks.
  final List<String> projects = [];
  final List<String> tasks = [];
  final Map<String, List<String>> projectTasks = {};
  final Map<String, String> _msProject = {};

  String _pick(String prefix, int count) =>
      '$prefix${1 + r.nextInt(count < 1 ? 1 : count)}';

  int _dev(String sym) {
    final maker = _maker[sym];
    return maker != null && r.nextInt(100) < 75 ? maker : r.nextInt(devices);
  }

  /// An op on the row [sym] names, usually on the device that made it.
  ExtOp _on(String sym, String kind, Map<String, Object?> params) =>
      ExtOp(_dev(sym), kind, params);

  /// A creation op: remembers the maker.
  ExtOp _make(String sym, String kind, Map<String, Object?> params) {
    final d = r.nextInt(devices);
    _maker[sym] = d;
    return ExtOp(d, kind, {'id': sym, ...params});
  }

  ExtOp _makeMilestone() {
    final withTasks = [
      for (final p in projects)
        if ((projectTasks[p] ?? const []).isNotEmpty) p,
    ];
    final pool = withTasks.isNotEmpty ? withTasks : projects;
    final project = pool.isEmpty ? 'p1' : pool[r.nextInt(pool.length)];
    final id = 'ms${++ms}';
    _msProject[id] = project;
    return _make(id, 'ms-new', {'project': project, 'name': 'milestone $ms'});
  }

  String _taskOfMilestone(String m) {
    final own = projectTasks[_msProject[m]] ?? const [];
    if (own.isNotEmpty) return own[r.nextInt(own.length)];
    return tasks.isEmpty ? 't1' : tasks[r.nextInt(tasks.length)];
  }

  ExtOp next() {
    int day() => r.nextInt(10);
    String text() => 'text-${++n}';
    String task() => tasks.isEmpty ? 't1' : tasks[r.nextInt(tasks.length)];
    String quarter() => '2026-Q${1 + r.nextInt(4)}';
    const times = ['21:30', '23:15', '00:45', '06:30', '07:10'];
    ExtOp loose(String kind, Map<String, Object?> p) =>
        ExtOp(r.nextInt(devices), kind, p);

    ExtOp habitOp(String kind, Map<String, Object?> Function() p) {
      final h = _pick('hb', hb);
      return _on(h, kind, {'habit': h, ...p()});
    }

    final table = <(int, ExtOp Function())>[
      (
        6,
        () => hb < 6
            ? _make('hb${++hb}', 'habit-new', {
                'name': 'habit $hb',
                'days': r.nextBool() ? '1234567' : '135',
              })
            : habitOp('habit-done', () => {'day': day()})
      ),
      (22, () => habitOp('habit-done', () => {'day': day()})),
      (7, () => habitOp('habit-undo', () => {'day': day()})),
      (4, () => habitOp('habit-skip', () => {'day': day(), 'reason': text()})),
      (2, () => habitOp('habit-unskip', () => {'day': day()})),
      (
        4,
        () => habitOp(
            'habit-edit',
            () => {
                  if (r.nextBool()) 'name': text() else 'desc': text(),
                  if (r.nextInt(3) == 0) 'remind': times[r.nextInt(5)],
                })
      ),
      (2, () => habitOp('habit-stack', () => {'after': _pick('hb', hb)})),
      (2, () => habitOp('habit-del', () => {})),
      (2, () => habitOp('habit-challenge', () => {'day': day(), 'n': ++n})),
      (
        2,
        () => ri < 4
            ? _make('ri${++ri}', 'routine-new',
                {'name': 'item $ri', 'counter': r.nextBool()})
            : () {
                final i = _pick('ri', ri);
                return _on(i, 'routine-inc', {'item': i, 'day': day()});
              }()
      ),
      (
        6,
        () {
          final i = _pick('ri', ri);
          return _on(i, 'routine-set',
              {'item': i, 'day': day(), 'value': r.nextInt(12)});
        }
      ),
      (
        4,
        () {
          final i = _pick('ri', ri);
          return _on(i, 'routine-inc', {'item': i, 'day': day()});
        }
      ),
      (
        1,
        () {
          final i = _pick('ri', ri);
          return _on(i, 'routine-del', {'item': i});
        }
      ),
      (
        6,
        () => loose('mood', {
              'day': day(),
              'level': 1 + r.nextInt(5),
              if (r.nextBool()) 'note': text(),
            })
      ),
      (1, () => loose('mood-clear', {'day': day()})),
      (
        4,
        () => loose('sleep', {
              'day': day(),
              'bed': times[r.nextInt(5)],
              'wake': times[r.nextInt(5)],
              if (r.nextBool()) 'q': 1 + r.nextInt(5),
              if (r.nextBool()) 'notes': text(),
            })
      ),
      (
        4,
        () => loose('grat', {'day': day(), 'pos': r.nextInt(3), 'text': text()})
      ),
      (3, () => loose('water', {'day': day(), 'n': r.nextInt(12)})),
      (2, () => loose('steps', {'day': day(), 'n': r.nextInt(20000)})),
      (
        3,
        () => gl < 5
            ? _make('gl${++gl}', 'goal-new',
                {'title': 'goal $gl', 'quarter': quarter()})
            : () {
                final k = _pick('kr', kr);
                return _on(k, 'kr-set', {'kr': k, 'value': r.nextInt(30)});
              }()
      ),
      (
        4,
        () {
          final g = _pick('gl', gl);
          return _on(g, 'goal-edit', {
            'goal': g,
            if (r.nextBool()) 'title': text() else 'quarter': quarter(),
            if (r.nextInt(4) == 0)
              'status': const ['active', 'achieved', 'abandoned'][r.nextInt(3)],
          });
        }
      ),
      (
        7,
        () {
          final g = _pick('gl', gl);
          final id = 'kr${++kr}';
          final d = _dev(g);
          _maker[id] = d;
          return ExtOp(d, 'kr-new', {
            'id': id,
            'goal': g,
            'title': text(),
            'target': 5 + r.nextInt(50),
          });
        }
      ),
      (
        6,
        () {
          final k = _pick('kr', kr);
          return _on(k, 'kr-set', {'kr': k, 'value': r.nextInt(60)});
        }
      ),
      (
        6,
        () {
          final g = _pick('gl', gl);
          return _on(
              g,
              'goal-link',
              r.nextBool()
                  ? {'goal': g, 'task': task()}
                  : {'goal': g, 'habit': _pick('hb', hb)});
        }
      ),
      (
        2,
        () {
          final g = _pick('gl', gl);
          return _on(g, 'goal-unlink', {'goal': g, 'task': task()});
        }
      ),
      (
        1,
        () {
          final g = _pick('gl', gl);
          return _on(g, 'goal-del', {'goal': g});
        }
      ),
      (
        4,
        () => ms < 4
            ? _makeMilestone()
            : () {
                final m = _pick('ms', ms);
                return _on(
                    m, 'ms-link', {'ms': m, 'task': _taskOfMilestone(m)});
              }()
      ),
      (
        2,
        () {
          final m = _pick('ms', ms);
          return _on(m, 'ms-edit', {
            'ms': m,
            if (r.nextBool()) 'name': text() else 'due': day(),
            if (r.nextInt(4) == 0)
              'status': const [
                'upcoming',
                'in_progress',
                'completed'
              ][r.nextInt(3)],
          });
        }
      ),
      (
        5,
        () {
          final m = _pick('ms', ms);
          return _on(m, 'ms-link', {'ms': m, 'task': _taskOfMilestone(m)});
        }
      ),
      (1, () => loose('ms-unlink', {'task': task()})),
      (
        1,
        () {
          final m = _pick('ms', ms);
          return _on(m, 'ms-del', {'ms': m});
        }
      ),
      (
        4,
        () => loose('ritual', {
              'kind': r.nextBool() ? 'morning' : 'evening',
              'day': r.nextInt(4),
              if (r.nextBool()) 'intention': text() else 'reflection': text(),
              'step': r.nextInt(5),
            })
      ),
      (
        1,
        () => loose('ritual-done',
            {'kind': r.nextBool() ? 'morning' : 'evening', 'day': r.nextInt(4)})
      ),
      (
        1,
        () => loose('ritual-discard',
            {'kind': r.nextBool() ? 'morning' : 'evening', 'day': r.nextInt(4)})
      ),
      (
        3,
        () => loose('review', {
              'week': r.nextInt(3),
              'reflection': text(),
              'step': r.nextInt(5),
            })
      ),
      (1, () => loose('review-done', {'week': r.nextInt(3)})),
    ];
    final total = table.fold<int>(0, (a, e) => a + e.$1);
    var roll = r.nextInt(total);
    for (final (weight, build) in table) {
      if (roll < weight) return build();
      roll -= weight;
    }
    throw StateError('unreachable');
  }
}

/// The P5 ops of one scenario: note folders, notes (bodies, versions, tags,
/// task links), the reading list and templates. Symbolic ids `nf`, `nt`, `rd`,
/// `tp` are minted here; tags are the base script's `g1`.., tasks its `t1`... An
/// op on an id the device does not hold yet (or any more) is skipped.
///
/// There is no restore of a deleted note in the random scripts, for the same
/// reason as habits and goals (design D13): restoring a parent with its
/// children is a local undo, not a synchronised operation.
final class _NotesGen {
  _NotesGen(this.r, this.devices);

  final Random r;
  final int devices;
  var nf = 0, nt = 0, rd = 0, tp = 0, n = 0;
  final Map<String, int> _maker = {};

  String _pick(String prefix, int count) =>
      '$prefix${1 + r.nextInt(count < 1 ? 1 : count)}';

  int _dev(String sym) {
    final maker = _maker[sym];
    return maker != null && r.nextInt(100) < 75 ? maker : r.nextInt(devices);
  }

  ExtOp _on(String sym, String kind, Map<String, Object?> params) =>
      ExtOp(_dev(sym), kind, params);

  ExtOp _make(String sym, String kind, Map<String, Object?> params) {
    final d = r.nextInt(devices);
    _maker[sym] = d;
    return ExtOp(d, kind, {'id': sym, ...params});
  }

  ExtOp next() {
    String text() => 'words ${++n} alpha${r.nextInt(5)}';
    // The first few tags and tasks are the ones the base script makes early and
    // every device soon holds, so memberships and links actually happen.
    // Tags are named from a tiny pool, so two devices often make the same one
    // (and the duplicate-tag merge has notes and reading items to move).
    String tag() => const ['alpha', 'beta', 'gamma'][r.nextInt(3)];
    String task() => 't${1 + r.nextInt(4)}';
    String? maybe(String? s) => r.nextInt(3) == 0 ? s : null;
    ExtOp loose(String kind, Map<String, Object?> p) =>
        ExtOp(r.nextInt(devices), kind, p);

    ExtOp noteOp(String kind, Map<String, Object?> Function() p) {
      final id = _pick('nt', nt);
      return _on(id, kind, {'note': id, ...p()});
    }

    ExtOp readOp(String kind, Map<String, Object?> Function() p) {
      final id = _pick('rd', rd);
      return _on(id, kind, {'item': id, ...p()});
    }

    ExtOp tmplOp(String kind, Map<String, Object?> Function() p) {
      final id = _pick('tp', tp);
      return _on(id, kind, {'tpl': id, ...p()});
    }

    ExtOp folderOp(String kind, Map<String, Object?> Function() p) {
      final id = _pick('nf', nf);
      return _on(id, kind, {'folder': id, ...p()});
    }

    final table = <(int, ExtOp Function())>[
      (
        6,
        () => nt < 10
            ? _make('nt${++nt}', 'note-new', {
                'title': 'note $nt',
                'text': text(),
                'folder': nf > 0 && r.nextBool() ? _pick('nf', nf) : null,
                'link': nt > 1 ? maybe(_pick('nt', nt - 1)) : null,
                'linkTask': maybe(task()),
              })
            : noteOp('note-save', () => {'text': text()})
      ),
      (
        24,
        () => noteOp(
            'note-save',
            () => {
                  'text': text(),
                  'manual': r.nextInt(8) == 0,
                  'link': maybe(_pick('nt', nt)),
                  'linkTask': maybe(task()),
                })
      ),
      (5, () => noteOp('note-title', () => {'title': 'title ${++n}'})),
      (3, () => noteOp('note-pin', () => {'pinned': r.nextBool()})),
      (
        5,
        () => noteOp(
            'note-move',
            () => {
                  'folder':
                      r.nextInt(4) == 0 || nf == 0 ? null : _pick('nf', nf),
                })
      ),
      (16, () => noteOp('note-tag', () => {'tagName': tag()})),
      (4, () => noteOp('note-untag', () => {'tagName': tag()})),
      (10, () => noteOp('note-link', () => {'task': task()})),
      (2, () => noteOp('note-unlink', () => {'task': task()})),
      (3, () => noteOp('note-snap', () => {})),
      (2, () => noteOp('note-restore-version', () => {'n': r.nextInt(50)})),
      (3, () => noteOp('note-del', () => {})),
      (
        4,
        () => nf < 5
            ? _make('nf${++nf}', 'nfolder-new', {
                'name': 'folder $nf',
                'parent': nf > 1 && r.nextBool() ? _pick('nf', nf - 1) : null,
              })
            : folderOp('nfolder-rename', () => {'name': 'folder ${++n}'})
      ),
      (
        4,
        () => folderOp(
            'nfolder-move',
            () => {
                  'parent':
                      r.nextInt(4) == 0 || nf == 0 ? null : _pick('nf', nf),
                })
      ),
      (2, () => folderOp('nfolder-rename', () => {'name': 'folder ${++n}'})),
      (2, () => folderOp('nfolder-del', () => {})),
      (
        4,
        () => rd < 8
            ? _make('rd${++rd}', 'read-new', {
                'title': 'read $rd',
                'url': r.nextBool() ? 'https://example.com/$rd' : 'not a url',
                'est': r.nextBool() ? 10 + r.nextInt(50) : null,
              })
            : readOp('read-edit', () => {'title': 'read ${++n}'})
      ),
      (
        6,
        () => readOp(
            'read-status',
            () => {
                  'status': const [
                    'toRead',
                    'reading',
                    'read',
                    'abandoned'
                  ][r.nextInt(4)],
                  'rating': 1 + r.nextInt(5),
                })
      ),
      (2, () => readOp('read-edit', () => {'notes': text()})),
      (10, () => readOp('read-tag', () => {'tagName': tag()})),
      (1, () => readOp('read-untag', () => {'tagName': tag()})),
      (1, () => readOp('read-convert', () => {})),
      (1, () => readOp('read-del', () => {})),
      (
        3,
        () => tp < 6
            ? _make('tp${++tp}', 'tmpl-new',
                {'name': 'template $tp', 'items': 1 + r.nextInt(4)})
            : tmplOp('tmpl-items', () => {'items': 1 + r.nextInt(4)})
      ),
      (
        2,
        () => tmplOp(
            'tmpl-items',
            () => {
                  'items': 1 + r.nextInt(4),
                  'tag': String.fromCharCode(97 + r.nextInt(3)),
                })
      ),
      (1, () => tmplOp('tmpl-edit', () => {'desc': text()})),
      (1, () => tmplOp('tmpl-edit', () => {'name': 'template ${++n}'})),
      (
        1,
        () => tp < 6
            ? _make('tp${++tp}', 'tmpl-dup', {
                'tpl': _pick('tp', tp - 1),
                'name': 'copy $tp',
              })
            : tmplOp('tmpl-del', () => {})
      ),
      (1, () => tmplOp('tmpl-del', () => {})),
      (2, () => loose('tmpl-seed', {})),
      (1, () => loose('tmpl-apply', {'day': r.nextInt(10)})),
    ];
    final total = table.fold<int>(0, (a, e) => a + e.$1);
    var roll = r.nextInt(total);
    for (final (weight, build) in table) {
      if (roll < weight) return build();
      roll -= weight;
    }
    throw StateError('unreachable');
  }
}

/// The P6 finance ops of one scenario: accounts, categories, transactions with
/// corrections, reversals and voids, transfers, savings, debts, budgets and
/// receipts. Symbolic ids `fa` accounts, `fc` categories, `fx` transactions
/// (a correction mints a new one), `ft` transfers, `fg` goals, `fk`
/// contributions, `fd` debts, `fp` repayments. An op on an id the device does
/// not hold yet (or whose rule says no) is skipped by the device.
///
/// The script never deletes an account (an account with records cannot be
/// deleted anyway; two devices racing a delete against a first record is a
/// different, named scenario) and never restores anything (a local undo).
final class _FinanceGen {
  _FinanceGen(this.r, this.devices);

  final Random r;
  final int devices;
  var fa = 0, fc = 0, fx = 0, ft = 0, fg = 0, fk = 0, fd = 0, fp = 0, n = 0;
  final Map<String, int> _maker = {};

  String _pick(String prefix, int count) =>
      '$prefix${1 + r.nextInt(count < 1 ? 1 : count)}';

  int _dev(String sym) {
    final maker = _maker[sym];
    return maker != null && r.nextInt(100) < 75 ? maker : r.nextInt(devices);
  }

  ExtOp _onPick(String prefix, int count, String kind, String key,
      Map<String, Object?> extra) {
    final sym = _pick(prefix, count);
    return ExtOp(_dev(sym), kind, {key: sym, ...extra});
  }

  /// A correction: the op runs where the corrected row was made (mostly) and
  /// mints [newPrefix][newN] for the replacement.
  ExtOp _corrective(String newPrefix, int newN, String prefix, int count,
      String kind, String key, Map<String, Object?> extra) {
    final sym = _pick(prefix, count);
    final id = '$newPrefix$newN';
    final d = _dev(sym);
    _maker[id] = d;
    return ExtOp(d, kind, {'id': id, key: sym, ...extra});
  }

  ExtOp _make(String sym, String kind, Map<String, Object?> params) {
    final d = r.nextInt(devices);
    _maker[sym] = d;
    return ExtOp(d, kind, {'id': sym, ...params});
  }

  int get _amount => 100 + r.nextInt(50000);
  int get _day => r.nextInt(40);

  ExtOp next() {
    // Something to spend from first.
    if (fa < 2) {
      return _make('fa${++fa}', 'fin-acct-new', {
        'name': 'account $fa',
        'kindName': fa.isEven ? 'bank' : 'cash',
        'opening': 100000 + r.nextInt(900000),
      });
    }
    if (fc < 2) {
      return _make('fc${++fc}', 'fin-cat-new', {
        'name': 'category $fc',
        'kindName': 'expense',
      });
    }
    final table = <(int, ExtOp Function())>[
      (
        10,
        () => _make('fx${++fx}', 'fin-tx-new', {
              'acct': _pick('fa', fa),
              'type': r.nextInt(100) < 75 ? 'expense' : 'income',
              'amount': _amount,
              'day': _day,
              'cat': r.nextInt(100) < 60 ? _pick('fc', fc) : null,
              'desc': r.nextBool() ? 'tx ${++n}' : null,
            })
      ),
      (
        4,
        () => _corrective('fx', ++fx, 'fx', fx - 1, 'fin-tx-correct', 'tx', {
              'amount': _amount,
              'day': _day,
            })
      ),
      (3, () => _onPick('fx', fx, 'fin-tx-reverse', 'tx', {'day': _day})),
      (2, () => _onPick('fx', fx, 'fin-tx-void', 'tx', const {})),
      (1, () => _onPick('fx', fx, 'fin-tx-unvoid', 'tx', const {})),
      (
        2,
        () => _onPick('fx', fx, 'fin-tx-note', 'tx', {
              'desc': 'note ${++n}',
              'cat': r.nextBool() ? _pick('fc', fc) : null
            })
      ),
      (
        4,
        () => _make('ft${++ft}', 'fin-xfer-new', {
              'from': _pick('fa', fa),
              'to': _pick('fa', fa),
              'amount': _amount,
              'fee': r.nextInt(100) < 30 ? 10 + r.nextInt(200) : null,
              'day': _day,
            })
      ),
      (
        1,
        () =>
            _corrective('ft', ++ft, 'ft', ft - 1, 'fin-xfer-correct', 'xfer', {
              'amount': _amount,
              'day': _day,
            })
      ),
      (1, () => _onPick('ft', ft, 'fin-xfer-reverse', 'xfer', {'day': _day})),
      (1, () => _onPick('ft', ft, 'fin-xfer-void', 'xfer', const {})),
      (
        1,
        () => _make('fg${++fg}', 'fin-goal-new', {
              'name': 'goal $fg',
              'target': 100000 + r.nextInt(900000),
            })
      ),
      (
        4,
        () => _make('fk${++fk}', 'fin-contrib', {
              'goal': _pick('fg', fg),
              'acct': r.nextInt(100) < 70 ? _pick('fa', fa) : null,
              'amount': _amount,
              'withdraw': r.nextInt(100) < 20,
              'day': _day,
            })
      ),
      (1, () => _onPick('fk', fk, 'fin-contrib-void', 'c', const {})),
      (1, () => _onPick('fk', fk, 'fin-contrib-reverse', 'c', {'day': _day})),
      (
        1,
        () => _make('fd${++fd}', 'fin-debt-new', {
              'direction': r.nextBool() ? 'lent' : 'borrowed',
              'original': 50000 + r.nextInt(500000),
              'person': 'person $fd',
              'day': _day,
            })
      ),
      (
        4,
        () => _make('fp${++fp}', 'fin-repay', {
              'debt': _pick('fd', fd),
              'acct': r.nextInt(100) < 70 ? _pick('fa', fa) : null,
              'amount': _amount,
              'day': _day,
            })
      ),
      (1, () => _onPick('fp', fp, 'fin-repay-void', 'r', const {})),
      (1, () => _onPick('fp', fp, 'fin-repay-reverse', 'r', {'day': _day})),
      (
        3,
        () => ExtOp(r.nextInt(devices), 'fin-budget', {
              'cat': _pick('fc', fc),
              'month': r.nextInt(3),
              // Two devices that set the same month write the same row.
              'limit': 10000 * (1 + r.nextInt(20)),
            })
      ),
      (
        1,
        () => ExtOp(r.nextInt(devices), 'fin-budget-rm', {
              'cat': _pick('fc', fc),
              'month': r.nextInt(3),
            })
      ),
      (3, () => _onPick('fx', fx, 'fin-receipt', 'tx', {'blob': r.nextInt(4)})),
      (1, () => _onPick('fx', fx, 'fin-receipt-detach', 'tx', const {})),
      (
        1,
        () => ExtOp(r.nextInt(devices), 'fin-acct-edit', {
              'acct': _pick('fa', fa),
              'name': 'renamed ${++n}',
            })
      ),
      (
        1,
        () => _make('fc${++fc}', 'fin-cat-new', {
              'name': 'category $fc',
              'kindName': r.nextBool() ? 'expense' : 'income',
            })
      ),
      (
        1,
        () => ExtOp(r.nextInt(devices), 'fin-cat-del', {'cat': _pick('fc', fc)})
      ),
    ];
    final total = table.fold<int>(0, (a, e) => a + e.$1);
    var roll = r.nextInt(total);
    for (final (weight, build) in table) {
      if (roll < weight) return build();
      roll -= weight;
    }
    throw StateError('unreachable');
  }
}

/// The P7 ops of one scenario (schema v9): custom fields, people, votes,
/// relations, sprints and story points, the whiteboard, the RPG record
/// (awards, hard mode, the profile, the 66-day program), automation and the
/// activity log, student mode and dashboard widgets. Symbolic ids `cf`, `pp`,
/// `sp`, `wb`, `el`, `pg`, `ar`, `tg`, `sj`, `as`, `ex`, `sl`, `dw`. Tasks are
/// the base script's `t…`; an op on an id the device does not hold yet (or has
/// deleted) is skipped by the device, so every device works from what it has.
final class _P7Gen {
  _P7Gen(this.r, this.devices, this.tasks, this.tasksBy);

  final Random r;
  final int devices;
  final List<String> tasks;

  /// The tasks each device made itself, so an op on a task usually runs where
  /// the task is.
  final Map<int, List<String>> tasksBy;
  var cf = 0, pp = 0, sp = 0, wb = 0, el = 0, pg = 0, ar = 0, tg = 0;
  var sj = 0, asn = 0, ex = 0, sl = 0, dw = 0, n = 0;
  final Map<String, int> _maker = {};

  String _pick(String prefix, int count) =>
      '$prefix${1 + r.nextInt(count < 1 ? 1 : count)}';

  String get _task => tasks.isEmpty ? 't1' : tasks[r.nextInt(tasks.length)];

  /// An op on a task, on the device that made the task (mostly).
  ExtOp _taskOp(
    String kind,
    Map<String, Object?> Function(String task) build,
  ) {
    final task = _task;
    var device = r.nextInt(devices);
    if (r.nextInt(100) < 80) {
      for (final e in tasksBy.entries) {
        if (e.value.contains(task)) device = e.key;
      }
    }
    return ExtOp(device, kind, build(task));
  }

  int _dev(String sym) {
    final maker = _maker[sym];
    return maker != null && r.nextInt(100) < 75 ? maker : r.nextInt(devices);
  }

  ExtOp _make(String sym, String kind, Map<String, Object?> params) {
    final d = r.nextInt(devices);
    _maker[sym] = d;
    return ExtOp(d, kind, {'id': sym, ...params});
  }

  ExtOp _on(String sym, String kind, Map<String, Object?> params) =>
      ExtOp(_dev(sym), kind, params);

  ExtOp _any(String kind, Map<String, Object?> params) =>
      ExtOp(r.nextInt(devices), kind, params);

  int get _day => r.nextInt(30);

  static const _relationKinds = [
    'related',
    'duplicate',
    'parent_of',
    'blocked_by',
  ];

  ExtOp next() {
    // Something to act on first, so most ops find their target.
    if (cf < 2) {
      return _make('cf${++cf}', 'p7-field-new', {
        'name': 'field $cf',
        'type': const ['text', 'number'][cf % 2],
      });
    }
    if (pp < 2) {
      return _make('pp${++pp}', 'p7-person-new', {'name': 'person $pp'});
    }
    if (sp < 2) {
      return _make('sp${++sp}', 'p7-sprint-new', {
        'name': 'sprint $sp',
        'day': 14 * sp,
      });
    }
    if (wb < 1) {
      return _make('wb${++wb}', 'p7-wb-new', {'name': 'board $wb'});
    }
    if (el < 3) {
      return _make('el${++el}', 'p7-el-new', {
        'board': 'wb1',
        'kindName': 'sticky',
        'x': r.nextInt(500),
        'y': r.nextInt(500),
        'content': 'note ${++n}',
      });
    }
    if (pg < 1) {
      return _make('pg${++pg}', 'p7-prog-new', {'day': 0});
    }
    if (ar < 1) {
      return _make('ar${++ar}', 'p7-rule-new', {'name': 'rule $ar'});
    }
    if (sj < 1) {
      return _make('sj${++sj}', 'p7-subj-new', {'name': 'subject $sj'});
    }
    final table = <(int, ExtOp Function())>[
      // custom fields
      (
        2,
        () => _make('cf${++cf}', 'p7-field-new', {
              'name': 'field $cf',
              'type': const [
                'text',
                'number',
                'select',
                'rating'
              ][r.nextInt(4)],
            })
      ),
      (
        1,
        () => _on(_pick('cf', cf), 'p7-field-edit', {
              'field': _pick('cf', cf),
              'name': 'renamed ${++n}',
            })
      ),
      (
        8,
        () => _taskOp(
            'p7-field-set',
            (task) => {
                  'field': _pick('cf', cf),
                  'task': task,
                  'value': 'v${r.nextInt(4)}',
                })
      ),
      (
        4,
        () => _taskOp('p7-field-clear',
            (task) => {'field': _pick('cf', cf), 'task': task})
      ),
      (1, () => _any('p7-field-del', {'field': _pick('cf', cf)})),
      // people
      (2, () => _make('pp${++pp}', 'p7-person-new', {'name': 'person $pp'})),
      (
        6,
        () => _taskOp(
            'p7-assign',
            (task) => {
                  'task': task,
                  'person': r.nextInt(100) < 85 ? _pick('pp', pp) : null,
                })
      ),
      (1, () => _any('p7-person-del', {'person': _pick('pp', pp)})),
      // votes (a small pool of voters so devices collide on the same row)
      (
        6,
        () => _taskOp(
            'p7-vote', (task) => {'task': task, 'voter': 'v${r.nextInt(3)}'})
      ),
      (
        3,
        () => _taskOp(
            'p7-unvote', (task) => {'task': task, 'voter': 'v${r.nextInt(3)}'})
      ),
      // relations
      (
        6,
        () => _taskOp(
            'p7-rel',
            (task) => {
                  'a': task,
                  'b': _task,
                  'kind': _relationKinds[r.nextInt(4)],
                })
      ),
      (
        2,
        () => _taskOp(
            'p7-unrel',
            (task) => {
                  'a': task,
                  'b': _task,
                  'kind': _relationKinds[r.nextInt(4)],
                })
      ),
      // sprints
      (
        2,
        () => _make(
            'sp${++sp}', 'p7-sprint-new', {'name': 'sprint $sp', 'day': _day})
      ),
      (
        7,
        () => _taskOp('p7-sprint-add',
            (task) => {'sprint': _pick('sp', sp), 'task': task})
      ),
      (
        2,
        () => _taskOp(
            'p7-sprint-rm', (task) => {'sprint': _pick('sp', sp), 'task': task})
      ),
      (1, () => _any('p7-sprint-start', {'sprint': _pick('sp', sp)})),
      (1, () => _any('p7-sprint-done', {'sprint': _pick('sp', sp)})),
      (1, () => _any('p7-sprint-del', {'sprint': _pick('sp', sp)})),
      (
        4,
        () => _taskOp(
            'p7-points',
            (task) => {
                  'task': task,
                  'points': const [null, 1, 2, 3, 5, 8, 13][r.nextInt(7)],
                })
      ),
      // whiteboard
      (2, () => _make('wb${++wb}', 'p7-wb-new', {'name': 'board $wb'})),
      (
        6,
        () => _make('el${++el}', 'p7-el-new', {
              'board': _pick('wb', wb),
              'kindName': const [
                'sticky',
                'rectangle',
                'text',
                'ellipse'
              ][r.nextInt(4)],
              'x': r.nextInt(500),
              'y': r.nextInt(500),
              'content': 'note ${++n}',
            })
      ),
      (
        5,
        () => _on(_pick('el', el), 'p7-el-edit', {
              'el': _pick('el', el),
              if (r.nextBool()) 'x': r.nextInt(500),
              if (r.nextBool()) 'y': r.nextInt(500),
              if (r.nextInt(3) == 0) 'content': 'edit ${++n}',
            })
      ),
      (2, () => _any('p7-el-front', {'el': _pick('el', el)})),
      (1, () => _any('p7-el-back', {'el': _pick('el', el)})),
      (1, () => _any('p7-el-del', {'el': _pick('el', el)})),
      (1, () => _any('p7-wb-del', {'board': _pick('wb', wb)})),
      // the RPG record: a small pool of habits and days, so devices award the
      // same event and take it back
      (
        6,
        () =>
            _any('p7-award', {'habit': 'h${r.nextInt(4)}', 'day': r.nextInt(6)})
      ),
      (
        3,
        () => _any(
            'p7-unaward', {'habit': 'h${r.nextInt(4)}', 'day': r.nextInt(6)})
      ),
      (2, () => _any('p7-login', const {})),
      (1, () => _any('p7-hardmode', {'on': r.nextBool()})),
      (
        2,
        () => _any('p7-profile', {
              if (r.nextBool()) 'name': 'hero ${r.nextInt(3)}',
              if (r.nextBool())
                'avatar': r.nextBool() ? null : 'a${r.nextInt(3)}',
            })
      ),
      (1, () => _make('pg${++pg}', 'p7-prog-new', {'day': 0})),
      (
        6,
        () => _any('p7-prog-in', {
              'prog': _pick('pg', pg),
              'day': r.nextInt(6),
              if (r.nextBool()) 'note': 'day note ${++n}',
            })
      ),
      (
        2,
        () => _any('p7-prog-note', {
              'prog': _pick('pg', pg),
              'n': 1 + r.nextInt(6),
              'note': r.nextBool() ? null : 'edited ${++n}',
            })
      ),
      (1, () => _any('p7-prog-reset', {'prog': _pick('pg', pg)})),
      // automation and the activity log
      (2, () => _make('ar${++ar}', 'p7-rule-new', {'name': 'rule $ar'})),
      (
        2,
        () => _any('p7-rule-edit', {
              'rule': _pick('ar', ar),
              if (r.nextBool()) 'name': 'rule ${++n}',
              if (r.nextBool()) 'enabled': r.nextBool(),
            })
      ),
      (1, () => _any('p7-rule-del', {'rule': _pick('ar', ar)})),
      (
        6,
        () => _any('p7-log', {
              'rule': _pick('ar', ar),
              'event': r.nextInt(5),
              'failed': r.nextInt(4) == 0,
              'day': _day,
            })
      ),
      (
        1,
        () => _make('tg${++tg}', 'p7-trigger-new',
            {'name': 'trig $tg', 'minute': r.nextInt(1440)})
      ),
      (
        1,
        () => _any('p7-trigger-edit',
            {'trigger': _pick('tg', tg), 'enabled': r.nextBool()})
      ),
      (3, () => _any('p7-activity', {'n': ++n})),
      // student mode and the dashboard
      (2, () => _make('sj${++sj}', 'p7-subj-new', {'name': 'subject $sj'})),
      (
        2,
        () => _any('p7-subj-edit', {
              'subj': _pick('sj', sj),
              if (r.nextBool()) 'name': 'subject ${++n}',
              if (r.nextBool())
                'letter':
                    r.nextBool() ? null : const ['A', 'B', 'C'][r.nextInt(3)],
            })
      ),
      (1, () => _any('p7-subj-del', {'subj': _pick('sj', sj)})),
      (
        4,
        () => _make('as${++asn}', 'p7-assn-new', {
              'subj': _pick('sj', sj),
              'name': 'hw $asn',
              'day': _day,
            })
      ),
      (
        3,
        () => _any('p7-assn-edit', {
              'assn': _pick('as', asn),
              if (r.nextBool()) 'done': r.nextBool(),
              if (r.nextBool()) 'grade': r.nextBool() ? null : r.nextInt(10001),
            })
      ),
      (
        2,
        () => _make(
            'ex${++ex}', 'p7-exam-new', {'subj': _pick('sj', sj), 'day': _day})
      ),
      (
        6,
        () => _make('sl${++sl}', 'p7-study', {
              'subj': _pick('sj', sj),
              'minutes': 10 + r.nextInt(100),
              'day': _day,
            })
      ),
      (1, () => _any('p7-study-rm', {'log': _pick('sl', sl)})),
      (
        2,
        () => _make('dw${++dw}', 'p7-widget-new', {
              'kindName': const [
                'today',
                'focus',
                'quick_add',
                'note'
              ][r.nextInt(4)],
            })
      ),
      (
        1,
        () => _any('p7-widget-edit', {
              'w': _pick('dw', dw),
              'size': const ['small', 'medium', 'large'][r.nextInt(3)],
            })
      ),
      (2, () => _any('p7-widget-front', {'w': _pick('dw', dw)})),
      (1, () => _any('p7-widget-del', {'w': _pick('dw', dw)})),
    ];
    final total = table.fold<int>(0, (a, e) => a + e.$1);
    var roll = r.nextInt(total);
    for (final (weight, build) in table) {
      if (roll < weight) return build();
      roll -= weight;
    }
    throw StateError('unreachable');
  }
}

/// The random scenario of [seed]: the simulator's tree, tag and membership
/// script plus recurrence rules and reminders on the tasks it makes, and
/// (from an independent stream, so the older ops of a seed never change) the
/// P3 time ops and the P4 life ops.
List<SimOp> driftScenario(int seed, {int length = 80, int devices = 3}) {
  final base = generateScenario(seed, devices: devices, length: length);
  final r = Random(seed * 7919 + 13);
  final time = Random(seed * 104729 + 31);
  final life = _LifeGen(Random(seed * 130003 + 57), devices);
  final lifeGate = Random(seed * 130043 + 59);
  // A fourth, independent stream for the P5 ops (notes, reading, templates).
  final notesGen = _NotesGen(Random(seed * 150001 + 71), devices);
  final notesGate = Random(seed * 150011 + 73);
  // A fifth stream for the P6 finance ops.
  final finance = _FinanceGen(Random(seed * 170003 + 83), devices);
  final financeGate = Random(seed * 170021 + 89);
  // A sixth stream for the P7 ops (schema v9).
  final p7Tasks = <int, List<String>>{};
  final p7 = _P7Gen(Random(seed * 190007 + 97), devices, life.tasks, p7Tasks);
  final p7Gate = Random(seed * 190031 + 101);
  final out = <SimOp>[];
  var reminder = 0;
  var timeOps = 0;
  for (final op in base) {
    out.add(op);
    if (op is CreateOp && op.table == 'projects') life.projects.add(op.id);
    if (op is CreateOp && op.table == 'tasks') {
      life.tasks.add(op.id);
      p7Tasks.putIfAbsent(op.device, () => []).add(op.id);
      final project = op.values['project_id'];
      if (project is String) {
        life.projectTasks.putIfAbsent(project, () => []).add(op.id);
      }
    }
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
    // The P4 stream is drawn after the P3 one, from its own generator, so every
    // older op of every seed is unchanged.
    if (lifeGate.nextInt(100) < 40) out.add(life.next());
    if (notesGate.nextInt(100) < 35) out.add(notesGen.next());
    if (financeGate.nextInt(100) < 45) out.add(finance.next());
    if (p7Gate.nextInt(100) < 80) out.add(p7.next());
  }
  return out;
}

/// The finance tables the P6 simulation covers.
const financeTables = [
  'accounts',
  'finance_categories',
  'transactions',
  'transfers',
  'savings_goals',
  'savings_contributions',
  'debts',
  'debt_repayments',
  'budgets',
  'files',
  'transaction_receipts',
];

/// The P7 tables the simulation covers (schema v9).
const p7Tables = [
  'custom_field_defs',
  'custom_field_values',
  'assignees',
  'task_votes',
  'task_relations',
  'sprints',
  'sprint_tasks',
  'whiteboards',
  'whiteboard_elements',
  'xp_events',
  'badges',
  'rpg_cards',
  'rpg_profiles',
  'rpg_programs',
  'rpg_program_days',
  'automation_rules',
  'automation_logs',
  'scheduled_triggers',
  'activity_log',
  'subjects',
  'assignments',
  'exams',
  'study_logs',
  'dashboard_widgets',
];

/// What the P7 read models say on one device: the award fold (total XP, level,
/// per-stat XP, shields, awards in force), the badges and cards, the vote
/// counts, hard mode, the 66-day programs' progress and the student summary.
/// Compared across devices after a settle.
Future<Map<String, Object?>> p7Fingerprint(Peer p) async {
  final today = LocalDate(2026, 2, 1);
  final state = await p.awards.characterState(today: today);
  final out = <String, Object?>{
    'xp': state.totalXp,
    'level': state.level,
    'shields': state.shields,
    'combo': state.combo,
    'effective': state.ledger.effective.length,
    'stats': {
      for (final e in state.ledger.statTotals.entries) e.key.dbValue: e.value
    },
    'badges': (state.badges.toList()..sort()),
    'cards': (state.cards.toList()..sort()),
    'hardMode': [
      state.hardMode.enabled,
      state.hardMode.lives,
      state.hardMode.cleanDayStreak,
    ],
    'votes': (await p.votes.counts()),
    'profile': [state.profile?.displayName, state.profile?.avatar],
  };
  final programs = <String, Object?>{};
  for (final prog in await p.programs.history()) {
    final v = (await p.programs.viewOf(prog.id))!;
    final pr = v.progress(today);
    programs[prog.id] = [pr.checkedDays, pr.currentStreak, pr.longestStreak];
  }
  out['programs'] = programs;
  final s = await StudentReader(p.db).summary(today: today);
  out['student'] = [
    s.gpa,
    s.projectedGpa,
    s.creditsCompletedTenths,
    s.study.totalMinutes
  ];
  return out;
}

/// Every balance, savings progress and debt position of a device, as integers
/// keyed by what they describe. Compared across devices after a settle.
Future<Map<String, int>> ledgerFingerprint(Peer p) async {
  final out = <String, int>{};
  final read = await p.ledger.allBalances();
  for (final e in (read.balances ?? const <String, Money>{}).entries) {
    out['account ${e.key}'] = e.value.minorUnits;
  }
  for (final r in await p.db
      .customSelect('SELECT id FROM savings_goals WHERE deleted_at IS NULL')
      .get()) {
    final id = r.read<String>('id');
    out['saved $id'] = (await p.savings.progress(id, LocalDate(2026, 12, 31)))
        .saved
        .minorUnits;
  }
  for (final r in await p.db
      .customSelect('SELECT id FROM debts WHERE deleted_at IS NULL')
      .get()) {
    final id = r.read<String>('id');
    final pos = await p.debts.position(id);
    out['remaining $id'] = pos.remaining.minorUnits;
    out['paid $id'] = pos.paid.minorUnits;
  }
  return out;
}

/// Account balances folded straight from the rows, with the rules written out
/// again here and none of the read model's code: opening plus every row that
/// counts (not voided, not corrected, not a loser of a concurrent correction).
Future<Map<String, int>> foldBalances(Peer p) async {
  final db = p.db;
  final bal = <String, int>{
    for (final r in await db
        .customSelect('SELECT id, opening_balance_minor AS o FROM accounts '
            'WHERE deleted_at IS NULL')
        .get())
      r.read<String>('id'): r.read<int>('o'),
  };
  void add(String? account, int delta) {
    if (account == null || !bal.containsKey(account)) return;
    bal[account] = bal[account]! + delta;
  }

  Future<List<QueryRow>> counting(String table, String columns) async {
    final dead = (await effectiveSuperseders(db, table)).keys.toSet();
    final rows = await db
        .customSelect(
            'SELECT id, $columns FROM $table WHERE deleted_at IS NULL '
            'AND voided_at IS NULL AND superseded_by_id IS NULL')
        .get();
    return [
      for (final r in rows)
        if (!dead.contains(r.read<String>('id'))) r,
    ];
  }

  for (final r in await counting(
      'transactions', 'account_id AS a, entry_type AS t, amount_minor AS m')) {
    add(r.read<String>('a'),
        r.read<String>('t') == 'income' ? r.read<int>('m') : -r.read<int>('m'));
  }
  for (final r in await counting(
      'transfers',
      'from_account_id AS f, to_account_id AS t, amount_minor AS m, '
          'fee_minor AS fee, fee_account_id AS fa')) {
    add(r.read<String>('f'), -r.read<int>('m'));
    add(r.read<String>('t'), r.read<int>('m'));
    add(r.read<String?>('fa') ?? r.read<String>('f'), -r.read<int>('fee'));
  }
  for (final r in await counting('savings_contributions',
      'account_id AS a, kind AS k, amount_minor AS m')) {
    add(
        r.read<String?>('a'),
        r.read<String>('k') == 'contribution'
            ? -r.read<int>('m')
            : r.read<int>('m'));
  }
  final direction = {
    for (final r
        in await db.customSelect('SELECT id, direction FROM debts').get())
      r.read<String>('id'): r.read<String>('direction'),
  };
  for (final r in await counting('debt_repayments',
      'account_id AS a, debt_id AS d, kind AS k, amount_minor AS m')) {
    final lent = direction[r.read<String>('d')] == 'lent';
    final payment = r.read<String>('k') == 'payment';
    final inwards = lent == payment;
    add(r.read<String?>('a'), inwards ? r.read<int>('m') : -r.read<int>('m'));
  }
  return bal;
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

    // P4 life tables. No live child under a deleted parent (the merge's orphan
    // guard), no fact table in conflict, and every reader copes with whatever
    // two devices' edits merged into (a stacking cycle, a milestone link to a
    // deleted milestone).
    for (final (child, column, parent) in const [
      ('habit_completions', 'habit_id', 'habits'),
      ('habit_skips', 'habit_id', 'habits'),
      ('habit_challenges', 'habit_id', 'habits'),
      ('routine_logs', 'item_id', 'routine_items'),
      ('key_results', 'goal_id', 'goals'),
      ('goal_links', 'goal_id', 'goals'),
      ('milestones', 'project_id', 'projects'),
    ]) {
      final n = await p.count(
        'SELECT COUNT(*) AS n FROM $child c JOIN $parent x '
        'ON x.id = c.$column WHERE c.deleted_at IS NULL '
        'AND x.deleted_at IS NOT NULL',
      );
      if (n != 0) out.add('${p.id}: $n live $child under a deleted $parent');
    }
    for (final c in await p.service.store.readConflicts()) {
      if (const {
        'habit_completions',
        'habit_skips',
        'routine_logs',
        'wellness_days',
        'key_results',
        'goal_links',
      }.contains(c.table)) {
        out.add('${p.id}: ${c.table}.${c.column} of ${c.rowId} in conflict');
      }
    }
    try {
      await p.habits.listWithToday(LocalDate(2026, 1, 5));
      await p.goals.listWithProgress();
      await p.milestones.viewsAll(LocalDate(2026, 1, 5));
      await p.routine.day(LocalDate(2026, 1, 5));
    } on Object catch (e) {
      out.add('${p.id}: a P4 reader failed: $e');
    }

    // P5 notes tables. No live child under a deleted parent, no fact or
    // membership table in conflict (only the long text of a note, a reading
    // item and a template may be), the derived indexes agree with the notes
    // on every device (the rebuild-on-apply rule), and every reader copes
    // with whatever the merge produced (a folder cycle, a note in a folder
    // that is gone).
    for (final (child, column, parent) in const [
      ('note_versions', 'note_id', 'notes'),
      ('note_tags', 'note_id', 'notes'),
      ('note_tags', 'tag_id', 'tags'),
      ('note_task_links', 'note_id', 'notes'),
      ('note_task_links', 'task_id', 'tasks'),
      ('reading_item_tags', 'reading_item_id', 'reading_items'),
      ('reading_item_tags', 'tag_id', 'tags'),
      ('template_items', 'template_id', 'templates'),
    ]) {
      final n = await p.count(
        'SELECT COUNT(*) AS n FROM $child c JOIN $parent x '
        'ON x.id = c.$column WHERE c.deleted_at IS NULL '
        'AND x.deleted_at IS NOT NULL',
      );
      if (n != 0) out.add('${p.id}: $n live $child under a deleted $parent');
    }
    for (final c in await p.service.store.readConflicts()) {
      if (const {
        'note_versions',
        'note_tags',
        'note_task_links',
        'reading_item_tags',
        'note_folders',
        'template_items',
      }.contains(c.table)) {
        out.add('${p.id}: ${c.table}.${c.column} of ${c.rowId} in conflict');
      }
    }
    final indexer = NoteIndexer(p.db);
    if (!await indexer.isConsistent()) {
      out.add('${p.id}: the note search/backlink indexes disagree with the '
          'notes');
    }
    // Two live memberships for one pair cannot exist (the unique index), and
    // the built-in templates are one set however many devices seeded them.
    final builtin = await p.count(
      'SELECT COUNT(*) AS n FROM (SELECT builtin_key FROM templates '
      'WHERE deleted_at IS NULL AND builtin_key IS NOT NULL '
      'GROUP BY builtin_key HAVING COUNT(*) > 1)',
    );
    if (builtin != 0) out.add('${p.id}: a built-in template exists twice');
    try {
      final tree = await p.noteFolders.tree();
      for (final id in tree.flatten().map((x) => x.id)) {
        tree.ancestors(id);
      }
      await p.notes.list();
      await p.notes.list(filter: const NoteFilter(unfiled: true));
      await p.notes.counts();
      await p.reading.queue();
      await p.templates.list();
      for (final x in await p.notes.list(limit: 5)) {
        await p.noteLinks.linkedTaskCount(x.id);
        await p.noteLinks.backlinksOfNote(x.id);
      }
    } on Object catch (e) {
      out.add('${p.id}: a P5 reader failed: $e');
    }

    // P6 finance. A ledger fact is never deleted, none sits in conflict (its
    // money columns are immutable; the few mutable ones are single fields), no
    // live child hangs under a deleted parent, and the ledger read model
    // finds no row naming an account, goal or debt this device does not hold.
    for (final table in const [
      'transactions',
      'transfers',
      'savings_contributions',
      'debt_repayments',
    ]) {
      final deleted = await p.count(
          'SELECT COUNT(*) AS n FROM $table WHERE deleted_at IS NOT NULL');
      if (deleted != 0) out.add('${p.id}: $deleted $table rows were deleted');
    }
    for (final (child, column, parent) in const [
      ('budgets', 'category_id', 'finance_categories'),
      ('transaction_receipts', 'transaction_id', 'transactions'),
    ]) {
      final n = await p.count(
        'SELECT COUNT(*) AS n FROM $child c JOIN $parent x '
        'ON x.id = c.$column WHERE c.deleted_at IS NULL '
        'AND x.deleted_at IS NOT NULL',
      );
      if (n != 0) out.add('${p.id}: $n live $child under a deleted $parent');
    }
    for (final c in await p.service.store.readConflicts()) {
      if (const {
        'transactions',
        'transfers',
        'savings_contributions',
        'debt_repayments',
        'files',
        'transaction_receipts',
      }.contains(c.table)) {
        out.add('${p.id}: ${c.table}.${c.column} of ${c.rowId} in conflict');
      }
    }
    final snapshot = await p.ledger.snapshot();
    if (snapshot.anomalies.isNotEmpty) {
      out.add('${p.id}: the ledger reports ${snapshot.anomalies.length} '
          'rows it cannot place');
    }
    final read = await p.ledger.allBalances();
    if (read.error != null) {
      out.add('${p.id}: balances unavailable: ${read.error}');
    } else {
      // The read model against a fold written separately from raw rows.
      final folded = await foldBalances(p);
      final derived = {
        for (final e in read.balances!.entries) e.key: e.value.minorUnits,
      };
      if (canonicalJson(folded) != canonicalJson(derived)) {
        out.add('${p.id}: ledger balances $derived differ from the '
            'independent fold $folded');
      }
    }

    // P7 (schema v9). No live child under a deleted parent along any
    // cascading edge, no fact or membership table in conflict (only the long
    // text of a sprint goal, a whiteboard element and a program day note
    // may be), and every derived reader copes with whatever the merge made.
    for (final (child, column, parent) in const [
      ('custom_field_values', 'task_id', 'tasks'),
      ('custom_field_values', 'field_id', 'custom_field_defs'),
      ('task_votes', 'task_id', 'tasks'),
      ('task_relations', 'from_task_id', 'tasks'),
      ('task_relations', 'to_task_id', 'tasks'),
      ('sprint_tasks', 'sprint_id', 'sprints'),
      ('sprint_tasks', 'task_id', 'tasks'),
      ('whiteboard_elements', 'whiteboard_id', 'whiteboards'),
      ('rpg_program_days', 'program_id', 'rpg_programs'),
    ]) {
      final n = await p.count(
        'SELECT COUNT(*) AS n FROM $child c JOIN $parent x '
        'ON x.id = c.$column WHERE c.deleted_at IS NULL '
        'AND x.deleted_at IS NOT NULL',
      );
      if (n != 0) out.add('${p.id}: $n live $child under a deleted $parent');
    }
    for (final c in await p.service.store.readConflicts()) {
      if (const {
        'custom_field_values',
        'task_votes',
        'task_relations',
        'sprint_tasks',
        'xp_events',
        'badges',
        'rpg_cards',
        'rpg_programs',
        'automation_logs',
        'activity_log',
        'study_logs',
        'subjects',
        'assignments',
        'exams',
        'dashboard_widgets',
      }.contains(c.table)) {
        out.add('${p.id}: ${c.table}.${c.column} of ${c.rowId} in conflict');
      }
    }
    // An award, a badge and a card are never deleted (they are taken back by a
    // new record), and an award is never tombstoned.
    for (final table in const ['xp_events', 'badges', 'rpg_cards']) {
      final deleted = await p.count(
          'SELECT COUNT(*) AS n FROM $table WHERE deleted_at IS NOT NULL');
      if (deleted != 0) out.add('${p.id}: $deleted $table rows were deleted');
    }
    try {
      final ledger = await p.awards.ledger();
      await p.awards.characterState(today: LocalDate(2026, 2, 1));
      // The vote count of every task is the number of its live rows: the
      // derived read against a separate SQL count.
      final counts = await p.votes.counts();
      for (final e in counts.entries) {
        final raw = await p.count(
          'SELECT COUNT(*) AS n FROM task_votes WHERE task_id = '
          "'${e.key}' AND deleted_at IS NULL",
        );
        if (raw != e.value) {
          out.add('${p.id}: vote count of ${e.key} is ${e.value}, rows say '
              '$raw');
        }
      }
      if (ledger.totalXp < 0) out.add('${p.id}: negative total XP');
      await p.relations.dependencyEdges();
      await p.autoRules.listRules();
      await p.autoLogs.statsByRule();
      await p.activity.grouped();
      await StudentReader(p.db).summary(today: LocalDate(2026, 2, 1));
      for (final prog in await p.programs.history()) {
        (await p.programs.viewOf(prog.id))!.progress(LocalDate(2026, 2, 1));
      }
      for (final sprint in await p.sprints.list()) {
        await p.sprints.statsOf(sprint.id);
      }
    } on Object catch (e) {
      out.add('${p.id}: a P7 reader failed: $e');
    }
  }

  // The same derived values on every device after the settle: the award
  // fold, the vote counts, the character and the program progress.
  final p7Prints = <String, String>{};
  for (final n in w.devices) {
    final p = (n as DriftSimDevice).peer;
    p7Prints[p.id] = canonicalJson(await p7Fingerprint(p));
  }
  if (p7Prints.values.toSet().length > 1) {
    out.add('the P7 derived values differ across devices: $p7Prints');
  }

  // The same ledger on every device: every balance, every goal's saved amount,
  // every debt's remaining amount.
  final prints = <String, String>{};
  for (final n in w.devices) {
    final p = (n as DriftSimDevice).peer;
    prints[p.id] = canonicalJson(await ledgerFingerprint(p));
  }
  if (prints.values.toSet().length > 1) {
    out.add('the ledger-derived values differ across devices: $prints');
  }
  // The zero-loss reference, for the finance tables the simulator's own
  // oracle does not list: every row ever written exists and holds the value
  // the reference model says won (a fact's money columns are written once, so
  // they must be exactly what its author wrote).
  final refModel = ReferenceModel(w.schema, w.writes);
  final firstStore = w.devices.first.store;
  final stored = await firstStore.readAll();
  for (final table in financeTables) {
    final actual = {
      for (final r in stored)
        if (r.table == table) r.id: r,
    };
    for (final e in (refModel.rows[table] ?? const {}).values) {
      final a = actual[e.id];
      if (a == null) {
        out.add('I4 $table/${e.id} is missing');
        continue;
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
      if (!(refModel.rows[table] ?? const {}).containsKey(id)) {
        out.add('I4 $table/$id was never written');
      }
    }
  }
  // The same zero-loss check for the P7 tables: every row ever written exists
  // and holds the value the reference model says won.
  for (final table in p7Tables) {
    final actual = {
      for (final r in stored)
        if (r.table == table) r.id: r,
    };
    for (final e in (refModel.rows[table] ?? const {}).values) {
      final a = actual[e.id];
      if (a == null) {
        out.add('I4 $table/${e.id} is missing');
        continue;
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
      if (!(refModel.rows[table] ?? const {}).containsKey(id)) {
        out.add('I4 $table/$id was never written');
      }
    }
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
      schemaVersion: 10,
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
      schemaVersion: 10,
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

  test('the random scenarios reach the P4 tables', () async {
    final seen = <String, int>{};
    for (final seed in [for (var i = 1; i <= 24; i++) i]) {
      final o = await runScenario(
        driftScenario(seed),
        _config,
        seed: seed,
        extra: driftChecks,
      );
      addTearDown(o.world.stop);
      expect(o.violations, isEmpty, reason: 'seed $seed');
      final p = (o.world.devices.first as DriftSimDevice).peer;
      for (final t in const [
        'habits',
        'habit_completions',
        'habit_skips',
        'habit_challenges',
        'routine_items',
        'routine_logs',
        'mood_logs',
        'sleep_logs',
        'gratitude_entries',
        'wellness_days',
        'goals',
        'key_results',
        'goal_links',
        'milestones',
        'ritual_logs',
        'weekly_reviews',
      ]) {
        seen[t] =
            (seen[t] ?? 0) + await p.count('SELECT COUNT(*) AS n FROM $t');
      }
    }
    expect({
      for (final e in seen.entries)
        if (e.value == 0) e.key
    }, isEmpty,
        reason: 'every P4 table is written by the random scripts: $seen');
  });

  test('the random scenarios reach the P5 tables', () async {
    final seen = <String, int>{};
    for (final seed in [for (var i = 1; i <= 24; i++) i]) {
      final o = await runScenario(
        driftScenario(seed),
        _config,
        seed: seed,
        extra: driftChecks,
      );
      addTearDown(o.world.stop);
      expect(o.violations, isEmpty, reason: 'seed $seed');
      for (final t in const [
        'note_folders',
        'notes',
        'note_versions',
        'note_tags',
        'note_task_links',
        'reading_items',
        'reading_item_tags',
        'templates',
        'template_items',
        'note_link_index',
        'notes_fts',
      ]) {
        for (final d in o.world.devices) {
          final p = (d as DriftSimDevice).peer;
          seen[t] =
              (seen[t] ?? 0) + await p.count('SELECT COUNT(*) AS n FROM $t');
        }
      }
    }
    expect({
      for (final e in seen.entries)
        if (e.value == 0) e.key
    }, isEmpty,
        reason: 'every P5 table is written by the random scripts: $seen');
  });

  test('the random scenarios reach the P6 tables', () async {
    final seen = <String, int>{};
    for (final seed in [for (var i = 1; i <= 24; i++) i]) {
      final o = await runScenario(
        driftScenario(seed),
        _config,
        seed: seed,
        extra: driftChecks,
      );
      addTearDown(o.world.stop);
      expect(o.violations, isEmpty, reason: 'seed $seed');
      final p = (o.world.devices.first as DriftSimDevice).peer;
      for (final t in const [
        'accounts',
        'finance_categories',
        'transactions',
        'transfers',
        'savings_goals',
        'savings_contributions',
        'debts',
        'debt_repayments',
        'budgets',
        'files',
        'transaction_receipts',
      ]) {
        seen[t] =
            (seen[t] ?? 0) + await p.count('SELECT COUNT(*) AS n FROM $t');
      }
      // The ledger machinery itself is exercised, not just plain inserts.
      for (final (name, sql) in const [
        (
          'corrected',
          'SELECT COUNT(*) AS n FROM transactions '
              'WHERE superseded_by_id IS NOT NULL'
        ),
        (
          'reversed',
          'SELECT COUNT(*) AS n FROM transactions '
              'WHERE reverses_id IS NOT NULL'
        ),
        (
          'voided',
          'SELECT COUNT(*) AS n FROM transactions WHERE voided_at IS NOT NULL'
        ),
      ]) {
        seen[name] = (seen[name] ?? 0) + await p.count(sql);
      }
    }
    expect({
      for (final e in seen.entries)
        if (e.value == 0) e.key
    }, isEmpty,
        reason: 'every P6 table and ledger path is written by the random '
            'scripts: $seen');
  });

  // ── P7 (schema v9) ────────────────────────────────────────────────────────

  test('the random scenarios reach the P7 tables', () async {
    final seen = <String, int>{};
    for (final seed in [for (var i = 1; i <= 24; i++) i]) {
      final o = await runScenario(
        driftScenario(seed),
        _config,
        seed: seed,
        extra: driftChecks,
      );
      addTearDown(o.world.stop);
      expect(o.violations, isEmpty, reason: 'seed $seed');
      final p = (o.world.devices.first as DriftSimDevice).peer;
      for (final t in p7Tables) {
        seen[t] =
            (seen[t] ?? 0) + await p.count('SELECT COUNT(*) AS n FROM $t');
      }
      for (final (name, sql) in const [
        (
          'removed votes',
          'SELECT COUNT(*) AS n FROM task_votes WHERE deleted_at IS NOT NULL'
        ),
        (
          'revoked awards',
          "SELECT COUNT(*) AS n FROM xp_events WHERE direction = 'revoke'"
        ),
        (
          'deleted elements',
          'SELECT COUNT(*) AS n FROM whiteboard_elements '
              'WHERE deleted_at IS NOT NULL'
        ),
        (
          'cleared values',
          'SELECT COUNT(*) AS n FROM custom_field_values '
              'WHERE deleted_at IS NOT NULL'
        ),
        (
          'assigned tasks',
          'SELECT COUNT(*) AS n FROM tasks WHERE assignee_id IS NOT NULL'
        ),
        (
          'estimated tasks',
          'SELECT COUNT(*) AS n FROM tasks WHERE story_points IS NOT NULL'
        ),
      ]) {
        seen[name] = (seen[name] ?? 0) + await p.count(sql);
      }
    }
    expect({
      for (final e in seen.entries)
        if (e.value == 0) e.key
    }, isEmpty,
        reason: 'every P7 table and path is written by the random scripts: '
            '$seen');
  });

  test('a P7 script is a pure function of its seed', () {
    for (final seed in [1, 9, 40]) {
      final a = driftScenario(seed);
      final b = driftScenario(seed);
      expect(
          [for (final o in a) o.toString()], [for (final o in b) o.toString()]);
      expect(a.whereType<ExtOp>().where((o) => o.kind.startsWith('p7-')),
          isNotEmpty);
    }
  });

  test('no derived value is a tracked column of a P7 table', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    const derived = {
      'count',
      'vote_count',
      'total_xp',
      'xp_total',
      'level',
      'stat_level',
      'streak',
      'lives',
      'hard_mode',
      'rank',
      'run_count',
      'last_run_at',
      'health',
      'gpa',
      'progress',
      'story_points_total',
      'days_completed',
      'status_derived',
      'viewport',
    };
    for (final t in p7Tables) {
      final cols = await db.customSelect("PRAGMA table_info('$t')").get();
      for (final c in cols) {
        expect(derived, isNot(contains(c.read<String>('name'))),
            reason: '$t.${c.read<String>('name')}');
      }
    }
  });

  group('P7 named scenarios', () {
    Future<SimWorld> named(List<SimOp> ops, {int seed = 1}) async {
      final o = await runScenario(ops, _config, seed: seed, extra: driftChecks);
      addTearDown(o.world.stop);
      expect(o.violations, isEmpty);
      return o.world;
    }

    Peer at(SimWorld w, int i) => (w.devices[i] as DriftSimDevice).peer;
    const settleAll = [SyncOp(0), SyncOp(1), SyncOp(2)];
    final withTasks = <SimOp>[
      _task(0, 't1'),
      _task(0, 't2'),
      _task(0, 't3'),
      ...settleAll,
      ...settleAll,
    ];

    Future<List<Object?>> all(SimWorld w, String sql, String c) async => [
          for (var i = 0; i < 3; i++)
            for (final r in await at(w, i).db.customSelect(sql).get())
              r.data[c],
        ];

    test('a vote removed on one device and cast again on another converges',
        () async {
      final w = await named([
        ...withTasks,
        const ExtOp(0, 'p7-vote', {'task': 't1', 'voter': 'v1'}),
        const ExtOp(0, 'p7-vote', {'task': 't1', 'voter': 'v2'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-unvote', {'task': 't1', 'voter': 'v1'}),
        const ExtOp(1, 'p7-unvote', {'task': 't1', 'voter': 'v1'}),
        const ExtOp(1, 'p7-vote', {'task': 't1', 'voter': 'v1'}),
        const ExtOp(2, 'p7-unvote', {'task': 't1', 'voter': 'v2'}),
        ...settleAll,
        ...settleAll,
      ]);
      final counts = {
        for (var i = 0; i < 3; i++) (await at(w, i).votes.counts()).toString(),
      };
      expect(counts, hasLength(1), reason: 'every device counts the same');
      for (var i = 0; i < 3; i++) {
        expect(await at(w, i).count('SELECT COUNT(*) AS n FROM task_votes'), 2,
            reason: 'one row per voter, however often it was cast');
      }
    });

    test('two devices award the same event offline: one award, no matter what',
        () async {
      final w = await named([
        const ExtOp(0, 'p7-award', {'habit': 'h1', 'day': 2}),
        const ExtOp(1, 'p7-award', {'habit': 'h1', 'day': 2}),
        const ExtOp(2, 'p7-award', {'habit': 'h1', 'day': 2}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count("SELECT COUNT(*) AS n FROM xp_events "
                "WHERE kind = 'habit_complete'"),
            1,
            reason: 'the id is derived from the event, not the device');
        expect(
            (await p.awards.ledger()).countEffective(AwardKind.habitComplete),
            1);
      }
    });

    test('award, take back and award again across devices nets one award',
        () async {
      final w = await named([
        const ExtOp(0, 'p7-award', {'habit': 'h1', 'day': 2}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-unaward', {'habit': 'h1', 'day': 2}),
        const ExtOp(1, 'p7-unaward', {'habit': 'h1', 'day': 2}),
        const ExtOp(0, 'p7-award', {'habit': 'h1', 'day': 2}),
        const ExtOp(1, 'p7-award', {'habit': 'h1', 'day': 2}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count("SELECT COUNT(*) AS n FROM xp_events "
                "WHERE kind = 'habit_complete'"),
            3,
            reason: 'grant 0, revoke 0, grant 1: no duplicates');
        expect(
            (await p.awards.ledger()).countEffective(AwardKind.habitComplete),
            1);
      }
    });

    test('a move and a text edit of one whiteboard element both survive',
        () async {
      final w = await named([
        const ExtOp(0, 'p7-wb-new', {'id': 'wb1', 'name': 'plan'}),
        const ExtOp(0, 'p7-el-new', {
          'id': 'el1',
          'board': 'wb1',
          'kindName': 'sticky',
          'x': 1,
          'y': 1,
          'content': 'first',
        }),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-el-edit', {'el': 'el1', 'x': 90, 'y': 40}),
        const ExtOp(1, 'p7-el-edit', {'el': 'el1', 'content': 'second'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final e = (await at(w, i)
                .db
                .customSelect('SELECT x, y, content FROM whiteboard_elements')
                .getSingle())
            .data;
        expect([e['x'], e['y'], e['content']], [90.0, 40.0, 'second'],
            reason: 'device $i');
      }
    });

    test(
        'an element deleted on one device while another edits it stays deleted',
        () async {
      final w = await named([
        const ExtOp(0, 'p7-wb-new', {'id': 'wb1', 'name': 'plan'}),
        const ExtOp(0, 'p7-el-new', {
          'id': 'el1',
          'board': 'wb1',
          'kindName': 'sticky',
          'x': 1,
          'y': 1,
        }),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-el-del', {'el': 'el1'}),
        const ExtOp(1, 'p7-el-edit', {'el': 'el1', 'content': 'edited'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM whiteboard_elements '
                'WHERE deleted_at IS NULL'),
            0,
            reason: 'an edit never revives');
      }
      final contents =
          await all(w, 'SELECT content FROM whiteboard_elements', 'content');
      expect(contents.toSet(), hasLength(1));
    });

    test('two devices set one field of one task: one row, one value', () async {
      final w = await named([
        ...withTasks,
        const ExtOp(
            0, 'p7-field-new', {'id': 'cf1', 'name': 'Effort', 'type': 'text'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(
            0, 'p7-field-set', {'field': 'cf1', 'task': 't1', 'value': 'a'}),
        const ExtOp(
            1, 'p7-field-set', {'field': 'cf1', 'task': 't1', 'value': 'b'}),
        ...settleAll,
        ...settleAll,
      ]);
      final values = await all(
          w, 'SELECT value_json FROM custom_field_values', 'value_json');
      expect(values, hasLength(3), reason: 'one row on each device');
      expect(values.toSet(), hasLength(1), reason: 'the same value everywhere');
    });

    test('a field cleared on one device and set on another converges',
        () async {
      final w = await named([
        ...withTasks,
        const ExtOp(
            0, 'p7-field-new', {'id': 'cf1', 'name': 'Effort', 'type': 'text'}),
        const ExtOp(
            0, 'p7-field-set', {'field': 'cf1', 'task': 't1', 'value': 'a'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-field-clear', {'field': 'cf1', 'task': 't1'}),
        const ExtOp(
            1, 'p7-field-set', {'field': 'cf1', 'task': 't1', 'value': 'b'}),
        ...settleAll,
        ...settleAll,
      ]);
      final live = await all(
          w,
          'SELECT COUNT(*) AS n FROM custom_field_values WHERE deleted_at IS NULL',
          'n');
      expect(live.toSet(), hasLength(1), reason: 'every device agrees');
    });

    test('the same program day checked in on two devices is one row', () async {
      final w = await named([
        const ExtOp(0, 'p7-prog-new', {'id': 'pg1', 'day': 0}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-prog-in', {'prog': 'pg1', 'day': 0, 'note': 'mine'}),
        const ExtOp(
            1, 'p7-prog-in', {'prog': 'pg1', 'day': 0, 'note': 'yours'}),
        ...settleAll,
        ...settleAll,
      ]);
      final notes = await all(w, 'SELECT note FROM rpg_program_days', 'note');
      expect(notes, hasLength(3), reason: 'one row on each device');
      expect(notes.toSet(), hasLength(1));
      final rows = await all(w, 'SELECT id FROM rpg_program_days', 'id');
      expect(rows.toSet(), hasLength(1), reason: 'the id is (program, day)');
    });

    test('the profile name and avatar set on two devices both survive',
        () async {
      final w = await named([
        const ExtOp(0, 'p7-profile', {'name': 'Hero'}),
        const ExtOp(1, 'p7-profile', {'avatar': 'cat'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(2, 'p7-profile', {'name': 'Hero 2'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = (await at(w, i).awards.profile())!;
        expect(p.displayName, 'Hero 2', reason: 'device $i');
        expect(p.avatar, 'cat', reason: 'the other device\'s field is kept');
      }
      expect(await at(w, 0).count('SELECT COUNT(*) AS n FROM rpg_profiles'), 1);
    });

    test('the same automation run on two devices is one log row', () async {
      final w = await named([
        const ExtOp(0, 'p7-rule-new', {'id': 'ar1', 'name': 'rule'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-log', {'rule': 'ar1', 'event': 1, 'day': 1}),
        const ExtOp(1, 'p7-log', {'rule': 'ar1', 'event': 1, 'day': 1}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        expect(
            await at(w, i).count('SELECT COUNT(*) AS n FROM automation_logs'),
            1);
      }
    });

    test(
        'two devices move one task to different sprints: all agree where it is',
        () async {
      final w = await named([
        ...withTasks,
        const ExtOp(0, 'p7-sprint-new', {'id': 'sp1', 'name': 'one', 'day': 0}),
        const ExtOp(
            0, 'p7-sprint-new', {'id': 'sp2', 'name': 'two', 'day': 14}),
        const ExtOp(
            0, 'p7-sprint-new', {'id': 'sp3', 'name': 'three', 'day': 28}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-sprint-add', {'sprint': 'sp1', 'task': 't1'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-sprint-add', {'sprint': 'sp2', 'task': 't1'}),
        const ExtOp(1, 'p7-sprint-add', {'sprint': 'sp3', 'task': 't1'}),
        ...settleAll,
        ...settleAll,
      ]);
      final where = <String?>{};
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        final task = (await p.db
                .customSelect('SELECT id FROM tasks LIMIT 1')
                .getSingle())
            .read<String>('id');
        final s = await p.sprints.sprintOfTask(task);
        where.add(s?.name);
      }
      expect(where, hasLength(1), reason: 'the newest membership, everywhere');
    });

    test('cyclic dependencies built on two devices are read without looping',
        () async {
      final w = await named([
        ...withTasks,
        const ExtOp(0, 'p7-rel', {'a': 't1', 'b': 't2', 'kind': 'blocked_by'}),
        const ExtOp(1, 'p7-rel', {'a': 't2', 'b': 't1', 'kind': 'blocked_by'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final edges = await at(w, i).relations.dependencyEdges();
        expect(edges, hasLength(2), reason: 'both halves are kept');
      }
    });

    test('a task deleted while another device votes, relates and fills a field',
        () async {
      final w = await named([
        ...withTasks,
        const ExtOp(
            0, 'p7-field-new', {'id': 'cf1', 'name': 'Effort', 'type': 'text'}),
        ...settleAll,
        ...settleAll,
        const DeleteOp(0, 'tasks', 't1'),
        const ExtOp(1, 'p7-vote', {'task': 't1', 'voter': 'v1'}),
        const ExtOp(1, 'p7-rel', {'a': 't1', 'b': 't2', 'kind': 'related'}),
        const ExtOp(
            1, 'p7-field-set', {'field': 'cf1', 'task': 't1', 'value': 'x'}),
        const ExtOp(1, 'p7-points', {'task': 't1', 'points': 5}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        for (final t in [
          'task_votes',
          'task_relations',
          'custom_field_values'
        ]) {
          expect(
              await p.count('SELECT COUNT(*) AS n FROM $t '
                  'WHERE deleted_at IS NULL'),
              0,
              reason: '$t of a deleted task is deleted on device $i');
        }
      }
    });

    test(
        'a subject deleted while another device adds work to it: nothing is '
        'parked, the work stays', () async {
      final w = await named([
        const ExtOp(0, 'p7-subj-new', {'id': 'sj1', 'name': 'Anatomy'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-subj-del', {'subj': 'sj1'}),
        const ExtOp(1, 'p7-assn-new',
            {'id': 'as1', 'subj': 'sj1', 'name': 'HW', 'day': 3}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM subjects WHERE deleted_at IS NULL'),
            0);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM assignments WHERE deleted_at IS NULL'),
            1,
            reason: 'restrict-by-policy: the remote delete never takes work');
      }
    });

    test('dashboard widgets reordered on two devices converge on one order',
        () async {
      final w = await named([
        const ExtOp(0, 'p7-widget-new', {'id': 'dw1', 'kindName': 'today'}),
        const ExtOp(0, 'p7-widget-new', {'id': 'dw2', 'kindName': 'focus'}),
        const ExtOp(0, 'p7-widget-new', {'id': 'dw3', 'kindName': 'note'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-widget-front', {'w': 'dw1'}),
        const ExtOp(1, 'p7-widget-front', {'w': 'dw2'}),
        ...settleAll,
        ...settleAll,
      ]);
      final orders = {
        for (var i = 0; i < 3; i++)
          (await at(w, i).widgets.list()).map((x) => x.id).toList().toString(),
      };
      expect(orders, hasLength(1));
    });

    test('a student summary is the same on every device after the merge',
        () async {
      final w = await named([
        const ExtOp(0, 'p7-subj-new', {'id': 'sj1', 'name': 'A'}),
        const ExtOp(0, 'p7-subj-new', {'id': 'sj2', 'name': 'B'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'p7-subj-edit', {'subj': 'sj1', 'letter': 'A'}),
        const ExtOp(1, 'p7-subj-edit', {'subj': 'sj2', 'letter': 'C'}),
        const ExtOp(2, 'p7-study',
            {'id': 'sl1', 'subj': 'sj1', 'minutes': 40, 'day': 1}),
        ...settleAll,
        ...settleAll,
      ]);
      final sums = {
        for (var i = 0; i < 3; i++)
          (await StudentReader(at(w, i).db)
                  .summary(today: LocalDate(2026, 2, 1)))
              .gpa,
      };
      expect(sums, {30000});
    });
  });

  test('a finance script is a pure function of its seed', () {
    for (final seed in [1, 9, 40]) {
      final a = driftScenario(seed);
      final b = driftScenario(seed);
      expect(
          [for (final o in a) o.toString()], [for (final o in b) o.toString()]);
      expect(a.whereType<ExtOp>().where((o) => o.kind.startsWith('fin-')),
          isNotEmpty);
    }
  });

  test('no derived value is a tracked column of a finance table', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    const derived = {
      'balance',
      'balance_minor',
      'saved',
      'saved_minor',
      'remaining',
      'remaining_minor',
      'paid',
      'paid_minor',
      'spent',
      'spent_minor',
      'current_minor',
    };
    for (final t in const [
      'accounts',
      'finance_categories',
      'transactions',
      'transfers',
      'savings_goals',
      'savings_contributions',
      'debts',
      'debt_repayments',
      'budgets',
      'files',
      'transaction_receipts',
    ]) {
      final tracked = (await db.trackedColumns(t)).toSet();
      expect(tracked.intersection(derived), isEmpty, reason: t);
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

    // ── P6 finance ────────────────────────────────────────────────────────

    /// An account with 100,000 on device 0, a category, and one expense of
    /// 1,000 (`fx1`), delivered to all three devices.
    List<SimOp> ledgerBase() => [
          const ExtOp(0, 'fin-acct-new', {
            'id': 'fa1',
            'name': 'Cash',
            'kindName': 'cash',
            'opening': 100000,
          }),
          const ExtOp(0, 'fin-acct-new', {
            'id': 'fa2',
            'name': 'Bank',
            'kindName': 'bank',
            'opening': 500000,
          }),
          const ExtOp(0, 'fin-cat-new',
              {'id': 'fc1', 'name': 'Food', 'kindName': 'expense'}),
          const ExtOp(0, 'fin-tx-new', {
            'id': 'fx1',
            'acct': 'fa1',
            'type': 'expense',
            'amount': 1000,
            'day': 1,
            'cat': 'fc1',
            'desc': 'lunch',
          }),
          ...settleAll,
          ...settleAll,
        ];

    Future<Map<String, int>> balances(Peer p) async => {
          for (final e in (await p.ledger.allBalances()).balances!.entries)
            e.key: e.value.minorUnits,
        };

    /// The balance of [account] on every device must be one number.
    Future<int> sameBalance(SimWorld w, String account) async {
      final real = (w.devices.first as DriftSimDevice).shared.real[account]!;
      final seen = <int>{};
      for (var i = 0; i < 3; i++) {
        seen.add((await balances(at(w, i)))[real]!);
      }
      expect(seen, hasLength(1), reason: 'balances of $account: $seen');
      return seen.single;
    }

    test(
        'both devices correct one transaction offline: both corrections are '
        'kept, one counts, the balance is the same everywhere', () async {
      final w = await named([
        ...ledgerBase(),
        const ExtOp(1, 'fin-tx-correct', {
          'id': 'fx2',
          'tx': 'fx1',
          'amount': 1500,
          'day': 2,
        }),
        const ExtOp(2, 'fin-tx-correct', {
          'id': 'fx3',
          'tx': 'fx1',
          'amount': 2000,
          'day': 2,
        }),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(await p.count('SELECT COUNT(*) AS n FROM transactions'), 3,
            reason: 'the original and both corrections are kept');
        final snapshot = await p.ledger.snapshot();
        expect(snapshot.forkLosers, hasLength(1),
            reason: 'exactly one of the two corrections is the loser');
        expect(snapshot.anomalies, isEmpty);
      }
      // Hand computed: the opening less the amount of the correction the
      // original names as its replacement.
      final p0 = at(w, 0);
      final winner = await column(
          p0,
          'SELECT t.amount_minor AS m FROM transactions t WHERE t.id = '
              '(SELECT superseded_by_id FROM transactions '
              'WHERE supersedes_id IS NULL)',
          'm');
      final expected = 100000 - (winner.single! as int);
      expect(await sameBalance(w, 'fa1'), expected);
      expect(expected, anyOf(98500, 98000));
    });

    test(
        'a void on one device and a correction on another: the correction '
        'counts everywhere (the void names a row that was replaced)', () async {
      final w = await named([
        ...ledgerBase(),
        const ExtOp(1, 'fin-tx-void', {'tx': 'fx1'}),
        const ExtOp(2, 'fin-tx-correct', {
          'id': 'fx2',
          'tx': 'fx1',
          'amount': 1500,
          'day': 2,
        }),
        ...settleAll,
        ...settleAll,
      ]);
      expect(await sameBalance(w, 'fa1'), 100000 - 1500);
      final p = at(w, 0);
      expect(
          await p.count('SELECT COUNT(*) AS n FROM transactions '
              'WHERE voided_at IS NOT NULL AND superseded_by_id IS NOT NULL'),
          1,
          reason:
              'the original is both voided and replaced; it counts nowhere');
    });

    test(
        'two devices reverse one transaction offline: both reversals are '
        'kept and counted, identically everywhere (pinned: owner decision)',
        () async {
      final w = await named([
        ...ledgerBase(),
        const ExtOp(1, 'fin-tx-reverse', {'tx': 'fx1', 'day': 3}),
        const ExtOp(2, 'fin-tx-reverse', {'tx': 'fx1', 'day': 3}),
        ...settleAll,
        ...settleAll,
      ]);
      // 100000 - 1000 (the spend) + 1000 + 1000 (two refunds). The repository
      // refuses a second reversal on ONE device; across devices the facts
      // exist and are counted, and the audit view shows the pair.
      expect(await sameBalance(w, 'fa1'), 101000);
      expect(
          await at(w, 0).count('SELECT COUNT(*) AS n FROM transactions '
              'WHERE reverses_id IS NOT NULL'),
          2);
    });

    test('one budget month set on two devices is one row', () async {
      final w = await named([
        ...ledgerBase(),
        const ExtOp(
            1, 'fin-budget', {'cat': 'fc1', 'month': 0, 'limit': 20000}),
        const ExtOp(
            2, 'fin-budget', {'cat': 'fc1', 'month': 0, 'limit': 30000}),
        const ExtOp(
            2, 'fin-budget', {'cat': 'fc1', 'month': 1, 'limit': 40000}),
        ...settleAll,
        ...settleAll,
      ]);
      final seen = <String>{};
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(await p.count('SELECT COUNT(*) AS n FROM budgets'), 2);
        seen.add((await column(
                p,
                'SELECT period_month || limit_minor AS k FROM budgets '
                    'ORDER BY period_month',
                'k'))
            .join(','));
      }
      expect(seen, hasLength(1), reason: 'the same limits everywhere');
    });

    test(
        'a budget removed on one device and edited on another: the later '
        'write decides, the same on every device', () async {
      final w = await named([
        ...ledgerBase(),
        const ExtOp(
            0, 'fin-budget', {'cat': 'fc1', 'month': 0, 'limit': 20000}),
        ...settleAll,
        ...settleAll,
        const ExtOp(1, 'fin-budget-rm', {'cat': 'fc1', 'month': 0}),
        const ExtOp(
            2, 'fin-budget', {'cat': 'fc1', 'month': 0, 'limit': 25000}),
        ...settleAll,
        ...settleAll,
      ]);
      final seen = <String>{};
      for (var i = 0; i < 3; i++) {
        seen.add((await column(
                at(w, i),
                'SELECT COALESCE(deleted_at, 0) > 0 AS gone, limit_minor AS l '
                    'FROM budgets',
                'gone'))
            .join());
      }
      expect(seen, hasLength(1));
    });

    test(
        'the same receipt bytes from two devices are one file; the bytes '
        'stay on the device that has them', () async {
      final w = await named([
        ...ledgerBase(),
        const ExtOp(0, 'fin-tx-new', {
          'id': 'fx2',
          'acct': 'fa1',
          'type': 'expense',
          'amount': 700,
          'day': 2,
          'cat': null,
          'desc': 'taxi',
        }),
        ...settleAll,
        ...settleAll,
        const ExtOp(1, 'fin-receipt', {'tx': 'fx1', 'blob': 0}),
        const ExtOp(2, 'fin-receipt', {'tx': 'fx1', 'blob': 0}),
        const ExtOp(1, 'fin-receipt', {'tx': 'fx2', 'blob': 0}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(await p.count('SELECT COUNT(*) AS n FROM files'), 1);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM transaction_receipts'), 2,
            reason: 'one link per transaction, however many devices attached');
      }
      final fileId = (await column(at(w, 0), 'SELECT id FROM files', 'id'))
          .single! as String;
      expect(await at(w, 1).fileRepo.status(fileId), FileStatus.ok);
      expect(await at(w, 2).fileRepo.status(fileId), FileStatus.ok);
      expect(await at(w, 0).fileRepo.status(fileId), FileStatus.missing,
          reason: 'bytes do not travel with the row');
      // The pending file is repaired from the bytes themselves.
      final bytes = await at(w, 1).fileRepo.read(fileId);
      expect(await at(w, 0).fileRepo.repair(fileId, bytes!), FileStatus.ok);
    });

    test(
        'contributions and repayments from two devices are a union that '
        'moves the same account balance everywhere', () async {
      final w = await named([
        ...ledgerBase(),
        const ExtOp(
            0, 'fin-goal-new', {'id': 'fg1', 'name': 'Trip', 'target': 500000}),
        const ExtOp(0, 'fin-debt-new', {
          'id': 'fd1',
          'direction': 'lent',
          'original': 90000,
          'person': 'Sam',
          'day': 1,
        }),
        ...settleAll,
        ...settleAll,
        const ExtOp(1, 'fin-contrib', {
          'id': 'fk1',
          'goal': 'fg1',
          'acct': 'fa2',
          'amount': 10000,
          'withdraw': false,
          'day': 3,
        }),
        const ExtOp(2, 'fin-contrib', {
          'id': 'fk2',
          'goal': 'fg1',
          'acct': 'fa2',
          'amount': 20000,
          'withdraw': false,
          'day': 3,
        }),
        const ExtOp(1, 'fin-repay', {
          'id': 'fp1',
          'debt': 'fd1',
          'acct': 'fa2',
          'amount': 30000,
          'day': 4,
        }),
        const ExtOp(2, 'fin-repay', {
          'id': 'fp2',
          'debt': 'fd1',
          'acct': null,
          'amount': 5000,
          'day': 4,
        }),
        ...settleAll,
        ...settleAll,
      ]);
      // Bank: 500000 - 10000 - 20000 (contributions) + 30000 (lent money
      // coming back). The bookkeeping-only repayment moves no account.
      expect(await sameBalance(w, 'fa2'), 500000);
      final p = at(w, 0);
      final goal = (await column(p, 'SELECT id FROM savings_goals', 'id'))
          .single! as String;
      final debt =
          (await column(p, 'SELECT id FROM debts', 'id')).single! as String;
      for (var i = 0; i < 3; i++) {
        final q = at(w, i);
        expect(
            (await q.savings.progress(goal, LocalDate(2026, 12, 31)))
                .saved
                .minorUnits,
            30000);
        final pos = await q.debts.position(debt);
        expect(pos.paid.minorUnits, 35000);
        expect(pos.remaining.minorUnits, 55000);
      }
    });

    test(
        'a repayment of a borrowed debt takes money out of the account on '
        'every device', () async {
      final w = await named([
        ...ledgerBase(),
        const ExtOp(0, 'fin-debt-new', {
          'id': 'fd1',
          'direction': 'borrowed',
          'original': 90000,
          'person': 'Sam',
          'day': 1,
        }),
        ...settleAll,
        ...settleAll,
        const ExtOp(1, 'fin-repay', {
          'id': 'fp1',
          'debt': 'fd1',
          'acct': 'fa2',
          'amount': 30000,
          'day': 4,
        }),
        ...settleAll,
        ...settleAll,
      ]);
      // Borrowed: paying it back takes money out of the bank.
      expect(await sameBalance(w, 'fa2'), 470000);
    });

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
        'a delete undone on one device while another edits and a third '
        'deletes a subtask: one live task, its subtasks, same everywhere',
        () async {
      final w = await named([
        _task(0, 't1'),
        _subtask(0, 's1', 't1'),
        _subtask(0, 's2', 't1'),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'reminder-add', {'task': 't1', 'offset': 10}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'task-undo-delete', {'task': 't1'}),
        const AdvanceOp(3600000),
        const EditOp(1, 'tasks', 't1', {'title': 'edited elsewhere'}),
        const DeleteOp(2, 'subtasks', 's1'),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        expect(
            await column(at(w, i),
                'SELECT title FROM tasks WHERE deleted_at IS NULL', 'title'),
            ['edited elsewhere'],
            reason: 'device $i');
        expect(
            await at(w, i).count('SELECT COUNT(*) AS n FROM subtasks '
                'WHERE deleted_at IS NULL'),
            1,
            reason: 'the subtask deleted on device 2 stays deleted ($i)');
        expect(
            await at(w, i).count('SELECT COUNT(*) AS n FROM reminders '
                'WHERE deleted_at IS NULL'),
            1,
            reason: 'the undo brought the reminder back ($i)');
      }
      expect(await checkAllInvariants(w), isEmpty);
    });

    test(
        'occurrence overrides: the same day edited on two devices, cleared and '
        'revived, converge to one row on every device', () async {
      final w = await named([
        _task(0, 't1'),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'rule-set', {'task': 't1', 'freq': 'daily'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'occ-set', {'task': 't1', 'day': 3, 'skip': true}),
        const ExtOp(1, 'occ-set', {'task': 't1', 'day': 3, 'notes': 'moved'}),
        const ExtOp(2, 'occ-set', {'task': 't1', 'day': 4, 'skip': true}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        expect(
            await at(w, i)
                .count('SELECT COUNT(*) AS n FROM recurrence_overrides '
                    'WHERE deleted_at IS NULL'),
            2,
            reason: 'one row per (rule, day) on device $i');
      }
      // Cleared on one device while another edits it: converges, no error.
      await w.run([
        const ExtOp(0, 'occ-clear', {'task': 't1', 'day': 4}),
        const ExtOp(1, 'occ-set', {'task': 't1', 'day': 4, 'notes': 'again'}),
        const ExtOp(2, 'occ-clear', {'task': 't1', 'day': 3}),
        ...settleAll,
        ...settleAll,
      ]);
      expect(await w.settle(), greaterThan(0));
      final shapes = <String>{};
      for (var i = 0; i < 3; i++) {
        shapes.add(
          '${await column(at(w, i), 'SELECT id, status, notes, deleted_at '
              'FROM recurrence_overrides ORDER BY id', 'id')}'
          '${await column(at(w, i), 'SELECT status FROM recurrence_overrides '
              'ORDER BY id', 'status')}'
          '${await column(at(w, i), 'SELECT notes FROM recurrence_overrides '
              'ORDER BY id', 'notes')}'
          '${await column(at(w, i), 'SELECT deleted_at FROM recurrence_overrides '
              'ORDER BY id', 'deleted_at')}',
        );
      }
      expect(shapes, hasLength(1), reason: '$shapes');
      // The rule is deleted with its overrides while one is being edited.
      await w.run([
        const DeleteOp(0, 'tasks', 't1'),
        const ExtOp(1, 'occ-set', {'task': 't1', 'day': 5, 'skip': true}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        expect(
            await at(w, i)
                .count('SELECT COUNT(*) AS n FROM recurrence_overrides '
                    'WHERE deleted_at IS NULL'),
            0,
            reason: 'no live override of a deleted rule on device $i');
      }
      expect(await checkAllInvariants(w), isEmpty);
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

    // ── P4 life tables ────────────────────────────────────────────────────

    test('two devices complete one habit day offline: one row on each',
        () async {
      final w = await named([
        const ExtOp(0, 'habit-new', {'id': 'hb1', 'name': 'Read'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'habit-done', {'habit': 'hb1', 'day': 3}),
        const ExtOp(1, 'habit-done', {'habit': 'hb1', 'day': 3}),
        const ExtOp(2, 'habit-done', {'habit': 'hb1', 'day': 3}),
        ...settleAll,
        ...settleAll,
      ]);
      final ids = <Object?>{};
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(await p.count('SELECT COUNT(*) AS n FROM habit_completions'), 1);
        ids.addAll(await column(p, 'SELECT id FROM habit_completions', 'id'));
        expect(
            await p.count('SELECT COUNT(*) AS n FROM habit_completions '
                'WHERE deleted_at IS NULL'),
            1);
      }
      expect(ids, hasLength(1), reason: 'the same deterministic id everywhere');
    });

    test(
        'a day undone on one device while done again on another converges '
        'to one row', () async {
      await named([
        const ExtOp(0, 'habit-new', {'id': 'hb1', 'name': 'Read'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'habit-done', {'habit': 'hb1', 'day': 3}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'habit-undo', {'habit': 'hb1', 'day': 3}),
        const ExtOp(1, 'habit-undo', {'habit': 'hb1', 'day': 3}),
        const ExtOp(1, 'habit-done', {'habit': 'hb1', 'day': 3}),
        ...settleAll,
        ...settleAll,
      ]);
    });

    test(
        'a habit deleted on one device while another completes a day '
        'offline: the late completion is not resurrected', () async {
      final w = await named([
        const ExtOp(0, 'habit-new', {'id': 'hb1', 'name': 'Read'}),
        const ExtOp(0, 'habit-done', {'habit': 'hb1', 'day': 1}),
        const ExtOp(0, 'habit-done', {'habit': 'hb1', 'day': 2}),
        const ExtOp(0, 'habit-skip', {'habit': 'hb1', 'day': 3}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'habit-del', {'habit': 'hb1'}),
        // Offline on another device meanwhile.
        const ExtOp(1, 'habit-done', {'habit': 'hb1', 'day': 4}),
        const ExtOp(1, 'habit-challenge', {'habit': 'hb1', 'day': 4, 'n': 7}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM habits '
                'WHERE deleted_at IS NULL'),
            0);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM habit_completions '
                'WHERE deleted_at IS NULL'),
            0,
            reason: 'no live completion under a deleted habit (device $i)');
        expect(await p.count('SELECT COUNT(*) AS n FROM habit_completions'), 3,
            reason: 'the rows are kept as tombstones');
        expect(
            await p.count('SELECT COUNT(*) AS n FROM habit_challenges '
                'WHERE deleted_at IS NULL'),
            0);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM habit_skips '
                'WHERE deleted_at IS NULL'),
            0);
      }
    });

    test('a habit stacked in a cycle by two devices is read without error',
        () async {
      final w = await named([
        const ExtOp(0, 'habit-new', {'id': 'hb1', 'name': 'A'}),
        const ExtOp(0, 'habit-new', {'id': 'hb2', 'name': 'B'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'habit-stack', {'habit': 'hb1', 'after': 'hb2'}),
        const ExtOp(1, 'habit-stack', {'habit': 'hb2', 'after': 'hb1'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        final today = await p.habits.listWithToday(LocalDate(2026, 1, 5));
        expect(today, hasLength(2));
        final afterOf = {
          for (final t in today)
            if (t.stackAfterHabitId != null) t.habit.id: t.stackAfterHabitId!,
        };
        expect(findStackCycle(afterOf), isNotNull,
            reason: 'the merge closed a cycle; readers must not loop on it');
      }
    });

    test('a routine counter set on two devices keeps the later value',
        () async {
      final w = await named([
        const ExtOp(
            0, 'routine-new', {'id': 'ri1', 'name': 'Water', 'counter': true}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'routine-set', {'item': 'ri1', 'day': 2, 'value': 3}),
        const AdvanceOp(3600000),
        const ExtOp(1, 'routine-set', {'item': 'ri1', 'day': 2, 'value': 5}),
        ...settleAll,
        ...settleAll,
      ]);
      final values = <Object?>{};
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(await p.count('SELECT COUNT(*) AS n FROM routine_logs'), 1);
        values
            .addAll(await column(p, 'SELECT value FROM routine_logs', 'value'));
      }
      expect(values, hasLength(1), reason: 'all devices agree');
    });

    test('one mood per day from two devices is one row; both notes are kept',
        () async {
      final w = await named([
        const ExtOp(0, 'mood', {'day': 4, 'level': 2, 'note': 'rough'}),
        const ExtOp(1, 'mood', {'day': 4, 'level': 4, 'note': 'better'}),
        ...settleAll,
        ...settleAll,
      ]);
      final lost = <String>{};
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(await p.count('SELECT COUNT(*) AS n FROM mood_logs'), 1);
        for (final c in await w.devices[i].store.readConflicts()) {
          if (c.table == 'mood_logs' && c.column == 'note') {
            lost.add(c.lostValue! as String);
          }
        }
      }
      expect(lost, hasLength(1), reason: 'the note that lost is recoverable');
      expect({'rough', 'better'}, contains(lost.single));
    });

    test('a title edit and a quarter move on two devices both survive',
        () async {
      final w = await named([
        const ExtOp(0, 'goal-new',
            {'id': 'gl1', 'title': 'Ship', 'quarter': '2026-Q1'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'goal-edit', {'goal': 'gl1', 'title': 'Launch'}),
        const ExtOp(1, 'goal-edit', {'goal': 'gl1', 'quarter': '2026-Q3'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final row = await column(
            at(w, i), 'SELECT title || quarter AS tq FROM goals', 'tq');
        expect(row, ['Launch2026-Q3'], reason: 'device $i');
      }
    });

    test('key result values and links from two devices merge', () async {
      final w = await named([
        _task(0, 't1'),
        const ExtOp(0, 'goal-new',
            {'id': 'gl1', 'title': 'Ship', 'quarter': '2026-Q1'}),
        const ExtOp(0, 'kr-new',
            {'id': 'kr1', 'goal': 'gl1', 'title': 'Users', 'target': 10}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'kr-set', {'kr': 'kr1', 'value': 4}),
        const ExtOp(1, 'goal-link', {'goal': 'gl1', 'task': 't1'}),
        const ExtOp(2, 'goal-link', {'goal': 'gl1', 'task': 't1'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await column(
                p, 'SELECT current_value FROM key_results', 'current_value'),
            [4.0]);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM goal_links '
                'WHERE deleted_at IS NULL'),
            1,
            reason: 'two devices linking one target is one membership');
      }
    });

    test('concurrent ritual edits keep the losing text recoverable', () async {
      final w = await named([
        const ExtOp(0, 'ritual', {
          'kind': 'morning',
          'day': 1,
          'intention': 'base',
          'step': 1,
        }),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'ritual', {
          'kind': 'morning',
          'day': 1,
          'intention': 'from zero',
          'step': 2,
        }),
        const ExtOp(1, 'ritual', {
          'kind': 'morning',
          'day': 1,
          'intention': 'from one',
          'step': 3,
        }),
        ...settleAll,
        ...settleAll,
      ]);
      final lost = <String>{};
      for (var i = 0; i < 3; i++) {
        expect(
            await at(w, i).count('SELECT COUNT(*) AS n FROM ritual_logs'), 1);
        for (final c in await w.devices[i].store.readConflicts()) {
          if (c.table == 'ritual_logs' && c.column == 'intention') {
            lost.add(c.lostValue! as String);
          }
        }
      }
      expect(lost, hasLength(1));
      expect({'from zero', 'from one'}, contains(lost.single));
    });

    test(
        'a milestone deleted while another device links a task to it leaves '
        'a link that reads as none', () async {
      final w = await named([
        const CreateOp(0, 'projects', 'p1',
            {'name': 'P', 'description': 'd', 'area_id': null}),
        _task(0, 't1', project: 'p1'),
        _task(0, 't2', project: 'p1'),
        const ExtOp(
            0, 'ms-new', {'id': 'ms1', 'project': 'p1', 'name': 'Beta'}),
        const ExtOp(0, 'ms-link', {'ms': 'ms1', 'task': 't1'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'ms-del', {'ms': 'ms1'}),
        const ExtOp(1, 'ms-link', {'ms': 'ms1', 'task': 't2'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM milestones '
                'WHERE deleted_at IS NULL'),
            0);
        final tasks = await p.db
            .customSelect(
                'SELECT id FROM tasks WHERE deleted_at IS NULL ORDER BY id')
            .get();
        for (final t in tasks) {
          expect(
              await p.milestones.milestoneOfTask(t.read<String>('id')), isNull,
              reason: 'a link to a deleted milestone reads as no link');
        }
        expect(await p.db.foreignKeyViolations(), isEmpty);
      }
    });

    test(
        'sleep on one day from two devices is one row; water and steps '
        'edited after the day exists both survive', () async {
      final w = await named([
        const ExtOp(
            0, 'sleep', {'day': 2, 'bed': '23:15', 'wake': '06:30', 'q': 3}),
        const ExtOp(1, 'sleep', {'day': 2, 'bed': '00:45', 'wake': '07:10'}),
        const ExtOp(0, 'water', {'day': 2, 'n': 1}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'water', {'day': 2, 'n': 4}),
        const ExtOp(1, 'steps', {'day': 2, 'n': 3000}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(await p.count('SELECT COUNT(*) AS n FROM sleep_logs'), 1);
        expect(await p.count('SELECT COUNT(*) AS n FROM wellness_days'), 1);
        expect(
            await column(
                p,
                "SELECT water_count || '/' || steps AS ws FROM wellness_days",
                'ws'),
            ['4/3000'],
            reason: 'water from one device and steps from the other both stay');
      }
    });

    test(
        'water and steps both created offline on one day: one row, one '
        'device wins both fields (the other field is not merged)', () async {
      final w = await named([
        const ExtOp(0, 'water', {'day': 2, 'n': 4}),
        const ExtOp(1, 'steps', {'day': 2, 'n': 3000}),
        ...settleAll,
        ...settleAll,
      ]);
      final seen = <Object?>{};
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(await p.count('SELECT COUNT(*) AS n FROM wellness_days'), 1);
        seen.addAll(await column(
            p,
            "SELECT water_count || '/' || steps AS ws FROM wellness_days",
            'ws'));
      }
      expect(seen, hasLength(1), reason: 'all devices agree');
    });
    // ── P5: notes, reading list, templates ─────────────────────────────────

    ExtOp note(int d, String id, String text,
            {String? folder, String title = 'A note'}) =>
        ExtOp(d, 'note-new',
            {'id': id, 'title': title, 'text': text, 'folder': folder});
    ExtOp save(int d, String id, String text) =>
        ExtOp(d, 'note-save', {'note': id, 'text': text});

    Future<String> noteId(Peer p, String title) async =>
        (await p.db.customSelect('SELECT id FROM notes WHERE title = ?',
                variables: [Variable<String>(title)]).getSingle())
            .read<String>('id');

    Future<String> bodyText(Peer p, String id) async => NoteDocument.parse(
            (await p.db.customSelect('SELECT body FROM notes WHERE id = ?',
                    variables: [Variable<String>(id)]).getSingle())
                .read<String>('body'))
        .plainText;

    test(
        'two devices edit one note body: both texts survive, the loser can '
        'be kept as a version and restored', () async {
      final w = await named([
        note(0, 'nt1', 'start'),
        ...settleAll,
        ...settleAll,
        save(0, 'nt1', 'from zero'),
        save(1, 'nt1', 'from one'),
        ...settleAll,
        ...settleAll,
      ]);
      final id = await noteId(at(w, 0), 'A note');
      final finals = {
        for (var i = 0; i < 3; i++) await bodyText(at(w, i), id),
      };
      expect(finals, hasLength(1), reason: 'every device holds the same body');
      final winner = finals.single;
      expect({'from zero', 'from one'}, contains(winner));
      final loser = winner == 'from zero' ? 'from one' : 'from zero';

      NoteBodyConflict? kept;
      Peer? keeper;
      final lostTexts = <String>{};
      for (var i = 0; i < 3; i++) {
        for (final c in await at(w, i).noteVersions.conflictsOf(id)) {
          lostTexts.add(NoteDocument.parse(c.lostBody).plainText);
          kept ??= c;
          keeper ??= at(w, i);
        }
      }
      expect(lostTexts, {loser}, reason: 'exactly the losing text is kept');

      final v = await keeper!.noteVersions.keepConflictAsVersion(kept!.id);
      expect(NoteDocument.parse(v.body).plainText, loser);
      final restored = await keeper.noteVersions.restore(v.id);
      expect(NoteDocument.parse(restored.note.body).plainText, loser);
      final found = await NoteSearchRepository(
        keeper.db,
        keeper.context,
        keeper.tombstones,
      ).search(loser);
      expect(found.map((h) => h.note.id), [id]);
    });

    test(
        'a title edit on one device and a pin and move on another all '
        'survive', () async {
      final w = await named([
        const ExtOp(0, 'nfolder-new', {'id': 'nf1', 'name': 'Inbox'}),
        note(0, 'nt1', 'body'),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'note-title', {'note': 'nt1', 'title': 'Renamed'}),
        const ExtOp(1, 'note-pin', {'note': 'nt1', 'pinned': true}),
        const ExtOp(1, 'note-move', {'note': 'nt1', 'folder': 'nf1'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final row = await at(w, i)
            .db
            .customSelect('SELECT title, pinned, folder_id FROM notes')
            .getSingle();
        expect(row.read<String>('title'), 'Renamed', reason: 'device $i');
        expect(row.read<int>('pinned'), 1);
        expect(row.read<String?>('folder_id'), isNotNull);
        expect(
            await at(w, i).notes.list(
                filter: NoteFilter(folderId: row.read<String>('folder_id'))),
            hasLength(1));
        expect(
            await NoteSearchRepository(
                    at(w, i).db, at(w, i).context, at(w, i).tombstones)
                .search('renamed'),
            hasLength(1));
      }
    });

    test(
        'a note deleted on one device while another tags and edits it is '
        'deleted everywhere, with its tags and index entries', () async {
      final w = await named([
        note(0, 'nt1', 'gone soon'),
        const ExtOp(0, 'note-tag', {'note': 'nt1', 'tagName': 'alpha'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'note-del', {'note': 'nt1'}),
        save(1, 'nt1', 'edited meanwhile'),
        const ExtOp(1, 'note-tag', {'note': 'nt1', 'tagName': 'beta'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM notes WHERE deleted_at IS NULL'),
            0);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM note_tags WHERE deleted_at IS NULL'),
            0);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM note_versions WHERE deleted_at IS NULL'),
            0);
        expect(await p.count('SELECT COUNT(*) AS n FROM notes_fts'), 0);
        expect(await p.count('SELECT COUNT(*) AS n FROM note_link_index'), 0);
      }
    });

    test(
        'a folder deleted on one device while another files a new note in '
        'it: the note reads as unfiled everywhere', () async {
      final w = await named([
        const ExtOp(0, 'nfolder-new', {'id': 'nf1', 'name': 'Old'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'nfolder-del', {'folder': 'nf1'}),
        note(1, 'nt1', 'late arrival', folder: 'nf1'),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        final folder =
            (await p.db.customSelect('SELECT id FROM note_folders').getSingle())
                .read<String>('id');
        expect(await p.noteFolders.find(folder), isNull);
        expect([
          for (final n
              in await p.notes.list(filter: const NoteFilter(unfiled: true)))
            n.title
        ], [
          'A note'
        ], reason: 'device $i');
        expect(
            await p.notes.list(filter: NoteFilter(folderId: folder)), isEmpty);
        expect((await p.notes.counts()).unfiled, 1);
      }
    });

    test(
        'folders moved into each other on two devices: every device draws '
        'the same tree with no loop', () async {
      final w = await named([
        const ExtOp(0, 'nfolder-new', {'id': 'nf1', 'name': 'A'}),
        const ExtOp(0, 'nfolder-new', {'id': 'nf2', 'name': 'B'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'nfolder-move', {'folder': 'nf1', 'parent': 'nf2'}),
        const ExtOp(1, 'nfolder-move', {'folder': 'nf2', 'parent': 'nf1'}),
        ...settleAll,
        ...settleAll,
      ]);
      final shapes = <String>{};
      for (var i = 0; i < 3; i++) {
        final tree = await at(w, i).noteFolders.tree();
        for (final id in tree.flatten().map((x) => x.id)) {
          tree.ancestors(id);
        }
        shapes.add([
          for (final f in await at(w, i).noteFolders.list())
            '${f.id}>${tree.parentOf(f.id)}',
        ].join(','));
        expect(tree.rootIds, hasLength(1), reason: 'the loop is cut once');
      }
      expect(shapes, hasLength(1), reason: 'the same tree on every device');
    });

    test(
        'the same tag made on two devices is one tag and keeps its notes '
        'and reading items', () async {
      final w = await named([
        note(0, 'nt1', 'tagged note'),
        const ExtOp(0, 'read-new', {'id': 'rd1', 'title': 'tagged read'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'note-tag', {'note': 'nt1', 'tagName': 'alpha'}),
        const ExtOp(1, 'read-tag', {'item': 'rd1', 'tagName': 'alpha'}),
        ...settleAll,
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count(
                "SELECT COUNT(*) AS n FROM tags WHERE name = 'alpha' AND deleted_at IS NULL"),
            1,
            reason: 'one live tag on device $i');
        final id = await noteId(p, 'A note');
        expect(await p.notes.tagIdsOf(id), hasLength(1));
        final item = (await p.reading.list()).single;
        expect(await p.reading.tagIdsOf(item.id), hasLength(1));
        expect((await p.notes.tagIdsOf(id)).single,
            (await p.reading.tagIdsOf(item.id)).single,
            reason: 'both point at the surviving tag');
      }
    });

    test(
        'a tag removed on one device and re-added on another converges on '
        'one membership row', () async {
      final w = await named([
        note(0, 'nt1', 'x'),
        const ExtOp(0, 'note-tag', {'note': 'nt1', 'tagName': 'alpha'}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'note-untag', {'note': 'nt1', 'tagName': 'alpha'}),
        const ExtOp(1, 'note-untag', {'note': 'nt1', 'tagName': 'alpha'}),
        const ExtOp(1, 'note-tag', {'note': 'nt1', 'tagName': 'alpha'}),
        ...settleAll,
        ...settleAll,
      ]);
      final lives = <int>{};
      for (var i = 0; i < 3; i++) {
        expect(await at(w, i).count('SELECT COUNT(*) AS n FROM note_tags'), 1,
            reason: 'one deterministic row, however often it flipped');
        lives.add(await at(w, i).count(
            'SELECT COUNT(*) AS n FROM note_tags WHERE deleted_at IS NULL'));
      }
      expect(lives, hasLength(1), reason: 'every device agrees');
    });

    test('built-in templates seeded offline on three devices are one set',
        () async {
      final w = await named([
        const ExtOp(0, 'tmpl-seed', {}),
        const ExtOp(1, 'tmpl-seed', {}),
        const ExtOp(2, 'tmpl-seed', {}),
        ...settleAll,
        ...settleAll,
      ]);
      final items = builtinTemplates.fold<int>(0, (a, b) => a + b.items.length);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(await p.count('SELECT COUNT(*) AS n FROM templates'),
            builtinTemplates.length);
        expect(
            await p.count('SELECT COUNT(*) AS n FROM template_items'), items);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM templates WHERE deleted_at IS NOT NULL'),
            0);
      }
    });

    test(
        'a reading item converted to a task on one device while another '
        'marks it read: both survive', () async {
      final w = await named([
        const ExtOp(0, 'read-new', {'id': 'rd1', 'title': 'Paper', 'est': 30}),
        ...settleAll,
        ...settleAll,
        const ExtOp(0, 'read-convert', {'item': 'rd1'}),
        const ExtOp(
            1, 'read-status', {'item': 'rd1', 'status': 'read', 'rating': 4}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        final item = (await p.reading.list()).single;
        expect(item.status, 'read');
        expect(item.rating, 4);
        expect(item.convertedTaskId, isNotNull);
        expect(await p.tasks.find(item.convertedTaskId!), isNotNull,
            reason: 'the task arrived on device $i');
      }
    });

    test(
        'two devices appending to one note\'s history: the history is the '
        'union', () async {
      final w = await named([
        note(0, 'nt1', 'start'),
        ...settleAll,
        ...settleAll,
        save(0, 'nt1', 'first words'),
        save(1, 'nt1', 'other words'),
        const ExtOp(1, 'note-snap', {'note': 'nt1'}),
        ...settleAll,
        ...settleAll,
      ]);
      final counts = <int>{};
      for (var i = 0; i < 3; i++) {
        counts.add(
            await at(w, i).count('SELECT COUNT(*) AS n FROM note_versions'));
      }
      expect(counts, hasLength(1));
      expect(counts.single, greaterThanOrEqualTo(2));
    });

    test(
        'a task deleted on one device while another links a note to it: no '
        'live link remains', () async {
      final w = await named([
        _task(0, 't1'),
        note(0, 'nt1', 'about the task'),
        ...settleAll,
        ...settleAll,
        const DeleteOp(0, 'tasks', 't1'),
        const ExtOp(1, 'note-link', {'note': 'nt1', 'task': 't1'}),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM note_task_links WHERE deleted_at IS NULL'),
            0);
        expect(
            await p.count(
                'SELECT COUNT(*) AS n FROM notes WHERE deleted_at IS NULL'),
            1);
      }
    });

    test(
        'a link written in a note on one device gives a backlink on the '
        'others', () async {
      final w = await named([
        note(0, 'nt1', 'target'),
        ...settleAll,
        ...settleAll,
        const ExtOp(1, 'note-new', {
          'id': 'nt2',
          'title': 'Source',
          'text': 'points at it',
          'link': 'nt1',
        }),
        ...settleAll,
        ...settleAll,
      ]);
      for (var i = 0; i < 3; i++) {
        final p = at(w, i);
        final target = await noteId(p, 'A note');
        expect([
          for (final n in await p.noteLinks.backlinksOfNote(target)) n.title
        ], [
          'Source'
        ], reason: 'device $i rebuilt its backlink index on apply');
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

    test('a habit completion changed on one device is a divergence (I1)',
        () async {
      final w = SimWorld(_config, seed: 1);
      await w.run([
        const ExtOp(0, 'habit-new', {'id': 'hb1', 'name': 'Read'}),
        const ExtOp(0, 'habit-done', {'habit': 'hb1', 'day': 2}),
        const SyncOp(0),
        const SyncOp(1),
        const SyncOp(2),
      ]);
      expect(await w.settle(), greaterThan(0));
      addTearDown(w.stop);
      expect(await checkAllInvariants(w), isEmpty);
      await corrupt(
        w.devices.last as DriftSimDevice,
        'UPDATE habit_completions SET recorded_at = 0',
      );
      expect((await checkConvergence(w)).join(), contains('habit_completions'));
    });

    test('a mood changed on one device is a divergence (I1)', () async {
      final w = SimWorld(_config, seed: 1);
      await w.run([
        const ExtOp(0, 'mood', {'day': 1, 'level': 3}),
        const SyncOp(0),
        const SyncOp(1),
        const SyncOp(2),
      ]);
      expect(await w.settle(), greaterThan(0));
      addTearDown(w.stop);
      expect(await checkAllInvariants(w), isEmpty);
      await corrupt(
        w.devices.first as DriftSimDevice,
        'UPDATE mood_logs SET level = 5',
      );
      expect((await checkConvergence(w)).join(), isNot(isEmpty));
    });

    test(
        'a ledger fact changed on one device is a divergence (I1) and shows '
        'in the ledger-derived values', () async {
      final w = SimWorld(_config, seed: 1);
      await w.run([
        const ExtOp(0, 'fin-acct-new', {
          'id': 'fa1',
          'name': 'Cash',
          'kindName': 'cash',
          'opening': 100000,
        }),
        const ExtOp(0, 'fin-tx-new', {
          'id': 'fx1',
          'acct': 'fa1',
          'type': 'expense',
          'amount': 1000,
          'day': 1,
          'cat': null,
          'desc': null,
        }),
        const SyncOp(0),
        const SyncOp(1),
        const SyncOp(2),
      ]);
      expect(await w.settle(), greaterThan(0));
      addTearDown(w.stop);
      expect(await checkAllInvariants(w), isEmpty);
      expect(await driftChecks(w), isEmpty);
      await corrupt(
        w.devices.first as DriftSimDevice,
        'UPDATE transactions SET amount_minor = 5',
      );
      expect((await checkConvergence(w)).join(), isNot(isEmpty));
      expect((await driftChecks(w)).join(),
          contains('ledger-derived values differ across devices'));
    });

    test('a fact lost on every device is caught by the reference (I4)',
        () async {
      final w = SimWorld(_config, seed: 1);
      await w.run([
        const ExtOp(0, 'fin-acct-new', {
          'id': 'fa1',
          'name': 'Cash',
          'kindName': 'cash',
          'opening': 100000,
        }),
        const ExtOp(0, 'fin-tx-new', {
          'id': 'fx1',
          'acct': 'fa1',
          'type': 'expense',
          'amount': 1000,
          'day': 1,
          'cat': null,
          'desc': null,
        }),
        const SyncOp(0),
        const SyncOp(1),
        const SyncOp(2),
      ]);
      expect(await w.settle(), greaterThan(0));
      addTearDown(w.stop);
      for (final n in w.devices) {
        await corrupt(
          n as DriftSimDevice,
          'UPDATE transactions SET amount_minor = 5',
        );
      }
      expect(await checkConvergence(w), isEmpty);
      expect((await driftChecks(w)).join(), contains('amount_minor'));
    });

    Future<SimWorld> withNote() async {
      final w = SimWorld(_config, seed: 1);
      await w.run([
        const ExtOp(0, 'note-new', {
          'id': 'nt1',
          'title': 'N',
          'text': 'some body',
          'folder': null,
        }),
        const ExtOp(0, 'note-tag', {'note': 'nt1', 'tagName': 'alpha'}),
        const SyncOp(0),
        const SyncOp(1),
        const SyncOp(2),
      ]);
      expect(await w.settle(), greaterThan(0));
      addTearDown(w.stop);
      expect(await checkAllInvariants(w), isEmpty);
      expect(await driftChecks(w), isEmpty);
      return w;
    }

    test('a note body changed on one device is a divergence (I1)', () async {
      final w = await withNote();
      await corrupt(
        w.devices.last as DriftSimDevice,
        "UPDATE notes SET body = '[{\"insert\":\"tampered\\\\n\"}]'",
      );
      expect((await checkConvergence(w)).join(), contains('notes'));
    });

    test('a note membership changed on one device is a divergence (I1)',
        () async {
      final w = await withNote();
      await corrupt(
        w.devices.first as DriftSimDevice,
        'UPDATE note_tags SET deleted_at = 1',
      );
      expect((await checkConvergence(w)).join(), contains('note_tags'));
    });

    test('a search index that fell behind the notes is caught', () async {
      final w = await withNote();
      await (w.devices.first as DriftSimDevice)
          .peer
          .db
          .customStatement('DELETE FROM notes_fts');
      expect((await driftChecks(w)).join(), contains('indexes disagree'));
    });

    test('a live membership under a deleted note is caught (I6)', () async {
      final w = await withNote();
      await corrupt(
        w.devices.first as DriftSimDevice,
        'UPDATE notes SET deleted_at = 1',
      );
      final problems = (await driftChecks(w)).join();
      expect(problems, contains('live note_tags under a deleted notes'));
    });
  });
}
