/// Adversarial audit of the P3 domain code (parser dates, focus timer).
/// Each test names the defect it proves.
library;

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('parser: every date it returns is a date the database can read', () {
    // `LocalDate.toString` pads to four digits but does not cut: a year past
    // 9999 renders as "12025-12-31", which `LocalDate.parse` (the column
    // converter) refuses, so one such task makes every read of `tasks` throw.
    final parser = TaskParser(clock: () => DateTime(2026, 12, 31, 23, 59));

    for (final text in [
      'call in 9999 years',
      'call in 8000 years',
      'call in 7975 years',
      'call in 9999 months',
      'call in 1234 weeks',
      'call next year',
    ]) {
      test(text, () {
        final result = parser.parse(text);
        for (final t in result.tokens.where((t) => t.type == TokenType.date)) {
          final date = t.value as LocalDate;
          expect(
            LocalDate.tryParse(date.toString()),
            date,
            reason: '"$text" gave $date, which does not read back',
          );
        }
      });
    }
  });

  group(
    'focus timer: a clock moved back never makes an unrecordable phase',
    () {
      const minute = 60000;
      const t0 = 1700000000000;
      FocusTimer idle() =>
          FocusTimer.idle(dateOf: (ms) => LocalDate(2026, 1, 1));

      // Runs ten minutes, is paused and resumed (so the timer has seen a clock
      // at t0 + 10 min), then the wall clock is set back by an hour.
      FocusTimer runningAfterTenMinutes() {
        var t = idle().start(t0, taskId: 'a', taskTitle: 'A').timer;
        t = t.pause(t0 + 10 * minute).timer;
        return t.resume(t0 + 10 * minute).timer;
      }

      void expectOrdered(Iterable<FocusRecord> records) {
        for (final r in records) {
          expect(
            r.endedAtMs,
            greaterThanOrEqualTo(r.startedAtMs),
            reason: '$r ends before it began, the store refuses it',
          );
        }
      }

      test('stopping after the clock went back before the phase began', () {
        final step = runningAfterTenMinutes().stop(t0 - 60 * minute);
        expect(step.records, isNotEmpty);
        expectOrdered(step.records);
      });

      test('skipping after the clock went back before the phase began', () {
        final step = runningAfterTenMinutes().skip(t0 - 60 * minute);
        expect(step.records, isNotEmpty);
        expectOrdered(step.records);
      });

      test('a phase that runs to its end after the clock went back', () {
        final back = runningAfterTenMinutes().tick(t0 - 60 * minute).timer;
        // The 15 minutes that were left are still left: it ends 15 minutes
        // after the new "now".
        final done = back.tick(t0 - 45 * minute);
        expect(done.records, isNotEmpty);
        expectOrdered(done.records);
      });
    },
  );
}
