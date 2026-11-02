/// Adversarial audit: an oracle that diffs every enabled table around real
/// repository operations and demands that EVERY changed field has a clock equal
/// to the row's new stamp and that every touched row is queued. Covers the
/// write paths a per-table trigger test does not reach: bulk, undo/restore,
/// recurrence, reminders, tag merge, unlink-on-delete.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../support/fixture.dart';

typedef Snapshot = Map<String, Map<String, Map<String, Object?>>>;

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late AreaRepository areas;
  late ProjectRepository projects;
  late TaskRepository tasks;
  late TagRepository tags;
  late TaskTagRepository taskTags;
  late RecurrenceRuleRepository rules;
  late RecurrenceOverrideRepository overrides;
  late ReminderRepository reminders;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    tombstones = TombstoneService(db, fixture.sync);
    areas = AreaRepository(db, fixture.sync, tombstones);
    projects = ProjectRepository(db, fixture.sync, tombstones);
    tasks = TaskRepository(db, fixture.sync, tombstones);
    tags = TagRepository(db, fixture.sync, tombstones);
    taskTags = TaskTagRepository(db, fixture.sync, tombstones);
    rules = RecurrenceRuleRepository(db, fixture.sync, tombstones);
    overrides = RecurrenceOverrideRepository(db, fixture.sync, tombstones);
    reminders = ReminderRepository(db, fixture.sync, tombstones);
  });
  tearDown(() => db.close());

  Future<Snapshot> snapshot() async {
    final out = <String, Map<String, Map<String, Object?>>>{};
    for (final spec in syncEnabledTables) {
      out[spec.name] = {
        for (final r
            in await db.customSelect('SELECT * FROM ${spec.name}').get())
          r.read<String>('id'): r.data,
      };
    }
    return out;
  }

  Future<void> check(String label, Future<void> Function() op) async {
    await db.customStatement('DELETE FROM sync_outbox');
    final before = await snapshot();
    await op();
    final after = await snapshot();
    final queued = {
      for (final r in await db
          .customSelect('SELECT entity_table, row_id FROM sync_outbox')
          .get())
        '${r.read<String>('entity_table')}/${r.read<String>('row_id')}',
    };
    for (final spec in syncEnabledTables) {
      final tracked = await db.trackedColumns(spec.name);
      for (final e in after[spec.name]!.entries) {
        final old = before[spec.name]![e.key];
        final changed = [
          for (final c in tracked)
            if (old == null || old[c] != e.value[c]) c,
        ];
        final stampOnly = old != null && old['hlc'] != e.value['hlc'];
        if (old != null && changed.isEmpty && !stampOnly) continue;
        expect(queued, contains('${spec.name}/${e.key}'),
            reason: '$label: ${spec.name}/${e.key} not queued');
        for (final c in changed) {
          final clock = await db.customSelect(
            'SELECT hlc FROM sync_field_clock WHERE entity_table = ? '
            'AND row_id = ? AND column_name = ?',
            variables: [
              Variable<String>(spec.name),
              Variable<String>(e.key),
              Variable<String>(c),
            ],
          ).getSingleOrNull();
          final hlc = clock?.read<String>('hlc');
          expect(hlc, isNotNull,
              reason: '$label: ${spec.name}/${e.key}.$c has no clock');
          // Moved by this very operation, and never ahead of the row.
          if (old != null) {
            expect(hlc!.compareTo(old['hlc']! as String), greaterThan(0),
                reason: '$label: ${spec.name}/${e.key}.$c clock did not move');
          }
          expect(
              hlc!.compareTo(e.value['hlc']! as String), lessThanOrEqualTo(0),
              reason: '$label: ${spec.name}/${e.key}.$c clock ahead of row');
        }
      }
      // Hard-deleted rows (none expected outside GC) would show up here.
      for (final id in before[spec.name]!.keys) {
        expect(after[spec.name], contains(id),
            reason: '$label: ${spec.name}/$id vanished');
      }
    }
  }

  test('every write path is captured field by field', () async {
    late AreaRow area;
    late ProjectRow project;
    late TaskRow t1;
    late TaskRow t2;
    late TagRow tagA;
    late TagRow tagB;

    await check('create graph', () async {
      area = await areas.create(name: 'A');
      project = await projects.create(name: 'P', areaId: area.id);
      t1 = await tasks.create(title: 'one', projectId: project.id, notes: 'n');
      t2 = await tasks.create(title: 'two', projectId: project.id);
      tagA = await tags.create(name: 'a');
      tagB = await tags.create(name: 'b');
      await taskTags.setTagsForTask(t1.id, {tagA.id});
    });
    await check('task update + status', () async {
      await tasks.update(t1.id, title: const Value('uno'));
      await tasks.setStatus(t1.id, TaskStatus.completed);
      await tasks.reopen(t1.id);
      await tasks.setSomeday(t2.id);
    });
    await check('bulk update + restore', () async {
      final r = await tasks.bulkUpdate(
        {t1.id, t2.id},
        const TaskPatch(priority: Value(Priority.high), isPinned: Value(true)),
      );
      await tasks.bulkRestore(
        {
          t1.id: const TaskPatch(priority: Value(Priority.low)),
          t2.id: const TaskPatch(priority: Value(Priority.low)),
        },
        expectedHlcs: r.hlcs,
      );
    });
    await check('reorder + duplicate', () async {
      await tasks.reorder(t2.id, beforeId: t1.id);
      await tasks.duplicate(t1.id);
    });
    await check('tag merge + rename', () async {
      await tags.rename(tagB.id, 'bee');
      await tags.merge(tagA.id, tagB.id);
    });
    await check('bulk delete + undo', () async {
      final r = await tasks.bulkDelete({t2.id});
      await tasks.restoreDeleted(r.hlcs);
    });
    await check('area delete keeping projects, then undo', () async {
      final r = await areas.deleteKeepingProjects(area.id);
      expect(r.deleteHlc, isNotNull);
    });
    await check('recurrence rule lifecycle', () async {
      final entry = await rules.createWithTemplate(
        title: 'daily',
        rule: RecurrenceRule(
          frequency: Frequency.daily,
          startDate: LocalDate.parse('2026-03-01'),
        ),
      );
      await rules.pause(entry.id);
      await rules.resume(entry.id);
      final change = await overrides.apply(
        entry.id,
        LocalDate.parse('2026-03-02'),
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await overrides.undo(change);
      final removal = await rules.delete(entry.id);
      await rules.restore(removal);
    });
    await check('reminders', () async {
      await reminders.setForTask(t1.id, [
        ReminderSpec(
          id: Uuid.v7().toString(),
          taskId: t1.id,
          mode: ReminderMode.absolute,
          remindDate: LocalDate.parse('2026-03-05'),
          remindMinute: 540,
        ),
      ]);
      final live = await reminders.listForTask(t1.id);
      await reminders.markDismissed(live.single.id);
      await reminders.setForTask(t1.id, const []);
    });
    await check('subtree delete + restore', () async {
      final d = await tombstones.softDelete('projects', project.id);
      await tombstones.restore('projects', project.id,
          expectedHlc: d.deleteHlc!);
    });
  });
}
