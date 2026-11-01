import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_import/src/mapping/org_tasks/tasks_mapper.dart'
    show combineNotes;
import 'package:tf_import/tf_import.dart';

import '../support/fixtures.dart';

const _a1 = '00000000-0000-4000-8000-000000000001';
const _p1 = '00000000-0000-4000-8000-000000000011';

/// A dataset from the rich fixture with some collections replaced.
Future<LegacyDataset> dataset([Map<String, Object?> replace = const {}]) async {
  final json = {...await fixtureJson('rich'), ...replace};
  return LegacyDataset.parse(LegacySource.fromBytes(plainPretty(json)));
}

/// A dataset containing only the given collections (everything else empty).
LegacyDataset only(Map<String, Object?> collections) {
  final json = <String, Object?>{
    'version': 2,
    'exportedAt': '2026-10-31T10:00:00.000Z',
    'tasks': <Object?>[],
    ...collections,
  };
  return LegacyDataset.parse(LegacySource.fromBytes(plainPretty(json)));
}

Map<String, Object?> task(String id, [Map<String, Object?> extra = const {}]) =>
    {
      'id': id,
      'name': 'Task $id',
      'description': '',
      'status': 'not_started',
      'priority': 'medium',
      'dueDate': '2026-11-10',
      'tags': <Object?>[],
      'notes': '',
      'createdAt': '2026-10-02T08:00:00.000Z',
      'updatedAt': '2026-10-02T09:00:00.000Z',
      ...extra,
    };

PlannedRow row(MappingResult r, String table, String legacyId,
        [String? collection]) =>
    r.rows.singleWhere(
      (x) =>
          x.table == table &&
          x.legacyId == legacyId &&
          (collection == null || x.legacyCollection == collection),
    );

Iterable<MappingWarning> warned(MappingResult r, String code) =>
    r.warnings.where((w) => w.code == code);

