import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const int sec = 1000;
const int min = 60 * sec;
const int hour = 60 * min;

final int epoch = DateTime.utc(2026, 3, 1, 10).millisecondsSinceEpoch;

LocalDate utcPlus5(int ms) =>
    LocalDate.fromEpochDay((ms + 5 * hour) ~/ (24 * hour));

FocusSettings randomSettings(Random rng) => FocusSettings(
  workMinutes: 1 + rng.nextInt(50),
  shortBreakMinutes: 1 + rng.nextInt(10),
  longBreakMinutes: 1 + rng.nextInt(20),
  longBreakEvery: 1 + rng.nextInt(5),
  autoAdvance: rng.nextBool(),
);

/// Checks the invariants that must hold for any timer at any instant.
void checkInvariants(FocusTimer t, int now, String why) {
  final remaining = t.remainingMs(now);
  expect(remaining, greaterThanOrEqualTo(0), reason: 'negative: $why');
  if (t.isIdle) {
    expect(remaining, 0, reason: 'idle must have no time left: $why');
    expect(t.elapsedMs(now), 0, reason: why);
  } else {
    expect(
      remaining,
      lessThanOrEqualTo(t.phasePlannedMs),
      reason: 'more than the phase length: $why',
    );
    expect(
      t.elapsedMs(now),
      inInclusiveRange(0, t.phasePlannedMs),
      reason: why,
    );
    expect(t.progress(now), inInclusiveRange(0.0, 1.0), reason: why);
  }
  if (t.status == FocusStatus.overrun) {
    expect(remaining, 0, reason: why);
  }
  // Probing other instants never yields a negative or oversize value.
  for (final probe in [now - 5 * hour, now - 1, now + 1, now + 30 * hour]) {
    final r = t.remainingMs(probe);
    expect(
      r,
      inInclusiveRange(0, t.isIdle ? 0 : t.phasePlannedMs),
      reason: 'probe $probe: $why',
    );
  }
}

void checkRecords(Iterable<FocusRecord> records, {required bool monotonic}) {
  for (final r in records) {
    expect(
      r.actualSeconds,
      inInclusiveRange(0, r.plannedSeconds),
      reason: '$r',
    );
    if (r.completed) {
      expect(r.actualSeconds, r.plannedSeconds, reason: '$r');
    }
    if (monotonic) {
      expect(r.endedAtMs, greaterThanOrEqualTo(r.startedAtMs), reason: '$r');
    }
    expect(r.localDate, utcPlus5(r.startedAtMs), reason: '$r');
  }
}

