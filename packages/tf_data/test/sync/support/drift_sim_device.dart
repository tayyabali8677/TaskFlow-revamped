/// A simulated device backed by a real in-memory database and the real
/// repositories (P2-T13).
///
/// The tf_sync simulator drives it with its usual scripts. Every op goes
/// through the repository API, so stamping, the capture triggers, the
/// cascade rules and the hard-delete guard are all exercised. The oracle
/// (`ReferenceModel`) is fed from what each op wrote, read back as the
/// field clocks the triggers recorded; it never looks at the other
/// devices.
library;

import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import 'peer.dart';

/// Symbolic ids of a script to the real ids the repositories made, shared by
/// the devices of one world.
final class DriftSimShared {
  final Map<String, String> real = {};

  /// Rows each device took a backup of (named scenarios).
  final Map<String, List<int>> backups = {};
}

final Expando<DriftSimShared> _shared = Expando('DriftSimShared');

/// What the symbolic generator calls a task status, as the real enum.
TaskStatus simStatus(Object? v) => switch (v) {
      'done' => TaskStatus.completed,
      'waiting' => TaskStatus.onHold,
      _ => TaskStatus.notStarted,
    };

/// The node factory for `SimConfig.nodeFactory`.
SimNode driftSimNode(SimNodeSpec spec) => DriftSimDevice(
      spec,
      _shared[spec.time] ??= DriftSimShared(),
    );

final class DriftSimDevice implements SimNode {
  DriftSimDevice(this.spec, this.shared) : schemaVersion = spec.schemaVersion;

  final SimNodeSpec spec;
  final DriftSimShared shared;
  Peer? _peer;

  Peer get peer => _peer!;

  @override
  int get index => spec.index;
  @override
  String get id => spec.id;
  @override
  SimClock get wall => spec.wall;
  @override
  Mailbox get mailbox => spec.mailbox;
  @override
  int schemaVersion;
  @override
  ReplicaStore get store => peer.service.store;
  @override
  final List<String> problems = [];

  String _maxStamp = '';

  @override
  Future<void> open() async {
    _peer ??= await Peer.openWith(
      discriminator: spec.id,
      mailbox: spec.mailbox,
      wallMs: spec.wall.now,
    );
  }

  @override
  Future<void> close() async => _peer?.close();

  @override
  Future<void> sync() async {
    await peer.service.sync();
  }

  @override
  Future<int> pendingLocal() => peer.service.store.outboxLength();

  // ------------------------------------------------------------------ ops

  @override
  Future<bool> exec(SimOp op) async {
    final before = peer.context.lastIssued.toString();
    final seqRow = await peer.db
        .customSelect('SELECT MAX(seq) AS m FROM sync_outbox')
        .getSingle();
    final seqBefore = seqRow.read<int?>('m') ?? 0;
    bool done;
    try {
      done = await _run(op);
    } on StateError {
      // A repository refused (name taken, parent gone, restore refused):
      // the op is skipped, as a person could not have done it.
      done = false;
    } on DeleteRestrictedException {
      // A delete the policy refuses (a category still used).
      done = false;
    } on LedgerRuleViolation {
      // A money rule said no (a second reversal, a void of a reversed
      // record): a person would have been told no.
      done = false;
    }
    if (done) await _record(before, seqBefore);
    return done;
  }

  Future<bool> _run(SimOp op) async {
    switch (op) {
      case CreateOp():
        return _create(op);
      case EditOp():
        return _edit(op);
      case DeleteOp():
        return _delete(op);
      case ReviveOp():
        return _revive(op);
      case MemberAddOp():
        return _memberAdd(op);
      case MemberRemoveOp():
        return _memberRemove(op);
      case LedgerAppendOp():
        return false; // the generator's own ledger op; finance has `fin-*`
      case ExtOp():
        return _ext(op);
      default:
        throw ArgumentError('Not a data op: ${op.runtimeType}');
    }
  }

  String? _real(Object? sym) => sym is String ? shared.real[sym] : null;

  Future<bool> _live(String table, String? realId) async {
    if (realId == null) return false;
    final rows = await peer.db.customSelect(
      'SELECT 1 FROM $table WHERE id = ? AND deleted_at IS NULL',
      variables: [Variable<String>(realId)],
    ).get();
    return rows.isNotEmpty;
  }

  LocalDate? _due(Object? v) =>
      v is int ? LocalDate(2026, 1, 1).addDays(v) : null;

  Future<bool> _create(CreateOp op) async {
    final v = op.values;
    switch (op.table) {
      case 'areas':
        final a = await peer.areas.create(name: v['name']! as String);
        shared.real[op.id] = a.id;
      case 'projects':
        String? area;
        if (v['area_id'] != null) {
          area = _real(v['area_id']);
          if (!await _live('areas', area)) return false;
        }
        final p = await peer.projects.create(
          areaId: area,
          name: v['name']! as String,
          description: v['description'] as String?,
        );
        shared.real[op.id] = p.id;
      case 'tasks':
        String? project;
        if (v['project_id'] != null) {
          project = _real(v['project_id']);
          if (!await _live('projects', project)) return false;
        }
        final t = await peer.tasks.create(
          projectId: project,
          title: v['title']! as String,
          notes: v['notes'] as String?,
          status: simStatus(v['status']),
          dueDate: _due(v['due']),
        );
        shared.real[op.id] = t.id;
      case 'subtasks':
        final task = _real(v['task_id']);
        if (!await _live('tasks', task)) return false;
        final s = await peer.subtasks.create(
          taskId: task!,
          title: v['title']! as String,
        );
        shared.real[op.id] = s.id;
      case 'tags':
        final t = await peer.tags.create(name: v['name']! as String);
        shared.real[op.id] = t.id;
      default:
        return false;
    }
    return true;
  }

  Future<bool> _edit(EditOp op) async {
    final real = _real(op.id);
    if (!await _live(op.table, real)) return false;
    final v = op.values;
    switch (op.table) {
      case 'areas':
        await peer.areas.update(
          real!,
          name: v.containsKey('name')
              ? Value(v['name']! as String)
              : const Value.absent(),
        );
      case 'projects':
        await peer.projects.update(
          real!,
          name: v.containsKey('name')
              ? Value(v['name']! as String)
              : const Value.absent(),
          description: v.containsKey('description')
              ? Value(v['description'] as String?)
              : const Value.absent(),
        );
      case 'tasks':
        await peer.tasks.update(
          real!,
          title: v.containsKey('title')
              ? Value(v['title']! as String)
              : const Value.absent(),
          notes: v.containsKey('notes')
              ? Value(v['notes'] as String?)
              : const Value.absent(),
          dueDate: v.containsKey('due')
              ? Value(_due(v['due']))
              : const Value.absent(),
          status: v.containsKey('status')
              ? Value(simStatus(v['status']))
              : const Value.absent(),
        );
      case 'subtasks':
        await peer.subtasks.update(
          real!,
          title: v.containsKey('title')
              ? Value(v['title']! as String)
              : const Value.absent(),
          done: v.containsKey('done')
              ? Value(v['done']! as bool)
              : const Value.absent(),
        );
      default:
        return false;
    }
    return true;
  }

