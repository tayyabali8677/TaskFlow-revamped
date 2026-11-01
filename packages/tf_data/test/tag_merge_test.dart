/// Tests for tag rename, merge and usage counts.
library;

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';
import 'support/org_helpers.dart';

void main() {
  late Fixture f;
  late TagRepository tags;
  late TaskTagRepository links;

  setUp(() async {
    f = Fixture(openTestDatabase());
    await f.installDevice();
    tags = TagRepository(f.db, f.sync, tombstonesFor(f));
    links = TaskTagRepository(f.db, f.sync, tombstonesFor(f));
  });
  tearDown(() => f.db.close());

  group('rename', () {
    test('collides case-insensitively and ignoring whitespace', () async {
      await tags.create(name: 'Urgent');
      final other = await tags.create(name: 'later');
      for (final name in ['urgent', '  URGENT  ', 'Urgent']) {
        await expectLater(
          tags.rename(other.id, name),
          throwsA(isA<TagNameTaken>()),
          reason: name,
        );
      }
      expect((await tags.find(other.id))!.name, 'later');
    });

    test('Urdu, Arabic and Persian variants of one name clash', () async {
      await tags.create(name: 'کتاب\u200C خانه'); // Persian kaf, ZWNJ
      final other = await tags.create(name: 'other');
      for (final name in [
        'كتاب خانه', // Arabic kaf, plain space
        'کتاب\u00A0خانه', // NBSP
        'کتــاب خانه', // tatweel
        '  کتاب   خانه ', // extra spaces
      ]) {
        await expectLater(
            tags.rename(other.id, name), throwsA(isA<TagNameTaken>()),
            reason: name);
      }
      await tags.create(name: 'پاکستان'); // yeh forms
      for (final name in ['پاكستان', 'پاکستان\u064B']) {
        await expectLater(
            tags.rename(other.id, name), throwsA(isA<TagNameTaken>()),
            reason: name);
      }
      await tags.create(name: 'علي');
      await expectLater(
          tags.rename(other.id, 'علی'), throwsA(isA<TagNameTaken>()));
      await expectLater(
          tags.rename(other.id, 'علىَ'), throwsA(isA<TagNameTaken>()));
      await tags.create(name: 'مدرسہ');
      await expectLater(
          tags.rename(other.id, 'مدرسه'), throwsA(isA<TagNameTaken>()));
      await tags.create(name: 'q١٢٣');
      await expectLater(
          tags.rename(other.id, 'Q۱۲۳'), throwsA(isA<TagNameTaken>()));
      await expectLater(
          tags.rename(other.id, 'q123'), throwsA(isA<TagNameTaken>()));
    });

    test('different words and distinct letters do not clash', () async {
      await tags.create(name: 'کتاب');
      await tags.create(name: 'کتب');
      await tags.create(name: 'ڈاک'); // ڈ is not د
      await tags.create(name: 'داک');
      await tags.create(name: 'ٹ');
      await tags.create(name: 'ت');
      await tags.create(name: 'عالم');
      await tags.create(name: 'اعلم');
      await tags.create(name: 'work 1');
      await tags.create(name: 'work 2');
      await tags.create(name: 'ab c');
      await tags.create(name: 'abc'); // a space is significant
      expect(await tags.list(), hasLength(12));
    });

    test('a name of only invisible characters is blank', () async {
      expect(() => tags.create(name: '\u200C\u200D'), throwsArgumentError);
    });

    test('create also rejects a case-different duplicate', () async {
      await tags.create(name: 'Urgent');
      expect(() => tags.create(name: ' urgent'), throwsA(isA<TagNameTaken>()));
    });

    test('TagNameTaken is a StateError naming the clashing tag', () async {
      final a = await tags.create(name: 'Urgent');
      final b = await tags.create(name: 'x');
      try {
        await tags.rename(b.id, 'urgent');
        fail('expected throw');
      } on StateError catch (e) {
        expect((e as TagNameTaken).existingTagId, a.id);
      }
    });

    test('a tag may change only the case of its own name; result is trimmed',
        () async {
      final t = await tags.create(name: 'urgent');
      expect((await tags.rename(t.id, '  Urgent ')).name, 'Urgent');
    });

    test('a tombstoned tag does not block the name', () async {
      final gone = await tags.create(name: 'Urgent');
      await tags.delete(gone.id);
      final t = await tags.create(name: 'x');
      expect((await tags.rename(t.id, 'urgent')).name, 'urgent');
    });

    test('blank name is an ArgumentError', () async {
      final t = await tags.create(name: 'x');
      expect(() => tags.rename(t.id, '  '), throwsArgumentError);
    });
  });

  group('merge', () {
    late String source;
    late String target;
    late String onlySource;
    late String onlyTarget;
    late String both;

    Future<int> liveMemberships(String taskId, String tagId) async {
      final r = await f.db.customSelect(
        'SELECT COUNT(*) AS n FROM task_tags WHERE task_id = ? AND tag_id = ? '
        'AND deleted_at IS NULL',
        variables: [Variable(taskId), Variable(tagId)],
      ).getSingle();
      return r.read<int>('n');
    }

    setUp(() async {
      source = (await tags.create(name: 'src')).id;
      target = (await tags.create(name: 'dst')).id;
      onlySource = await insertTask(f);
      onlyTarget = await insertTask(f);
      both = await insertTask(f);
      await links.add(taskId: onlySource, tagId: source);
      await links.add(taskId: both, tagId: source);
      await links.add(taskId: both, tagId: target);
      await links.add(taskId: onlyTarget, tagId: target);
    });

    test('moves memberships with no duplicates and tombstones the source',
        () async {
      final result = await tags.merge(source, target);

      expect(result.membershipsAdded, 1);
      expect(result.membershipsAlreadyPresent, 1);
      expect(result.membershipsTombstoned, 2);
      for (final t in [onlySource, onlyTarget, both]) {
        expect(await liveMemberships(t, target), 1, reason: t);
        expect(await liveMemberships(t, source), 0, reason: t);
      }
      expect(await tags.find(source), isNull);
      expect(await f.exists('tags', source), isTrue);
      expect(await tags.find(target), isNotNull);
      expect(await links.taskIdsForTag(target), hasLength(3));
    });

    test('the preview equals the result and writes nothing', () async {
      final preview = await tags.mergePreview(source, target);
      expect(await tags.find(source), isNotNull);
      final result = await tags.merge(source, target);
      expect(preview.membershipsAdded, result.membershipsAdded);
      expect(
        preview.membershipsAlreadyPresent,
        result.membershipsAlreadyPresent,
      );
      expect(preview.membershipsTombstoned, result.membershipsTombstoned);
    });

    test('is atomic: an injected failure leaves everything unchanged',
        () async {
      // Fails on the very last step, after the memberships were added.
      await f.db.customStatement(
        'CREATE TRIGGER boom BEFORE UPDATE OF deleted_at ON tags '
        "BEGIN SELECT RAISE(ABORT, 'injected'); END",
      );
      Future<List<String>> snapshot() async =>
          (await f.db.customSelect('SELECT * FROM task_tags ORDER BY id').get())
              .map((r) => r.data.toString())
              .toList();
      final before = await snapshot();

      await expectLater(tags.merge(source, target), throwsA(anything));

      expect(await snapshot(), before);
      expect(await tags.find(source), isNotNull);
    });

    test('rejects merging a tag into itself or a missing tag', () async {
      await expectLater(tags.merge(source, source), throwsArgumentError);
      await expectLater(tags.merge(source, 'missing'), throwsArgumentError);
      await expectLater(tags.merge('missing', target), throwsArgumentError);
    });

    test('ignores memberships of tombstoned tasks', () async {
      final doomed = await insertTask(f);
      await links.add(taskId: doomed, tagId: source);
      await deleteTask(f, doomed);
      final result = await tags.merge(source, target);
      expect(result.membershipsAdded, 1);
      expect(await liveMemberships(doomed, target), 0);
    });

    test('merge then usageCounts reflect the union', () async {
      await tags.merge(source, target);
      final usage = await tags.usageCounts();
      expect(usage[target]!.tasks, 3);
      expect(usage.containsKey(source), isFalse);
    });
  });

  group('usageCounts', () {
    test('counts live tasks only: not templates, tombstoned, or unused tags',
        () async {
      final used = (await tags.create(name: 'used')).id;
      final unused = (await tags.create(name: 'unused')).id;
      final a = await insertTask(f);
      final tpl = await insertTask(f, template: true);
      final dead = await insertTask(f);
      for (final t in [a, tpl, dead]) {
        await links.add(taskId: t, tagId: used);
      }
      await deleteTask(f, dead);

      final usage = await tags.usageCounts();
      expect(usage[used]!.tasks, 1);
      expect(usage[unused]!.tasks, 0);
    });

    test('archived tasks are excluded, like project taskCounts', () async {
      final t = (await tags.create(name: 't')).id;
      await links.add(taskId: await insertTask(f), tagId: t);
      await links.add(taskId: await insertTask(f, archived: true), tagId: t);
      expect((await tags.usageCounts())[t]!.tasks, 1);
    });

    test('watchUsageCounts re-emits when a membership is soft deleted',
        () async {
      final t = (await tags.create(name: 't')).id;
      final task = await insertTask(f);
      await links.add(taskId: task, tagId: t);
      final emissions = <int>[];
      final sub =
          tags.watchUsageCounts().listen((m) => emissions.add(m[t]!.tasks));
      await pumpEventQueue();
      await links.remove(taskId: task, tagId: t);
      await pumpEventQueue();
      await sub.cancel();
      expect(emissions, [1, 0]);
    });

    test('deleteCounts equals what delete tombstones', () async {
      final t = (await tags.create(name: 't')).id;
      await links.add(taskId: await insertTask(f), tagId: t);
      await links.add(taskId: await insertTask(f), tagId: t);
      final preview = await tags.deleteCounts(t);
      final done = await tags.delete(t);
      expect(done.byTable, preview.byTable);
      expect(done.byTable['task_tags'], 2);
    });
  });
}