void main() {
  group('random operation sequences', () {
    for (var seed = 1; seed <= 400; seed++) {
      test('seed $seed', () {
        final rng = Random(seed);
        final monotonic = seed.isEven;
        var timer = FocusTimer.idle(
          settings: randomSettings(rng),
          dateOf: utcPlus5,
        );
        var now = epoch + rng.nextInt(24 * 60) * min;
        final allRecords = <FocusRecord>[];

        for (var step = 0; step < 80; step++) {
          final before = timer;
          final beforeNow = now;
          // Advance the clock; the non-monotonic runs sometimes jump back.
          final r = rng.nextInt(100);
          if (!monotonic && r < 8) {
            now -= 1 + rng.nextInt(2 * hour);
          } else if (r < 20) {
            now += 0;
          } else if (r < 90) {
            now += rng.nextInt(40 * min);
          } else {
            now += rng.nextInt(30 * hour);
          }

          final op = rng.nextInt(10);
          FocusStep result;
          String name;
          switch (op) {
            case 0:
              name = 'start';
              result = timer.start(
                now,
                taskId: 't${rng.nextInt(3)}',
                replace: true,
              );
            case 1:
              name = 'pause';
              result = timer.pause(now);
            case 2:
              name = 'resume';
              result = timer.resume(now);
            case 3:
              name = 'skip';
              result = timer.skip(now);
            case 4:
              name = 'stop';
              result = timer.stop(now);
            case 5:
              name = 'advance';
              result = timer.advance(now);
            case 6:
              name = 'restore';
              final reloaded = FocusTimer.fromJson(
                timer.toJson(),
                dateOf: utcPlus5,
              );
              expect(reloaded, timer, reason: 'json round trip, seed $seed');
              final restored = FocusTimer.restore(reloaded, now);
              result = FocusStep(
                restored.timer,
                restored.events,
                hasMore: restored.hasMore,
              );
              // A restore must equal a plain tick of the same state.
              final plain = timer.tick(now);
              expect(restored.timer, plain.timer, reason: 'restore == tick');
              expect(
                restored.records.map((e) => e.id).toList(),
                plain.records.map((e) => e.id).toList(),
              );
            default:
              name = 'tick';
              result = timer.tick(now);
          }
          timer = result.timer;
          allRecords.addAll(result.records);
          final why =
              'seed $seed step $step after $name at $now '
              '(${timer.status.name} ${timer.phase.name})';
          checkInvariants(timer, now, why);

          // While time only moves forward, a running phase only counts down.
          final quiet = name == 'tick' || name == 'restore';
          if (quiet &&
              now >= beforeNow &&
              before.status == FocusStatus.running &&
              timer.status == FocusStatus.running &&
              before.phaseStartedAtMs == timer.phaseStartedAtMs &&
              before.phase == timer.phase) {
            expect(
              timer.remainingMs(now),
              lessThanOrEqualTo(before.remainingMs(beforeNow)),
              reason: 'remaining increased: $why',
            );
          }
          // Paused time is frozen.
          if (timer.status == FocusStatus.paused) {
            final frozen = timer.remainingMs(now);
            expect(
              timer.tick(now + 7 * hour).timer.remainingMs(now + 7 * hour),
              frozen,
              reason: why,
            );
          }
          // Once stopped, nothing comes back.
          if (name == 'stop') {
            expect(timer.isIdle, isTrue, reason: why);
            expect(timer.tick(now + 50 * hour).events, isEmpty, reason: why);
          }
          // Idempotence: settling the same instant twice changes nothing.
          if (!result.hasMore) {
            final again = timer.tick(now);
            expect(again.events, isEmpty, reason: 'second tick: $why');
            expect(again.timer, timer, reason: 'second tick: $why');
          }
        }
        checkRecords(allRecords, monotonic: monotonic);
        if (monotonic) {
          // Completed phases tile time without overlapping or gaps within a
          // single uninterrupted run, so no two records may share an id.
          final completed = allRecords.where((r) => r.completed).toList();
          expect(completed.map((r) => r.id).toSet().length, completed.length);
        }
      });
    }
  });

  group('reference model', () {
    test('uninterrupted auto-advance matches a hand-rolled schedule', () {
      for (var seed = 1; seed <= 200; seed++) {
        final rng = Random(seed * 31);
        final settings = randomSettings(rng).copyWith(autoAdvance: true);
        final away = rng.nextInt(400 * 60) * 1000 + rng.nextInt(1000);
        final started = epoch + rng.nextInt(1000) * sec;
        final saved = FocusTimer.idle(
          settings: settings,
          dateOf: utcPlus5,
        ).start(started).timer;

        // Reference: walk the pattern work, break, work, ... by minutes.
        var cursor = started;
        var phase = FocusPhase.work;
        var works = 0;
        var completed = 0;
        while (true) {
          final end = cursor + settings.durationMsFor(phase);
          if (end > started + away) break;
          completed++;
          cursor = end;
          if (phase == FocusPhase.work) {
            works++;
            phase = works % settings.longBreakEvery == 0
                ? FocusPhase.longBreak
                : FocusPhase.shortBreak;
          } else {
            if (phase == FocusPhase.longBreak) works = 0;
            phase = FocusPhase.work;
          }
        }
        final now = started + away;
        final restored = FocusTimer.restore(saved, now);
        expect(restored.phasesCompleted, completed, reason: 'seed $seed');
        expect(restored.timer.phase, phase, reason: 'seed $seed');
        expect(restored.timer.phaseStartedAtMs, cursor, reason: 'seed $seed');
        expect(
          restored.timer.remainingMs(now),
          cursor + settings.durationMsFor(phase) - now,
          reason: 'seed $seed',
        );
        // The same answer however the interval is cut up into ticks.
        var stepped = saved;
        var records = 0;
        var t = started;
        while (t < now) {
          t = min2(now, t + 1 + Random(seed + t).nextInt(40 * 60 * 1000));
          final s = stepped.tick(t);
          stepped = s.timer;
          records += s.records.length;
        }
        expect(records, completed, reason: 'seed $seed stepped');
        expect(stepped, restored.timer, reason: 'seed $seed stepped');
      }
    });

    test('pausing for any length does not change the amount of work', () {
      for (var seed = 1; seed <= 100; seed++) {
        final rng = Random(seed);
        final settings = FocusSettings(workMinutes: 20 + rng.nextInt(30));
        var t = FocusTimer.idle(
          settings: settings,
          dateOf: utcPlus5,
        ).start(epoch).timer;
        var now = epoch;
        var worked = 0;
        // Alternate bursts of work and pauses within the first phase.
        while (t.status == FocusStatus.running && t.phase == FocusPhase.work) {
          final burst = (1 + rng.nextInt(7)) * min;
          final left = t.remainingMs(now);
          if (burst >= left) {
            now += left;
            worked += left;
            t = t.tick(now).timer;
            break;
          }
          now += burst;
          worked += burst;
          t = t.pause(now).timer;
          now += rng.nextInt(10 * hour);
          t = t.resume(now).timer;
        }
        expect(worked, settings.workMinutes * min, reason: 'seed $seed');
        expect(t.phase, FocusPhase.shortBreak, reason: 'seed $seed');
      }
    });
  });
}

int min2(int a, int b) => a < b ? a : b;
