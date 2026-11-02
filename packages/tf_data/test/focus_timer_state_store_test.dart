/// Tests for the persisted focus timer (P3-T03): a running session must
/// survive the process dying, and finished phases must be recorded exactly
/// once however many times the app restarts (03 section 7.2).
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  const minute = 60000;
  const t0 = 1700000000000;

  // Dates from the instant, in UTC, so the tests do not depend on the zone.
  LocalDate utcDate(int ms) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    return LocalDate(t.year, t.month, t.day);
  }

  late Fixture fixture;
  late TaskFlowDatabase db;
  late FocusSessionRepository sessions;
  late FocusTimerStateStore store;

  FocusTimerStateStore storeFor(TaskFlowDatabase d, SyncContext sync) =>
      FocusTimerStateStore(
        d,
        FocusSessionRepository(d, sync, TombstoneService(d, sync)),
        dateOf: utcDate,
      );

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    final tombstones = TombstoneService(db, fixture.sync);
    sessions = FocusSessionRepository(db, fixture.sync, tombstones);
    store = FocusTimerStateStore(db, sessions, dateOf: utcDate);
  });

  tearDown(() => db.close());

  Future<int> sessionCount() async => (await db
          .customSelect('SELECT COUNT(*) AS n FROM focus_sessions')
          .getSingle())
      .read<int>('n');

  group('reading and writing', () {
    test('an empty store reads as an idle timer', () async {
      final timer = await store.read();
      expect(timer.isIdle, isTrue);
      expect(timer.settings, FocusSettings.classic);
    });

    test('every field of a running timer survives a write and a read',
        () async {
      final started = FocusTimer.idle(dateOf: utcDate)
          .start(t0, taskId: 'task-1', taskTitle: 'Write');
      await store.commit(started);
      final back = await store.read();
      expect(back.status, FocusStatus.running);
      expect(back.phase, FocusPhase.work);
      expect(back.taskId, 'task-1');
      expect(back.taskTitle, 'Write');
      expect(back.phaseStartedAtMs, t0);
      expect(back.phaseEndsAtMs, t0 + 25 * minute);
      expect(back.remainingMs(t0 + 5 * minute), 20 * minute);
      expect(back.toJson(), started.timer.toJson());
    });

    test('the table stays a single row however often it is written', () async {
      var step = FocusTimer.idle(dateOf: utcDate).start(t0);
      await store.commit(step);
      step = step.timer.pause(t0 + minute);
      await store.commit(step);
      step = step.timer.resume(t0 + 2 * minute);
      await store.commit(step);
      expect(
        (await db
                .customSelect('SELECT COUNT(*) AS n FROM focus_timer_state')
                .getSingle())
            .read<int>('n'),
        1,
      );
    });

    test('unreadable state is an idle timer, never a crash', () async {
      await store.commit(FocusTimer.idle(dateOf: utcDate).start(t0));
      await db.customStatement(
          "UPDATE focus_timer_state SET status = 'bogus' WHERE id = 'singleton'");
      expect((await store.read()).isIdle, isTrue);
      await db
          .customStatement("UPDATE focus_timer_state SET status = 'running', "
              "settings_json = 'not json' WHERE id = 'singleton'");
      final t = await store.read();
      expect(t.settings, FocusSettings.classic,
          reason: 'bad settings fall back, the session itself is kept');
    });

    test('clear forgets the timer', () async {
      await store.commit(FocusTimer.idle(dateOf: utcDate).start(t0));
      await store.clear();
      expect((await store.read()).isIdle, isTrue);
    });

    test('local only: nothing is captured for sync', () async {
      await store.commit(FocusTimer.idle(dateOf: utcDate).start(t0));
      for (final table in ['sync_field_clock', 'sync_outbox']) {
        final n = (await db
                .customSelect(
                  'SELECT COUNT(*) AS n FROM $table WHERE '
                  "entity_table = 'focus_timer_state'",
                )
                .getSingle())
            .read<int>('n');
        expect(n, 0, reason: table);
      }
    });
  });

  group('transitions persist in the same call', () {
    test('transition reads, applies and writes in one go', () async {
      final step = await store.transition(
        (timer) => timer.start(t0, taskId: 'a', taskTitle: 'A'),
      );
      expect(step.timer.status, FocusStatus.running);
      expect((await store.read()).phaseEndsAtMs, t0 + 25 * minute);

      final paused = await store.transition((t) => t.pause(t0 + 3 * minute));
      expect(paused.timer.status, FocusStatus.paused);
      final back = await store.read();
      expect(back.status, FocusStatus.paused);
      expect(back.remainingMs(t0 + 99 * minute), 22 * minute,
          reason: 'a paused timer does not run down');
    });

    test('a phase that ends appends its session in the same transaction',
        () async {
      await store.transition(
        (t) => t.start(t0, taskId: 'a', taskTitle: 'A'),
      );
      final step = await store.transition((t) => t.tick(t0 + 26 * minute));
      expect(step.records, hasLength(1));
      expect(await sessionCount(), 1);
      final row =
          (await sessions.watchRange(utcDate(t0), utcDate(t0)).first).single;
      expect(row.kind, 'work');
      expect(row.taskId, 'a');
      expect(row.completed, isTrue);
      expect(row.localDate, utcDate(t0));
    });

    test('a failing session write rolls the timer state back with it',
        () async {
      await store.transition((t) => t.start(t0));
      final before = (await store.read()).toJson();
      await db.customStatement(
        'CREATE TRIGGER no_sessions BEFORE INSERT ON focus_sessions '
        "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
      );
      await expectLater(
        store.transition((t) => t.tick(t0 + 26 * minute)),
        throwsA(anything),
      );
      await db.customStatement('DROP TRIGGER no_sessions');
      expect((await store.read()).toJson(), before,
          reason: 'state must not move past a phase that was not recorded');
      expect(await sessionCount(), 0);
    });

    test('an operation that throws leaves the stored state alone', () async {
      await store.transition((t) => t.start(t0));
      final before = (await store.read()).toJson();
      await expectLater(
        store.transition((t) => t.start(t0 + minute)),
        throwsA(isA<FocusAlreadyActive>()),
      );
      expect((await store.read()).toJson(), before);
    });

    test('stop records the partial session', () async {
      await store.transition((t) => t.start(t0, taskId: 'a'));
      final step = await store.transition((t) => t.stop(t0 + 10 * minute));
      expect(step.timer.isIdle, isTrue);
      expect(await sessionCount(), 1);
      final row =
          (await sessions.watchRange(utcDate(t0), utcDate(t0)).first).single;
      expect(row.completed, isFalse);
      expect(row.actualSeconds, 600);
      expect((await store.read()).isIdle, isTrue);
    });
  });

  group('recovery after a restart', () {
    test('a restart mid-phase recovers the running session', () async {
      await store.transition((t) => t.start(t0, taskId: 'a', taskTitle: 'A'));
      final r = await store.recover(t0 + 10 * minute);
      expect(r.recovered, isTrue);
      expect(r.phasesCompleted, 0);
      expect(r.timer.status, FocusStatus.running);
      expect(r.timer.remainingMs(t0 + 10 * minute), 15 * minute);
      expect(await sessionCount(), 0);
    });

    test('a paused session stays paused with the same remaining time',
        () async {
      await store.transition((t) => t.start(t0));
      await store.transition((t) => t.pause(t0 + 5 * minute));
      final r = await store.recover(t0 + 3 * 60 * minute);
      expect(r.recovered, isTrue);
      expect(r.timer.status, FocusStatus.paused);
      expect(r.timer.remainingMs(t0 + 3 * 60 * minute), 20 * minute);
    });

    test('an idle store recovers nothing', () async {
      final r = await store.recover(t0);
      expect(r.recovered, isFalse);
      expect(r.timer.isIdle, isTrue);
      expect(r.events, isEmpty);
    });

    test('phases that ended while the app was away are recorded once',
        () async {
      await store.transition((t) => t.start(t0, taskId: 'a', taskTitle: 'A'));
      // Away for 2 hours: work 25, break 5, work 25, break 5, work 25 ...
      final r = await store.recover(t0 + 120 * minute);
      expect(r.recovered, isTrue);
      expect(r.phasesCompleted, greaterThanOrEqualTo(3));
      final firstCount = await sessionCount();
      expect(firstCount, r.records.length);

      // Recovering again, even at a later time and several times over, adds
      // only phases that have genuinely ended since.
      final again = await store.recover(t0 + 120 * minute);
      expect(again.records, isEmpty);
      expect(await sessionCount(), firstCount);
      final rows = await sessions
          .watchRange(utcDate(t0), utcDate(t0 + 3 * 24 * 60 * minute))
          .first;
      expect(rows.map((r) => r.id).toSet(), hasLength(rows.length),
          reason: 'no duplicate ids');
    });

    test('replaying the same persisted state yields the same rows', () async {
      await store.transition((t) => t.start(t0, taskId: 'a'));
      final persisted =
          await db.customSelect('SELECT * FROM focus_timer_state').getSingle();
      await store.recover(t0 + 90 * minute);
      final countAfterFirst = await sessionCount();

      // Put the OLD state back, as if the write of the new state was lost
      // (a crash between recording and saving): replaying must not duplicate.
      await db.customStatement('DELETE FROM focus_timer_state');
      final cols = persisted.data.keys.toList();
      await db.customStatement(
        'INSERT INTO focus_timer_state (${cols.join(', ')}) '
        'VALUES (${List.filled(cols.length, '?').join(', ')})',
        [for (final c in cols) persisted.data[c]],
      );
      await store.recover(t0 + 90 * minute);
      expect(await sessionCount(), countAfterFirst);
    });

    test('with auto-advance off the timer waits in overrun', () async {
      final manual = FocusTimer.idle(
        settings: const FocusSettings(autoAdvance: false),
        dateOf: utcDate,
      );
      await store.commit(manual.start(t0));
      final r = await store.recover(t0 + 60 * minute);
      expect(r.recovered, isTrue);
      expect(r.timer.status, FocusStatus.overrun);
      expect(r.records, hasLength(1));
      expect(await sessionCount(), 1);
      expect((await store.read()).status, FocusStatus.overrun);
    });

    test('many phases later is settled in bounded steps', () async {
      await store.transition((t) => t.start(t0));
      // 45 days away: more phases (4320) than one settle processes (2000).
      final r = await store.recover(t0 + 45 * 24 * 60 * minute);
      expect(r.hasMore, isFalse);
      expect(r.records.length, greaterThan(FocusTimer.maxPhasesPerSettle));
      expect(await sessionCount(), r.records.length);
    }, timeout: const Timeout(Duration(seconds: 100)));

    test('a wall clock that went backwards does not extend the phase',
        () async {
      await store.transition((t) => t.start(t0));
      await store.transition((t) => t.tick(t0 + 10 * minute));
      final r = await store.recover(t0 + 2 * minute);
      expect(
          r.timer.remainingMs(t0 + 2 * minute), lessThanOrEqualTo(25 * minute));
      expect(r.phasesCompleted, 0);
    });
  });

  group('a real restart: the same file, a new process', () {
    for (final entry in {
      'in-process connection': NativeDatabase.new,
      'background isolate connection': NativeDatabase.createInBackground,
    }.entries) {
      test(
          'state and sessions survive closing and reopening '
          '(${entry.key})', () async {
        final dir = Directory.systemTemp.createTempSync('tf_focus_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/db.sqlite');

        final device = DeviceId.generate();
        final clock = TestClock(t0);
        SyncContext syncFor() =>
            SyncContext(deviceId: device, wallClock: clock.call);

        final first = TaskFlowDatabase(entry.value(file));
        await Fixture(first, device: device, clock: clock).installDevice();
        final s1 = storeFor(first, syncFor());
        await s1.transition((t) => t.start(t0, taskId: 'a', taskTitle: 'A'));
        await s1.transition((t) => t.pause(t0 + 5 * minute));
        await s1.transition((t) => t.resume(t0 + 6 * minute));
        await first.close();

        // "Process death", then a launch 40 minutes into the session: the
        // work phase ended at 26 minutes (5 + 20 of running, 1 paused) and the
        // short break at 31, so a second work phase is now running.
        final second = TaskFlowDatabase(entry.value(file));
        addTearDown(second.close);
        final s2 = storeFor(second, syncFor());
        final r = await s2.recover(t0 + 40 * minute);
        expect(r.recovered, isTrue);
        expect(r.phasesCompleted, 2);
        expect(r.records.map((x) => x.kind),
            [FocusPhase.work, FocusPhase.shortBreak]);
        expect(r.records.first.taskId, 'a');
        expect(r.records.first.actualSeconds, 25 * 60);
        expect(r.timer.status, FocusStatus.running);
        expect(r.timer.phase, FocusPhase.work);
        expect(r.timer.remainingMs(t0 + 40 * minute), 16 * minute);

        // A third launch finds that phase running and nothing new to record.
        await second.close();
        final third = TaskFlowDatabase(entry.value(file));
        addTearDown(third.close);
        final r3 = await storeFor(third, syncFor()).recover(t0 + 41 * minute);
        expect(r3.recovered, isTrue);
        expect(r3.records, isEmpty);
        expect(
          (await third
                  .customSelect('SELECT COUNT(*) AS n FROM focus_sessions')
                  .getSingle())
              .read<int>('n'),
          2,
        );
      });
    }
  });

  group('focus settings', () {
    test('defaults, save and load through the device preferences', () async {
      final prefs = DevicePreferencesStore(db, fixture.device);
      final settings = FocusSettingsStore(prefs);
      expect(await settings.load(), FocusSettings.classic);
      expect(await settings.dailyGoalMinutes(), 120);

      await settings.save(FocusSettings.deep.copyWith(autoAdvance: false));
      await settings.setDailyGoalMinutes(90);
      expect(await settings.load(),
          FocusSettings.deep.copyWith(autoAdvance: false));
      expect(await settings.dailyGoalMinutes(), 90);
    });

    test('garbage in the preference falls back to the classic preset',
        () async {
      final prefs = MemoryPreferenceStore();
      prefs.values['focus.settings'] = '{{{';
      prefs.values['focus.daily_goal_minutes'] = 'lots';
      final settings = FocusSettingsStore(prefs);
      expect(await settings.load(), FocusSettings.classic);
      expect(await settings.dailyGoalMinutes(), 120);
    });

    test('a goal must be positive', () async {
      final settings = FocusSettingsStore(MemoryPreferenceStore());
      await expectLater(settings.setDailyGoalMinutes(0), throwsArgumentError);
    });
  });
}