  Future<bool> _delete(DeleteOp op) async {
    final real = _real(op.id);
    if (!await _live(op.table, real)) return false;
    switch (op.table) {
      case 'projects':
        await peer.projects.delete(real!);
      case 'tasks':
        await peer.tasks.delete(real!);
      case 'subtasks':
        await peer.subtasks.delete(real!);
      default:
        return false;
    }
    return true;
  }

  Future<bool> _revive(ReviveOp op) async {
    if (op.table != 'subtasks') return false;
    final real = _real(op.id);
    if (real == null) return false;
    final rows = await peer.db.customSelect(
      'SELECT hlc, deleted_at FROM subtasks WHERE id = ?',
      variables: [Variable<String>(real)],
    ).get();
    if (rows.isEmpty || rows.single.read<int?>('deleted_at') == null) {
      return false;
    }
    await peer.tombstones.restore(
      'subtasks',
      real,
      expectedHlc: rows.single.read<String>('hlc'),
    );
    return true;
  }

  Future<bool> _memberAdd(MemberAddOp op) async {
    final task = _real(op.taskId);
    final tag = _real(op.tagId);
    if (!await _live('tasks', task) || !await _live('tags', tag)) {
      return false;
    }
    if ((await peer.taskTags.tagIdsForTask(task!)).contains(tag)) return false;
    await peer.taskTags.add(taskId: task, tagId: tag!);
    return true;
  }

  Future<bool> _memberRemove(MemberRemoveOp op) async {
    final task = _real(op.taskId);
    final tag = _real(op.tagId);
    if (task == null || tag == null) return false;
    if (!(await peer.taskTags.tagIdsForTask(task)).contains(tag)) return false;
    await peer.taskTags.remove(taskId: task, tagId: tag);
    return true;
  }

  /// The ops of this package: recurrence rules, reminders, time blocks, focus
  /// sessions and energy zones.
  Future<bool> _ext(ExtOp op) async {
    switch (op.kind) {
      case 'rule-set':
        final task = _real(op.params['task']);
        if (!await _live('tasks', task)) return false;
        final rule = RecurrenceRule(
          frequency: Frequency.values.byName(op.params['freq']! as String),
          startDate: LocalDate(2026, 1, 1),
        );
        final live = await peer.db.customSelect(
          'SELECT id FROM recurrence_rules WHERE task_id = ? '
          'AND deleted_at IS NULL',
          variables: [Variable<String>(task!)],
        ).get();
        if (live.isEmpty) {
          await peer.rules.create(taskId: task, rule: rule);
        } else {
          await peer.rules.update(live.first.read<String>('id'), rule);
        }
        return true;
      case 'task-undo-delete':
        // The Today / Tasks "Undo": a delete, then the guarded restore of
        // what that delete took (the task, its subtasks, rules, reminders).
        final task = _real(op.params['task']);
        if (!await _live('tasks', task)) return false;
        final r = await peer.tasks.bulkDelete({task!});
        await peer.tasks.restoreDeleted(r.deleteHlcs);
        return true;
      case 'occ-set':
      case 'occ-clear':
        final task = _real(op.params['task']);
        if (!await _live('tasks', task)) return false;
        final rule = await peer.db.customSelect(
          'SELECT id FROM recurrence_rules WHERE task_id = ? '
          'AND deleted_at IS NULL',
          variables: [Variable<String>(task!)],
        ).get();
        if (rule.isEmpty) return false;
        final id = rule.first.read<String>('id');
        final day = _simDay(op.params['day']! as int);
        if (op.kind == 'occ-clear') {
          await peer.overrides.clear(id, day);
        } else {
          await peer.overrides.upsert(
            id,
            day,
            status: op.params['skip'] == true ? TaskStatus.cancelled : null,
            notes: op.params['notes'] as String?,
          );
        }
        return true;
      case 'reminder-add':
        final task = _real(op.params['task']);
        if (!await _live('tasks', task)) return false;
        final current = await peer.reminders.listForTask(task!);
        await peer.reminders.setForTask(task, [
          ...current,
          ReminderSpec(
            id: Uuid.v7().toString(),
            taskId: task,
            mode: ReminderMode.beforeDue,
            offsetMinutes: op.params['offset']! as int,
          ),
        ]);
        return true;
      case 'reminder-clear':
        final task = _real(op.params['task']);
        if (!await _live('tasks', task)) return false;
        await peer.reminders.setForTask(task!, const []);
        return true;
      case 'sched':
      case 'move':
        final task = _real(op.params['task']);
        if (!await _live('tasks', task)) return false;
        final day = _simDay(op.params['day']! as int);
        final start = op.params['start']! as int;
        if (op.kind == 'sched') {
          await peer.scheduling.scheduleBlock(
            task!,
            date: day,
            startMinute: start,
            estimateMinutes: op.params['est'] as int?,
          );
        } else {
          await peer.scheduling.moveBlock(task!, date: day, startMinute: start);
        }
        return true;
      case 'resize':
        final task = _real(op.params['task']);
        if (!await _live('tasks', task)) return false;
        await peer.scheduling.resizeBlock(
          task!,
          estimateMinutes: op.params['est']! as int,
        );
        return true;
      case 'unsched':
        final task = _real(op.params['task']);
        if (!await _live('tasks', task)) return false;
        await peer.scheduling.unschedule(task!);
        return true;
      case 'focus':
        // History outlives its task: the task id is kept even when the task
        // is gone, so there is no liveness check here.
        final at = op.params['at']! as int;
        final kind = FocusPhase.values.byName(op.params['kind']! as String);
        final taskId = _real(op.params['task']);
        final secs = op.params['secs']! as int;
        await peer.focusSessions.append(
          FocusRecord(
            id: FocusRecord.idFor(at, taskId, kind),
            kind: kind,
            taskId: taskId,
            taskTitle: taskId == null ? null : 'snapshot',
            startedAtMs: at,
            endedAtMs: at + secs * 1000,
            plannedSeconds: secs,
            actualSeconds: secs,
            completed: true,
            localDate: _simDay(at ~/ 86400000),
          ),
        );
        return true;
      case 'focus-del':
        final live = await peer.db
            .customSelect(
              'SELECT id FROM focus_sessions WHERE deleted_at IS NULL '
              'ORDER BY id',
            )
            .get();
        if (live.isEmpty) return false;
        final pick = live[(op.params['n']! as int) % live.length];
        await peer.focusSessions.delete(pick.read<String>('id'));
        return true;
      case 'zones-seed':
        return peer.energyZones.seedDefaultIfEmpty();
      case 'zones-cut':
        // Two zones that split the day at `cut`; devices that cut it
        // differently edit the same rows' fields.
        final cut = op.params['cut']! as int;
        await peer.energyZones.replaceProfile([
          EnergyZone(
            startMinute: 0,
            endMinute: cut,
            level: EnergyLevel.values.byName(op.params['a']! as String),
          ),
          EnergyZone(
            startMinute: cut,
            endMinute: 1440,
            level: EnergyLevel.values.byName(op.params['b']! as String),
          ),
        ]);
        return true;
      default:
        return _life(op);
    }
  }

