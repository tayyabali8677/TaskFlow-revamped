/// P5-T08: the reading list on real SQLite.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  group('UrlCheck', () {
    const cases = <String?, UrlValidity>{
      null: UrlValidity.none,
      '': UrlValidity.none,
      '   ': UrlValidity.none,
      'https://example.com/a?b=1#c': UrlValidity.valid,
      'http://example.com': UrlValidity.valid,
      '  https://example.com  ': UrlValidity.valid,
      'HTTPS://Example.COM': UrlValidity.valid,
      'http://localhost:3000/x': UrlValidity.valid,
      'http://192.168.1.2/x': UrlValidity.valid,
      'mailto:a@b.co': UrlValidity.valid,
      'mailto:nobody': UrlValidity.invalid,
      'example.com': UrlValidity.missingScheme,
      'www.example.com/page?x=1': UrlValidity.missingScheme,
      'localhost:3000': UrlValidity.missingScheme,
      'javascript:alert(1)': UrlValidity.unsupportedScheme,
      'file:///etc/passwd': UrlValidity.unsupportedScheme,
      'ftp://example.com': UrlValidity.unsupportedScheme,
      'not a url at all': UrlValidity.invalid,
      'https://': UrlValidity.invalid,
      'https://exa mple.com': UrlValidity.invalid,
      'just-a-word': UrlValidity.invalid,
      'http:///nohost': UrlValidity.invalid,
    };
    for (final e in cases.entries) {
      test('${e.key == null ? 'null' : '"${e.key}"'} is ${e.value.name}', () {
        expect(UrlCheck.of(e.key), e.value);
      });
    }

    test('withScheme adds https only to an address that lacks one', () {
      expect(UrlCheck.withScheme('example.com/x'), 'https://example.com/x');
      expect(UrlCheck.withScheme('http://example.com'), 'http://example.com');
      expect(UrlCheck.withScheme('nonsense words'), 'nonsense words');
      expect(UrlCheck.withScheme(null), isNull);
    });
  });

  group('ReadingRepository', () {
    late TaskFlowDatabase db;
    late Fixture f;
    late TombstoneService tombstones;
    late TaskRepository tasks;
    late TagRepository tags;
    late ReadingRepository reading;

    setUp(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = openTestDatabase();
      f = Fixture(db);
      await f.installDevice();
      tombstones = TombstoneService(db, f.sync);
      tasks = TaskRepository(db, f.sync, tombstones);
      tags = TagRepository(db, f.sync, tombstones);
      reading = ReadingRepository(db, f.sync, tombstones, tasks);
    });
    tearDown(() => db.close());

    Future<int> n(String sql) async =>
        (await db.customSelect(sql).getSingle()).read<int>('n');
    Future<String> hlcOf(String id) async =>
        (await db.customSelect('SELECT hlc FROM reading_items WHERE id = ?',
                variables: [Variable<String>(id)]).getSingle())
            .read<String>('hlc');

    test(
        'create stores what was typed, even a broken URL, and refuses a '
        'blank title or a negative estimate', () async {
      final item = await reading.create(
        title: ' Deep Work ',
        url: 'not a url at all',
        priority: Priority.high,
        estMinutes: 45,
      );
      expect(item.title, 'Deep Work');
      expect(item.url, 'not a url at all', reason: 'kept exactly');
      expect(UrlCheck.of(item.url), UrlValidity.invalid);
      expect(item.status, 'to_read');
      expect(item.addedAt, f.clock.millis);
      expect(item.priority, Priority.high);
      expect((await reading.create(title: 'b', url: '   ')).url, isNull);
      await expectLater(
          reading.create(title: '  '), throwsA(isA<ArgumentError>()));
      await expectLater(reading.create(title: 'x', estMinutes: -1),
          throwsA(isA<ArgumentError>()));
      await expectLater(reading.create(title: 'x', tagIds: {'nope'}),
          throwsA(isA<ArgumentError>()));
      expect(await n('SELECT COUNT(*) AS n FROM reading_items'), 2,
          reason: 'a refused create writes nothing');
    });

    test('update writes only a real difference', () async {
      final item = await reading.create(title: 'A', url: 'https://a.test');
      final h = await hlcOf(item.id);
      await reading.update(item.id,
          title: const Value('A'), url: const Value('https://a.test'));
      expect(await hlcOf(item.id), h);
      final u = await reading.update(item.id,
          estMinutes: const Value(30), notes: const Value('later'));
      expect(u.estMinutes, 30);
      expect(u.notes, 'later');
      expect(await hlcOf(item.id), isNot(h));
      await expectLater(reading.update('missing'), throwsStateError);
    });

    test(
        'status: the change time is recorded, a rating belongs to a read '
        'item and is cleared when it leaves read', () async {
      final item = await reading.create(title: 'A');
      expect(item.statusChangedAt, isNull);
      f.clock.advance(const Duration(hours: 1));
      final started = await reading.setStatus(item.id, ReadingStatus.reading);
      expect(started.statusChangedAt, f.clock.millis);

      await expectLater(
          reading.setStatus(item.id, ReadingStatus.reading, rating: 4),
          throwsArgumentError);
      await expectLater(
          reading.markRead(item.id, rating: 6), throwsArgumentError);

      f.clock.advance(const Duration(hours: 1));
      final done = await reading.markRead(item.id, rating: 5);
      expect(done.status, 'read');
      expect(done.rating, 5);
      expect(done.statusChangedAt, f.clock.millis, reason: 'the finish date');

      // The same status again writes nothing; a new rating on read does.
      final h = await hlcOf(item.id);
      await reading.markRead(item.id);
      expect(await hlcOf(item.id), h);
      expect((await reading.markRead(item.id, rating: 3)).rating, 3);
      expect((await reading.markRead(item.id, rating: 3)).statusChangedAt,
          done.statusChangedAt,
          reason: 'rating alone does not move the finish date');

      final back = await reading.setStatus(item.id, ReadingStatus.toRead);
      expect(back.rating, isNull);
      await expectLater(
          reading.setStatus('missing', ReadingStatus.read), throwsStateError);
    });

    test('the list filters by status, priority and tag and sorts', () async {
      final tag = await tags.create(name: 'ml');
      f.clock.advance(const Duration(minutes: 1));
      final a = await reading.create(
          title: 'banana', priority: Priority.low, estMinutes: 30);
      f.clock.advance(const Duration(minutes: 1));
      final b = await reading.create(
          title: 'Apple', priority: Priority.veryHigh, tagIds: {tag.id});
      f.clock.advance(const Duration(minutes: 1));
      final c = await reading.create(title: 'cherry', estMinutes: 10);
      await reading.markRead(c.id);

      Future<List<String>> ids(
              {ReadingStatus? status,
              Priority? priority,
              String? tagId,
              ReadingSort sort = ReadingSort.added,
              bool desc = true}) async =>
          [
            for (final x in await reading.list(
                status: status,
                priority: priority,
                tagId: tagId,
                sort: sort,
                descending: desc))
              x.id,
          ];
      expect(await ids(), [c.id, b.id, a.id]);
      expect(await ids(desc: false), [a.id, b.id, c.id]);
      expect(await ids(status: ReadingStatus.read), [c.id]);
      expect(await ids(priority: Priority.low), [a.id]);
      expect(await ids(tagId: tag.id), [b.id]);
      expect(
          await ids(sort: ReadingSort.title, desc: false), [b.id, a.id, c.id]);
      expect(
          await ids(sort: ReadingSort.priority, desc: true), [b.id, a.id, c.id],
          reason: 'most urgent first; no priority last');
      expect(await ids(sort: ReadingSort.estimate, desc: false),
          [c.id, a.id, b.id],
          reason: 'shortest first; no estimate last');
    });

    test('the queue counts every status and totals the open estimates',
        () async {
      await reading.create(title: 'a', estMinutes: 30);
      await reading.create(title: 'b', estMinutes: 15);
      await reading.create(title: 'c'); // open, no estimate
      final reading1 = await reading.create(title: 'd', estMinutes: 60);
      await reading.setStatus(reading1.id, ReadingStatus.reading);
      final done = await reading.create(title: 'e', estMinutes: 100);
      await reading.markRead(done.id);
      final dropped = await reading.create(title: 'f', estMinutes: 7);
      await reading.setStatus(dropped.id, ReadingStatus.abandoned);
      final gone = await reading.create(title: 'g', estMinutes: 500);
      await reading.delete(gone.id);

      final q = await reading.queue();
      expect(q.counts, {
        ReadingStatus.toRead: 3,
        ReadingStatus.reading: 1,
        ReadingStatus.read: 1,
        ReadingStatus.abandoned: 1,
      });
      expect(q.openItems, 4);
      expect(q.estimatedMinutes, 105,
          reason: 'read, abandoned and deleted '
              'items are not in the queue');
      expect(q.unestimated, 1);
      final empty =
          await ReadingRepository(openTestDatabase(), f.sync, tombstones, tasks)
              .queue();
      expect(empty.openItems, 0);
      expect(empty.estimatedMinutes, 0);
    });

    test(
        'convert to task writes the task and the link together, and again '
        'returns the same task', () async {
      final item = await reading.create(
        title: 'Read the paper',
        url: 'https://example.com/paper',
        notes: 'for Monday',
        priority: Priority.high,
        estMinutes: 40,
      );
      final r = await reading.convertToTask(item.id);
      expect(r.created, isTrue);
      expect(r.task.title, 'Read the paper');
      expect(r.task.priority, Priority.high);
      expect(r.task.estimateMinutes, 40);
      expect(r.task.notes, 'https://example.com/paper\n\nfor Monday');
      expect((await reading.find(item.id))!.convertedTaskId, r.task.id);

      final again = await reading.convertToTask(item.id);
      expect(again.created, isFalse);
      expect(again.task.id, r.task.id);
      expect(await n('SELECT COUNT(*) AS n FROM tasks'), 1);
    });

    test('a failure part-way writes neither the task nor the link', () async {
      final failing = ReadingRepository(db, f.sync, tombstones, tasks,
          beforeLink: () async => throw StateError('boom'));
      final item = await failing.create(title: 'T');
      final hlc = await hlcOf(item.id);
      await expectLater(failing.convertToTask(item.id), throwsStateError);
      expect(await n('SELECT COUNT(*) AS n FROM tasks'), 0);
      expect((await failing.find(item.id))!.convertedTaskId, isNull);
      expect(await hlcOf(item.id), hlc);
      // The working repository converts it afterwards.
      expect((await reading.convertToTask(item.id)).created, isTrue);
    });

    test('an item whose task was deleted can be converted again', () async {
      final item = await reading.create(title: 'T');
      final first = await reading.convertToTask(item.id);
      await tasks.delete(first.task.id);
      final second = await reading.convertToTask(item.id);
      expect(second.created, isTrue);
      expect(second.task.id, isNot(first.task.id));
      expect((await reading.find(item.id))!.convertedTaskId, second.task.id);
    });

    test(
        'tags: a diff, revived rows, and deleting a tag takes only the '
        'membership', () async {
      final a = await tags.create(name: 'a');
      final b = await tags.create(name: 'b');
      final item = await reading.create(title: 'T', tagIds: {a.id});
      expect(await reading.tagIdsOf(item.id), [a.id]);

      final mid = readingItemTagId(item.id, a.id);
      final h = (await db.customSelect(
              'SELECT hlc FROM reading_item_tags WHERE id = ?',
              variables: [Variable<String>(mid)]).getSingle())
          .read<String>('hlc');
      await reading.addTag(item.id, a.id);
      expect(
          (await db.customSelect(
                  'SELECT hlc FROM reading_item_tags WHERE id = ?',
                  variables: [Variable<String>(mid)]).getSingle())
              .read<String>('hlc'),
          h,
          reason: 'already tagged: no write');

      await reading.setTags(item.id, {b.id});
      expect(await reading.tagIdsOf(item.id), [b.id]);
      await reading.addTag(item.id, a.id);
      expect((await reading.tagIdsOf(item.id)).toSet(), {a.id, b.id});
      expect(await n('SELECT COUNT(*) AS n FROM reading_item_tags'), 2,
          reason: 'the removed membership was revived, not duplicated');
      await reading.removeTag(item.id, b.id);
      expect(await reading.tagIdsOf(item.id), [a.id]);

      await expectLater(
          reading.setTags(item.id, {'nope'}), throwsArgumentError);
      expect(await reading.tagIdsOf(item.id), [a.id]);
      await tags.delete(a.id);
      expect(await reading.tagIdsOf(item.id), isEmpty);
      expect(await reading.find(item.id), isNotNull);
    });

    test('delete tombstones the item and its tags; undo brings both back',
        () async {
      final tag = await tags.create(name: 'x');
      final item = await reading.create(title: 'T', tagIds: {tag.id});
      final r = await reading.delete(item.id);
      expect(r.byTable, {'reading_items': 1, 'reading_item_tags': 1});
      expect(await reading.find(item.id), isNull);
      expect(await reading.list(), isEmpty);
      expect((await reading.queue()).openItems, 0);
      await reading.restore(item.id, expectedHlc: r.deleteHlc!);
      expect(await reading.tagIdsOf(item.id), [tag.id]);
      expect((await reading.queue()).openItems, 1);
      expect(await n('SELECT COUNT(*) AS n FROM reading_items'), 1,
          reason: 'never a physical delete');
    });

    test('every write advances the clock', () async {
      final item = await reading.create(title: 'T');
      var last = await hlcOf(item.id);
      for (final step in <Future<Object?> Function()>[
        () => reading.update(item.id, title: const Value('U')),
        () => reading.setStatus(item.id, ReadingStatus.reading),
        () => reading.markRead(item.id, rating: 2),
        () => reading.convertToTask(item.id),
      ]) {
        await step();
        final h = await hlcOf(item.id);
        expect(h.compareTo(last), greaterThan(0));
        last = h;
      }
    });
  });
}
