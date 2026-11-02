/// How a focus timer reads on screen: rounding, the over-run sign, and when
/// the digits next change (the ticker's wake-up, which must not drift).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/focus/focus_model.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  const t0 = 1000000;
  const minute = 60000;

  FocusTimer running() =>
      const FocusTimer.idle().start(t0, taskId: 'a', taskTitle: 'A').timer;

  group('clockText and secondsToShow', () {
    test('minutes and seconds, an hour from 3600 s', () {
      expect(clockText(0), '00:00');
      expect(clockText(59), '00:59');
      expect(clockText(25 * 60), '25:00');
      expect(clockText(3600), '1:00:00');
      expect(clockText(3600 + 5 * 60 + 9), '1:05:09');
      expect(clockText(75, prefix: '+'), '+01:15');
      expect(clockText(-4), '00:00');
    });

    test('a countdown rounds up, so 0:00 means over', () {
      expect(secondsToShow(0), 0);
      expect(secondsToShow(-5), 0);
      expect(secondsToShow(1), 1);
      expect(secondsToShow(999), 1);
      expect(secondsToShow(1000), 1);
      expect(secondsToShow(1001), 2);
      expect(secondsToShow(25 * minute), 25 * 60);
    });
  });

  group('digitsOf', () {
    test('idle shows the configured work length', () {
      expect(digitsOf(const FocusTimer.idle(), t0), '25:00');
      expect(
        digitsOf(
          const FocusTimer.idle(settings: FocusSettings.deep),
          t0,
        ),
        '45:00',
      );
    });

    test('running counts down and never reads zero early', () {
      final t = running();
      expect(digitsOf(t, t0), '25:00');
      expect(digitsOf(t, t0 + 1), '25:00');
      expect(digitsOf(t, t0 + 1000), '24:59');
      expect(digitsOf(t, t0 + 25 * minute - 1), '00:01');
      expect(digitsOf(t, t0 + 25 * minute), '00:00');
    });

    test('paused freezes at what was left', () {
      final paused = running().pause(t0 + 10 * minute).timer;
      expect(digitsOf(paused, t0 + 10 * minute), '15:00');
      expect(digitsOf(paused, t0 + 99 * minute), '15:00');
    });

    test('over-run counts up with a plus sign', () {
      final over = const FocusTimer.idle(
        settings: FocusSettings(autoAdvance: false),
      ).start(t0).timer.tick(t0 + 25 * minute + 95000).timer;
      expect(over.status, FocusStatus.overrun);
      expect(digitsOf(over, t0 + 25 * minute + 95000), '+01:35');
    });
  });

  group('timerStateOf', () {
    test('maps status and phase to the component state', () {
      expect(timerStateOf(const FocusTimer.idle()), TfTimerState.idle);
      final work = running();
      expect(timerStateOf(work), TfTimerState.runningWork);
      expect(timerStateOf(work.pause(t0 + 1000).timer), TfTimerState.paused);
      final onBreak = work.skip(t0 + 2000).timer;
      expect(onBreak.phase, FocusPhase.shortBreak);
      expect(timerStateOf(onBreak), TfTimerState.runningBreak);
      final over = const FocusTimer.idle(
        settings: FocusSettings(autoAdvance: false),
      ).start(t0).timer.tick(t0 + 30 * minute).timer;
      expect(timerStateOf(over), TfTimerState.overRun);
    });
  });

  group('msUntilDigitsChange', () {
    test('wakes on the next whole second of the absolute end', () {
      final t = running(); // ends at t0 + 25 min
      expect(msUntilDigitsChange(t, t0), 1000);
      expect(msUntilDigitsChange(t, t0 + 1), 999);
      expect(msUntilDigitsChange(t, t0 + 400), 600);
      expect(msUntilDigitsChange(t, t0 + 999), 1);
      expect(msUntilDigitsChange(t, t0 + 1000), 1000);
    });

    test('no drift: waking late still lands on a boundary', () {
      final t = running();
      // Whatever the "now" of a late wake-up, now + wait is a boundary.
      for (final now in [t0 + 1, t0 + 417, t0 + 1503, t0 + 61234]) {
        final wait = msUntilDigitsChange(t, now)!;
        expect((t.phaseEndsAtMs - (now + wait)) % 1000, 0, reason: '$now');
      }
    });

    test('at or past the end it polls slowly instead of spinning', () {
      final t = running();
      expect(msUntilDigitsChange(t, t.phaseEndsAtMs), 250);
      expect(msUntilDigitsChange(t, t.phaseEndsAtMs + 5000), 250);
    });

    test('paused and idle never change', () {
      expect(msUntilDigitsChange(const FocusTimer.idle(), t0), isNull);
      expect(
        msUntilDigitsChange(running().pause(t0 + 5000).timer, t0 + 6000),
        isNull,
      );
    });

    test('over-run changes each second of overrun', () {
      final over = const FocusTimer.idle(
        settings: FocusSettings(autoAdvance: false),
      ).start(t0).timer.tick(t0 + 26 * minute).timer;
      const at = t0 + 25 * minute + 2300; // 2.3 s past the end
      expect(msUntilDigitsChange(over, at), 700);
    });
  });
}
