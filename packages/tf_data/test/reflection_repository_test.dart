/// Tests for the ritual and weekly review repositories (P4-T14): a draft that
/// survives leaving and resumes on its saved step, discard, completion, the
/// snapshots, and a carry-forward that moves every task or none.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late RitualRepository rituals;
  late WeeklyReviewRepository reviews;
  late TaskRepository tasks;

  final day = LocalDate(2026, 11, 4); // a Wednesday
  final monday = LocalDate(2026, 11, 2);

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    final t = TombstoneService(db, fixture.sync);
    tasks = TaskRepository(db, fixture.sync, t);
    rituals = RitualRepository(db, fixture.sync, t);
    reviews = WeeklyReviewRepository(db, fixture.sync, t, tasks);
  });

  tearDown(() => db.close());

  Future<int> count(String table, {bool live = false}) async => (await db
          .customSelect('SELECT COUNT(*) AS n FROM $table'
              '${live ? ' WHERE deleted_at IS NULL' : ''}')
          .getSingle())
      .read<int>('n');

  group('rituals', () {
    test('start creates a draft at step 0 once; starting again resumes',
        () async {
      final a = await rituals.start('morning', day);
      expect(a.step, 0);
      expect(a.completedAt, isNull);
      expect(a.id, ritualLogId('morning', day));
      expect(a.lastDeviceId, fixture.device.toString());
      final again = await rituals.start('morning', day);
      expect(again.hlc, a.hlc, reason: 'nothing written');
      expect(await count('ritual_logs'), 1);
      expect(await count('sync_outbox'), 1);
      await rituals.start('evening', day);
      expect(await count('ritual_logs'), 2);
      expect(() => rituals.start('noon', day), throwsArgumentError);
    });

    test(
        'abandoning mid-ritual keeps the draft and resumes on the saved '
        'step', () async {
      await rituals.start('morning', day);
      await rituals.saveDraft('morning', day,
          intention: const Value('ship it'),
          taskIds: const Value(['t1', 't2', 't3']),
          step: const Value(2));
      // The user leaves; a later session starts the same ritual.
      final resumed = await rituals.start('morning', day);
      expect(resumed.step, 2);
      expect(resumed.intention, 'ship it');
      expect(resumed.taskIds, ['t1', 't2', 't3']);
      expect((await rituals.setStep('morning', day, 3)).step, 3);
    });

    test('a save that changes nothing is not stamped; saving needs a start',
        () async {
      final a = await rituals.start('evening', day);
      final saved = await rituals.saveDraft('evening', day,
          reflection: const Value('good day'));
      final same = await rituals.saveDraft('evening', day,
          reflection: const Value('good day'));
      expect(same.hlc, saved.hlc);
      expect(saved.hlc.compareTo(a.hlc), greaterThan(0));
      await expectLater(
        rituals.saveDraft('morning', day, intention: const Value('x')),
        throwsStateError,
      );
      expect(() => rituals.saveDraft('evening', day, step: const Value(-1)),
          throwsArgumentError);
    });

    test(
        'discard removes a draft; starting again begins empty on the same '
        'row', () async {
      final a = await rituals.start('morning', day);
      await rituals.saveDraft('morning', day,
          wins: const Value('w'), step: const Value(3));
      expect(await rituals.discard('morning', day), isTrue);
      expect(await rituals.discard('morning', day), isFalse);
      expect(await rituals.find('morning', day), isNull);
      final fresh = await rituals.start('morning', day);
      expect(fresh.id, a.id);
      expect(fresh.step, 0);
      expect(fresh.wins, isNull);
      expect(await count('ritual_logs'), 1);
    });

    test(
        'complete sets the done-today indicator and is idempotent; a '
        'completed ritual cannot be discarded', () async {
      await rituals.start('morning', day);
      await rituals.start('evening', day);
      expect(await rituals.doneOn(day), isEmpty);
      final done = await rituals.complete('morning', day);
      expect(done.isComplete, isTrue);
      expect((await rituals.complete('morning', day)).hlc, done.hlc);
      expect(await rituals.doneOn(day), {'morning'});
      await expectLater(rituals.discard('morning', day), throwsStateError);
      expect(await rituals.doneOn(day.addDays(1)), isEmpty);
      expect([for (final r in await rituals.history()) r.kind], ['morning']);
      await expectLater(
          rituals.complete('morning', day.addDays(5)), throwsStateError);
    });

    test('the task list is a snapshot: later task changes do not touch it',
        () async {
      final t = await tasks.create(title: 'Write');
      await rituals.start('morning', day);
      await rituals.saveDraft('morning', day, taskIds: Value([t.id]));
      await tasks.delete(t.id);
      expect((await rituals.find('morning', day))!.taskIds, [t.id]);
    });
  });

  group('weekly reviews', () {
    test('the week key is the ISO Monday; other days are refused', () async {
      expect(WeeklyReviewRepository.weekStartOf(day), monday);
      expect(WeeklyReviewRepository.weekStartOf(LocalDate(2026, 11, 8)), monday,
          reason: 'Sunday belongs to the week that began on Monday');
      expect(() => reviews.start(day), throwsArgumentError);
      final r = await reviews.start(monday);
      expect(r.id, weeklyReviewId(monday));
      expect((await reviews.start(monday)).hlc, r.hlc);
      expect(await count('weekly_reviews'), 1);
    });

    test('abandon and resume keep every field; JSON snapshots round-trip',
        () async {
      await reviews.start(monday);
      await reviews.saveDraft(
        monday,
        reflection: const Value('mixed week'),
        nextPriorities: const Value(['a', 'b']),
        goalsSnapshot: const Value([
          {'goal': 'Ship', 'progress': 0.5},
        ]),
        step: const Value(3),
      );
      final resumed = await reviews.start(monday);
      expect(resumed.step, 3);
      expect(resumed.reflection, 'mixed week');
      expect(resumed.nextPriorities, ['a', 'b']);
      expect(resumed.goalsSnapshot, [
        {'goal': 'Ship', 'progress': 0.5},
      ]);
      final same = await reviews.saveDraft(monday,
          nextPriorities: const Value(['a', 'b']));
      expect(same.hlc, resumed.hlc);
    });

    test('a week with no activity still saves and completes', () async {
      await reviews.start(monday);
      final done = await reviews.complete(monday);
      expect(done.isComplete, isTrue);
      expect(done.reflection, isNull);
      expect(done.nextPriorities, isEmpty);
      expect(done.goalsSnapshot, isNull);
      expect(await reviews.pastReviews(), hasLength(1));
    });

    test(
        'discard removes a draft, refuses a completed review, and past '
        'reviews list newest week first', () async {
      final w1 = monday;
      final w2 = monday.addDays(7);
      await reviews.start(w1);
      await reviews.complete(w1);
      await reviews.start(w2);
      await reviews.complete(w2);
      await reviews.start(monday.addDays(14));
      expect(
          [for (final r in await reviews.pastReviews()) r.weekStart], [w2, w1]);
      expect(await reviews.discard(monday.addDays(14)), isTrue);
      expect(await reviews.discard(monday.addDays(14)), isFalse);
      await expectLater(reviews.discard(w1), throwsStateError);
      final back = await reviews.start(monday.addDays(14));
      expect(back.id, weeklyReviewId(monday.addDays(14)));
      expect(await count('weekly_reviews'), 3);
    });

    test(
        'carryForward schedules open tasks on the target day and records '
        'them; closed and missing ones are skipped', () async {
      await reviews.start(monday);
      final a = await tasks.create(title: 'a');
      final b = await tasks.create(title: 'b');
      final c = await tasks.create(title: 'c', status: TaskStatus.completed);
      final result = await reviews.carryForward(
          monday, [a.id, b.id, c.id, 'nope', a.id], monday.addDays(7));
      expect(result.moved, [a.id, b.id]);
      expect(result.skipped, [c.id, 'nope']);
      expect((await tasks.find(a.id))!.scheduledDate, monday.addDays(7));
      expect((await tasks.find(c.id))!.scheduledDate, isNull);
      expect((await reviews.find(monday))!.carriedOver, [a.id, b.id]);
      // Carrying again adds nothing new and rewrites nothing.
      final hlc = (await tasks.find(a.id))!.hlc;
      await reviews.carryForward(monday, [a.id], monday.addDays(7));
      expect((await tasks.find(a.id))!.hlc, hlc);
      expect((await reviews.find(monday))!.carriedOver, [a.id, b.id]);
    });

    test('an injected failure part-way moves no task and records nothing',
        () async {
      await reviews.start(monday);
      final a = await tasks.create(title: 'a');
      final b = await tasks.create(title: 'b');
      await db.customStatement(
        'CREATE TRIGGER fail_b BEFORE UPDATE ON tasks '
        "WHEN NEW.title = 'b' BEGIN SELECT RAISE(ABORT, 'injected'); END",
      );
      await expectLater(
        reviews.carryForward(monday, [a.id, b.id], monday.addDays(7)),
        throwsA(anything),
      );
      await db.customStatement('DROP TRIGGER fail_b');
      expect((await tasks.find(a.id))!.scheduledDate, isNull);
      expect((await tasks.find(b.id))!.scheduledDate, isNull);
      expect((await reviews.find(monday))!.carriedOver, isEmpty);
    });

    test('carryForward needs a started review', () async {
      final a = await tasks.create(title: 'a');
      await expectLater(
        reviews.carryForward(monday, [a.id], monday.addDays(7)),
        throwsStateError,
      );
    });
  });
}