  LocalDate _simDay(int offset) => LocalDate(2026, 1, 1).addDays(offset);

  /// A Monday: the weeks of the sim start here (2026-01-05).
  LocalDate _simWeek(int n) => LocalDate(2026, 1, 5).addDays(7 * n);

  /// The real id of the live row [sym] names in [table], or null.
  Future<String?> _liveId(String table, Object? sym) async {
    final real = _real(sym);
    return await _live(table, real) ? real : null;
  }

  /// A repository refusing a value on purpose (a stacking cycle, a task of
  /// another project) is a person being told no: the op is skipped.
  Future<bool> _guard(Future<void> Function() body) async {
    try {
      await body();
      return true;
    } on ArgumentError {
      return false;
    }
  }

  /// The P4 ops: habits, routine, wellness, goals, milestones, rituals and
  /// weekly reviews. Symbolic ids: `hb` habits, `ri` routine items, `gl`
  /// goals, `kr` key results, `ms` milestones (the base script owns `a`, `p`,
  /// `t`, `s` and `g`).
  Future<bool> _life(ExtOp op) async {
    final p = op.params;
    switch (op.kind) {
      // ── habits ──────────────────────────────────────────────────────────
      case 'habit-new':
        final h = await peer.habits.create(
          name: p['name']! as String,
          startDate: LocalDate(2026, 1, 1),
          scheduleDays: (p['days'] as String?) ?? '1234567',
        );
        shared.real[p['id']! as String] = h.id;
        return true;
      case 'habit-edit':
        final id = await _liveId('habits', p['habit']);
        if (id == null) return false;
        await peer.habits.update(
          id,
          name: p.containsKey('name')
              ? Value(p['name']! as String)
              : const Value.absent(),
          description: p.containsKey('desc')
              ? Value(p['desc'] as String?)
              : const Value.absent(),
          reminderTime: p.containsKey('remind')
              ? Value(p['remind'] as String?)
              : const Value.absent(),
        );
        return true;
      case 'habit-done':
      case 'habit-undo':
      case 'habit-skip':
      case 'habit-unskip':
        final id = await _liveId('habits', p['habit']);
        if (id == null) return false;
        final day = _simDay(p['day']! as int);
        switch (op.kind) {
          case 'habit-done':
            await peer.habits.complete(id, day);
            return true;
          case 'habit-undo':
            return peer.habits.uncomplete(id, day);
          case 'habit-skip':
            await peer.habits.skip(id, day, reason: p['reason'] as String?);
            return true;
          default:
            return peer.habits.unskip(id, day);
        }
      case 'habit-stack':
        final id = await _liveId('habits', p['habit']);
        final after = await _liveId('habits', p['after']);
        if (id == null || after == null) return false;
        return _guard(() => peer.habits.setStack(id, after));
      case 'habit-challenge':
        final id = await _liveId('habits', p['habit']);
        if (id == null) return false;
        await peer.habits.createChallenge(
          habitId: id,
          title: 'c${p['n']}',
          targetDays: 5 + (p['n']! as int) % 20,
          startDate: _simDay(p['day']! as int),
          endDate: _simDay((p['day']! as int) + 30),
        );
        return true;
      case 'habit-del':
        final id = await _liveId('habits', p['habit']);
        if (id == null) return false;
        await peer.habits.delete(id);
        return true;
      // ── routine ─────────────────────────────────────────────────────────
      case 'routine-new':
        final counter = p['counter'] == true;
        final i = await peer.routine.createItem(
          name: p['name']! as String,
          kind: counter ? 'counter' : 'check',
          target: counter ? 8 : 1,
        );
        shared.real[p['id']! as String] = i.id;
        return true;
      case 'routine-set':
      case 'routine-inc':
        final id = await _liveId('routine_items', p['item']);
        if (id == null) return false;
        final day = _simDay(p['day']! as int);
        if (op.kind == 'routine-set') {
          await peer.routine.setValue(id, day, p['value']! as int);
        } else {
          await peer.routine.increment(id, day);
        }
        return true;
      case 'routine-del':
        final id = await _liveId('routine_items', p['item']);
        if (id == null) return false;
        await peer.routine.deleteItem(id);
        return true;

      // ── wellness ────────────────────────────────────────────────────────
      case 'mood':
        await peer.mood.log(
          _simDay(p['day']! as int),
          p['level']! as int,
          note: p['note'] as String?,
        );
        return true;
      case 'mood-clear':
        return peer.mood.clear(_simDay(p['day']! as int));
      case 'sleep':
        await peer.sleep.log(
          _simDay(p['day']! as int),
          bedtime: p['bed']! as String,
          wakeTime: p['wake']! as String,
          quality: p['q'] as int?,
          notes: p['notes'] as String?,
        );
        return true;
      case 'grat':
        await peer.gratitude.setEntry(
          _simDay(p['day']! as int),
          p['pos']! as int,
          p['text']! as String,
        );
        return true;
      case 'water':
        await peer.wellnessDays.setWater(
          _simDay(p['day']! as int),
          p['n']! as int,
        );
        return true;
      case 'steps':
        await peer.wellnessDays.setSteps(
          _simDay(p['day']! as int),
          p['n']! as int,
        );
        return true;

      // ── goals ───────────────────────────────────────────────────────────
      case 'goal-new':
        final g = await peer.goals.create(
          title: p['title']! as String,
          quarter: p['quarter']! as String,
        );
        shared.real[p['id']! as String] = g.id;
        return true;
      case 'goal-edit':
        final id = await _liveId('goals', p['goal']);
        if (id == null) return false;
        await peer.goals.update(
          id,
          title: p.containsKey('title')
              ? Value(p['title']! as String)
              : const Value.absent(),
          quarter: p.containsKey('quarter')
              ? Value(p['quarter']! as String)
              : const Value.absent(),
          status: p.containsKey('status')
              ? Value(p['status']! as String)
              : const Value.absent(),
          description: p.containsKey('desc')
              ? Value(p['desc'] as String?)
              : const Value.absent(),
        );
        return true;
      case 'kr-new':
        final goal = await _liveId('goals', p['goal']);
        if (goal == null) return false;
        final k = await peer.goals.addKeyResult(
          goal,
          title: p['title']! as String,
          target: (p['target']! as int).toDouble(),
        );
        shared.real[p['id']! as String] = k.id;
        return true;
      case 'kr-set':
        final id = await _liveId('key_results', p['kr']);
        if (id == null) return false;
        await peer.goals.setProgress(id, (p['value']! as int).toDouble());
        return true;
      case 'goal-link':
      case 'goal-unlink':
        final goal = await _liveId('goals', p['goal']);
        if (goal == null) return false;
        final isHabit = p.containsKey('habit');
        final target = isHabit
            ? await _liveId('habits', p['habit'])
            : await _liveId('tasks', p['task']);
        if (target == null) return false;
        final type = isHabit ? 'habit' : 'task';
        if (op.kind == 'goal-link') {
          await peer.goals.link(goal, type, target);
          return true;
        }
        return peer.goals.unlink(goal, type, target);
      case 'goal-del':
        final id = await _liveId('goals', p['goal']);
        if (id == null) return false;
        await peer.goals.delete(id);
        return true;

      // ── milestones ──────────────────────────────────────────────────────
      case 'ms-new':
        final project = await _liveId('projects', p['project']);
        if (project == null) return false;
        final m = await peer.milestones.create(
          projectId: project,
          name: p['name']! as String,
        );
        shared.real[p['id']! as String] = m.id;
        return true;
      case 'ms-edit':
        final id = await _liveId('milestones', p['ms']);
        if (id == null) return false;
        await peer.milestones.update(
          id,
          name: p.containsKey('name')
              ? Value(p['name']! as String)
              : const Value.absent(),
          dueDate: p.containsKey('due')
              ? Value(_simDay(p['due']! as int))
              : const Value.absent(),
          status: p.containsKey('status')
              ? Value(p['status']! as String)
              : const Value.absent(),
        );
        return true;
      case 'ms-link':
        final ms = await _liveId('milestones', p['ms']);
        final task = await _liveId('tasks', p['task']);
        if (ms == null || task == null) return false;
        return _guard(() => peer.milestones.linkTask(ms, task));
      case 'ms-unlink':
        final task = await _liveId('tasks', p['task']);
        if (task == null) return false;
        return peer.milestones.unlinkTask(task);
      case 'ms-del':
        final id = await _liveId('milestones', p['ms']);
        if (id == null) return false;
        await peer.milestones.delete(id);
        return true;

      // ── rituals and reviews ─────────────────────────────────────────────
      case 'ritual':
        final day = _simDay(p['day']! as int);
        final kind = p['kind']! as String;
        await peer.rituals.start(kind, day);
        await peer.rituals.saveDraft(
          kind,
          day,
          intention: p.containsKey('intention')
              ? Value(p['intention'] as String?)
              : const Value.absent(),
          reflection: p.containsKey('reflection')
              ? Value(p['reflection'] as String?)
              : const Value.absent(),
          step: Value(p['step']! as int),
        );
        return true;
      case 'ritual-done':
        final day = _simDay(p['day']! as int);
        final kind = p['kind']! as String;
        if (await peer.rituals.find(kind, day) == null) return false;
        await peer.rituals.complete(kind, day);
        return true;
      case 'ritual-discard':
        return peer.rituals.discard(
          p['kind']! as String,
          _simDay(p['day']! as int),
        );
      case 'review':
        final week = _simWeek(p['week']! as int);
        await peer.reviews.start(week);
        await peer.reviews.saveDraft(
          week,
          reflection: Value(p['reflection'] as String?),
          step: Value(p['step']! as int),
        );
        return true;
      case 'review-done':
        final week = _simWeek(p['week']! as int);
        if (await peer.reviews.find(week) == null) return false;
        await peer.reviews.complete(week);
        return true;
      default:
        return _notes(op);
    }
  }

