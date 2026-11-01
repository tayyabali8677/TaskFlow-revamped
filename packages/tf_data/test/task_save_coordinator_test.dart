/// The task form's save: task, subtasks, tags and reminders change together or
/// not at all.
library;

import 'package:drift/drift.dart' show Value;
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
    coordinator = TaskSaveCoordinator(
      db,
      tasks,
      subtasks,
      taskTags,
      reminders,
      tags: tags,
      projects: projects,
    );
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
      throwsA(isA<TagUnavailable>()),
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

  // ───────────────────────────────────────────────────────────────────────
  // Audit: atomicity at every step, row for row.
  // ───────────────────────────────────────────────────────────────────────

  /// Every row of every table, as plain data (hlc and updated_at included).
  Future<Map<String, List<String>>> snapshot() async {
    final out = <String, List<String>>{};
    for (final table in db.allTables) {
      final name = table.actualTableName;
      final rows = await db.customSelect('SELECT * FROM $name').get();
      out[name] = [for (final r in rows) r.data.toString()]..sort();
    }
    return out;
  }

  Future<void> failOn(String when, String table) => db.customStatement(
        'CREATE TRIGGER injected_failure BEFORE $when ON $table '
        "BEGIN SELECT RAISE(ABORT, 'injected failure'); END",
      );

  Future<void> clearFailure() =>
      db.customStatement('DROP TRIGGER IF EXISTS injected_failure');

  /// A draft that touches every table.
  TaskDraft everything({
    String? projectId,
    Set<String> tagIds = const {},
    List<SubtaskDraft> subtasks = const [],
    List<ReminderDraft> reminders = const [],
  }) =>
      TaskDraft(
        title: 'Everything',
        notes: 'n',
        projectId: projectId,
        dueDate: LocalDate(2026, 11, 5),
        tagIds: tagIds,
        pendingProjects: const [PendingProject(tempId: 'tmp-p', name: 'New P')],
        pendingTags: const [PendingTag(tempId: 'tmp-t', name: 'New T')],
        subtasks: subtasks,
        reminders: reminders,
      );

  group('atomic at every step', () {
    // Each entry makes one table's write fail; the whole save must vanish.
    const steps = <String, (String, String)>{
      'task row': ('INSERT', 'tasks'),
      'inline project': ('INSERT', 'projects'),
      'inline tag': ('INSERT', 'tags'),
      'subtask': ('INSERT', 'subtasks'),
      'tag membership': ('INSERT', 'task_tags'),
      'reminder': ('INSERT', 'reminders'),
    };

    for (final entry in steps.entries) {
      test('create: a failure at the ${entry.key} leaves every row as it was',
          () async {
        await projects.create(name: 'Existing');
        final before = await snapshot();
        await failOn(entry.value.$1, entry.value.$2);
        await expectLater(
          coordinator.create(everything(
            projectId: 'tmp-p',
            tagIds: {'tmp-t'},
            subtasks: const [SubtaskDraft(title: 's')],
            reminders: const [ReminderDraft(mode: ReminderMode.atDue)],
          )),
          throwsA(anything),
        );
        await clearFailure();
        expect(await snapshot(), before);
      });
    }

    const updateSteps = <String, (String, String)>{
      'task row': ('UPDATE', 'tasks'),
      'inline project': ('INSERT', 'projects'),
      'inline tag': ('INSERT', 'tags'),
      'subtask rename or removal': ('UPDATE', 'subtasks'),
      'new subtask': ('INSERT', 'subtasks'),
      'tag membership': ('INSERT', 'task_tags'),
      'reminder removal': ('UPDATE', 'reminders'),
      'new reminder': ('INSERT', 'reminders'),
    };

    for (final entry in updateSteps.entries) {
      test('update: a failure at the ${entry.key} leaves every row as it was',
          () async {
        final old = await tags.create(name: 'old');
        final project = await projects.create(name: 'Old project');
        final created = await coordinator.create(TaskDraft(
          title: 'Original',
          projectId: project.id,
          dueDate: LocalDate(2026, 11, 5),
          tagIds: {old.id},
          subtasks: const [SubtaskDraft(title: 'a'), SubtaskDraft(title: 'b')],
          reminders: const [ReminderDraft(mode: ReminderMode.atDue)],
        ));
        final [a, _] = created.subtasks;
        final before = await snapshot();
        await failOn(entry.value.$1, entry.value.$2);
        await expectLater(
          coordinator.update(
            created.task.id,
            everything(
              projectId: 'tmp-p',
              tagIds: {'tmp-t'},
              subtasks: [
                SubtaskDraft(id: a.id, title: 'a renamed'),
                const SubtaskDraft(title: 'c'),
              ],
              reminders: const [
                ReminderDraft(mode: ReminderMode.beforeDue, offsetMinutes: 5),
              ],
            ),
          ),
          throwsA(anything),
        );
        await clearFailure();
        expect(await snapshot(), before);
      });
    }

    test('the failure injection really fires (control)', () async {
      await failOn('INSERT', 'tasks');
      await expectLater(
        coordinator.create(const TaskDraft(title: 'x')),
        throwsA(anything),
      );
    });
  });

  // ───────────────────────────────────────────────────────────────────────
  // Audit: inline-created projects and tags exist only if the save does.
  // ───────────────────────────────────────────────────────────────────────

  group('pending projects and tags', () {
    test('are created inside the save and referenced by the task', () async {
      final saved = await coordinator.create(
        const TaskDraft(
          title: 'Uses new things',
          projectId: 'tmp-p',
          tagIds: {'tmp-t'},
          pendingProjects: [PendingProject(tempId: 'tmp-p', name: '  New P ')],
          pendingTags: [PendingTag(tempId: 'tmp-t', name: 'New T')],
        ),
      );
      final project = await projects.find(saved.task.projectId!);
      expect(project!.name, 'New P');
      final tagId = saved.tagIds.single;
      expect(tagId, isNot('tmp-t'));
      expect((await tags.find(tagId))!.name, 'New T');
    });

    test('a pending entity the task does not use is never created', () async {
      await coordinator.create(
        const TaskDraft(
          title: 'Dropped them again',
          pendingProjects: [PendingProject(tempId: 'tmp-p', name: 'Unused')],
          pendingTags: [PendingTag(tempId: 'tmp-t', name: 'Unused')],
        ),
      );
      expect(await db.select(db.projects).get(), isEmpty);
      expect(await db.select(db.tags).get(), isEmpty);
    });

    test('a refused save (blank title) creates neither', () async {
      await expectLater(
        coordinator.create(
          const TaskDraft(
            title: ' ',
            projectId: 'tmp-p',
            pendingProjects: [PendingProject(tempId: 'tmp-p', name: 'P')],
          ),
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(await db.select(db.projects).get(), isEmpty);
    });

    test('a tag created elsewhere meanwhile is reused, not duplicated',
        () async {
      final elsewhere = await tags.create(name: 'Errands');
      final saved = await coordinator.create(
        const TaskDraft(
          title: 'T',
          tagIds: {'tmp-t'},
          pendingTags: [PendingTag(tempId: 'tmp-t', name: 'errands')],
        ),
      );
      expect(saved.tagIds, {elsewhere.id});
      expect(await db.select(db.tags).get(), hasLength(1));
    });

    test('an edit can create them too', () async {
      final created = await coordinator.create(const TaskDraft(title: 'T'));
      final updated = await coordinator.update(
        created.task.id,
        created.toDraft().copyWith(
          projectId: 'tmp-p',
          tagIds: {'tmp-t'},
          pendingProjects: const [
            PendingProject(tempId: 'tmp-p', name: 'P'),
          ],
          pendingTags: const [PendingTag(tempId: 'tmp-t', name: 'T')],
        ),
      );
      expect((await projects.find(updated.task.projectId!))!.name, 'P');
      expect(updated.tagIds, hasLength(1));
    });
  });

  // ───────────────────────────────────────────────────────────────────────
  // Audit: lost updates.
  // ───────────────────────────────────────────────────────────────────────

  group('lost update', () {
    test('a task changed elsewhere since open is a conflict, not overwritten',
        () async {
      final created = await coordinator.create(const TaskDraft(title: 'Mine'));
      final opened = (await coordinator.load(created.task.id))!;
      await tasks.update(created.task.id, title: const Value('Theirs'));
      final before = await snapshot();

      await expectLater(
        coordinator.update(
          created.task.id,
          opened.toDraft().copyWith(title: 'Mine, edited'),
          expectedVersion: opened.version,
        ),
        throwsA(isA<TaskConflict>().having(
          (c) => c.current.task.title,
          'current',
          'Theirs',
        )),
      );
      expect(await snapshot(), before);
    });

    test('a subtask ticked elsewhere since open is a conflict too', () async {
      final created = await coordinator.create(const TaskDraft(
        title: 'T',
        subtasks: [SubtaskDraft(title: 'a')],
      ));
      final opened = (await coordinator.load(created.task.id))!;
      await subtasks.update(opened.subtasks.single.id, done: const Value(true));
      await expectLater(
        coordinator.update(
          created.task.id,
          opened.toDraft().copyWith(title: 'T2'),
          expectedVersion: opened.version,
        ),
        throwsA(isA<TaskConflict>()),
      );
    });

    test('a tag added elsewhere since open is a conflict too', () async {
      final created = await coordinator.create(const TaskDraft(title: 'T'));
      final opened = (await coordinator.load(created.task.id))!;
      final tag = await tags.create(name: 'x');
      await taskTags.add(taskId: created.task.id, tagId: tag.id);
      await expectLater(
        coordinator.update(
          created.task.id,
          opened.toDraft().copyWith(title: 'T2'),
          expectedVersion: opened.version,
        ),
        throwsA(isA<TaskConflict>()),
      );
    });

    test('an unchanged task saves, and the new version differs', () async {
      final created = await coordinator.create(const TaskDraft(title: 'Mine'));
      final opened = (await coordinator.load(created.task.id))!;
      final saved = await coordinator.update(
        created.task.id,
        opened.toDraft().copyWith(title: 'Mine, edited'),
        expectedVersion: opened.version,
      );
      expect(saved.task.title, 'Mine, edited');
      expect(saved.version, isNot(opened.version));
      // Loading again gives the same version the save returned.
      expect((await coordinator.load(created.task.id))!.version, saved.version);
    });

    test('overwrite is possible by passing the current version', () async {
      final created = await coordinator.create(const TaskDraft(title: 'Mine'));
      final opened = (await coordinator.load(created.task.id))!;
      await tasks.update(created.task.id, title: const Value('Theirs'));
      final current = (await coordinator.load(created.task.id))!;
      final saved = await coordinator.update(
        created.task.id,
        opened.toDraft().copyWith(title: 'Mine, edited'),
        expectedVersion: current.version,
      );
      expect(saved.task.title, 'Mine, edited');
    });

    test('a task deleted elsewhere is a StateError, not a conflict', () async {
      final created = await coordinator.create(const TaskDraft(title: 'Mine'));
      final opened = (await coordinator.load(created.task.id))!;
      await tasks.delete(created.task.id);
      await expectLater(
        coordinator.update(
          created.task.id,
          opened.toDraft(),
          expectedVersion: opened.version,
        ),
        throwsA(isA<StateError>()),
      );
    });
  });

  // ───────────────────────────────────────────────────────────────────────
  // Audit: the rules hold at the write, not only in the form.
  // ───────────────────────────────────────────────────────────────────────

  group('draft rules at the write', () {
    Future<void> refused(TaskDraft draft) async {
      final before = await snapshot();
      await expectLater(
        coordinator.create(draft),
        throwsA(isA<ArgumentError>()),
      );
      expect(await snapshot(), before);
    }

    test('a title over the limit', () async {
      await refused(TaskDraft(title: 'x' * (TaskDraft.titleMaxLength + 1)));
    });

    test('a title of exactly the limit is accepted, trimmed first', () async {
      final saved = await coordinator.create(
        TaskDraft(title: ' ${'x' * TaskDraft.titleMaxLength} '),
      );
      expect(saved.task.title.length, TaskDraft.titleMaxLength);
    });

    test('a time of day without a date', () async {
      await refused(const TaskDraft(title: 'T', dueTimeMinute: 540));
    });

    test('a time of day outside the day', () async {
      await refused(TaskDraft(
        title: 'T',
        dueDate: LocalDate(2026, 11, 5),
        dueTimeMinute: 24 * 60,
      ));
    });

    test('an estimate below one minute or above the limit', () async {
      await refused(const TaskDraft(title: 'T', estimateMinutes: -5));
      await refused(const TaskDraft(
        title: 'T',
        estimateMinutes: TaskDraft.estimateMaxMinutes + 1,
      ));
    });

    test('a start date after the due date', () async {
      await refused(TaskDraft(
        title: 'T',
        startDate: LocalDate(2026, 11, 6),
        dueDate: LocalDate(2026, 11, 5),
      ));
    });

    test('a subtask title over the limit', () async {
      await refused(TaskDraft(
        title: 'T',
        subtasks: [SubtaskDraft(title: 'x' * (TaskDraft.titleMaxLength + 1))],
      ));
    });

    test('someday with a due date is allowed (a parked task keeps its date)',
        () async {
      final saved = await coordinator.create(TaskDraft(
        title: 'T',
        isSomeday: true,
        dueDate: LocalDate(2026, 11, 5),
      ));
      expect(saved.task.isSomeday, isTrue);
      expect(saved.task.dueDate, LocalDate(2026, 11, 5));
    });

    test('Urdu, Arabic and multi-line titles are stored as given, trimmed',
        () async {
      final urdu = await coordinator.create(
        const TaskDraft(title: '  دودھ خریدیں  '),
      );
      expect(urdu.task.title, 'دودھ خریدیں');
      final arabic = await coordinator.create(
        const TaskDraft(title: 'اشتري الحليب ١٢٣'),
      );
      expect(arabic.task.title, 'اشتري الحليب ١٢٣');
      // The coordinator folds line breaks in a title into single spaces.
      final multi = await coordinator.create(
        const TaskDraft(title: 'first line\r\n\nsecond\tline'),
      );
      expect(multi.task.title, 'first line second line');
    });
  });

  group('audit follow-ups', () {
    Future<void> refusedWith(TaskDraft draft, Matcher matcher) async {
      final before = await snapshot();
      await expectLater(coordinator.create(draft), throwsA(matcher));
      expect(await snapshot(), before);
    }

    test('a due-relative reminder without a due date is refused', () async {
      await refusedWith(
        const TaskDraft(
          title: 'T',
          reminders: [ReminderDraft(mode: ReminderMode.atDue)],
        ),
        isA<ArgumentError>(),
      );
      await refusedWith(
        const TaskDraft(
          title: 'T',
          reminders: [
            ReminderDraft(mode: ReminderMode.beforeDue, offsetMinutes: 30),
          ],
        ),
        isA<ArgumentError>(),
      );
    });

    test('a negative reminder offset is refused', () async {
      await refusedWith(
        TaskDraft(
          title: 'T',
          dueDate: LocalDate(2026, 11, 5),
          reminders: const [
            ReminderDraft(mode: ReminderMode.beforeDue, offsetMinutes: -5),
          ],
        ),
        isA<ArgumentError>(),
      );
    });

    test('a project deleted elsewhere is ProjectUnavailable, nothing written',
        () async {
      final project = await projects.create(name: 'Gone');
      await projects.delete(project.id);
      await refusedWith(
        TaskDraft(title: 'T', projectId: project.id),
        isA<ProjectUnavailable>(),
      );
    });

    test('a project that never existed is ProjectUnavailable on update',
        () async {
      final created = await coordinator.create(const TaskDraft(title: 'T'));
      final before = await snapshot();
      await expectLater(
        coordinator.update(
          created.task.id,
          const TaskDraft(title: 'T', projectId: 'nope'),
        ),
        throwsA(isA<ProjectUnavailable>()),
      );
      expect(await snapshot(), before);
    });

    test('a tag deleted elsewhere is TagUnavailable, nothing written',
        () async {
      final tag = await tags.create(name: 'doomed');
      await tags.delete(tag.id);
      await refusedWith(
        TaskDraft(title: 'T', tagIds: {tag.id}),
        isA<TagUnavailable>(),
      );
    });

    test('update of a deleted task throws TaskGone (a StateError)', () async {
      final created = await coordinator.create(const TaskDraft(title: 'T'));
      await tasks.delete(created.task.id);
      await expectLater(
        coordinator.update(created.task.id, const TaskDraft(title: 'U')),
        throwsA(isA<TaskGone>()),
      );
    });

    test('dismissing a reminder elsewhere changes the bundle version',
        () async {
      final created = await coordinator.create(TaskDraft(
        title: 'T',
        dueDate: LocalDate(2026, 11, 5),
        reminders: const [ReminderDraft(mode: ReminderMode.atDue)],
      ));
      final opened = (await coordinator.load(created.task.id))!;
      await reminders.markDismissed(opened.reminders.single.id);
      final now = (await coordinator.load(created.task.id))!;
      expect(now.version, isNot(opened.version));
      await expectLater(
        coordinator.update(
          created.task.id,
          opened.toDraft(),
          expectedVersion: opened.version,
        ),
        throwsA(isA<TaskConflict>()),
      );
    });
  });
}
