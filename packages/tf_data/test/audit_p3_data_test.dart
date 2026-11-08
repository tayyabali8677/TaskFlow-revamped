/// Adversarial audit of the P3 data layer. Each group names the defect it
/// proves.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  const minute = 60000;
  const t0 = 1700000000000;

  late Fixture f;
  late TaskFlowDatabase db;
  late FocusTimerStateStore store;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    f = Fixture(openTestDatabase());
    db = f.db;
    await f.installDevice();
    store = FocusTimerStateStore(
      db,
      FocusSessionRepository(db, f.sync, TombstoneService(db, f.sync)),
      dateOf: (ms) => LocalDate(2026, 1, 1),
    );
  });

  tearDown(() => db.close());

  group('focus timer: the wall clock set back', () {
    Future<void> runTenMinutes() async {
      await store.transition(
        (t) => t.start(t0, taskId: 'a', taskTitle: 'A'),
      );
      await store.transition((t) => t.pause(t0 + 10 * minute));
      await store.transition((t) => t.resume(t0 + 10 * minute));
    }

    test('a session can still be stopped, and its time is kept', () async {
      await runTenMinutes();
      // An hour back: the phase would end before it began.
      await store.transition((t) => t.stop(t0 - 60 * minute));
      expect((await store.read()).isIdle, isTrue);
      final rows = await db.select(db.focusSessions).get();
      expect(rows, hasLength(1));
      expect(rows.single.actualSeconds, 600);
      expect(rows.single.endedAt, greaterThanOrEqualTo(rows.single.startedAt));
    });

    test('a phase that ends after the clock went back is recorded', () async {
      await runTenMinutes();
      await store.transition((t) => t.tick(t0 - 60 * minute));
      // 15 minutes were left; they run out 15 minutes after the new "now".
      await store.transition((t) => t.tick(t0 - 44 * minute));
      final rows = await db.select(db.focusSessions).get();
      expect(rows.where((r) => r.kind == 'work' && r.completed), hasLength(1));
    });
  });

  group('editing a block writes the start and length, not the day', () {
    test('a block moved elsewhere meanwhile keeps its new day', () async {
      final tasks = TaskRepository(db, f.sync, TombstoneService(db, f.sync));
      final sched = SchedulingRepository(db, f.sync);
      final task = await tasks.create(title: 'Standup');
      await sched.scheduleBlock(
        task.id,
        date: LocalDate(2026, 11, 2),
        startMinute: 540,
        estimateMinutes: 30,
      );
      await sched.moveBlock(
        task.id,
        date: LocalDate(2026, 11, 3),
        startMinute: 540,
      );
      final change = await sched.editBlock(
        task.id,
        startMinute: 600,
        estimateMinutes: 45,
      );
      final row = (await tasks.find(task.id))!;
      expect(row.scheduledDate, LocalDate(2026, 11, 3));
      expect(row.scheduledStartMinute, 600);
      expect(row.estimateMinutes, 45);
      await sched.undo(change);
      expect((await tasks.find(task.id))!.scheduledStartMinute, 540);
    });

    test('a task taken off the calendar is not given half a block', () async {
      final tasks = TaskRepository(db, f.sync, TombstoneService(db, f.sync));
      final sched = SchedulingRepository(db, f.sync);
      final task = await tasks.create(title: 'Standup');
      await sched.scheduleBlock(
        task.id,
        date: LocalDate(2026, 11, 2),
        startMinute: 540,
      );
      await sched.unschedule(task.id);
      await expectLater(
        sched.editBlock(task.id, startMinute: 600, estimateMinutes: 45),
        throwsStateError,
      );
      final row = (await tasks.find(task.id))!;
      expect(row.scheduledDate, isNull);
      expect(row.scheduledStartMinute, isNull);
    });
  });

  group('energy zones: what is drawn is what is stored', () {
    test('two touching zones of one level are one zone, removed as one',
        () async {
      final zones =
          EnergyZoneRepository(db, f.sync, TombstoneService(db, f.sync));
      await zones.replaceProfile(const [
        EnergyZone(startMinute: 360, endMinute: 540, level: EnergyLevel.peak),
        EnergyZone(startMinute: 540, endMinute: 720, level: EnergyLevel.peak),
      ]);
      final shown = await zones.profile();
      expect(shown, hasLength(1), reason: 'the profile merges them');
      expect(shown.single.startMinute, 360);
      expect(shown.single.endMinute, 720);

      await zones.removeZone(shown.single.id!);
      expect(await zones.profile(), isEmpty,
          reason: 'removing the zone that is shown removes all of it');
    });
  });
}