  /// The live tag called [name] on this device, made if there is none and
  /// [create] is set (what choosing a tag in the picker does).
  Future<String?> _tagByName(String name, {required bool create}) async {
    final rows = await peer.db.customSelect(
      'SELECT id FROM tags WHERE name = ? AND deleted_at IS NULL',
      variables: [Variable<String>(name)],
    ).get();
    if (rows.isNotEmpty) return rows.first.read<String>('id');
    return create ? (await peer.tags.create(name: name)).id : null;
  }

  /// A document of [text] that also links to the note and task the symbolic
  /// ids [noteSym] and [taskSym] name, when this device holds them.
  Future<String> _bodyWithLinks(
    String text,
    Object? noteSym,
    Object? taskSym,
  ) async {
    final linked = StringBuffer(text);
    final note = noteSym == null ? null : await _liveId('notes', noteSym);
    if (note != null) linked.write(' taskflow://note/$note');
    final task = taskSym == null ? null : await _liveId('tasks', taskSym);
    if (task != null) linked.write(' taskflow://task/$task');
    return deltaFromPlainText(linked.toString());
  }

  /// The P5 ops: note folders, notes with versions, tags and links, the
  /// reading list and templates. Symbolic ids: `nf` folders, `nt` notes, `rd`
  /// reading items, `tp` templates (tags are the base script's `g`, tasks its
  /// `t`).
  Future<bool> _notes(ExtOp op) async {
    final p = op.params;
    switch (op.kind) {
      // ── folders ─────────────────────────────────────────────────────────
      case 'nfolder-new':
        final parent = p['parent'] == null
            ? null
            : await _liveId('note_folders', p['parent']);
        final f = await peer.noteFolders.create(
          name: p['name']! as String,
          parentId: parent,
        );
        shared.real[p['id']! as String] = f.id;
        return true;
      case 'nfolder-move':
        final id = await _liveId('note_folders', p['folder']);
        if (id == null) return false;
        final parent = p['parent'] == null
            ? null
            : await _liveId('note_folders', p['parent']);
        if (p['parent'] != null && parent == null) return false;
        return _guard(() => peer.noteFolders.move(id, parent));
      case 'nfolder-rename':
        final id = await _liveId('note_folders', p['folder']);
        if (id == null) return false;
        await peer.noteFolders.update(id, name: Value(p['name']! as String));
        return true;
      case 'nfolder-del':
        final id = await _liveId('note_folders', p['folder']);
        if (id == null) return false;
        await peer.noteFolders.delete(id);
        return true;

      // ── notes ───────────────────────────────────────────────────────────
      case 'note-new':
        final folder = p['folder'] == null
            ? null
            : await _liveId('note_folders', p['folder']);
        final n = await peer.notes.create(
          title: p['title']! as String,
          body: await _bodyWithLinks(
              p['text']! as String, p['link'], p['linkTask']),
          folderId: folder,
        );
        shared.real[p['id']! as String] = n.id;
        return true;
      case 'note-save':
        final id = await _liveId('notes', p['note']);
        if (id == null) return false;
        final r = await peer.notes.saveBody(
          id,
          await _bodyWithLinks(p['text']! as String, p['link'], p['linkTask']),
          reason: p['manual'] == true
              ? VersionReason.manual
              : VersionReason.autosave,
        );
        return r.changed;
      case 'note-title':
        final id = await _liveId('notes', p['note']);
        if (id == null) return false;
        await peer.notes.setMeta(id, title: Value(p['title']! as String));
        return true;
      case 'note-pin':
        final id = await _liveId('notes', p['note']);
        if (id == null) return false;
        await peer.notes.pin(id, pinned: p['pinned']! as bool);
        return true;
      case 'note-move':
        final id = await _liveId('notes', p['note']);
        if (id == null) return false;
        final folder = p['folder'] == null
            ? null
            : await _liveId('note_folders', p['folder']);
        if (p['folder'] != null && folder == null) return false;
        return _guard(() => peer.notes.move(id, folder));
      case 'note-tag':
      case 'note-untag':
        final note = await _liveId('notes', p['note']);
        if (note == null) return false;
        final tag = await _tagByName(p['tagName']! as String,
            create: op.kind == 'note-tag');
        if (tag == null) return false;
        final has = (await peer.notes.tagIdsOf(note)).contains(tag);
        if (op.kind == 'note-tag') {
          if (has) return false;
          await peer.notes.addTag(note, tag);
        } else {
          if (!has) return false;
          await peer.notes.removeTag(note, tag);
        }
        return true;
      case 'note-link':
        final note = await _liveId('notes', p['note']);
        if (note == null) return false;
        // The person links a task they have; if this device has none of that
        // name yet they make one.
        final task = await _liveId('tasks', p['task']) ??
            (await peer.tasks.create(title: 'linked ${p['task']}')).id;
        final had =
            (await peer.noteLinks.tasksOf(note)).any((t) => t.id == task);
        if (had) return false;
        await peer.noteLinks.link(note, task);
        return true;
      case 'note-unlink':
        final note = await _liveId('notes', p['note']);
        final task = await _liveId('tasks', p['task']);
        if (note == null || task == null) return false;
        return peer.noteLinks.unlink(note, task);
      case 'note-snap':
        final id = await _liveId('notes', p['note']);
        if (id == null) return false;
        return await peer.noteVersions.snapshot(id) != null;
      case 'note-restore-version':
        final id = await _liveId('notes', p['note']);
        if (id == null) return false;
        final all = await peer.noteVersions.list(id);
        if (all.isEmpty) return false;
        final r = await peer.noteVersions
            .restore(all[(p['n']! as int) % all.length].id);
        return r.changed;
      case 'note-del':
        final id = await _liveId('notes', p['note']);
        if (id == null) return false;
        await peer.notes.delete(id);
        return true;

      // ── reading list ────────────────────────────────────────────────────
      case 'read-new':
        final item = await peer.reading.create(
          title: p['title']! as String,
          url: p['url'] as String?,
          estMinutes: p['est'] as int?,
        );
        shared.real[p['id']! as String] = item.id;
        return true;
      case 'read-edit':
        final id = await _liveId('reading_items', p['item']);
        if (id == null) return false;
        await peer.reading.update(
          id,
          title: p.containsKey('title')
              ? Value(p['title']! as String)
              : const Value.absent(),
          notes: p.containsKey('notes')
              ? Value(p['notes'] as String?)
              : const Value.absent(),
        );
        return true;
      case 'read-status':
        final id = await _liveId('reading_items', p['item']);
        if (id == null) return false;
        final status = ReadingStatus.values.byName(p['status']! as String);
        await peer.reading.setStatus(id, status,
            rating: status == ReadingStatus.read ? p['rating'] as int? : null);
        return true;
      case 'read-tag':
      case 'read-untag':
        final item = await _liveId('reading_items', p['item']);
        if (item == null) return false;
        final tag = await _tagByName(p['tagName']! as String,
            create: op.kind == 'read-tag');
        if (tag == null) return false;
        final has = (await peer.reading.tagIdsOf(item)).contains(tag);
        if (op.kind == 'read-tag') {
          if (has) return false;
          await peer.reading.addTag(item, tag);
        } else {
          if (!has) return false;
          await peer.reading.removeTag(item, tag);
        }
        return true;
      case 'read-convert':
        final id = await _liveId('reading_items', p['item']);
        if (id == null) return false;
        return (await peer.reading.convertToTask(id)).created;
      case 'read-del':
        final id = await _liveId('reading_items', p['item']);
        if (id == null) return false;
        await peer.reading.delete(id);
        return true;

      // ── templates ───────────────────────────────────────────────────────
      case 'tmpl-new':
        final count = p['items']! as int;
        final t = await peer.templates.create(
          kind: 'task',
          name: p['name']! as String,
          items: [
            for (var i = 0; i < count; i++)
              TemplateItemSpec(title: 'step ${i + 1}', dayOffset: i),
          ],
        );
        shared.real[p['id']! as String] = t.template.id;
        return true;
      case 'tmpl-items':
        final id = await _liveId('templates', p['tpl']);
        if (id == null) return false;
        final count = p['items']! as int;
        await peer.templates.setItems(id, [
          for (var i = 0; i < count; i++)
            TemplateItemSpec(
                title: 'item ${p['tag'] ?? ''}${i + 1}', dayOffset: i * 2),
        ]);
        return true;
      case 'tmpl-edit':
        final id = await _liveId('templates', p['tpl']);
        if (id == null) return false;
        await peer.templates.update(
          id,
          name: p.containsKey('name')
              ? Value(p['name']! as String)
              : const Value.absent(),
          description: p.containsKey('desc')
              ? Value(p['desc'] as String?)
              : const Value.absent(),
        );
        return true;
      case 'tmpl-dup':
        final id = await _liveId('templates', p['tpl']);
        if (id == null) return false;
        final t =
            await peer.templates.duplicate(id, name: p['name']! as String);
        shared.real[p['id']! as String] = t.template.id;
        return true;
      case 'tmpl-del':
        final id = await _liveId('templates', p['tpl']);
        if (id == null) return false;
        await peer.templates.delete(id);
        return true;
      case 'tmpl-seed':
        return await peer.templates.ensureBuiltIns() > 0;
      case 'tmpl-apply':
        await peer.templates.ensureBuiltIns();
        await peer.templateApplier.apply(
          builtinTemplateId('weekly-review'),
          startDate: _simDay(p['day']! as int),
        );
        return true;
      default:
        return _finance(op);
    }
  }

