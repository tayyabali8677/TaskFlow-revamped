/// P5-T10: templates, built-ins and the applier on real SQLite.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late TombstoneService tombstones;
  late TemplateRepository templates;
  late TaskRepository tasks;
  late ProjectRepository projects;
  late MilestoneRepository milestones;
  late NoteRepository notes;

  TemplateApplier applier({Future<void> Function(int)? beforeEach}) =>
      TemplateApplier(
        db,
        templates,
        tasks,
        projects,
        milestones,
        notes,
        beforeEach: beforeEach,
      );

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    tombstones = TombstoneService(db, f.sync);
    templates = TemplateRepository(db, f.sync, tombstones);
    tasks = TaskRepository(db, f.sync, tombstones);
    projects = ProjectRepository(db, f.sync, tombstones);
    milestones = MilestoneRepository(db, f.sync, tombstones);
    notes = NoteRepository(db, f.sync, tombstones);
  });
  tearDown(() => db.close());

  Future<int> n(String sql) async =>
      (await db.customSelect(sql).getSingle()).read<int>('n');

  group('TemplatePlan', () {
    TemplateItemRow item(
      String title,
      int offset,
      int pos, {
      String kind = 'task',
    }) =>
        TemplateItemRow(
          id: 'i$pos',
          hlc: 'h',
          updatedAt: 0,
          lastDeviceId: 'd',
          templateId: 't',
          itemKind: kind,
          title: title,
          dayOffset: offset,
          position: pos,
        );

    test('offsets are calendar days: month ends, year ends and leap days', () {
      final plan = TemplatePlan.resolve([
        item('a', 0, 0),
        item('b', 1, 1),
        item('c', 30, 2),
        item('d', 366, 3),
      ], LocalDate(2027, 12, 31));
      expect(
        [for (final t in plan.tasks) t.dueDate.toString()],
        [
          '2027-12-31',
          '2028-01-01',
          '2028-01-30',
          '2028-12-31', // 2028 is a leap year: 366 days later is the same date
        ],
      );
      expect(
        TemplatePlan.resolve([
          item('x', 1, 0),
        ], LocalDate(2028, 2, 28))
            .tasks
            .single
            .dueDate,
        LocalDate(2028, 2, 29),
      );
      expect(
        TemplatePlan.resolve([
          item('x', 1, 0),
        ], LocalDate(2027, 2, 28))
            .tasks
            .single
            .dueDate,
        LocalDate(2027, 3, 1),
      );
    });

    test('tasks and milestones are split, each in the template order', () {
      final plan = TemplatePlan.resolve([
        item('t2', 2, 3),
        item('m1', 7, 0, kind: 'milestone'),
        item('t1', 1, 2),
        item('m2', 9, 1, kind: 'milestone'),
      ], LocalDate(2026, 1, 1));
      expect([for (final m in plan.milestones) m.name], ['m1', 'm2']);
      expect([for (final t in plan.tasks) t.title], ['t1', 't2']);
    });
  });

  group('built-ins', () {
    test('the keys are unique and every item is valid', () {
      expect(
        {for (final b in builtinTemplates) b.key}.length,
        builtinTemplates.length,
      );
      for (final b in builtinTemplates) {
        expect(b.name, isNotEmpty);
        if (b.kind == 'note') {
          expect(NoteDocument.tryParse(b.body!), isNotNull, reason: b.key);
          expect(b.items, isEmpty);
        } else {
          expect(b.items, isNotEmpty, reason: b.key);
        }
        for (final i in b.items) {
          expect(i.dayOffset, greaterThanOrEqualTo(0));
          if (i.kind == 'milestone') expect(b.kind, 'project');
        }
      }
      expect(builtinTemplates.where((b) => b.kind == 'task'), hasLength(8));
    });

    test('five project templates, the three starters among them (P16-K4)', () {
      final projects = [
        for (final b in builtinTemplates)
          if (b.kind == 'project') b.key,
      ];
      expect(projects, [
        'product-launch',
        'event-planning',
        'moving-home',
        'course-or-exam',
        'job-search',
      ]);
      for (final b in builtinTemplates.where((b) => b.kind == 'project')) {
        expect(
          b.items.where((i) => i.kind == 'milestone'),
          isNotEmpty,
          reason: b.key,
        );
        expect(
          b.items.where((i) => i.kind == 'task'),
          isNotEmpty,
          reason: b.key,
        );
        expect(b.estimatedDays, isNotNull, reason: b.key);
      }
    });

    test(
      'ensureBuiltIns seeds once and a second call writes nothing',
      () async {
        final first = await templates.ensureBuiltIns();
        expect(first, builtinTemplates.length);
        expect(await templates.ensureBuiltIns(), 0);
        final hlcs = await db
            .customSelect('SELECT hlc FROM templates ORDER BY id')
            .get();
        expect(hlcs, hasLength(builtinTemplates.length));
        expect(
          await n('SELECT COUNT(*) AS n FROM template_items'),
          builtinTemplates.fold<int>(0, (a, b) => a + b.items.length),
        );
        final all = await templates.list();
        expect(all.every((t) => t.isBuiltin), isTrue);
        expect(all.first.isBuiltin, isTrue);
      },
    );

    test('ids are derived from the key, on every device', () async {
      await templates.ensureBuiltIns();
      final other = openTestDatabase();
      addTearDown(other.close);
      final f2 = Fixture(other);
      await f2.installDevice();
      await TemplateRepository(
        other,
        f2.sync,
        TombstoneService(other, f2.sync),
      ).ensureBuiltIns();
      Future<List<String>> ids(TaskFlowDatabase d, String table) async => [
            for (final r in await d
                .customSelect('SELECT id FROM $table ORDER BY id')
                .get())
              r.read<String>('id'),
          ];
      expect(await ids(db, 'templates'), await ids(other, 'templates'));
      expect(
        await ids(db, 'template_items'),
        await ids(other, 'template_items'),
      );
      final review = builtinTemplates.firstWhere(
        (b) => b.key == 'weekly-review',
      );
      expect(
        await templates.find(builtinTemplateId('weekly-review')),
        isNotNull,
      );
      expect(
        (await templates.itemsOf(builtinTemplateId('weekly-review')))
            .map((i) => i.id),
        [
          for (var i = 0; i < review.items.length; i++)
            builtinTemplateItemId('weekly-review', i),
        ],
      );
    });

    test(
        'built-ins cannot be changed or deleted; duplicate makes a custom '
        'copy', () async {
      await templates.ensureBuiltIns();
      final id = builtinTemplateId('trip-packing');
      await expectLater(
        templates.update(id, name: const Value('x')),
        throwsA(isA<BuiltinTemplateImmutable>()),
      );
      await expectLater(
        templates.delete(id),
        throwsA(isA<BuiltinTemplateImmutable>()),
      );
      await expectLater(
        templates.setItems(id, const [TemplateItemSpec(title: 'x')]),
        throwsA(isA<BuiltinTemplateImmutable>()),
      );
      final copy = await templates.duplicate(id, name: 'My trip');
      expect(copy.template.isBuiltin, isFalse);
      expect(copy.template.builtinKey, isNull);
      expect(copy.items.length, 8);
      expect(copy.items.first.title, 'Book accommodation');
      expect(copy.items.map((i) => i.id).toSet().length, 8);
      final renamed = await templates.update(
        copy.template.id,
        name: const Value('Trip 2'),
      );
      expect(renamed.name, 'Trip 2');
      expect((await templates.find(id))!.name, 'Trip Packing');
    });

    test(
      'a deleted built-in (removed on another device) is not seeded again',
      () async {
        await templates.ensureBuiltIns();
        final id = builtinTemplateId('study-session');
        await tombstones.softDelete('templates', id);
        expect(await templates.ensureBuiltIns(), 0);
        expect(await templates.find(id), isNull);
      },
    );
  });

  group('custom templates', () {
    test('create validates and numbers the items', () async {
      final t = await templates.create(
        kind: 'task',
        name: ' Errands ',
        category: 'Home',
        items: const [
          TemplateItemSpec(title: 'Post office', dayOffset: 0),
          TemplateItemSpec(
            title: ' Groceries ',
            dayOffset: 2,
            priority: Priority.high,
            estimateMinutes: 45,
          ),
        ],
      );
      expect(t.template.name, 'Errands');
      expect([for (final i in t.items) i.position], [0, 1]);
      expect(t.items.last.title, 'Groceries');
      expect(t.items.last.priority, Priority.high);

      for (final bad in <Future<Object?> Function()>[
        () => templates.create(kind: 'habit', name: 'x'),
        () => templates.create(kind: 'task', name: ' '),
        () => templates.create(kind: 'task', name: 'x', estimatedDays: -1),
        () => templates.create(
              kind: 'task',
              name: 'x',
              items: const [TemplateItemSpec(title: 'm', kind: 'milestone')],
            ),
        () => templates.create(
              kind: 'project',
              name: 'x',
              items: const [TemplateItemSpec(title: ' ')],
            ),
        () => templates.create(
              kind: 'task',
              name: 'x',
              items: const [TemplateItemSpec(title: 'a', dayOffset: -1)],
            ),
        () => templates.create(
              kind: 'note',
              name: 'x',
              items: const [TemplateItemSpec(title: 'a')],
            ),
        () => templates.create(kind: 'note', name: 'x', body: 'not a delta'),
      ]) {
        await expectLater(bad(), throwsA(isA<ArgumentError>()));
      }
      expect(
        await n('SELECT COUNT(*) AS n FROM templates'),
        1,
        reason: 'a refused create writes nothing',
      );
    });

    test(
        'setItems keeps ids by position, inserts extras and tombstones '
        'the surplus', () async {
      final t = await templates.create(
        kind: 'task',
        name: 'T',
        items: const [
          TemplateItemSpec(title: 'one'),
          TemplateItemSpec(title: 'two'),
          TemplateItemSpec(title: 'three'),
        ],
      );
      final ids = [for (final i in t.items) i.id];
      var out = await templates.setItems(t.template.id, const [
        TemplateItemSpec(title: 'one'),
        TemplateItemSpec(title: 'TWO', dayOffset: 3),
      ]);
      expect([for (final i in out) i.id], ids.take(2));
      expect([for (final i in out) i.title], ['one', 'TWO']);
      expect(
        await n(
          'SELECT COUNT(*) AS n FROM template_items '
          'WHERE deleted_at IS NOT NULL',
        ),
        1,
      );

      final h = (await db.customSelect(
        'SELECT hlc FROM template_items WHERE id = ?',
        variables: [Variable<String>(ids[0])],
      ).getSingle())
          .read<String>('hlc');
      out = await templates.setItems(t.template.id, const [
        TemplateItemSpec(title: 'one'),
        TemplateItemSpec(title: 'TWO', dayOffset: 3),
        TemplateItemSpec(title: 'four'),
      ]);
      expect(out, hasLength(3));
      expect(
        (await db.customSelect(
          'SELECT hlc FROM template_items WHERE id = ?',
          variables: [Variable<String>(ids[0])],
        ).getSingle())
            .read<String>('hlc'),
        h,
        reason: 'an unchanged item is not rewritten',
      );
    });

    test('delete takes the items and undo brings them back', () async {
      final t = await templates.create(
        kind: 'task',
        name: 'T',
        items: const [
          TemplateItemSpec(title: 'a'),
          TemplateItemSpec(title: 'b'),
        ],
      );
      final r = await templates.delete(t.template.id);
      expect(r.byTable, {'templates': 1, 'template_items': 2});
      expect(await templates.find(t.template.id), isNull);
      expect(await templates.itemsOf(t.template.id), isEmpty);
      await templates.restore(t.template.id, expectedHlc: r.deleteHlc!);
      expect(await templates.itemsOf(t.template.id), hasLength(2));
    });

    test(
      'create from tasks dates the items from the earliest due date',
      () async {
        final a = await tasks.create(
          title: 'A',
          dueDate: LocalDate(2026, 3, 10),
          priority: Priority.high,
        );
        final b = await tasks.create(
          title: 'B',
          dueDate: LocalDate(2026, 3, 13),
          estimateMinutes: 20,
        );
        final c = await tasks.create(title: 'C');
        final gone = await tasks.create(title: 'Gone');
        await tasks.delete(gone.id);
        final t = await templates.createFromTasks(
          name: 'From tasks',
          taskIds: [b.id, a.id, c.id, gone.id],
        );
        expect([for (final i in t.items) i.title], ['B', 'A', 'C']);
        expect([for (final i in t.items) i.dayOffset], [3, 0, 0]);
        expect(t.items[1].priority, Priority.high);
        expect(t.items[0].estimateMinutes, 20);
        await expectLater(
          templates.createFromTasks(name: 'x', taskIds: [gone.id]),
          throwsArgumentError,
        );
      },
    );

    test(
        'create from a project keeps its milestones and tasks, dated from '
        'the earliest', () async {
      final p = await projects.create(name: 'Launch');
      await milestones.create(
        projectId: p.id,
        name: 'Beta',
        dueDate: LocalDate(2026, 5, 10),
      );
      await milestones.create(projectId: p.id, name: 'Undated');
      await tasks.create(
        projectId: p.id,
        title: 'Plan',
        dueDate: LocalDate(2026, 5, 1),
      );
      await tasks.create(
        projectId: p.id,
        title: 'Ship',
        dueDate: LocalDate(2026, 5, 20),
      );
      final t = await templates.createFromProject(
        name: 'Launch kit',
        projectId: p.id,
      );
      expect(t.template.kind, 'project');
      expect(t.template.estimatedDays, 19);
      expect(
        [for (final i in t.items) '${i.itemKind}:${i.title}:${i.dayOffset}'],
        [
          'milestone:Beta:9',
          'milestone:Undated:0',
          'task:Plan:0',
          'task:Ship:19',
        ],
      );
      await expectLater(
        templates.createFromProject(name: 'x', projectId: 'nope'),
        throwsStateError,
      );
    });
  });

  group('applying', () {
    test('a task template creates its tasks with concrete dates', () async {
      await templates.ensureBuiltIns();
      final r = await applier().apply(
        builtinTemplateId('trip-packing'),
        startDate: LocalDate(2026, 6, 28),
      );
      expect(r.taskIds, hasLength(8));
      expect(r.projectId, isNull);
      final created = [for (final id in r.taskIds) (await tasks.find(id))!];
      expect(created.first.title, 'Book accommodation');
      expect(created.first.dueDate, LocalDate(2026, 6, 28));
      expect(created.first.priority, Priority.veryHigh);
      expect(created.first.estimateMinutes, 30);
      expect(created[2].dueDate, LocalDate(2026, 6, 29));
      expect(created[5].dueDate, LocalDate(2026, 6, 30));
      expect(created.map((t) => t.projectId).toSet(), {null});
      // Into an existing project.
      final p = await projects.create(name: 'P');
      final r2 = await applier().apply(
        builtinTemplateId('morning-routine'),
        startDate: LocalDate(2026, 7, 1),
        projectId: p.id,
      );
      expect((await tasks.find(r2.taskIds.first))!.projectId, p.id);
    });

    test(
      'a project template creates the project, its milestones and tasks',
      () async {
        await templates.ensureBuiltIns();
        final area = await AreaRepository(
          db,
          f.sync,
          tombstones,
        ).create(name: 'Work');
        final r = await applier().apply(
          builtinTemplateId('product-launch'),
          startDate: LocalDate(2026, 1, 25),
          projectName: ' Q1 launch ',
          areaId: area.id,
        );
        expect(r.projectId, isNotNull);
        expect(r.milestoneIds, hasLength(4));
        expect(r.taskIds, hasLength(5));
        final project = (await projects.find(r.projectId!))!;
        expect(project.name, 'Q1 launch');
        expect(project.areaId, area.id);
        final ms = [
          for (final id in r.milestoneIds) (await milestones.find(id))!,
        ];
        expect(ms.first.name, 'Scope agreed');
        expect(ms.first.dueDate, LocalDate(2026, 2, 1));
        expect(ms.last.dueDate, LocalDate(2026, 3, 8));
        expect((await tasks.find(r.taskIds.first))!.projectId, r.projectId);
        await expectLater(
          applier().apply(
            builtinTemplateId('product-launch'),
            startDate: LocalDate(2026, 1, 25),
          ),
          throwsArgumentError,
        );
      },
    );

    test('a note template creates a note with the template body', () async {
      await templates.ensureBuiltIns();
      final folder = await NoteFolderRepository(
        db,
        f.sync,
        tombstones,
      ).create(name: 'Meetings');
      final r = await applier().apply(
        builtinTemplateId('meeting-notes'),
        startDate: LocalDate(2026, 1, 1),
        folderId: folder.id,
      );
      final note = (await notes.find(r.noteId!))!;
      expect(note.title, 'Meeting Notes');
      expect(note.folderId, folder.id);
      final doc = NoteDocument.parse(note.body);
      expect(
        doc.headings.map((h) => h.text),
        containsAll(['Meeting notes', 'Agenda', 'Decisions']),
      );
      expect(r.total, 1);
    });

    test('a failure on the third item rolls everything back', () async {
      await templates.ensureBuiltIns();
      final before = [
        await n('SELECT COUNT(*) AS n FROM tasks'),
        await n('SELECT COUNT(*) AS n FROM projects'),
        await n('SELECT COUNT(*) AS n FROM milestones'),
        await n('SELECT COUNT(*) AS n FROM sync_outbox'),
      ];
      await expectLater(
        applier(
          beforeEach: (i) async {
            if (i == 2) throw StateError('disk full');
          },
        ).apply(
          builtinTemplateId('weekly-review'),
          startDate: LocalDate(2026, 1, 1),
        ),
        throwsStateError,
      );
      expect(await n('SELECT COUNT(*) AS n FROM tasks'), before[0]);

      // The same for a project template, failing after the project and its
      // first milestones were written.
      await expectLater(
        applier(
          beforeEach: (i) async {
            if (i == 6) throw StateError('disk full');
          },
        ).apply(
          builtinTemplateId('product-launch'),
          startDate: LocalDate(2026, 1, 1),
          projectName: 'P',
        ),
        throwsStateError,
      );
      expect(
        [
          await n('SELECT COUNT(*) AS n FROM tasks'),
          await n('SELECT COUNT(*) AS n FROM projects'),
          await n('SELECT COUNT(*) AS n FROM milestones'),
          await n('SELECT COUNT(*) AS n FROM sync_outbox'),
        ],
        before,
        reason: 'nothing was created, nothing queued for sync',
      );
      await expectLater(
        applier().apply('missing', startDate: LocalDate(2026, 1, 1)),
        throwsStateError,
      );
    });
  });
}
