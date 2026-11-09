/// Categories over `tasks.category` (P7-T36): usage counts, rename, merge,
/// clear, and the guarded undo of each. Statuses and priorities keep their
/// enums (P7-D2), so nothing here touches them.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TaskRepository tasks;
  late CategoryRepository categories;

  setUp(() async {
    db = openTestDatabase();
    fixture = Fixture(db);
    await fixture.installDevice();
    tasks =
        TaskRepository(db, fixture.sync, TombstoneService(db, fixture.sync));
    categories = CategoryRepository(db, tasks);
  });
  tearDown(() => db.close());

  Future<TaskRow> task(String title, {String? category}) =>
      tasks.create(title: title, category: category);

  group('usage', () {
    test('nothing in use is an empty list', () async {
      await task('Plain');
      expect(await categories.usage(), isEmpty);
    });

    test('counts live tasks per category, A to Z ignoring case', () async {
      await task('1', category: 'work');
      await task('2', category: 'Work');
      await task('3', category: 'Work');
      await task('4', category: 'Home');
      await task('5', category: 'alpha');
      final usage = await categories.usage();
      expect(usage.map((u) => u.name), ['alpha', 'Home', 'Work', 'work']);
      expect(usage.map((u) => u.total), [1, 1, 2, 1]);
    });

    test('open counts leave out completed and cancelled work', () async {
      final done = await task('done', category: 'Work');
      await tasks.setStatus(done.id, TaskStatus.completed);
      final gone = await task('cancelled', category: 'Work');
      await tasks.setStatus(gone.id, TaskStatus.cancelled);
      await task('open', category: 'Work');
      final w = (await categories.usage()).single;
      expect(w.total, 3);
      expect(w.open, 1);
    });

    test('padding is ignored, a blank category is not a category', () async {
      await task('1', category: '  Work ');
      await task('2', category: 'Work');
      await task('3', category: '   ');
      final usage = await categories.usage();
      expect(usage.single.name, 'Work');
      expect(usage.single.total, 2);
    });

    test('deleted tasks and templates do not count', () async {
      final gone = await task('gone', category: 'Old');
      await tasks.bulkDelete({gone.id});
      await task('kept', category: 'Kept');
      expect((await categories.usage()).map((u) => u.name), ['Kept']);
    });
  });

  group('rename and merge', () {
    test('renaming changes every task that carries it and only those',
        () async {
      final a = await task('a', category: 'Wrk');
      final b = await task('b', category: 'Wrk');
      final c = await task('c', category: 'Home');
      final result = await categories.rename('Wrk', 'Work');
      expect(result.isComplete, isTrue);
      expect(result.updated.toSet(), {a.id, b.id});
      expect((await tasks.find(a.id))!.category, 'Work');
      expect((await tasks.find(b.id))!.category, 'Work');
      expect((await tasks.find(c.id))!.category, 'Home');
    });

    test('renaming onto an existing category merges the two', () async {
      await task('a', category: 'work');
      await task('b', category: 'Work');
      await categories.rename('work', 'Work');
      final usage = await categories.usage();
      expect(usage.single.name, 'Work');
      expect(usage.single.total, 2);
    });

    test('a name that differs only by case joins the existing category',
        () async {
      await task('a', category: 'work');
      await task('b', category: 'Work');
      await categories.rename('work', 'WORK');
      final usage = await categories.usage();
      expect(usage.single.name, 'Work', reason: 'the existing spelling wins');
      expect(usage.single.total, 2);
    });

    test('a case-only rename works', () async {
      final a = await task('a', category: 'work');
      await categories.rename('work', 'Work');
      expect((await tasks.find(a.id))!.category, 'Work');
    });

    test('the new name is trimmed, and blank or too long is refused', () async {
      final a = await task('a', category: 'Old');
      await categories.rename('Old', '  New  ');
      expect((await tasks.find(a.id))!.category, 'New');
      expect(() => categories.rename('New', '   '), throwsArgumentError);
      expect(
        () => categories.rename(
            'New', 'x' * (CategoryRepository.maxNameLength + 1)),
        throwsArgumentError,
      );
      expect((await tasks.find(a.id))!.category, 'New',
          reason: 'a refused rename changed nothing');
      await categories.rename('New', 'y' * CategoryRepository.maxNameLength);
    });

    test('a category nobody has changes nothing', () async {
      await task('a', category: 'Work');
      final result = await categories.rename('Nope', 'Other');
      expect(result.updated, isEmpty);
      expect((await categories.usage()).single.name, 'Work');
    });

    test('each rewritten task is stamped, so it syncs', () async {
      final a = await task('a', category: 'Old');
      final before = (await tasks.find(a.id))!.hlc;
      await categories.rename('Old', 'New');
      expect((await tasks.find(a.id))!.hlc, isNot(before));
    });

    test('a failing write rolls everything back', () async {
      final a = await task('a', category: 'Old');
      final b = await task('b', category: 'Old');
      final first = [a.id, b.id]..sort();
      await db.customStatement(
        "CREATE TRIGGER boom BEFORE UPDATE ON tasks WHEN NEW.id = '${first.last}' "
        "BEGIN SELECT RAISE(ABORT, 'injected'); END",
      );
      final result = await categories.rename('Old', 'New');
      expect(result.isComplete, isFalse);
      expect((await tasks.find(a.id))!.category, 'Old');
      expect((await tasks.find(b.id))!.category, 'Old');
    });
  });

  group('clear', () {
    test('takes the category off its tasks and keeps the tasks', () async {
      final a = await task('a', category: 'Work');
      final b = await task('b', category: 'Home');
      await categories.clear('Work');
      expect((await tasks.find(a.id))!.category, isNull);
      expect((await tasks.find(a.id))!.title, 'a');
      expect((await tasks.find(b.id))!.category, 'Home');
      expect((await categories.usage()).map((u) => u.name), ['Home']);
    });
  });

  group('undo', () {
    test('puts every task back, including padding it had', () async {
      final a = await task('a', category: ' Wrk');
      final b = await task('b', category: 'Wrk');
      final done = await categories.rename('Wrk', 'Work');
      final back = await categories.undo(done);
      expect(back.updated.toSet(), {a.id, b.id});
      expect(back.skipped, isEmpty);
      expect((await tasks.find(a.id))!.category, ' Wrk');
      expect((await tasks.find(b.id))!.category, 'Wrk');
    });

    test('undoing a clear brings the category back', () async {
      final a = await task('a', category: 'Work');
      final done = await categories.clear('Work');
      await categories.undo(done);
      expect((await tasks.find(a.id))!.category, 'Work');
    });

    test('a task edited since is left alone and listed as skipped', () async {
      final a = await task('a', category: 'Old');
      final b = await task('b', category: 'Old');
      final done = await categories.rename('Old', 'New');
      await tasks.update(a.id, title: const Value('edited elsewhere'));
      final back = await categories.undo(done);
      expect(back.skipped, [a.id]);
      expect(back.updated, [b.id]);
      expect((await tasks.find(a.id))!.category, 'New');
      expect((await tasks.find(a.id))!.title, 'edited elsewhere');
      expect((await tasks.find(b.id))!.category, 'Old');
    });

    test('a task deleted since is skipped, not revived', () async {
      final a = await task('a', category: 'Old');
      final done = await categories.rename('Old', 'New');
      await tasks.bulkDelete({a.id});
      final back = await categories.undo(done);
      expect(back.skipped, [a.id]);
      expect(await tasks.find(a.id), isNull);
    });
  });
}