  /// The P6 ops: accounts, categories, the four ledger tables, budgets and
  /// receipts. Symbolic ids: `fa` accounts, `fc` categories, `fx` transactions,
  /// `ft` transfers, `fg` goals, `fk` contributions, `fd` debts, `fp`
  /// repayments. Amounts are integers in minor units, one currency (PKR).
  Future<bool> _finance(ExtOp op) async {
    final p = op.params;
    Money rs(Object? minor) => Money(minor! as int, Currency.pkr);
    LocalDate day(Object? n) => _simDay(n! as int);
    Future<String?> live(String table, Object? sym) => _liveId(table, sym);
    Future<String?> liveOrNull(String table, Object? sym) async =>
        sym == null ? null : live(table, sym);
    switch (op.kind) {
      case 'fin-acct-new':
        final a = await peer.accounts.create(
          name: p['name']! as String,
          kind: p['kindName']! as String,
          openingBalance: rs(p['opening']),
        );
        shared.real[p['id']! as String] = a.id;
        return true;
      case 'fin-acct-edit':
        final id = await live('accounts', p['acct']);
        if (id == null) return false;
        await peer.accounts.update(id, name: Value(p['name']! as String));
        return true;
      case 'fin-cat-new':
        final c = await peer.fcats.create(
          name: p['name']! as String,
          kind: p['kindName']! as String,
        );
        shared.real[p['id']! as String] = c.id;
        return true;
      case 'fin-cat-del':
        final id = await live('finance_categories', p['cat']);
        if (id == null) return false;
        await peer.fcats.delete(id);
        return true;
      case 'fin-tx-new':
        final acct = await live('accounts', p['acct']);
        if (acct == null) return false;
        final t = await peer.txs.create(
          accountId: acct,
          type: EntryType.values.byName(p['type']! as String),
          amount: rs(p['amount']),
          date: day(p['day']),
          categoryId: await liveOrNull('finance_categories', p['cat']),
          description: p['desc'] as String?,
        );
        shared.real[p['id']! as String] = t.id;
        return true;
      case 'fin-tx-correct':
        final id = await live('transactions', p['tx']);
        if (id == null) return false;
        final c = await peer.txs
            .correct(id, amount: rs(p['amount']), date: day(p['day']));
        shared.real[p['id']! as String] = c.id;
        return true;
      case 'fin-tx-reverse':
        final id = await live('transactions', p['tx']);
        if (id == null) return false;
        await peer.txs.reverse(id, on: day(p['day']));
        return true;
      case 'fin-tx-void':
        final id = await live('transactions', p['tx']);
        if (id == null) return false;
        await peer.txs.voidRecord(id, reason: 'sim');
        return true;
      case 'fin-tx-unvoid':
        final id = await live('transactions', p['tx']);
        if (id == null) return false;
        await peer.txs.unvoid(id);
        return true;
      case 'fin-tx-note':
        final id = await live('transactions', p['tx']);
        if (id == null) return false;
        final cat = await liveOrNull('finance_categories', p['cat']);
        await peer.txs.updateAnnotations(
          id,
          description: Value(p['desc'] as String?),
          categoryId: cat == null ? const Value.absent() : Value(cat),
        );
        return true;
      case 'fin-xfer-new':
        final from = await live('accounts', p['from']);
        final to = await live('accounts', p['to']);
        if (from == null || to == null || from == to) return false;
        final w = await peer.xfers.create(
          fromAccountId: from,
          toAccountId: to,
          amount: rs(p['amount']),
          date: day(p['day']),
          fee: p['fee'] == null ? null : rs(p['fee']),
        );
        shared.real[p['id']! as String] = w.row.id;
        return true;
      case 'fin-xfer-correct':
        final id = await live('transfers', p['xfer']);
        if (id == null) return false;
        final w = await peer.xfers
            .correct(id, amount: rs(p['amount']), date: day(p['day']));
        shared.real[p['id']! as String] = w.row.id;
        return true;
      case 'fin-xfer-reverse':
        final id = await live('transfers', p['xfer']);
        if (id == null) return false;
        await peer.xfers.reverse(id, on: day(p['day']));
        return true;
      case 'fin-xfer-void':
        final id = await live('transfers', p['xfer']);
        if (id == null) return false;
        await peer.xfers.voidRecord(id);
        return true;
      case 'fin-goal-new':
        final g = await peer.savings.createGoal(
          name: p['name']! as String,
          target: rs(p['target']),
        );
        shared.real[p['id']! as String] = g.id;
        return true;
      case 'fin-contrib':
        final goal = await live('savings_goals', p['goal']);
        if (goal == null) return false;
        final acct = await liveOrNull('accounts', p['acct']);
        final w = p['withdraw'] == true
            ? await peer.savings.withdraw(goal,
                amount: rs(p['amount']), date: day(p['day']), accountId: acct)
            : await peer.savings.contribute(goal,
                amount: rs(p['amount']), date: day(p['day']), accountId: acct);
        shared.real[p['id']! as String] = w.row.id;
        return true;
      case 'fin-contrib-void':
        final id = await live('savings_contributions', p['c']);
        if (id == null) return false;
        await peer.savings.voidRecord(id);
        return true;
      case 'fin-contrib-reverse':
        final id = await live('savings_contributions', p['c']);
        if (id == null) return false;
        await peer.savings.reverse(id, on: day(p['day']));
        return true;
      case 'fin-debt-new':
        final d = await peer.debts.create(
          direction: DebtDirection.values.byName(p['direction']! as String),
          original: rs(p['original']),
          date: day(p['day']),
          person: p['person'] as String?,
        );
        shared.real[p['id']! as String] = d.id;
        return true;
      case 'fin-repay':
        final debt = await live('debts', p['debt']);
        if (debt == null) return false;
        final w = await peer.debts.addRepayment(
          debt,
          amount: rs(p['amount']),
          date: day(p['day']),
          accountId: await liveOrNull('accounts', p['acct']),
          allowOverpayment: true,
        );
        shared.real[p['id']! as String] = w.row.id;
        return true;
      case 'fin-repay-void':
        final id = await live('debt_repayments', p['r']);
        if (id == null) return false;
        await peer.debts.voidRecord(id);
        return true;
      case 'fin-repay-reverse':
        final id = await live('debt_repayments', p['r']);
        if (id == null) return false;
        await peer.debts.reverse(id, on: day(p['day']));
        return true;
      case 'fin-budget':
        final cat = await live('finance_categories', p['cat']);
        if (cat == null) return false;
        await peer.budgets.setLimit(
          categoryId: cat,
          month: LocalMonth(2026, 1 + (p['month']! as int)),
          limit: rs(p['limit']),
        );
        return true;
      case 'fin-budget-rm':
        final cat = await live('finance_categories', p['cat']);
        if (cat == null) return false;
        await peer.budgets
            .remove(cat, LocalMonth(2026, 1 + (p['month']! as int)));
        return true;
      case 'fin-receipt':
        final id = await live('transactions', p['tx']);
        if (id == null) return false;
        // A small pool of blobs, so two devices attach the same bytes.
        await peer.receipts.attach(
          id,
          bytes: Uint8List.fromList('receipt-${p['blob']}'.codeUnits),
          mimeType: 'image/png',
        );
        return true;
      case 'fin-receipt-detach':
        final id = await live('transactions', p['tx']);
        if (id == null) return false;
        final mine = await peer.receipts.receiptsOf(id);
        if (mine.isEmpty) return false;
        await peer.receipts.detach(id, mine.first.file.id);
        return true;
      default:
        return _p7(op);
    }
  }

