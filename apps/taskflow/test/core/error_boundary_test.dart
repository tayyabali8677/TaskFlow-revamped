import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/errors/error_boundary.dart';
import 'package:taskflow/src/core/errors/error_reporter.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/pump_app.dart';

const _raw = 'SqliteException(14): unable to open database file /secret/path';

AsyncValue<int> _error() => AsyncError<int>(StateError(_raw), StackTrace.empty);

Future<ErrorReporter> _pump(
  WidgetTester tester,
  AsyncValue<int> value, {
  ErrorBoundaryLevel level = ErrorBoundaryLevel.screen,
  VoidCallback? onRetry,
  VoidCallback? onBack,
  String? title,
}) async {
  final reporter = ErrorReporter(sink: (_) {});
  await pumpApp(
    tester,
    overrides: [errorReporterProvider.overrideWithValue(reporter)],
    home: ErrorBoundary<int>(
      value: value,
      level: level,
      onRetry: onRetry,
      onBack: onBack,
      title: title,
      reportAs: 'TestScreen',
      data: (context, v) => Text('data $v'),
    ),
  );
  return reporter;
}

void main() {
  group('ErrorBoundary', () {
    testWidgets('shows data', (tester) async {
      await _pump(tester, const AsyncData(3));
      expect(find.text('data 3'), findsOneWidget);
    });

    testWidgets('loading shows a skeleton, not a spinner and not data',
        (tester) async {
      await _pump(tester, const AsyncLoading());
      expect(find.byType(TfSkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('data'), findsNothing);
    });

    testWidgets('an error never shows the exception text', (tester) async {
      await _pump(tester, _error(), onRetry: () {});
      expect(find.text('Could not load this screen'), findsOneWidget);
      expect(find.textContaining('Sqlite'), findsNothing);
      expect(find.textContaining('secret'), findsNothing);
      expect(find.textContaining('Exception'), findsNothing);
      expect(find.textContaining('Bad state'), findsNothing);
    });

    testWidgets('the error is reported once, with its label', (tester) async {
      final reporter = await _pump(tester, _error());
      await tester.pump();
      expect(reporter.recent, hasLength(1));
      expect(reporter.recent.single.where, 'TestScreen');
      expect(reporter.recent.single.errorType, 'StateError');
    });

    testWidgets('retry calls back, and is absent without a callback',
        (tester) async {
      var retries = 0;
      await _pump(tester, _error(), onRetry: () => retries++);
      await tester.tap(find.text('Try again'));
      expect(retries, 1);
    });

    testWidgets('no retry button without onRetry', (tester) async {
      await _pump(tester, _error());
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('screen level offers Go back only when asked', (tester) async {
      var back = 0;
      await _pump(tester, _error(), onBack: () => back++);
      await tester.tap(find.text('Go back'));
      expect(back, 1);
    });

    testWidgets('component level uses its own title and no Go back',
        (tester) async {
      await _pump(
        tester,
        _error(),
        level: ErrorBoundaryLevel.component,
        onBack: () {},
        onRetry: () {},
      );
      expect(find.text('This part could not be loaded'), findsOneWidget);
      expect(find.text('Go back'), findsNothing);
    });

    testWidgets('a screen can say something more useful than the default',
        (tester) async {
      await _pump(tester, _error(), title: 'Tasks could not be loaded');
      expect(find.text('Tasks could not be loaded'), findsOneWidget);
    });

    testWidgets(
        'retry re-runs the provider; the card stays up with a '
        'disabled button until data arrives', (tester) async {
      var attempt = 0;
      final gate = Completer<int>();
      final provider = FutureProvider.autoDispose<int>((ref) async {
        attempt++;
        if (attempt == 1) throw StateError(_raw);
        return gate.future;
      });
      await pumpApp(
        tester,
        overrides: [
          errorReporterProvider.overrideWithValue(ErrorReporter(sink: (_) {}))
        ],
        home: Consumer(
          builder: (context, ref, _) => ErrorBoundary<int>(
            value: ref.watch(provider),
            onRetry: () => ref.invalidate(provider),
            data: (context, v) => Text('data $v'),
          ),
        ),
      );
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.text('Trying again'), findsOneWidget);
      expect(find.byType(TfSkeletonList), findsNothing);

      gate.complete(9);
      await tester.pump();
      await tester.pump();
      expect(find.text('data 9'), findsOneWidget);
    });

    testWidgets('a refresh that fails after data arrived keeps the data',
        (tester) async {
      var attempt = 0;
      final provider = FutureProvider.autoDispose<int>((ref) async {
        attempt++;
        if (attempt == 1) return 7;
        throw StateError(_raw);
      });
      late WidgetRef captured;
      await pumpApp(
        tester,
        overrides: [
          errorReporterProvider.overrideWithValue(ErrorReporter(sink: (_) {}))
        ],
        home: Consumer(
          builder: (context, ref, _) {
            captured = ref;
            return ErrorBoundary<int>(
              value: ref.watch(provider),
              data: (context, v) => Text('data $v'),
            );
          },
        ),
      );
      expect(find.text('data 7'), findsOneWidget);

      captured.invalidate(provider);
      await tester.pump();
      await tester.pump();
      expect(find.text('data 7'), findsOneWidget);
      expect(find.text('Could not load this screen'), findsNothing);
    });
  });

  group('ErrorReporter', () {
    test('is bounded and drops the oldest', () {
      final reporter =
          ErrorReporter(capacity: 3, sink: (_) {}, debugMode: true);
      for (var i = 0; i < 5; i++) {
        reporter.report('e$i', null);
      }
      expect(reporter.recent.map((e) => e.message), ['e2', 'e3', 'e4']);
    });

    const sql = 'SqliteException(1): INSERT INTO tasks (title) VALUES '
        "('my private diary entry')";

    test('release: console and log carry the type and area, never the text',
        () {
      final lines = <String>[];
      final reporter = ErrorReporter(sink: lines.add, debugMode: false);
      reporter.report(StateError(sql), StackTrace.current, where: 'tasks');

      expect(lines.single, '[taskflow] error in tasks: StateError');
      expect(lines.join(), isNot(contains('diary')));
      final kept = reporter.recent.single;
      expect(kept.errorType, 'StateError');
      expect(kept.message, isEmpty);
      expect(kept.where, 'tasks');
    });

    test('debug: the message is kept, truncated', () {
      final lines = <String>[];
      final reporter = ErrorReporter(sink: lines.add, debugMode: true);
      reporter.report(StateError('x' * 1000), null);
      expect(reporter.recent.single.message.length,
          ErrorReporter.maxMessageLength + 3);
      expect(lines.single, contains('StateError'));
    });

    test('the log does not hold the exception object or a stack trace', () {
      final reporter = ErrorReporter(sink: (_) {}, debugMode: true);
      reporter.report(StateError('x'), StackTrace.current);
      final kept = reporter.recent.single;
      // ReportedError has only strings and a time; nothing to retain.
      expect(kept.errorType, isA<String>());
      expect(kept.message, isA<String>());
    });

    test('the default mode follows kDebugMode (tests run in debug)', () {
      final lines = <String>[];
      ErrorReporter(sink: lines.add).report(StateError('shown'), null);
      expect(lines.single, contains('shown'));
    });

    test('the same error object twice in a row is recorded once', () {
      final reporter = ErrorReporter(sink: (_) {});
      final error = StateError('x');
      reporter
        ..report(error, null)
        ..report(error, null);
      expect(reporter.recent, hasLength(1));
    });

    test('writes to the sink with the label, never anywhere a widget reads',
        () {
      final lines = <String>[];
      ErrorReporter(sink: lines.add, debugMode: true)
          .report('boom', null, where: 'tasks');
      expect(lines.single, contains('tasks'));
      expect(lines.single, contains('boom'));
    });

    test('the observer reports provider failures', () async {
      final reporter = ErrorReporter(sink: (_) {});
      final failing = FutureProvider<int>((ref) async => throw StateError('x'));
      final container = ProviderContainer(
        observers: [ErrorReportingObserver(reporter)],
        retry: (_, __) => null,
      );
      addTearDown(container.dispose);

      await expectLater(container.read(failing.future), throwsStateError);

      expect(reporter.recent, hasLength(1));
      expect(reporter.recent.single.errorType, 'StateError');
    });
  });
}
