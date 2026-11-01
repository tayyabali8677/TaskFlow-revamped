/// The task form's save: task, subtasks, tags and reminders change together or
/// not at all.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TaskRepository tasks;
  late SubtaskRepository subtasks;
  late TaskTagRepository taskTags;
  late ReminderRepository reminders;
  late TagRepository tags;
  late ProjectRepository projects;
  late TaskSaveCoordinator coordinator;

  setUp(() async {
    db = openTestDatabase();
    fixture = Fixture(db);
    await fixture.installDevice();
    final tomb = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, tomb);
    subtasks = SubtaskRepository(db, fixture.sync, tomb);
    taskTags = TaskTagRepository(db, fixture.sync, tomb);
    reminders = ReminderRepository(db, fixture.sync, tomb);
    tags = TagRepository(db, fixture.sync, tomb);
    projects = ProjectRepository(db, fixture.sync, tomb);
    coordinator = TaskSaveCoordinator(db, tasks, subtasks, taskTags, reminders);
  });

  tearDown(() => db.close());

  test('creates a task with every field, subtasks, tags and reminders',
      () async {
    final project = await projects.create(name: 'Launch');
    final tag = await tags.create(name: 'Urgent');
    final saved = await coordinator.create(
      TaskDraft(
        title: 'Ship it',
        notes: 'Notes here',
        projectId: project.id,
        status: TaskStatus.inProgress,
        priority: Priority.high,
        dueDate: LocalDate(2026, 11, 5),
        startDate: LocalDate(2026, 11, 2),
        dueTimeMinute: 17 * 60,
        estimateMinutes: 90,
        isSomeday: false,
        isPinned: true,
        tagIds: {tag.id},
        subtasks: const [
          SubtaskDraft(title: 'one'),
          SubtaskDraft(title: 'two', done: true),
        ],
        reminders: [
          const ReminderDraft(mode: ReminderMode.atDue),
          const ReminderDraft(mode: ReminderMode.beforeDue, offsetMinutes: 60),
          ReminderDraft(
            mode: ReminderMode.absolute,
            remindDate: LocalDate(2026, 11, 4),
            remindMinute: 9 * 60,
          ),
        ],
      ),
    );

    final t = saved.task;
    expect(t.title, 'Ship it');
    expect(t.notes, 'Notes here');
    expect(t.projectId, project.id);
    expect(t.status, TaskStatus.inProgress);
    expect(t.priority, Priority.high);
    expect(t.dueDate, LocalDate(2026, 11, 5));
    expect(t.startDate, LocalDate(2026, 11, 2));
    expect(t.dueTimeMinute, 1020);
    expect(t.estimateMinutes, 90);
    expect(t.isPinned, isTrue);
    expect(saved.tagIds, {tag.id});
    expect([for (final s in saved.subtasks) s.title], ['one', 'two']);
    expect([for (final s in saved.subtasks) s.done], [false, true]);
    expect(saved.reminders.map((r) => r.mode).toSet(), {
      ReminderMode.atDue,
      ReminderMode.beforeDue,
      ReminderMode.absolute,
    });
    expect(await taskTags.tagIdsForTask(t.id), [tag.id]);
    expect(await reminders.listForTask(t.id), hasLength(3));
  });

  test('update diffs subtasks: keeps ids, renames, adds, removes, reorders',
      () async {
    final created = await coordinator.create(
      const TaskDraft(
        title: 'T',
        subtasks: [
          SubtaskDraft(title: 'a'),
          SubtaskDraft(title: 'b'),
          SubtaskDraft(title: 'c'),
        ],
      ),
    );
    final [a, b, c] = created.subtasks;

    final updated = await coordinator.update(
      created.task.id,
      created.toDraft().copyWith(
        title: 'T2',
        subtasks: [
          SubtaskDraft(id: c.id, title: 'c'),
          const SubtaskDraft(title: 'new'),
          SubtaskDraft(id: a.id, title: 'a renamed', done: true),
        ],
      ),
    );

    expect(updated.task.title, 'T2');
    expect(
      [for (final s in updated.subtasks) s.title],
      ['c', 'new', 'a renamed'],
    );
    expect(updated.subtasks.first.id, c.id);
    expect(updated.subtasks.last.id, a.id);
    expect(updated.subtasks.last.done, isTrue);
    expect(await subtasks.find(b.id), isNull);
  });

  test('update replaces tags and reminders, keeping unchanged reminder ids',
      () async {
    final t1 = await tags.create(name: 'one');
    final t2 = await tags.create(name: 'two');
    final created = await coordinator.create(
      TaskDraft(
        title: 'T',
        dueDate: LocalDate(2026, 11, 5),
        tagIds: {t1.id},
        reminders: const [ReminderDraft(mode: ReminderMode.atDue)],
      ),
    );
    final keptId = created.reminders.single.id;

    final updated = await coordinator.update(
      created.task.id,
      created.toDraft().copyWith(
        tagIds: {t2.id},
        reminders: [
          ReminderDraft(id: keptId, mode: ReminderMode.atDue),
          const ReminderDraft(mode: ReminderMode.beforeDue, offsetMinutes: 15),
        ],
      ),
    );
    expect(updated.tagIds, {t2.id});
    expect(updated.reminders, hasLength(2));
    expect(updated.reminders.map((r) => r.id), contains(keptId));
  });

  test('a failure while writing children leaves nothing half-saved (create)',
      () async {
    await expectLater(
      coordinator.create(
        const TaskDraft(
          title: 'Should not exist',
          tagIds: {'not-a-live-tag'},
          subtasks: [SubtaskDraft(title: 's')],
          reminders: [ReminderDraft(mode: ReminderMode.atDue)],
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(await db.select(db.tasks).get(), isEmpty);
    expect(await db.select(db.subtasks).get(), isEmpty);
    expect(await db.select(db.reminders).get(), isEmpty);
    expect(await db.select(db.taskTags).get(), isEmpty);
  });

  test('a failure on update rolls the task fields and subtasks back', () async {
    final created = await coordinator.create(
      const TaskDraft(title: 'Original', subtasks: [SubtaskDraft(title: 'x')]),
    );
    await expectLater(
      coordinator.update(
        created.task.id,
        created.toDraft().copyWith(
          title: 'Changed',
          subtasks: const [SubtaskDraft(title: 'y')],
          tagIds: {'dead-tag'},
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    final after = (await coordinator.load(created.task.id))!;
    expect(after.task.title, 'Original');
    expect([for (final s in after.subtasks) s.title], ['x']);
  });

  test('a blank title is refused before anything is written', () async {
    await expectLater(
      coordinator.create(const TaskDraft(title: '   ')),
      throwsA(isA<ArgumentError>()),
    );
    expect(await db.select(db.tasks).get(), isEmpty);
  });

  test('blank subtask titles are skipped, titles are trimmed', () async {
    final saved = await coordinator.create(
      const TaskDraft(
        title: '  Padded  ',
        subtasks: [SubtaskDraft(title: '  '), SubtaskDraft(title: ' ok ')],
      ),
    );
    expect(saved.task.title, 'Padded');
    expect([for (final s in saved.subtasks) s.title], ['ok']);
  });

  test('update of a deleted task throws and writes nothing', () async {
    final created = await coordinator.create(const TaskDraft(title: 'Gone'));
    await tasks.delete(created.task.id);
    await expectLater(
      coordinator.update(created.task.id, const TaskDraft(title: 'Back')),
      throwsA(isA<StateError>()),
    );
    expect(await coordinator.load(created.task.id), isNull);
  });
}