  /// The P7 ops (schema v9). Symbolic ids: `cf` custom fields, `pp` people,
  /// `sp` sprints, `wb` boards, `el` elements, `pg` programs, `ar` rules,
  /// `sj` subjects, `as` assignments, `ex` exams, `sl` study logs, `dw`
  /// widgets. Tasks are the simulator's own `t…`. Awards use the habit source
  /// (any string id works), so two devices awarding the same habit and day
  /// write the same row.
  Future<bool> _p7(ExtOp op) async {
    final p = op.params;
    Future<String?> live(String table, Object? sym) => _liveId(table, sym);
    LocalDate day(Object? n) => _simDay(n! as int);
    switch (op.kind) {
      // ── custom fields ───────────────────────────────────────────────────
      case 'p7-field-new':
        final f = await peer.customFields.createField(
          name: p['name']! as String,
          fieldType: p['type']! as String,
        );
        shared.real[p['id']! as String] = f.id;
        return true;
      case 'p7-field-edit':
        final id = await live('custom_field_defs', p['field']);
        if (id == null) return false;
        await peer.customFields
            .updateField(id, name: Value(p['name']! as String));
        return true;
      case 'p7-field-set':
        final f = await live('custom_field_defs', p['field']);
        final t = await live('tasks', p['task']);
        if (f == null || t == null) return false;
        await peer.customFields.setValue(t, f, '"${p['value']}"');
        return true;
      case 'p7-field-clear':
        final f = await live('custom_field_defs', p['field']);
        final t = await live('tasks', p['task']);
        if (f == null || t == null) return false;
        return (await peer.customFields.clearValue(t, f)) != null;
      case 'p7-field-del':
        final f = await live('custom_field_defs', p['field']);
        if (f == null) return false;
        await peer.customFields.deleteField(f);
        return true;
      // ── people, votes, relations ────────────────────────────────────────
      case 'p7-person-new':
        final a = await peer.assignees.create(name: p['name']! as String);
        shared.real[p['id']! as String] = a.id;
        return true;
      case 'p7-assign':
        final t = await live('tasks', p['task']);
        final a =
            p['person'] == null ? null : await live('assignees', p['person']);
        if (t == null || (p['person'] != null && a == null)) return false;
        return (await peer.assignees.assign(t, a)) != null;
      case 'p7-person-del':
        final a = await live('assignees', p['person']);
        if (a == null) return false;
        await peer.assignees.delete(a);
        return true;
      case 'p7-vote':
        final t = await live('tasks', p['task']);
        if (t == null) return false;
        return (await peer.votes.add(t, voterId: p['voter']! as String)) !=
            null;
      case 'p7-unvote':
        final t = await live('tasks', p['task']);
        if (t == null) return false;
        return (await peer.votes.remove(t, voterId: p['voter']! as String)) !=
            null;
      case 'p7-rel':
        final a = await live('tasks', p['a']);
        final b = await live('tasks', p['b']);
        if (a == null || b == null || a == b) return false;
        try {
          await peer.relations.add(a, b, p['kind']! as String);
        } on RelationRefused {
          return false;
        }
        return true;
      case 'p7-unrel':
        final a = await live('tasks', p['a']);
        final b = await live('tasks', p['b']);
        if (a == null || b == null) return false;
        return (await peer.relations.remove(a, b, p['kind']! as String)) !=
            null;
      // ── sprints ─────────────────────────────────────────────────────────
      case 'p7-sprint-new':
        final s = await peer.sprints.create(
          name: p['name']! as String,
          startDate: day(p['day']),
          endDate: day((p['day']! as int) + 13),
        );
        shared.real[p['id']! as String] = s.id;
        return true;
      case 'p7-sprint-add':
        final s = await live('sprints', p['sprint']);
        final t = await live('tasks', p['task']);
        if (s == null || t == null) return false;
        return (await peer.sprints.addTask(s, t)).changedAnything;
      case 'p7-sprint-rm':
        final s = await live('sprints', p['sprint']);
        final t = await live('tasks', p['task']);
        if (s == null || t == null) return false;
        return (await peer.sprints.removeTask(s, t)) != null;
      case 'p7-sprint-start':
        final s = await live('sprints', p['sprint']);
        if (s == null) return false;
        await peer.sprints.start(s);
        return true;
      case 'p7-sprint-done':
        final s = await live('sprints', p['sprint']);
        if (s == null) return false;
        await peer.sprints.complete(s);
        return true;
      case 'p7-points':
        final t = await live('tasks', p['task']);
        if (t == null) return false;
        return (await peer.sprints.setStoryPoints(t, p['points'] as int?)) !=
            null;
      case 'p7-sprint-del':
        final s = await live('sprints', p['sprint']);
        if (s == null) return false;
        await peer.sprints.delete(s);
        return true;
      // ── whiteboard ──────────────────────────────────────────────────────
      case 'p7-wb-new':
        final b =
            await peer.whiteboards.createBoard(title: p['name']! as String);
        shared.real[p['id']! as String] = b.id;
        return true;
      case 'p7-el-new':
        final b = await live('whiteboards', p['board']);
        if (b == null) return false;
        final e = await peer.whiteboards.addElement(
          boardId: b,
          kind: p['kindName']! as String,
          x: (p['x']! as int).toDouble(),
          y: (p['y']! as int).toDouble(),
          content: (p['content'] as String?) ?? '',
        );
        shared.real[p['id']! as String] = e.id;
        return true;
      case 'p7-el-edit':
        final e = await live('whiteboard_elements', p['el']);
        if (e == null) return false;
        await peer.whiteboards.updateElement(
          e,
          ElementPatch(
            x: p.containsKey('x')
                ? Value((p['x']! as int).toDouble())
                : const Value.absent(),
            y: p.containsKey('y')
                ? Value((p['y']! as int).toDouble())
                : const Value.absent(),
            content: p.containsKey('content')
                ? Value(p['content']! as String)
                : const Value.absent(),
          ),
        );
        return true;
      case 'p7-el-front':
        final e = await live('whiteboard_elements', p['el']);
        if (e == null) return false;
        await peer.whiteboards.bringToFront(e);
        return true;
      case 'p7-el-back':
        final e = await live('whiteboard_elements', p['el']);
        if (e == null) return false;
        await peer.whiteboards.sendToBack(e);
        return true;
      case 'p7-el-del':
        final e = await live('whiteboard_elements', p['el']);
        if (e == null) return false;
        await peer.whiteboards.deleteElement(e);
        return true;
      case 'p7-wb-del':
        final b = await live('whiteboards', p['board']);
        if (b == null) return false;
        await peer.whiteboards.deleteBoard(b);
        return true;
      // ── the RPG record ──────────────────────────────────────────────────
      case 'p7-award':
        final out = await peer.awarder.habitCompleted(
          'sim-${p['habit']}',
          day(p['day']),
        );
        return !out.isEmpty;
      case 'p7-unaward':
        final out = await peer.awarder.habitUncompleted(
          'sim-${p['habit']}',
          day(p['day']),
        );
        return !out.isEmpty;
      case 'p7-login':
        return !(await peer.awarder.dailyLogin()).isEmpty;
      case 'p7-hardmode':
        return !(await peer.awarder.setHardMode(enabled: p['on']! as bool))
            .isEmpty;
      case 'p7-profile':
        await peer.awards.saveProfile(
          displayName: p.containsKey('name')
              ? Value(p['name']! as String)
              : const Value.absent(),
          avatar: p.containsKey('avatar')
              ? Value(p['avatar'] as String?)
              : const Value.absent(),
        );
        return true;
      case 'p7-prog-new':
        final g = await peer.programs.start(startDate: day(p['day']));
        shared.real[p['id']! as String] = g.id;
        return true;
      case 'p7-prog-in':
        final g = await live('rpg_programs', p['prog']);
        if (g == null) return false;
        final r = await peer.programs.checkIn(
          g,
          today: day(p['day']),
          note: p['note'] as String?,
        );
        return r.recorded;
      case 'p7-prog-note':
        final g = await live('rpg_programs', p['prog']);
        if (g == null) return false;
        return peer.programs.setNote(g, p['n']! as int, p['note'] as String?);
      case 'p7-prog-reset':
        final g = await live('rpg_programs', p['prog']);
        if (g == null) return false;
        return peer.programs.reset(g);
      // ── automation and the activity log ─────────────────────────────────
      case 'p7-rule-new':
        final r = await peer.autoRules.create(
          name: p['name']! as String,
          trigger: const TaskCreatedTrigger(),
          actions: [const ChangePriorityAction(Priority.high)],
        );
        shared.real[p['id']! as String] = r.id;
        return true;
      case 'p7-rule-edit':
        final id = await live('automation_rules', p['rule']);
        if (id == null) return false;
        await peer.autoRules.update(
          id,
          name: p['name'] as String?,
          enabled: p['enabled'] as bool?,
        );
        return true;
      case 'p7-rule-del':
        final id = await live('automation_rules', p['rule']);
        if (id == null) return false;
        await peer.autoRules.delete(id);
        return true;
      case 'p7-log':
        final id = await live('automation_rules', p['rule']);
        if (id == null) return false;
        return (await peer.autoLogs.append([
              AutomationLogEntry(
                ruleId: id,
                ruleName: 'sim',
                eventKey: 'sim-event-${p['event']}',
                actionIndex: 0,
                status:
                    p['failed'] == true ? RunStatus.failed : RunStatus.success,
                message: 'sim',
                atMs: peer.context.nowMillis,
                occurredOn: day(p['day']),
              ),
            ])) >
            0;
      case 'p7-trigger-new':
        final t = await peer.scheduledTriggers.create(
          name: p['name']! as String,
          minuteOfDay: p['minute']! as int,
        );
        shared.real[p['id']! as String] = t.id;
        return true;
      case 'p7-trigger-edit':
        final id = await live('scheduled_triggers', p['trigger']);
        if (id == null) return false;
        await peer.scheduledTriggers
            .update(id, enabled: Value(p['enabled']! as bool));
        return true;
      case 'p7-activity':
        await peer.activity.record(
          action: ActivityAction.updated,
          entityType: 'task',
          entityId: 'sim-${p['n']}',
          entityName: 'sim ${p['n']}',
        );
        return true;
      // ── student mode and dashboard widgets ──────────────────────────────
      case 'p7-subj-new':
        final s = await peer.subjects.create(
          name: p['name']! as String,
          creditsTenths: 30,
        );
        shared.real[p['id']! as String] = s.id;
        return true;
      case 'p7-subj-edit':
        final id = await live('subjects', p['subj']);
        if (id == null) return false;
        await peer.subjects.update(
          id,
          name: p.containsKey('name')
              ? Value(p['name']! as String)
              : const Value.absent(),
          letterGrade: p.containsKey('letter')
              ? Value(p['letter'] as String?)
              : const Value.absent(),
        );
        return true;
      case 'p7-subj-del':
        final id = await live('subjects', p['subj']);
        if (id == null) return false;
        await peer.subjects.delete(id);
        return true;
      case 'p7-assn-new':
        final s = await live('subjects', p['subj']);
        if (s == null) return false;
        final a = await peer.assignments.create(
          subjectId: s,
          title: p['name']! as String,
          dueDate: day(p['day']),
        );
        shared.real[p['id']! as String] = a.id;
        return true;
      case 'p7-assn-edit':
        final id = await live('assignments', p['assn']);
        if (id == null) return false;
        await peer.assignments.update(
          id,
          status: p.containsKey('done')
              ? Value((p['done']! as bool) ? 'done' : 'todo')
              : const Value.absent(),
          gradeBp: p.containsKey('grade')
              ? Value(p['grade'] as int?)
              : const Value.absent(),
        );
        return true;
      case 'p7-exam-new':
        final s = await live('subjects', p['subj']);
        if (s == null) return false;
        final e =
            await peer.exams.create(subjectId: s, examDate: day(p['day']));
        shared.real[p['id']! as String] = e.id;
        return true;
      case 'p7-study':
        final s = await live('subjects', p['subj']);
        if (s == null) return false;
        final l = await peer.studyLogs.add(
          subjectId: s,
          minutes: p['minutes']! as int,
          onDate: day(p['day']),
        );
        shared.real[p['id']! as String] = l.id;
        return true;
      case 'p7-study-rm':
        final id = await live('study_logs', p['log']);
        if (id == null) return false;
        await peer.studyLogs.remove(id);
        return true;
      case 'p7-widget-new':
        final w = await peer.widgets.add(kind: p['kindName']! as String);
        shared.real[p['id']! as String] = w.id;
        return true;
      case 'p7-widget-edit':
        final id = await live('dashboard_widgets', p['w']);
        if (id == null) return false;
        await peer.widgets.update(id, size: p['size'] as String?);
        return true;
      case 'p7-widget-front':
        final id = await live('dashboard_widgets', p['w']);
        if (id == null) return false;
        final all = await peer.widgets.list();
        if (all.isEmpty || all.last.id == id) return false;
        await peer.widgets.move(id, afterId: all.last.id);
        return true;
      case 'p7-widget-del':
        final id = await live('dashboard_widgets', p['w']);
        if (id == null) return false;
        await peer.widgets.remove(id);
        return true;
      default:
        throw ArgumentError('Unknown extension op ${op.kind}');
    }
  }

