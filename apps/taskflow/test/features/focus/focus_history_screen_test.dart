/// Focus history on real data: sessions grouped by day with totals, ranges,
/// the best day and the per-task totals, delete with a guarded Undo, the
/// route, and the layout at 360 px and 2x text on both platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/focus/focus_history_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import 'focus_harness.dart';

/// Today in the harness: Monday 2 November 2026.
final LocalDate _today = LocalDate(2026, 11, 2);

Future<FocusEnv> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(FocusEnv e)? seed,
}) async {
  // Seed first, with the controller not yet loaded: sessions are plain rows.
  final e = await openFocus(
    tester,
    home: const FocusHistoryScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
  );
  if (seed != null) {
    await seed(e);
    await e.h.settle();
  }
  return e;
}

/// Records one finished focus session on [date] starting at [hour].
Future<void> _session(
  FocusEnv e,
  LocalDate date,
  int hour, {
  int seconds = 1500,
  String? taskId,
  String? title,
  bool completed = true,
  String kind = 'work',
}) async {
  final start =
      DateTime(date.year, date.month, date.day, hour).millisecondsSinceEpoch;
  await e.h.write(
    () => e.h.container.read(focusSessionRepositoryProvider).append(
          FocusRecord(
            id: FocusRecord.idFor(
              start,
              taskId,
              FocusPhase.tryFromDb(kind)!,
            ),
            kind: FocusPhase.tryFromDb(kind)!,
            taskId: taskId,
            taskTitle: title,
            startedAtMs: start,
            endedAtMs: start + seconds * 1000,
            plannedSeconds: 1500,
            actualSeconds: seconds,
            completed: completed,
            localDate: date,
          ),
        ),
  );
}

/// The icon button named [label]. Found by widget, not by semantics: the
/// semantics rectangle of a small button is not a reliable tap target.
Finder _iconButton(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
    );

Future<void> _end(FocusEnv e) async {
  await e.dispose();
  await e.tester.pump(const Duration(seconds: 12));
}