void main() {
  late MappingResult rich;
  setUpAll(() async {
    rich = mapOrganisationAndTasks(await dataset());
  });

  group('areas and projects (rows 7 and 8)', () {
    test('area fields and the updated_at carried from the legacy row', () {
      final a = row(rich, 'areas', _a1);
      expect(a.id, _a1);
      expect(a.values['name'], 'Fixture Work');
      expect(a.values['colour'], '#60a5fa');
      expect(a.values['icon'], isNull);
      expect(a.values['archived'], false);
      expect(a.values['position'], 0);
      expect(a.values['legacyUpdatedAtMillis'],
          parseLegacyInstantMillis('2026-10-15T12:30:00.000Z'));
      expect(
          row(rich, 'areas', '00000000-0000-4000-8000-000000000002')
              .values['position'],
          1);
    });

    test('project fields; legacy status passes through', () {
      final alpha = row(rich, 'projects', _p1);
      expect(alpha.values['areaId'], _a1);
      expect(alpha.values['name'], 'Fixture Project Alpha');
      expect(alpha.values['description'], 'Active project');
      expect(alpha.values['colour'], '#a855f7');
      expect(alpha.values['status'], ProjectStatus.active);
      expect(alpha.dependsOn, [const RowRef('areas', _a1)]);

      final beta =
          row(rich, 'projects', '00000000-0000-4000-8000-000000000012');
      expect(beta.values['status'], ProjectStatus.paused);
      expect(beta.values['description'], isNull, reason: 'blank becomes null');

      final gamma =
          row(rich, 'projects', '00000000-0000-4000-8000-000000000013');
      expect(gamma.values['status'], ProjectStatus.completed);
      expect(gamma.values['areaId'], isNull);
      expect(gamma.dependsOn, isEmpty);
    });

    test('every legacy project status maps to its own status', () {
      for (final st in ProjectStatus.values) {
        final r = mapOrganisationAndTasks(only({
          'projects': [
            {'id': _p1, 'name': 'P', 'status': st.dbValue},
          ],
        }));
        expect(row(r, 'projects', _p1).values['status'], st);
      }
    });

    test('icons and area descriptions land in their v3 columns (mapping v2)',
        () {
      final icons = rich.rows
          .where((r) => r.table == 'projects' && r.values['icon'] != null);
      expect(icons, hasLength(3));
      final descs = rich.rows
          .where((r) => r.table == 'areas' && r.values['description'] != null);
      expect(descs, hasLength(1));
      expect(rich.extras.containsKey('gap.projects.icon'), isFalse);
    });

    test('a project in an unknown area is kept, without the area, and warned',
        () {
      final r = mapOrganisationAndTasks(only({
        'projects': [
          {'id': _p1, 'areaId': 'gone', 'name': 'P', 'status': 'active'},
        ],
      }));
      expect(row(r, 'projects', _p1).values['areaId'], isNull);
      expect(warned(r, 'orphan_area'), hasLength(1));
      expect(r.counters['projects']!.mapped, 1);
    });

    test('unknown project status: imported as active and warned', () {
      final r = mapOrganisationAndTasks(only({
        'projects': [
          {'id': _p1, 'name': 'P', 'status': 'someday'},
        ],
      }));
      expect(row(r, 'projects', _p1).values['status'], ProjectStatus.active);
      expect(warned(r, 'unknown_project_status').single.message,
          contains('someday'));
    });

    test('nameless area and project are skipped and warned', () {
      final r = mapOrganisationAndTasks(only({
        'areas': [
          {'id': _a1, 'name': '  '},
        ],
        'projects': [
          {'id': _p1, 'status': 'active'},
        ],
      }));
      expect(r.rows, isEmpty);
      expect(r.counters['areas']!.skippedInvalid, 1);
      expect(r.counters['projects']!.skippedInvalid, 1);
      expect(warned(r, 'blank_name'), hasLength(2));
    });
  });

  group('tasks (row 1)', () {
    test('every mapped field of a full task', () {
      final t = row(rich, 'tasks', '00000000-0000-4000-8000-000000000101');
      expect(t.id, '00000000-0000-4000-8000-000000000101');
      expect(t.values['title'], 'Fixture task one');
      expect(t.values['status'], TaskStatus.notStarted);
      expect(t.values['priority'], Priority.veryHigh);
      expect(t.values['dueDate'], LocalDate(2026, 11, 10));
      expect(t.values['scheduledDate'], LocalDate(2026, 11, 3));
      expect(t.values['projectId'], _p1);
      expect(t.values['completedAt'], isNull);
      expect(t.values['legacyUpdatedAtMillis'],
          parseLegacyInstantMillis('2026-10-02T09:00:00.000Z'));
      expect(t.dependsOn, [const RowRef('projects', _p1)]);
      expect(t.meta['legacyTaskNumber'], 1);
      expect(t.derived, isFalse);
    });

    test('description and notes combine; either alone is used as is', () {
      expect(
          row(rich, 'tasks', '00000000-0000-4000-8000-000000000101')
              .values['notes'],
          'Long description\n\nShort note');
      expect(
          row(rich, 'tasks', '00000000-0000-4000-8000-000000000107')
              .values['notes'],
          'Only a description');
      expect(
          row(rich, 'tasks', '00000000-0000-4000-8000-000000000102')
              .values['notes'],
          isNull);
      expect(combineNotes('  ', 'n'), 'n');
      expect(combineNotes('d', '\n'), 'd');
      expect(combineNotes(null, null), isNull);
    });

    test('status and priority are identical strings in the new enums', () {
      final seen = <String>{};
      for (final s in TaskStatus.values) {
        final r = mapOrganisationAndTasks(only({
          'tasks': [
            task(_a1, {'status': s.dbValue})
          ],
        }));
        expect(row(r, 'tasks', _a1).values['status'], s);
        seen.add(s.dbValue);
      }
      for (final p in Priority.values) {
        final r = mapOrganisationAndTasks(only({
          'tasks': [
            task(_a1, {'priority': p.dbValue})
          ],
        }));
        expect(row(r, 'tasks', _a1).values['priority'], p);
      }
      expect(seen, hasLength(6));
    });

    test('the fixture status "someday" skips the task with a reported reason',
        () {
      const id = '00000000-0000-4000-8000-000000000106';
      expect(rich.rows.where((r) => r.legacyId == id), isEmpty);
      final w = warned(rich, 'unknown_status').single;
      expect(w.collection, 'tasks');
      expect(w.legacyId, id);
      expect(w.message, contains('someday'));
      expect(rich.counters['tasks']!.skippedInvalid, 1);
    });

    test('a missing status is also an unknown status', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [task(_a1)..remove('status')],
      }));
      expect(r.rows, isEmpty);
      expect(warned(r, 'unknown_status'), hasLength(1));
    });

    test('unknown priority defaults to medium and is warned', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task(_a1, {'priority': 'urgent'})
        ],
      }));
      expect(row(r, 'tasks', _a1).values['priority'], Priority.medium);
      expect(
          warned(r, 'priority_defaulted').single.message, contains('urgent'));
    });

    test('blank dueDate is null without a warning; garbage is null and warned',
        () {
      expect(row(rich, 'tasks', 'task-old-1').values['dueDate'], isNull);
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task(_a1, {'dueDate': '11/05/2026'}),
          task('b', {'dueDate': '2026-11-05T10:00:00.000Z'}),
          task('c', {'dueDate': ''}),
        ],
      }));
      expect(row(r, 'tasks', _a1).values['dueDate'], isNull);
      expect(warned(r, 'invalid_due_date').single.legacyId, _a1);
      expect(row(r, 'tasks', 'b').values['dueDate'], LocalDate(2026, 11, 5));
      expect(warned(r, 'due_date_had_time').single.legacyId, 'b');
      expect(warned(r, 'invalid_due_date'), hasLength(1));
    });

    test('scheduledFor keeps the date as written; the time of day is a gap',
        () {
      final offset = row(rich, 'tasks', '00000000-0000-4000-8000-000000000105');
      // 18:00 at +05:00 is 18:00 in Karachi, the default zone.
      expect(offset.values['scheduledDate'], LocalDate(2026, 11, 4));
      expect(rich.extras['gap.tasks.scheduledFor.timeOfDay'], 2);
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task(_a1, {'scheduledFor': 'next tuesday'}),
        ],
      }));
      expect(row(r, 'tasks', _a1).values['scheduledDate'], isNull);
      expect(warned(r, 'invalid_scheduled_for'), hasLength(1));
    });

    test('completedAt is the updatedAt millis for completed tasks only', () {
      final done = row(rich, 'tasks', '00000000-0000-4000-8000-000000000102');
      expect(done.values['completedAt'],
          parseLegacyInstantMillis('2026-10-20T10:00:00.000Z'));
      expect(done.values['completedAt'], 1792490400000);
      expect(rich.extras['quirk.tasks.completedAtFromUpdatedAt'], 1);
      final cancelled =
          row(rich, 'tasks', '00000000-0000-4000-8000-000000000108');
      expect(cancelled.values['completedAt'], isNull);
    });

    test('a completed task with unusable timestamps has no completion time',
        () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task(_a1, {
            'status': 'completed',
            'updatedAt': 'garbage',
            'createdAt': null,
          }),
        ],
      }));
      expect(row(r, 'tasks', _a1).values['completedAt'], isNull);
      expect(warned(r, 'completed_at_unknown'), hasLength(1));
      expect(warned(r, 'invalid_updated_at'), hasLength(1));
    });

    test('unknown project: task imported without project, warned', () {
      final t = row(rich, 'tasks', 'task-old-1');
      expect(t.values['projectId'], isNull);
      expect(t.dependsOn, isEmpty);
      final w = warned(rich, 'orphan_project').single;
      expect(w.legacyId, 'task-old-1');
      expect(rich.counters['tasks']!.mapped, 8);
    });

    test('ids: UUIDs reused lower-cased, others derived and stable', () {
      expect(row(rich, 'tasks', 'task-old-1').id,
          legacyId('tasks', 'task-old-1').toString());
      final upper = mapOrganisationAndTasks(only({
        'tasks': [task('ABCDEF00-0000-4000-8000-000000000001')],
      }));
      expect(upper.rows.single.id, 'abcdef00-0000-4000-8000-000000000001');
    });

    test('ids that cannot be used are skipped and reported', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task('a|b'),
          task(''),
          task('dup'),
          task('dup', {'name': 'Second'}),
          task('ABCDEF00-0000-4000-8000-000000000001'),
          task('abcdef00-0000-4000-8000-000000000001'),
        ],
      }));
      expect(r.rows.map((x) => x.legacyId).toSet(), {
        'dup',
        'ABCDEF00-0000-4000-8000-000000000001',
      });
      final c = r.counters['tasks']!;
      expect(c.read, 6);
      expect(c.mapped, 2);
      expect(c.skippedInvalid, 3);
      expect(c.collapsedDuplicates, 1);
      expect(c.balanced, isTrue);
      expect(warned(r, 'unusable_id'), hasLength(2));
      expect(warned(r, 'duplicate_id'), hasLength(1));
      expect(warned(r, 'id_collision'), hasLength(1));
    });

    test('rows are in allocation order: legacy number, creation time, id', () {
      final ids = rich.rows
          .where((r) => r.table == 'tasks' && !r.derived)
          .map((r) => r.meta['legacyTaskNumber']);
      expect(ids, [1, 2, 3, 4, 5, 7, 9, null]);
      // Shuffling the file does not change the order.
      final shuffled = only({
        'tasks': [
          task('c', {'taskNumber': 3}),
          task('a', {'taskNumber': 1}),
          task('n'),
          task('b', {'taskNumber': 2}),
        ],
      });
      expect(
        mapOrganisationAndTasks(shuffled).rows.map((r) => r.legacyId).toList(),
        ['a', 'b', 'c', 'n'],
      );
    });

    test('position is the creation-order rank within the project', () {
      final r = mapOrganisationAndTasks(only({
        'projects': [
          {'id': _p1, 'name': 'P', 'status': 'active'},
        ],
        'tasks': [
          task('late', {
            'linkedProjectId': _p1,
            'createdAt': '2026-10-05T00:00:00.000Z',
          }),
          task('early', {
            'linkedProjectId': _p1,
            'createdAt': '2026-10-01T00:00:00.000Z',
          }),
          task('loose'),
        ],
      }));
      expect(row(r, 'tasks', 'early').values['position'], 0);
      expect(row(r, 'tasks', 'late').values['position'], 1);
      expect(row(r, 'tasks', 'loose').values['position'], 0);
    });

    test('legacy fields with no column are counted, and carried in legacy_json',
        () {
      expect(rich.extras['gap.tasks.blockedBy'], 1);
      expect(rich.extras.containsKey('gap.tasks.category'), isFalse);
      final tasks = rich.rows.where((r) => r.table == 'tasks' && !r.derived);
      // category is a column AND stays in legacy_json; createdAt rides there.
      expect(tasks.where((r) => r.values['category'] != null), hasLength(8));
      expect(
          tasks.where((r) =>
              (r.values['legacyJson'] as String?)?.contains('"createdAt"') ??
              false),
          hasLength(8));
      expect(tasks.where((r) => r.values['isPinned'] == true), hasLength(1));
      expect(tasks.where((r) => r.values['estimateMinutes'] != null),
          hasLength(1));
      expect(rich.extras['derived.reminders'], 1);
    });

    test('a wrong-typed field is reported and the record still maps', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task(_a1, {'timeEstimate': 'soon'})
        ],
      }));
      expect(r.rows, hasLength(1));
      expect(warned(r, 'field_type').single.message, contains('timeEstimate'));
    });
  });

  group('tags (row 2)', () {
    List<PlannedRow> tags() =>
        rich.rows.where((r) => r.table == 'tags').toList();

    test('de-duplicated case-insensitively across and within tasks', () {
      expect(tags().map((t) => t.values['name']), ['Work', 'urgent', 'later']);
      expect(tags().map((t) => t.legacyId), ['work', 'urgent', 'later']);
      expect(tags().every((t) => t.derived), isTrue);
      expect(rich.extras['derived.tags'], 3);
    });

    test('one tag id per name, reused by every task', () {
      final links = rich.rows.where((r) => r.table == 'task_tags').toList();
      final workId = tags().first.id;
      expect(workId, derivedLegacyId('tag', ['work']).toString());
      // task 101 (Work, urgent), task 103 (work, " Work ", URGENT, ""), 108.
      expect(links.where((l) => l.values['tagId'] == workId), hasLength(2));
      expect(links, hasLength(5));
      expect(rich.extras['derived.taskTags'], 5);
      expect(rich.extras['quirk.tags.repeatedOnTask'], 1);
      expect(rich.extras['quirk.tags.respelled'], greaterThan(0));
    });

    test('link ids are deterministic and depend on task and tag', () {
      final link = rich.rows.firstWhere((r) => r.table == 'task_tags');
      expect(
        link.id,
        derivedLegacyId('taskTag', [
          link.values['taskId']! as String,
          link.values['tagId']! as String,
        ]).toString(),
      );
      expect(link.dependsOn, hasLength(2));
    });

    test('an empty tag is dropped with a warning', () {
      final w = warned(rich, 'empty_tag').single;
      expect(w.legacyId, '00000000-0000-4000-8000-000000000103');
      expect(rich.extras['quirk.tags.emptyDropped'], 1);
    });

    test('names with "|" or "%" and non-ASCII case still get stable ids', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task(_a1, {
            'tags': ['a|b', 'A|B', '100%', 'ÄPFEL', 'äpfel'],
          }),
        ],
      }));
      final names = r.rows.where((x) => x.table == 'tags').toList();
      expect(names.map((t) => t.values['name']), ['a|b', '100%', 'ÄPFEL']);
      expect(names.map((t) => t.id).toSet(), hasLength(3));
    });

    test('tags of a skipped task are not created', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task(_a1, {
            'status': 'someday',
            'tags': ['ghost']
          }),
        ],
      }));
      expect(r.rows, isEmpty);
    });
  });

  group('subtasks (row 5)', () {
    test('fields, and positions ranked per task', () {
      final a = row(rich, 'subtasks', '00000000-0000-4000-8000-000000000221');
      expect(a.values['title'], 'Fixture step A');
      expect(a.values['done'], true);
      expect(a.values['position'], 0);
      expect(a.values['taskId'], '00000000-0000-4000-8000-000000000101');
      final b = row(rich, 'subtasks', '00000000-0000-4000-8000-000000000222');
      expect(b.values['done'], false);
      expect(b.values['position'], 1);
    });

    test('orphan subtask is skipped, counted and listed', () {
      expect(rich.rows.where((r) => r.legacyId.endsWith('223')), isEmpty);
      final c = rich.counters['subtasks']!;
      expect(c.read, 3);
      expect(c.mapped, 2);
      expect(c.skippedOrphans, 1);
      expect(c.balanced, isTrue);
      expect(warned(rich, 'orphan_task').single.legacyId,
          '00000000-0000-4000-8000-000000000223');
    });

    test('a subtask of a task skipped for its status is an orphan too', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task('t', {'status': 'someday'})
        ],
        'subtasks': [
          {'id': 's', 'taskId': 't', 'name': 'x', 'isDone': false},
        ],
      }));
      expect(r.counters['subtasks']!.skippedOrphans, 1);
    });

    test('duplicate or missing sortOrder still yields dense positions', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [task('t')],
        'subtasks': [
          {'id': 'c', 'taskId': 't', 'name': 'c'},
          {'id': 'a', 'taskId': 't', 'name': 'a', 'sortOrder': 5},
          {'id': 'b', 'taskId': 't', 'name': 'b', 'sortOrder': 5},
        ],
      }));
      final byId = {
        for (final x in r.rows.where((x) => x.table == 'subtasks'))
          x.legacyId: x.values['position'],
      };
      expect(byId, {'a': 0, 'b': 1, 'c': 2});
      expect(warned(r, 'missing_is_done'), hasLength(3));
    });
  });

  group('recurrence (rows 3 and 4)', () {
    const weekly = '00000000-0000-4000-8000-000000000201';
    const monthEnd = '00000000-0000-4000-8000-000000000202';
    const paused = '00000000-0000-4000-8000-000000000203';

    test('a host task and a rule per template, rule points at the host', () {
      final host = rich.rows.singleWhere((r) =>
          r.legacyCollection == 'recurringTasks.host' && r.legacyId == weekly);
      final rule = row(rich, 'recurrence_rules', weekly);
      expect(host.id, derivedLegacyId('recurringTask', [weekly]).toString());
      expect(host.derived, isTrue);
      expect(rule.id, weekly);
      expect(rule.values['taskId'], host.id);
      expect(rule.dependsOn, [RowRef('tasks', host.id)]);
      expect(host.values['title'], 'Fixture weekly review');
      expect(host.values['status'], TaskStatus.notStarted);
      expect(host.values['priority'], Priority.medium);
      expect(host.values['dueDate'], isNull);
      expect(host.values['projectId'], isNull);
      expect(rule.values['frequency'], Frequency.weekly);
      expect(rule.values['startDate'], LocalDate(2026, 10, 4));
      expect(rule.values['interval'], 1);
      expect(rule.values['endDate'], isNull);
      expect(rule.values['endAfterOccurrences'], isNull);
      expect(rich.extras['derived.hostTasks'], 3);
    });

    test('last_day_of_month maps; the interval is ignored for it', () {
      final rule = row(rich, 'recurrence_rules', monthEnd);
      expect(rule.values['frequency'], Frequency.lastDayOfMonth);
      expect(rule.values['interval'], 1);
    });

    test('every legacy frequency string has a destination', () {
      for (final f in [
        'daily',
        'weekdays',
        'weekly',
        'biweekly',
        'monthly',
        'last_day_of_month',
        'custom',
      ]) {
        final r = mapOrganisationAndTasks(only({
          'recurringTasks': [
            {
              'id': 'r',
              'name': 'R',
              'frequency': f,
              'interval': 2,
              'firstDate': '2026-10-01',
              'priority': 'low',
              'isActive': true,
              'updatedAt': '2026-10-01T00:00:00Z',
            },
          ],
        }));
        final rule = row(r, 'recurrence_rules', 'r');
        expect((rule.values['frequency']! as Frequency).dbValue, f);
        expect(rule.values['interval'], f == 'custom' ? 2 : 1);
      }
    });

    test('custom interval below 1 becomes 1 with a warning', () {
      final r = mapOrganisationAndTasks(only({
        'recurringTasks': [
          {
            'id': 'r',
            'name': 'R',
            'frequency': 'custom',
            'interval': 0,
            'firstDate': '2026-10-01',
            'priority': 'low',
            'isActive': true,
          },
        ],
      }));
      expect(row(r, 'recurrence_rules', 'r').values['interval'], 1);
      expect(warned(r, 'interval_defaulted'), hasLength(1));
    });

    test('an inactive template keeps its rule; the host is on_hold', () {
      final host = rich.rows.singleWhere((r) =>
          r.legacyCollection == 'recurringTasks.host' && r.legacyId == paused);
      expect(host.values['status'], TaskStatus.onHold);
      final rule = row(rich, 'recurrence_rules', paused);
      expect(rule.values['frequency'], Frequency.custom);
      expect(rule.values['interval'], 3);
      expect(rich.extras['quirk.recurrence.inactiveRules'], 1);
      expect(rule.values['pausedAt'], isNotNull);
      expect(host.values['isTemplate'], isTrue);
    });

    test('unknown frequency or bad firstDate skips the template, reported', () {
      final r = mapOrganisationAndTasks(only({
        'recurringTasks': [
          {
            'id': 'x',
            'name': 'X',
            'frequency': 'yearly',
            'firstDate': '2026-10-01'
          },
          {'id': 'y', 'name': 'Y', 'frequency': 'daily', 'firstDate': ''},
        ],
        'taskSchedule': [
          {
            'id': 'e',
            'recurringId': 'x',
            'occurrenceDate': '2026-10-02',
            'status': 'completed',
          },
        ],
      }));
      expect(r.rows, isEmpty);
      expect(warned(r, 'unknown_frequency').single.message, contains('yearly'));
      expect(warned(r, 'invalid_first_date'), hasLength(1));
      expect(r.counters['recurringTasks']!.skippedInvalid, 2);
      expect(r.counters['taskSchedule']!.skippedOrphans, 1);
    });

    test('overrides: fields and natural-key ids', () {
      final o = row(
          rich, 'recurrence_overrides', '00000000-0000-4000-8000-000000000212');
      expect(o.id,
          recurrenceOverrideId(weekly, LocalDate(2026, 10, 18)).toString());
      expect(o.values['ruleId'], weekly);
      expect(o.values['occurrenceDate'], LocalDate(2026, 10, 18));
      expect(o.values['rescheduledTo'], LocalDate(2026, 10, 19));
      expect(o.values['status'], TaskStatus.onHold);
      expect(o.values['priority'], Priority.high);
      expect(o.values['notes'], 'moved');
      expect(rich.extras['gap.taskSchedule.overrideAssignee'], 1);
    });

    test('duplicates on (rule, date) collapse, newest wins, and are counted',
        () {
      final c = rich.counters['taskSchedule']!;
      expect(c.read, 3);
      expect(c.mapped, 2);
      expect(c.collapsedDuplicates, 1);
      expect(c.balanced, isTrue);
      // Same updatedAt in the fixture, so the greater id (...213) wins.
      final winner = row(
          rich, 'recurrence_overrides', '00000000-0000-4000-8000-000000000213');
      expect(winner.values['notes'], 'dup');
      expect(rich.rows.where((r) => r.legacyId.endsWith('211')), isEmpty);
      expect(warned(rich, 'duplicate_occurrence').single.legacyId,
          '00000000-0000-4000-8000-000000000211');
    });

    test('an unusable override priority or date is dropped with a warning', () {
      final r = mapOrganisationAndTasks(only({
        'recurringTasks': [
          {
            'id': 'r',
            'name': 'R',
            'frequency': 'daily',
            'firstDate': '2026-10-05',
            'priority': 'low',
            'isActive': true,
          },
        ],
        'taskSchedule': [
          {
            'id': 'e',
            'recurringId': 'r',
            'occurrenceDate': '2026-10-01',
            'status': 'pending',
            'overridePriority': 'asap',
            'overrideDate': 'tomorrow',
          },
        ],
      }));
      final o = row(r, 'recurrence_overrides', 'e');
      expect(o.values['priority'], isNull);
      expect(o.values['rescheduledTo'], isNull);
      expect(warned(r, 'override_priority_ignored'), hasLength(1));
      expect(warned(r, 'override_date_ignored'), hasLength(1));
      expect(warned(r, 'occurrence_before_start'), hasLength(1));
    });
  });

  group('whole plan', () {
    test('counters balance for every collection', () {
      for (final e in rich.counters.entries) {
        expect(e.value.balanced, isTrue, reason: e.key);
      }
    });

    test('rows come in dependency order', () {
      final seen = <RowRef>{};
      for (final r in rich.rows) {
        for (final d in r.dependsOn) {
          expect(seen, contains(d), reason: '${r.ref} needs $d');
        }
        seen.add(r.ref);
      }
    });

    test('no two rows share a table and id', () {
      final refs = rich.rows.map((r) => r.ref).toList();
      expect(refs.toSet(), hasLength(refs.length));
    });

    test('a (collection, id) ledger key is unique', () {
      final keys =
          rich.rows.map((r) => '${r.legacyCollection}/${r.legacyId}').toList();
      expect(keys.toSet(), hasLength(keys.length));
    });

    test('contentHash is the sha256 of the source record, key order aside', () {
      final t = row(rich, 'tasks', '00000000-0000-4000-8000-000000000102');
      expect(t.contentHash, matches(RegExp(r'^[0-9a-f]{64}$')));
      final a = contentHashOf({
        'b': 1,
        'a': [
          1.0,
          {'z': 1, 'y': 2}
        ]
      });
      final b = contentHashOf({
        'a': [
          1,
          {'y': 2, 'z': 1}
        ],
        'b': 1
      });
      expect(a, b);
      expect(contentHashOf({'a': 1}), isNot(contentHashOf({'a': 2})));
    });

    test('changing a source field changes only that record\'s hash', () async {
      final json = await fixtureJson('rich');
      final tasks = (json['tasks']! as List<Object?>)
          .map((e) => Map<String, Object?>.of(e! as Map<String, Object?>))
          .toList();
      tasks[0]['name'] = 'Renamed';
      final changed = mapOrganisationAndTasks(await dataset({'tasks': tasks}));
      final before = {for (final r in rich.rows) r.ref: r.contentHash};
      final differing = [
        for (final r in changed.rows)
          if (before[r.ref] != r.contentHash) r.ref,
      ];
      expect(differing, [
        const RowRef('tasks', '00000000-0000-4000-8000-000000000101'),
      ]);
    });

    test('mapping is deterministic, and independent of file order', () async {
      final again = mapOrganisationAndTasks(await dataset());
      expect(jsonEncode(again.toJson()), jsonEncode(rich.toJson()));

      final json = await fixtureJson('rich');
      List<Object?> reversed(String k) =>
          (json[k]! as List<Object?>).reversed.toList();
      final flipped = mapOrganisationAndTasks(await dataset({
        'tasks': reversed('tasks'),
        'areas': reversed('areas'),
        'projects': reversed('projects'),
        'subtasks': reversed('subtasks'),
        'recurringTasks': reversed('recurringTasks'),
        'taskSchedule': reversed('taskSchedule'),
      }));
      // Warning order follows file order; the rows must not.
      expect(
        jsonEncode(flipped.toJson()['rows']),
        jsonEncode(rich.toJson()['rows']),
      );
    });

    test('plan matches test/golden/org_tasks_plan_rich.json', () async {
      final dir = await fixtureDir();
      final golden =
          File('${dir.parent.parent.path}/golden/org_tasks_plan_rich.json');
      final text =
          '${const JsonEncoder.withIndent('  ').convert(rich.toJson())}\n';
      if (Platform.environment['UPDATE_GOLDENS'] == '1') {
        golden.writeAsStringSync(text);
      }
      expect(golden.existsSync(), isTrue,
          reason: 'run once with UPDATE_GOLDENS=1');
      expect(text, golden.readAsStringSync());
    });
  });

  group('time zones', () {
    // The same assertions run under TZ=UTC, TZ=Pacific/Kiritimati and
    // TZ=America/Los_Angeles in CI. All literals are zone independent.
    test('instants and dates do not depend on the machine zone', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task('z', {
            'status': 'completed',
            'updatedAt': '2026-10-20T23:30:00.000-08:00',
            'scheduledFor': '2026-10-20T23:30:00.000-08:00',
            'dueDate': '2026-10-20',
          }),
          task('plus5', {
            'status': 'completed',
            'updatedAt': '2026-10-20T01:00:00+05:00',
            'scheduledFor': '2026-10-20T01:00:00+05:00',
          }),
          task('naive', {
            'status': 'completed',
            'updatedAt': '2026-10-20T10:00:00',
            'scheduledFor': '2026-10-20T10:00:00',
          }),
        ],
      }));
      expect(row(r, 'tasks', 'z').values['completedAt'], 1792567800000);
      // 23:30 at -08:00 is 12:30 on the 21st in Karachi.
      expect(row(r, 'tasks', 'z').values['scheduledDate'],
          LocalDate(2026, 10, 21));
      expect(row(r, 'tasks', 'plus5').values['completedAt'], 1792440000000);
      expect(row(r, 'tasks', 'plus5').values['scheduledDate'],
          LocalDate(2026, 10, 20));
      expect(row(r, 'tasks', 'naive').values['completedAt'], 1792490400000);
    });
  });

  group('scheduledFor zone (legacyZone)', () {
    MappingResult run(String zone, String when) => mapOrganisationAndTasks(
          only({
            'tasks': [
              task('t', {'scheduledFor': when})
            ],
          }),
          legacyZone: zone,
        );

    test('default zone is Asia/Karachi', () {
      final r = mapOrganisationAndTasks(only({
        'tasks': [
          task('t', {'scheduledFor': '2026-11-03T23:00:00.000Z'})
        ],
      }));
      expect(
          row(r, 'tasks', 't').values['scheduledDate'], LocalDate(2026, 11, 4));
    });

    test('Karachi and Shanghai boundary hours', () {
      expect(
          row(run('Asia/Karachi', '2026-11-03T19:00:00.000Z'), 'tasks', 't')
              .values['scheduledDate'],
          LocalDate(2026, 11, 4));
      expect(
          row(run('Asia/Shanghai', '2026-11-03T16:00:00.000Z'), 'tasks', 't')
              .values['scheduledDate'],
          LocalDate(2026, 11, 4));
      expect(
          row(run('Asia/Shanghai', '2026-11-03T15:59:00.000Z'), 'tasks', 't')
              .values['scheduledDate'],
          LocalDate(2026, 11, 3));
    });
  });

  group('recurring template hosts', () {
    test('have no due date, so they never look overdue; counted', () {
      final host = rich.rows
          .firstWhere((r) => r.legacyCollection == 'recurringTasks.host');
      expect(host.values['dueDate'], isNull);
      expect(rich.extras['quirk.recurrence.hostDueDateOmitted'], 3);
    });
  });
}