  // --------------------------------------------------------------- record

  /// Reads back what the op wrote: every field of every row it touched whose
  /// clock is above [before]. These are the acknowledged local writes the
  /// oracle replays.
  Future<void> _record(String before, int seqBefore) async {
    final touched = await peer.db.customSelect(
      'SELECT DISTINCT entity_table, row_id FROM sync_outbox WHERE seq > ?',
      variables: [Variable<int>(seqBefore)],
    ).get();
    final stamps = <String>{};
    for (final t in touched) {
      final table = t.read<String>('entity_table');
      final row = await store.read(table, t.read<String>('row_id'));
      if (row == null) continue;
      // The oracle names a membership by its pair, whatever id it has.
      final recordId = table == 'task_tags'
          ? '${row.fields['task_id']!.value}|${row.fields['tag_id']!.value}'
          : row.id;
      void rec(String column, FieldValue f) {
        if (f.hlc.compareTo(before) <= 0) return;
        stamps.add(f.hlc);
        spec.onWrite(
          WriteRecord(
            table: table,
            id: recordId,
            column: column,
            value: f.value,
            hlc: f.hlc,
            prev: f.prev,
            device: id,
          ),
        );
      }

      for (final e in row.fields.entries) {
        rec(e.key, e.value);
      }
      rec('deleted_at', row.deletedAt);
    }
    // I7: an op that wrote must have moved the device clock strictly
    // forward, whatever the wall clock did meanwhile.
    final after = peer.context.lastIssued.toString();
    if (touched.isNotEmpty && after.compareTo(before) <= 0) {
      problems.add('device $id: clock $after is not above $before');
    }
    for (final s in stamps) {
      if (s.compareTo(_maxStamp) <= 0) {
        problems.add('device $id: stamp $s is not above $_maxStamp');
      }
    }
    if (stamps.isNotEmpty) {
      final top = (stamps.toList()..sort()).last;
      if (top.compareTo(_maxStamp) > 0) _maxStamp = top;
    }
  }
}
