/// The two task listings the weekly review reads (P4-T14): what was completed
/// in a window of instants, and what is still open with a date in a window of
/// days.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TaskRepository tasks;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    tasks =
        TaskRepository(db, fixture.sync, TombstoneService(db, fixture.sync));
  });

  tearDown(() => db.close());

  Future<void> completedAt(String id, int millis) => tasks.update(
        id,
        status: const Value(TaskStatus.completed),
        completedAt: Value(millis),
      );

  group('listCompletedBetween', () {
    test('keeps the half-open window, oldest first, live tasks only', () async {
      final a = await tasks.create(title: 'a');
      final b = await tasks.create(title: 'b');
      final c = await tasks.create(title: 'c');
      final gone = await tasks.create(title: 'gone');
      final open = await tasks.create(title: 'open');
      await completedAt(a.id, 2000);
      await completedAt(b.id, 1000);
      await completedAt(c.id, 3000); // at the end: excluded
      await completedAt(gone.id, 1500);
      await tasks.delete(gone.id);
      final rows =
          await tasks.listCompletedBetween(fromMillis: 1000, toMillis: 3000);
      expect(rows.map((t) => t.title), ['b', 'a']);
      expect(rows.any((t) => t.id == open.id), isFalse);
    });

    test('an empty window is empty', () async {
      expect(
        await tasks.listCompletedBetween(fromMillis: 5, toMillis: 5),
        isEmpty,
      );
    });
  });

  group('listOpenWithDateIn', () {
    final mon = LocalDate(2026, 11, 2);
    final sun = LocalDate(2026, 11, 8);

    test('matches a due or a scheduled date, open tasks only', () async {
      await tasks.create(title: 'due', dueDate: LocalDate(2026, 11, 4));
      await tasks.create(
          title: 'scheduled', scheduledDate: LocalDate(2026, 11, 6));
      await tasks.create(title: 'next week', dueDate: LocalDate(2026, 11, 9));
      await tasks.create(title: 'no date');
      await tasks.create(
        title: 'done',
        dueDate: LocalDate(2026, 11, 5),
        status: TaskStatus.completed,
      );
      await tasks.create(
        title: 'cancelled',
        dueDate: LocalDate(2026, 11, 5),
        status: TaskStatus.cancelled,
      );
      final rows = await tasks.listOpenWithDateIn(from: mon, to: sun);
      expect(rows.map((t) => t.title), ['due', 'scheduled']);
    });

    test('a task scheduled after the window has moved on', () async {
      await tasks.create(
        title: 'moved on',
        dueDate: LocalDate(2026, 11, 4),
        scheduledDate: LocalDate(2026, 11, 9),
      );
      await tasks.create(
        title: 'still here',
        dueDate: LocalDate(2026, 11, 4),
        scheduledDate: LocalDate(2026, 11, 5),
      );
      await tasks.create(
        title: 'planned this week, due later',
        dueDate: LocalDate(2026, 12, 1),
        scheduledDate: LocalDate(2026, 11, 3),
      );
      expect(
        (await tasks.listOpenWithDateIn(from: mon, to: sun))
            .map((t) => t.title),
        ['planned this week, due later', 'still here'],
      );
    });

    test('without a start it also returns what is overdue', () async {
      await tasks.create(title: 'old', dueDate: LocalDate(2026, 10, 1));
      await tasks.create(title: 'this week', dueDate: LocalDate(2026, 11, 3));
      expect(
        (await tasks.listOpenWithDateIn(from: mon, to: sun))
            .map((t) => t.title),
        ['this week'],
      );
      expect(
        (await tasks.listOpenWithDateIn(to: sun)).map((t) => t.title),
        ['old', 'this week'],
      );
    });

    test('the bounds are inclusive and a deleted task is not listed', () async {
      await tasks.create(title: 'monday', dueDate: mon);
      await tasks.create(title: 'sunday', scheduledDate: sun);
      final gone = await tasks.create(title: 'gone', dueDate: mon);
      await tasks.delete(gone.id);
      expect(
        (await tasks.listOpenWithDateIn(from: mon, to: sun))
            .map((t) => t.title),
        ['monday', 'sunday'],
      );
    });
  });
}
