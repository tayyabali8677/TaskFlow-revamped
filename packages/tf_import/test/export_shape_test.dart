library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:tf_import/tf_import.dart';

import 'support/fixtures.dart';

Future<Map<String, Object?>> shapeOf(String fixture) async {
  // Re-encoded rather than read raw, so the byte length and hash in the golden
  // do not depend on a checkout's line-ending settings.
  final bytes = plainPretty(await fixtureJson(fixture));
  return probeExport(LegacySource.fromBytes(bytes));
}

Map<String, Object?> m(Object? v) => v! as Map<String, Object?>;

void main() {
  group('golden', () {
    test('rich fixture shape matches test/golden/export_shape_rich.json',
        () async {
      final shape = await shapeOf('rich');
      final text = encodeExportShape(shape);
      final dir = await fixtureDir();
      final golden =
          File('${dir.parent.parent.path}/golden/export_shape_rich.json');
      if (Platform.environment['UPDATE_GOLDENS'] == '1') {
        golden.parent.createSync(recursive: true);
        golden.writeAsStringSync(text);
      }
      expect(golden.existsSync(), isTrue,
          reason: 'run once with UPDATE_GOLDENS=1');
      expect(text, golden.readAsStringSync());
    });

    test('the probe is deterministic', () async {
      expect(
        encodeExportShape(await shapeOf('rich')),
        encodeExportShape(await shapeOf('rich')),
      );
    });
  });

  group('contents of the rich shape', () {
    late Map<String, Object?> shape;
    setUpAll(() async => shape = await shapeOf('rich'));

    test('file facts and counts', () {
      expect(shape['version'], 2);
      expect(shape['exportedAt'], '2026-10-31T10:00:00.000Z');
      final cols = m(shape['collections']);
      expect(cols.keys, hasLength(49));
      expect(m(cols['tasks'])['count'], 9);
      expect(m(cols['attachments'])['count'], 1);
    });

    test('id shapes: uuid, other, duplicates', () {
      final tasks = m(m(shape['collections'])['tasks']);
      final ids = m(tasks['ids']);
      expect(ids['uuid'], 8);
      expect(ids['other'], 1);
      expect(ids['duplicateRows'], 0);
    });

    test('orphans', () {
      final o = m(shape['orphans']);
      expect(o['subtasks.taskId -> tasks'], 1);
      expect(o['tasks.linkedProjectId -> projects'], 1);
      expect(o['habitCompletions.habitId -> habits'], 1);
      expect(o['financeTransactions.accountId -> financeAccounts'], 1);
      expect(
        o['financeTransactions.categoryId -> financeCategories (non-empty)'],
        1,
      );
      expect(o['financeTransfers from == to'], 1);
      expect(o['taskSchedule.recurringId -> recurringTasks'], 0);
    });

    test('duplicates', () {
      final d = m(shape['duplicates']);
      expect(d['habitCompletions (habitId, date)'], 1);
      expect(d['taskSchedule (recurringId, occurrenceDate)'], 1);
    });

    test('money precision classes', () {
      final money = m(shape['money']);
      final tx = m(m(money['financeTransactions.amount'])['precision']);
      expect(tx['2dp'], 2); // 19.99 and 3.25? 3.25 is 2dp; 12.5 is 1dp
      expect(tx['floatArtefact'], 1);
      expect(tx['subMinor'], 1);
      expect(m(money['financeTransactions.amount'])['negative'], 1);
      final base = m(m(money['financeAccounts.baseBalance'])['precision']);
      expect(base['integer'], 2);
      expect(base['1dp'], 1);
    });

    test('tags are counted, never named', () {
      final t = m(shape['tags']);
      expect(t['emptyStringTags'], 1);
      expect(t['tagsWithSurroundingWhitespace'], 1);
      expect(t['normalisedGroupsWithMultipleSpellings'], 2);
    });

    test('recurring, habits, tasks, attachments, receipts', () {
      expect(m(shape['recurring'])['inactive'], 1);
      expect(m(shape['habits'])['weeklyWithEmptyTargetDays'], 1);
      expect(m(shape['habits'])['withStoredStreakAboveZero'], 3);
      expect(m(shape['tasks'])['completed'], 1);
      expect(m(shape['tasks'])['blankDueDate'], 1);
      final att = m(shape['attachments']);
      expect(m(att['blobShapes'])['emptyObject'], 1);
      expect(att['recoverableBytes'], 0);
      expect(m(shape['receipts'])['transactionsWithReceipt'], 1);
    });

    test('datetime formats distinguish Z, offset and absent', () {
      final dates = m(m(m(shape['collections'])['habitCompletions'])['dates']);
      final formats = m(m(dates['completedAt'])['formats']);
      expect(formats['datetimeZ'], 5);
      expect(formats['datetimeOffset'], 1);
      final due = m(m(m(m(shape['collections'])['tasks'])['dates'])['dueDate']);
      expect(m(due['formats'])['empty'], 1);
      expect(due['minDay'], '2026-11-10');
    });

    test('enum tallies name only the old app values', () {
      final enums = m(m(m(shape['collections'])['tasks'])['enums']);
      final status = m(enums['status']);
      expect(status['completed'], 1);
      expect(status['<other>'], 1); // the corrupted "someday" is not named
      expect(jsonEncode(shape), isNot(contains('someday')));
    });
  });

  group('no content leaks', () {
    test('no free-text value of the rich fixture appears in the output',
        () async {
      final json = await fixtureJson('rich');
      final text = encodeExportShape(await shapeOf('rich')) +
          summarizeExportShape(await shapeOf('rich'));

      const textKeys = {
        'name',
        'description',
        'notes',
        'title',
        'reason',
        'tags',
        'content',
        'personName',
        'message',
        'note',
        'url',
        'goal',
        'taskName',
        'entityName',
        'ruleName',
        'value',
        'filters',
        'triggerValue',
        'actionValue',
        'receiptImage',
        'color',
        'icon',
        'cardKey',
        'q',
        'body',
        'metadata',
        'emoji',
        'quarter',
        'soundUsed',
      };
      final secrets = <String>{};
      void walk(Object? v, String? key) {
        if (v is Map<String, Object?>) {
          v.forEach((k, child) {
            if (k != 'settings') walk(child, k);
          });
        } else if (v is List<Object?>) {
          for (final e in v) {
            walk(e, key);
          }
        } else if (v is String && textKeys.contains(key) && v.length >= 5) {
          secrets.add(v.trim());
        }
      }

      walk(json, null);
      expect(secrets, isNotEmpty);
      // Sanity: the scan would catch a leak.
      expect(secrets, contains('Fixture task one'));
      // A single-word value leaks only as a whole token (a tag "receipt" is
      // not leaked by a field called "receipts"); a phrase leaks as a
      // substring.
      final tokens = RegExp(r'[A-Za-z0-9_.#-]+')
          .allMatches(text)
          .map((m) => m.group(0)!)
          .toSet();
      for (final s in secrets) {
        if (s.contains(' ')) {
          expect(text, isNot(contains(s)), reason: 'leaked "$s"');
        } else {
          expect(tokens, isNot(contains(s)), reason: 'leaked "$s"');
        }
      }
      // Ids are content too.
      expect(text, isNot(contains('00000000-0000-4000')));
      expect(text, isNot(contains('task-old-1')));
    });
  });

  group('robustness', () {
    test('the minimal fixture and an all-garbage collection do not throw',
        () async {
      expect(
          probeExport(LegacySource.fromBytes(
              plainPretty(await fixtureJson('minimal')))),
          isNotEmpty);

      final json = await fixtureJson('minimal')
        ..['habits'] = [
          1,
          'x',
          null,
          {'id': 5, 'streak': 'many', 'targetDays': 'no'}
        ]
        ..['financeTransactions'] = [
          {'amount': 'a lot', 'tags': 3},
          <String, Object?>{}
        ]
        ..['tasks'] = [
          {
            'tags': [1, 2],
            'blockedBy': 'x'
          }
        ];
      final shape = probeExport(LegacySource.fromBytes(
          Uint8List.fromList(utf8.encode(jsonEncode(json)))));
      final habits = m(m(shape['collections'])['habits']);
      expect(habits['nonObjectRows'], 3);
      expect(m(habits['ids'])['notString'], 1);
    });
  });

  group('command line', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('shape_test'));
    tearDown(() => tmp.deleteSync(recursive: true));

    Future<ProcessResult> run(List<String> args) async {
      final pkg = (await fixtureDir()).parent.parent.parent;
      return Process.run(
        Platform.resolvedExecutable,
        ['run', 'tf_import:inspect_export', ...args],
        workingDirectory: pkg.path,
      );
    }

    test('writes the shape file and prints a summary without content',
        () async {
      final input = File('${tmp.path}/in.taskflow.gz')
        ..writeAsBytesSync(gzipCompact(await fixtureJson('rich')));
      final out = '${tmp.path}/shape.json';
      final result = await run([input.path, '--out', out]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final printed = result.stdout as String;
      expect(printed, contains('Orphans:'));
      expect(printed, isNot(contains('Fixture')));
      final written = jsonDecode(File(out).readAsStringSync());
      expect(written, isA<Map<String, Object?>>());
      expect(File(out).readAsStringSync(), isNot(contains('Fixture')));
    });

    test('exit codes for a missing, bad and unsupported file', () async {
      expect((await run(['${tmp.path}/nope'])).exitCode, 66);

      final bad = File('${tmp.path}/bad')..writeAsStringSync('not json');
      final r = await run([bad.path]);
      expect(r.exitCode, 2);
      expect(r.stderr, contains('notJson'));

      final v1 = File('${tmp.path}/v1')
        ..writeAsStringSync(jsonEncode({'version': 1, 'tasks': <Object?>[]}));
      expect((await run([v1.path])).exitCode, 2);

      expect((await run([])).exitCode, 64);
    });

    test('the repository-root launcher works from another directory', () async {
      final root = (await fixtureDir()).parent.parent.parent.parent.parent;
      final input = File('${tmp.path}/in.taskflow')
        ..writeAsBytesSync(plainPretty(await fixtureJson('rich')));
      final result = await Process.run(
        Platform.resolvedExecutable,
        ['${root.path}/tool/inspect_export.dart', 'in.taskflow'],
        workingDirectory: tmp.path,
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(File('${tmp.path}/export-shape.json').existsSync(), isTrue,
          reason: 'default output lands in the caller directory');
      expect(input.existsSync(), isTrue);
    });
  });
}
