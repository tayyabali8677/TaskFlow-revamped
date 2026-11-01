import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/errors/error_reporter.dart';
import 'package:taskflow/src/core/undo/undo_service.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/overlay_helpers.dart';
import '../support/pump_app.dart';

void main() {
  group('UndoService', () {
    test('undoLast runs the newest closure, newest first', () async {
      final service = UndoService();
      final ran = <String>[];
      service
        ..record(() async => ran.add('a'))
        ..record(() async => ran.add('b'));

      expect(service.length, 2);
      expect(await service.undoLast(), UndoResult.done);
      expect(await service.undoLast(), UndoResult.done);
      expect(ran, ['b', 'a']);
      expect(service.canUndo, isFalse);
    });

    test('a closure runs at most once however it is reached', () async {
      final service = UndoService();
      var runs = 0;
      final entry = service.record(() async => runs++);

      final first = service.undo(entry);
      final second = service.undo(entry);

      expect(await first, UndoResult.done);
      expect(await second, UndoResult.gone);
      expect(runs, 1);
      expect(service.contains(entry), isFalse);
    });

    test('undo of an earlier entry leaves the others in place', () async {
      final service = UndoService();
      final ran = <String>[];
      final a = service.record(() async => ran.add('a'));
      service.record(() async => ran.add('b'));

      await service.undo(a);

      expect(ran, ['a']);
      expect(service.length, 1);
    });

    test('is bounded: the oldest entry is dropped and becomes gone', () async {
      final service = UndoService(capacity: 3);
      final ran = <int>[];
      final entries = [
        for (var i = 0; i < 5; i++) service.record(() async => ran.add(i)),
      ];

      expect(service.length, 3);
      expect(await service.undo(entries[0]), UndoResult.gone);
      expect(await service.undo(entries[1]), UndoResult.gone);
      expect(await service.undo(entries[2]), UndoResult.done);
      expect(ran, [2]);
    });

    test('a throwing closure is reported, not rethrown, and is not retried',
        () async {
      Object? reported;
      final service = UndoService(onError: (e, _) => reported = e);
      final entry = service.record(() async => throw StateError('boom'));

      expect(await service.undo(entry), UndoResult.failed);
      expect(reported, isA<StateError>());
      expect(service.contains(entry), isFalse);
      expect(await service.undo(entry), UndoResult.gone);
    });

    test('undoLast on an empty stack is gone', () async {
      expect(await UndoService().undoLast(), UndoResult.gone);
    });

    test('clear forgets everything and listeners hear about changes', () {
      final service = UndoService();
      var notified = 0;
      service.addListener(() => notified++);

      service
        ..record(() async {})
        ..record(() async {});
      expect(notified, 2);
      service.clear();
      expect(service.length, 0);
      expect(notified, 3);
      service.clear();
      expect(notified, 3, reason: 'clearing an empty stack is silent');
    });

    test('an undo started before dispose can finish after it', () async {
      final service = UndoService();
      final entry = service.record(() async {});
      final pending = service.undo(entry);
      service.dispose();
      expect(await pending, UndoResult.done);
    });

    test('rejects a non-positive capacity', () {
      expect(() => UndoService(capacity: 0), throwsAssertionError);
    });
  });

  group('expiry', () {
    test('an entry past its validity is not run and reports expired', () async {
      var now = DateTime(2026, 11, 1, 9);
      final service = UndoService(
        validity: const Duration(minutes: 10),
        clock: () => now,
      );
      var ran = false;
      final entry = service.record(() async => ran = true);

      now = now.add(const Duration(minutes: 10));
      expect(await service.undo(entry), UndoResult.expired);
      expect(ran, isFalse);
      expect(service.contains(entry), isFalse);
    });

    test('an hour-old action cannot be resurrected by undoLast', () async {
      var now = DateTime(2026, 11, 1, 9);
      final service = UndoService(clock: () => now);
      var ran = 0;
      service.record(() async => ran++);
      now = now.add(const Duration(hours: 1));

      expect(service.canUndo, isFalse);
      expect(service.length, 0);
      expect(await service.undoLast(), UndoResult.gone);
      expect(ran, 0);
    });

    test('undoLast skips an expired newer entry only when it is expired',
        () async {
      var now = DateTime(2026, 11, 1, 9);
      final service = UndoService(clock: () => now);
      final ran = <String>[];
      service.record(() async => ran.add('long'),
          validFor: const Duration(hours: 1));
      service.record(() async => ran.add('short'),
          validFor: const Duration(minutes: 1));

      now = now.add(const Duration(minutes: 5));
      expect(await service.undoLast(), UndoResult.done);
      expect(ran, ['long']);
    });

    test('an entry still inside its window runs', () async {
      var now = DateTime(2026, 11, 1, 9);
      final service = UndoService(clock: () => now);
      var ran = false;
      final entry = service.record(() async => ran = true);
      now = now.add(const Duration(minutes: 9, seconds: 59));
      expect(await service.undo(entry), UndoResult.done);
      expect(ran, isTrue);
    });

    test('listeners hear when entries expire', () {
      var now = DateTime(2026, 11, 1, 9);
      final service = UndoService(clock: () => now);
      service.record(() async {});
      var notified = 0;
      service.addListener(() => notified++);
      now = now.add(const Duration(days: 1));
      expect(service.canUndo, isFalse);
      expect(notified, 1);
    });
  });

  group('UndoGuard', () {
    test('runs the undo when the data is unchanged', () async {
      final service = UndoService();
      var ran = false;
      final entry = service.record(
        UndoGuard.ifUnchanged(
          stillMatches: UndoGuard.sameHlc(
            expected: 'h1',
            current: () async => 'h1',
          ),
          undo: () async => ran = true,
        ),
      );
      expect(await service.undo(entry), UndoResult.done);
      expect(ran, isTrue);
    });

    test('refuses, writes nothing and logs no error when the row changed',
        () async {
      Object? reported;
      final service = UndoService(onError: (e, _) => reported = e);
      var ran = false;
      final entry = service.record(
        UndoGuard.ifUnchanged(
          stillMatches: UndoGuard.sameHlc(
            expected: 'h1',
            current: () async => 'h2',
          ),
          undo: () async => ran = true,
        ),
      );
      expect(await service.undo(entry), UndoResult.refused);
      expect(ran, isFalse);
      expect(reported, isNull);
    });

    test('a row that is gone counts as changed', () async {
      final check =
          UndoGuard.sameHlc(expected: 'h1', current: () async => null);
      expect(await check(), isFalse);
    });

    test('all() needs every check', () async {
      Future<bool> yes() async => true;
      Future<bool> no() async => false;
      expect(await UndoGuard.all([yes, yes])(), isTrue);
      expect(await UndoGuard.all([yes, no])(), isFalse);
      expect(await UndoGuard.all(const [])(), isTrue);
    });
  });

  group('undoServiceProvider', () {
    test('is one instance per scope and reports failures to the reporter',
        () async {
      final reporter = ErrorReporter(sink: (_) {});
      final container = ProviderContainer(
        overrides: [errorReporterProvider.overrideWithValue(reporter)],
      );
      addTearDown(container.dispose);

      final service = container.read(undoServiceProvider);
      expect(identical(service, container.read(undoServiceProvider)), isTrue);

      final entry = service.record(() async => throw StateError('nope'));
      await service.undo(entry);

      expect(reporter.recent.single.where, 'undo');
    });
  });

  group('showUndoToast', () {
    Future<(AppHarness, List<String>)> pumpButton(
      WidgetTester tester, {
      required Future<void> Function() undo,
      String message = 'Task deleted',
      bool scope = true,
      ErrorReporter? reporter,
    }) async {
      final log = <String>[];
      final harness = await pumpApp(
        tester,
        overlayScope: scope,
        overrides: [
          if (reporter != null)
            errorReporterProvider.overrideWithValue(reporter),
        ],
        home: Consumer(
          builder: (context, ref, _) => Center(
            child: TfButton.primary(
              label: 'Delete',
              onPressed: () {
                final entry = showUndoToast(
                  context,
                  ref,
                  message: message,
                  undo: () async {
                    log.add('undo');
                    await undo();
                  },
                );
                log.add(entry == null ? 'no-entry' : 'entry');
              },
            ),
          ),
        ),
      );
      return (harness, log);
    }

    testWidgets('shows the message with Undo, and Undo runs the closure once',
        (tester) async {
      final (_, log) = await pumpButton(tester, undo: () async {});
      await tapLabel(tester, 'Delete');
      expectToast('Task deleted', action: 'Undo');

      await tapToastAction(tester, 'Undo');
      expect(log.where((e) => e == 'undo'), hasLength(1));
      expectNoToast('Task deleted');
    });

    testWidgets('a failing undo says so and reports the error', (tester) async {
      final reporter = ErrorReporter(sink: (_) {});
      await pumpButton(
        tester,
        reporter: reporter,
        undo: () async => throw StateError('db is locked'),
      );
      await tapLabel(tester, 'Delete');
      await tapToastAction(tester, 'Undo');

      expectToast('That change could not be undone.');
      // The exception text is for the developer console only.
      expect(find.textContaining('locked'), findsNothing);
      expect(reporter.recent, hasLength(1));
    });

    testWidgets('the toast leaves by itself; the entry stays undoable',
        (tester) async {
      final (harness, _) = await pumpButton(tester, undo: () async {});
      await tapLabel(tester, 'Delete');
      await letToastsExpire(tester);

      expectNoToast('Task deleted');
      expect(harness.container.read(undoServiceProvider).canUndo, isTrue);
    });

    testWidgets(
        'Undo is reachable from the keyboard: F6 into the toast, '
        'Enter activates it', (tester) async {
      final (_, log) = await pumpButton(tester, undo: () async {});
      await tapLabel(tester, 'Delete');
      expectToast('Task deleted', action: 'Undo');

      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(log.where((e) => e == 'undo'), hasLength(1));
      expectNoToast('Task deleted');
    });

    testWidgets('a stale undo is refused with a message and writes nothing',
        (tester) async {
      var stale = false;
      var wrote = false;
      await pumpApp(
        tester,
        home: Consumer(
          builder: (context, ref, _) => TfButton.primary(
            label: 'Delete',
            onPressed: () => showUndoToast(
              context,
              ref,
              message: 'Task deleted',
              undo: UndoGuard.ifUnchanged(
                stillMatches: () async => !stale,
                undo: () async => wrote = true,
              ),
            ),
          ),
        ),
      );
      await tapLabel(tester, 'Delete');
      stale = true; // the row was edited elsewhere meanwhile
      await tapToastAction(tester, 'Undo');

      expect(wrote, isFalse);
      expectToast('That item was changed since, so the undo was skipped.');
    });

    testWidgets('an expired undo says it is too late', (tester) async {
      var now = testNow;
      await pumpApp(
        tester,
        clock: () => now,
        home: Consumer(
          builder: (context, ref, _) => TfButton.primary(
            label: 'Delete',
            onPressed: () => showUndoToast(
              context,
              ref,
              message: 'Task deleted',
              undo: () async {},
              validFor: const Duration(seconds: 3),
            ),
          ),
        ),
      );
      await tapLabel(tester, 'Delete');
      now = now.add(const Duration(minutes: 1));
      await tapToastAction(tester, 'Undo');
      expectToast('It is too late to undo that.');
    });

    testWidgets('without an overlay scope nothing is recorded', (tester) async {
      final (harness, log) =
          await pumpButton(tester, undo: () async {}, scope: false);
      await tester.tap(find.text('Delete'));
      await tester.pump();

      expect(log, ['no-entry']);
      expect(harness.container.read(undoServiceProvider).canUndo, isFalse);
    });

    testWidgets(
        'an entry evicted by the bound does nothing when its toast '
        'button is pressed', (tester) async {
      final (harness, log) = await pumpButton(tester, undo: () async {});
      await tapLabel(tester, 'Delete');

      final service = harness.container.read(undoServiceProvider);
      for (var i = 0; i < service.capacity; i++) {
        service.record(() async {});
      }
      await tapToastAction(tester, 'Undo');

      expect(log.where((e) => e == 'undo'), isEmpty);
      expectNoToast('That change could not be undone.');
    });
  });
}
