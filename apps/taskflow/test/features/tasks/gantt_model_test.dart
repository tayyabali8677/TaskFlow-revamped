/// The pure part of the Gantt: which rows and bars come from tasks, grouping,
/// collapsing and the critical path gate.
library;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/tasks/timeline/gantt_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  late TaskFlowDatabase db;
  late TaskRepository repo;
  late ProjectRepository projects;

  setUp(() async {
    db = TaskFlowDatabase(NativeDatabase.memory());
    final device = DeviceId.generate();
    final sync = SyncContext(deviceId: device, wallClock: () => 1700000000000);
    await db.into(db.device).insert(DeviceCompanion.insert(
        id: device.toString(),
        label: 't',
        platform: 'windows',
        createdAt: 1700000000000));
    final t = TombstoneService(db, sync);
    repo = TaskRepository(db, sync, t);
    projects = ProjectRepository(db, sync, t);
  });
  tearDown(() => db.close());

  LocalDate d(int day) => LocalDate(2026, 11, day);

  test('a task without any date has no bar', () async {
    final a = await repo.create(title: 'undated');
    final b = await repo.create(title: 'dated', dueDate: d(3));
    final m = buildGanttModel(tasks: [a, b]);
    expect(m.bars.keys, [b.id]);
    expect(m.rows, hasLength(1));
  });

  test('flat rows are sorted by start, then end, then title', () async {
    final late_ = await repo.create(title: 'b', dueDate: d(9));
    final early = await repo.create(title: 'a', startDate: d(1), dueDate: d(2));
    final same = await repo.create(title: 'A2', dueDate: d(9));
    final m = buildGanttModel(tasks: [late_, early, same]);
    expect(
      [for (final r in m.rows) (r as GanttTaskRow).bar.title],
      ['a', 'A2', 'b'],
    );
  });

  test('a completed task is a full bar; others use the given progress',
      () async {
    final done = await repo.create(title: 'done', dueDate: d(2));
    final closed = await repo.complete(done.id);
    final open = await repo.create(title: 'open', dueDate: d(3));
    final m = buildGanttModel(
      tasks: [closed, open],
      progress: {open.id: 0.4, closed.id: 0},
    );
    expect(m.bars[closed.id]!.progress, 1);
    expect(m.bars[open.id]!.progress, 0.4);
  });

  test('grouped by project: named groups by name, then the unassigned one',
      () async {
    final p1 = await projects.create(name: 'Zed');
    final p2 = await projects.create(name: 'alpha');
    final a = await repo.create(title: 'a', dueDate: d(1), projectId: p1.id);
    final b = await repo.create(title: 'b', dueDate: d(2), projectId: p2.id);
    final c = await repo.create(title: 'c', dueDate: d(3));
    final m = buildGanttModel(
      tasks: [a, b, c],
      grouping: GanttGrouping.project,
      labelOf: (k) => k == 'p:${p1.id}' ? 'Zed' : 'alpha',
      unassignedLabel: 'No project',
    );
    final heads = m.rows.whereType<GanttGroupRow>().toList();
    expect([for (final h in heads) h.label], ['alpha', 'Zed', 'No project']);
    expect(heads.last.isUnassigned, isTrue);
    expect(m.rows, hasLength(6));
  });

  test('a collapsed group keeps its bars in the model but hides the rows',
      () async {
    final p = await projects.create(name: 'P');
    final a = await repo.create(title: 'a', dueDate: d(1), projectId: p.id);
    final m = buildGanttModel(
      tasks: [a],
      grouping: GanttGrouping.project,
      collapsed: {'p:${p.id}'},
      labelOf: (_) => 'P',
    );
    expect(m.rows, hasLength(1));
    expect((m.rows.single as GanttGroupRow).collapsed, isTrue);
    expect((m.rows.single as GanttGroupRow).count, 1);
    expect(m.bars, hasLength(1));
    expect(m.rowOf(a.id), isNull);
  });

  test('grouped by area uses the project area', () async {
    final p = await projects.create(name: 'P');
    final a = await repo.create(title: 'a', dueDate: d(1), projectId: p.id);
    final m = buildGanttModel(
      tasks: [a],
      grouping: GanttGrouping.area,
      areaOfProject: {p.id: 'area1'},
      labelOf: (k) => k == 'a:area1' ? 'Work' : k,
    );
    expect((m.rows.first as GanttGroupRow).label, 'Work');
  });

  test('arcs run blocker to blocked and ignore tasks without a bar', () async {
    final blocker = await repo.create(title: 'x', dueDate: d(1));
    final blocked = await repo.create(title: 'y', dueDate: d(5));
    final nodate = await repo.create(title: 'z');
    final m = buildGanttModel(
      tasks: [blocker, blocked, nodate],
      blockedBy: [
        (from: blocked.id, to: blocker.id),
        (from: nodate.id, to: blocker.id),
      ],
    );
    expect(m.arcs, [GraphArc(blocker.id, blocked.id)]);
  });

  test('critical path: only tasks with a dependency can be on it', () async {
    final a = await repo.create(title: 'a', startDate: d(1), dueDate: d(3));
    final b = await repo.create(title: 'b', startDate: d(4), dueDate: d(8));
    final alone =
        await repo.create(title: 'alone', startDate: d(1), dueDate: d(5));
    final m = buildGanttModel(
      tasks: [a, b, alone],
      blockedBy: [(from: b.id, to: a.id)],
      withCriticalPath: true,
    );
    expect(m.critical, {a.id, b.id});
    expect(
      buildGanttModel(tasks: [a, b, alone], blockedBy: [(from: b.id, to: a.id)])
          .critical,
      isEmpty,
    );
  });

  test('a dependency cycle is reported, not drawn as a crash', () async {
    final a = await repo.create(title: 'a', dueDate: d(1));
    final b = await repo.create(title: 'b', dueDate: d(2));
    final m = buildGanttModel(
      tasks: [a, b],
      blockedBy: [(from: a.id, to: b.id), (from: b.id, to: a.id)],
      withCriticalPath: true,
    );
    expect(m.cyclic, {a.id, b.id});
    expect(m.critical, isEmpty);
  });

  test('no tasks is the empty model', () {
    expect(buildGanttModel(tasks: const []).barCount, 0);
  });
}
