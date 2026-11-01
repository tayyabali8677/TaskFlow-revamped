library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_import/tf_import.dart';

import 'support/fixtures.dart';

Future<LegacyDataset> rich() async =>
    LegacyDataset.parse(LegacySource.fromBytes(await fixtureBytes('rich')));

void main() {
  group('fixtures parse into models', () {
    test('counts for all 49 collections', () async {
      final data = await rich();
      expect(data.counts.keys.toSet(), legacyCollectionKeys.toSet());
      expect(data.counts['tasks'], 9);
      expect(data.counts['recurringTasks'], 3);
      expect(data.counts['taskSchedule'], 3);
      expect(data.counts['subtasks'], 3);
      expect(data.counts['habits'], 4);
      expect(data.counts['habitCompletions'], 6);
      expect(data.counts['financeTransactions'], 8);
      expect(data.counts['financeTransfers'], 2);
      expect(data.counts['attachments'], 1);
      for (final key in legacyCollectionKeys) {
        expect(data.counts[key], greaterThan(0), reason: key);
      }
    });

    test('mapped lists match their counts', () async {
      final data = await rich();
      expect(data.areas, hasLength(data.counts['areas']!));
      expect(data.projects, hasLength(data.counts['projects']!));
      expect(data.tasks, hasLength(data.counts['tasks']!));
      expect(data.subtasks, hasLength(data.counts['subtasks']!));
      expect(data.recurringTasks, hasLength(data.counts['recurringTasks']!));
      expect(data.scheduleEntries, hasLength(data.counts['taskSchedule']!));
      expect(data.habits, hasLength(data.counts['habits']!));
      expect(
          data.habitCompletions, hasLength(data.counts['habitCompletions']!));
      expect(data.habitSkipLogs, hasLength(data.counts['habitSkipLogs']!));
      expect(data.financeAccounts, hasLength(data.counts['financeAccounts']!));
      expect(
          data.financeCategories, hasLength(data.counts['financeCategories']!));
      expect(data.financeTransactions,
          hasLength(data.counts['financeTransactions']!));
      expect(
          data.financeTransfers, hasLength(data.counts['financeTransfers']!));
    });

    test('no fixture row has unknown keys, issues or a missing id', () async {
      final data = await rich();
      expect(data.unknownKeys, isEmpty);
      expect(data.nonObjectRows, isEmpty);
      final all = <LegacyRecord>[
        ...data.areas,
        ...data.projects,
        ...data.tasks,
        ...data.subtasks,
        ...data.recurringTasks,
        ...data.scheduleEntries,
        ...data.habits,
        ...data.habitCompletions,
        ...data.habitSkipLogs,
        ...data.financeAccounts,
        ...data.financeCategories,
        ...data.financeTransactions,
        ...data.financeTransfers,
      ];
      for (final r in all) {
        expect(r.id, isNotEmpty);
        expect(r.issues, isEmpty, reason: '${r.id}: ${r.issues}');
      }
    });
  });

  group('field reading', () {
    test('a task reads every declared field', () async {
      final data = await rich();
      final t = data.tasks.first;
      expect(t.name, 'Fixture task one');
      expect(t.description, 'Long description');
      expect(t.notes, 'Short note');
      expect(t.status, 'not_started');
      expect(t.priority, 'very_high');
      expect(t.dueDate, '2026-11-10');
      expect(t.tags, ['Work', 'urgent']);
      expect(t.taskNumber, 1);
      expect(t.linkedProjectId, '00000000-0000-4000-8000-000000000011');
      expect(t.scheduledFor, '2026-11-03T09:30:00.000Z');
      expect(t.reminderAt, '2026-11-03T09:00:00.000Z');
      expect(t.isPinned, isTrue);
      expect(t.timeEstimate, 45);
      expect(t.blockedBy, hasLength(1));
      expect(t.sectionId, isNotNull);
      expect(t.createdAt, isNotNull);
      expect(t.updatedAt, isNotNull);
    });

    test('quirks survive: blank dueDate, legacy id, empty and odd tags',
        () async {
      final data = await rich();
      final legacy = data.tasks.firstWhere((t) => t.id == 'task-old-1');
      expect(legacy.dueDate, '');
      final tags =
          data.tasks.firstWhere((t) => t.name == 'Fixture tag collisions');
      expect(tags.tags, ['work', ' Work ', 'URGENT', '']);
      expect(data.tasks.where((t) => t.taskNumber == null), isNotEmpty);
    });

    test('absent optional fields are null, absent lists are empty', () async {
      final data = await rich();
      final t = data.tasks[1];
      expect(t.reminderAt, isNull);
      expect(t.blockedBy, isEmpty);
      expect(t.isPinned, isNull);
    });

    test('money keeps its exact JS double', () async {
      final data = await rich();
      final float = data.financeTransactions.firstWhere(
          (t) => t.amount != null && t.amount! < 1 && t.amount! > 0.2);
      expect(float.amount, 0.30000000000000004);
      expect(data.financeAccounts.last.baseBalance, 0.1);
      expect(data.financeTransactions.first.amount, 19.99);
      expect(data.financeTransfers.first.charges, 2.5);
    });

    test('habit targetDays and stored streaks', () async {
      final data = await rich();
      final mwf = data.habits.firstWhere((h) => h.name == 'Fixture MWF');
      expect(mwf.targetDays, [1, 3, 5]);
      expect(mwf.frequency, 'weekly');
      final weeklyNoDays =
          data.habits.firstWhere((h) => h.name == 'Fixture weekly no days');
      expect(weeklyNoDays.targetDays, isEmpty);
      expect(weeklyNoDays.isArchived, isTrue);
      expect(weeklyNoDays.streak, 12);
    });

    test('recurring template and schedule entries', () async {
      final data = await rich();
      expect(data.recurringTasks.map((r) => r.frequency),
          ['weekly', 'last_day_of_month', 'custom']);
      expect(data.recurringTasks.last.isActive, isFalse);
      expect(data.recurringTasks.last.interval, 3);
      expect(data.scheduleEntries[1].overrideDate, '2026-10-19');
      expect(data.scheduleEntries[0].overridePriority, isNull);
    });

    test('a transfer without updatedAt, a transaction with a receipt',
        () async {
      final data = await rich();
      expect(data.financeTransfers.last.fromAccountId,
          data.financeTransfers.last.toAccountId);
      expect(
        data.financeTransactions.where((t) => t.receiptImage != null),
        hasLength(1),
      );
    });
  });

  group('tolerance', () {
    test('wrong-typed fields become null and are recorded', () {
      final t = LegacyTask.fromJson({
        'id': 'x',
        'name': 12,
        'tags': 'not-a-list',
        'taskNumber': 'seven',
        'isPinned': 'yes',
        'blockedBy': ['a', 3],
      });
      expect(t.name, isNull);
      expect(t.tags, isEmpty);
      expect(t.taskNumber, isNull);
      expect(t.isPinned, isNull);
      expect(t.blockedBy, ['a']);
      expect(t.issues, hasLength(5));
      expect(t.issues.first, 'name: expected string, got number');
    });

    test('an integral double is accepted as an integer', () {
      final t = LegacyTask.fromJson({'id': 'x', 'taskNumber': 4.0});
      expect(t.taskNumber, 4);
      expect(t.issues, isEmpty);
      final bad = LegacyTask.fromJson({'id': 'x', 'taskNumber': 4.5});
      expect(bad.taskNumber, isNull);
      expect(bad.issues, isNotEmpty);
    });

    test('a missing or non-string id is the empty string', () {
      expect(LegacyArea.fromJson({}).id, '');
      final a = LegacyArea.fromJson({'id': 5});
      expect(a.id, '');
      expect(a.issues.single, 'id: expected string, got number');
    });

    test('unknown keys are listed, never lost', () {
      final a = LegacyArea.fromJson({
        'id': 'x',
        'name': 'n',
        'futureField': 1,
        'another': null,
      });
      expect(a.unknownKeys, {'futureField', 'another'});
      expect(a.raw['futureField'], 1);
    });

    test('the dataset aggregates unknown keys and skips non-object rows', () {
      final source = LegacySource.fromBytes(
        _bytes({
          'version': 2,
          'tasks': [
            {'id': 'a', 'name': 'x', 'surprise': true},
            'not an object',
            7,
          ],
          'areas': [
            {'id': 'b', 'other': 1},
          ],
        }),
      );
      final data = LegacyDataset.parse(source);
      expect(data.tasks, hasLength(1));
      expect(data.counts['tasks'], 3);
      expect(data.nonObjectRows, {'tasks': 2});
      expect(data.unknownKeys, {
        'tasks': {'surprise'},
        'areas': {'other'},
      });
    });
  });
}

Uint8List _bytes(Map<String, Object?> json) =>
    Uint8List.fromList(utf8.encode(jsonEncode(json)));