void main() {
  group('the list', () {
    testWidgets('groups by day, newest first, with a total per day',
        (tester) async {
      final e = await _open(tester, seed: (e) async {
        await _session(e, _today, 9, taskId: 'a', title: 'Write the report');
        await _session(e, _today, 10,
            taskId: 'b', title: 'Water the plants', seconds: 1500);
        await _session(e, _today.addDays(-1), 14, seconds: 3000);
        await _session(e, _today, 9,
            kind: 'short_break', seconds: 300); // breaks are not listed
      });
      await e.settle();

      expect(find.text('Focus history'), findsOneWidget);
      // Newest day first.
      final today =
          tester.getTopLeft(find.byKey(ValueKey('focus-day-$_today')));
      final before = tester.getTopLeft(
        find.byKey(ValueKey('focus-day-${_today.addDays(-1)}')),
      );
      expect(today.dy, lessThan(before.dy));
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('focus-day-total-$_today')))
            .data,
        '50m in 2 sessions',
      );
      expect(find.text('50m in 1 session'), findsOneWidget);
      // Newest session first inside a day.
      expect(
        tester.getTopLeft(find.text('Water the plants').last).dy,
        lessThan(tester.getTopLeft(find.text('Write the report').last).dy),
      );
      await _end(e);
    });

    testWidgets('totals, best day, streak and time by task', (tester) async {
      final e = await _open(tester, seed: (e) async {
        await _session(e, _today, 9, taskId: 'a', title: 'Write the report');
        await _session(e, _today, 10, taskId: 'a', title: 'Write the report');
        await _session(e, _today.addDays(-1), 14, seconds: 3000);
        await _session(e, _today.addDays(-3), 9,
            taskId: 'b', title: 'Water the plants', seconds: 600);
      });
      await e.settle();

      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('focus-history-total')))
            .data,
        '1h 50m, 4 sessions',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('focus-history-best')))
            .data,
        '50m on Mon, Nov 2',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('focus-history-streak')))
            .data,
        'Focus streak: day 2',
      );
      final byTask = find.byKey(const ValueKey('focus-history-by-task'));
      expect(
        find.descendant(of: byTask, matching: find.text('Write the report')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: byTask, matching: find.text('Free sessions')),
        findsOneWidget,
      );
      await _end(e);
    });

    testWidgets('the range decides what is listed', (tester) async {
      final e = await _open(tester, seed: (e) async {
        await _session(e, _today, 9, title: 'Recent', taskId: 'a');
        await _session(e, _today.addDays(-20), 9, title: 'Older', taskId: 'b');
      });
      await e.settle();

      expect(find.text('Recent'), findsWidgets);
      expect(find.text('Older'), findsNothing);

      await tester.tap(find.text('30 days'));
      await tester.pump(const Duration(milliseconds: 100));
      await e.settle();
      expect(find.text('Older'), findsWidgets);
      await _end(e);
    });

    testWidgets('empty states say what is missing', (tester) async {
      final e = await _open(tester);
      await e.settle();
      expect(find.text('Nothing in this range'), findsOneWidget);
      await tester.tap(find.text('90 days'));
      await tester.pump(const Duration(milliseconds: 100));
      await e.settle();
      expect(find.text('No focus sessions yet'), findsOneWidget);
      await _end(e);
    });
  });

  group('delete', () {
    testWidgets('removes a session, updates the totals, and Undo restores it',
        (tester) async {
      final e = await _open(tester, seed: (e) async {
        await _session(e, _today, 9, taskId: 'a', title: 'Write the report');
        await _session(e, _today, 10, taskId: 'b', title: 'Water the plants');
      });
      await e.settle();
      expect(find.text('50m in 2 sessions'), findsOneWidget);

      await tester.tap(
        _iconButton('Delete session Write the report'),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(find.text('25m in 1 session'), findsOneWidget);
      expect(
        find.text('Deleted the session Write the report'),
        findsOneWidget,
      );

      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(find.text('50m in 2 sessions'), findsOneWidget);
      expect(await e.sessions(), hasLength(2));
      await _end(e);
    });

    testWidgets('a restored session reaches the streak again', (tester) async {
      final e = await _open(tester, seed: (e) async {
        await _session(e, _today, 9, taskId: 'a', title: 'Only one');
      });
      await e.settle();
      expect(find.text('Focus streak: day 1'), findsOneWidget);

      await tester.tap(_iconButton('Delete session Only one'));
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(find.text('Nothing in this range'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(find.text('Focus streak: day 1'), findsOneWidget);
      await _end(e);
    });
  });

  group('route', () {
    testWidgets('/focus/history opens inside the shell and goes back to Focus',
        (tester) async {
      final router = buildAppRouter(initialLocation: '/focus/history');
      addTearDown(router.dispose);
      final h = await pumpApp(
        tester,
        router: router,
        size: const Size(1280, 900),
      );
      await h.settle();
      expect(find.text('Focus history'), findsOneWidget);
      expect(find.text('Today'), findsWidgets); // the sidebar is in place

      await tester.tap(_iconButton('Back to Focus'));
      await tester.pump(const Duration(milliseconds: 300));
      await h.settle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/focus');
      expect(find.text('Ready to focus'), findsOneWidget);
      await h.dispose();
      await tester.pump(const Duration(seconds: 12));
    });
  });

  group('narrow and large text', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            '360 px wide at 2x text, ${platform.name}, ${brightness.name}',
            (tester) async {
          final e = await _open(
            tester,
            platform: platform,
            size: const Size(360, 740),
            textScale: 2,
            brightness: brightness,
            seed: (e) async {
              await _session(e, _today, 9,
                  taskId: 'a',
                  title: 'A rather long task title that has to wrap');
              await _session(e, _today.addDays(-2), 9, seconds: 4000);
            },
          );
          await e.settle();
          expect(tester.takeException(), isNull);
          expect(find.byType(TfSegmentedControl<int>), findsOneWidget);
          await _end(e);
        });
      }
    }
  });
}
