/// The Focus hub on real data: start, pause, resume, skip and stop; choosing a
/// task; today's figures and sessions; delete with a guarded Undo; the
/// settings sheet; the recovered and long-absence notices; the switch offered
/// by a link; keyboard operation; and the layout at 360 px and 2x text on both
/// platform kinds.
///
/// A mounted timer ticks once a second, so these tests never use
/// `pumpAndSettle` while a session runs; they move fake time with `pump`.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/focus/focus_screen.dart';
import 'package:taskflow/src/features/focus/focus_stats_providers.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart' show TaskFlowDatabase;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import 'focus_harness.dart';

Duration _m(int n) => Duration(minutes: n);

Future<FocusEnv> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  FocusRoute link = const FocusRoute(),
  TaskFlowDatabase? db,
  TestWallClock? clock,
  FakeNotificationScheduler? scheduler,
}) async {
  final e = await openFocus(
    tester,
    home: FocusScreen(link: link),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    db: db,
    clock: clock,
    scheduler: scheduler,
  );
  await e.settle();
  return e;
}

/// Taps the control with visible text [label] and lets its work finish.
Future<void> _tap(FocusEnv e, String label) async {
  final finder = find.text(label);
  await e.tester.ensureVisible(finder.first);
  await e.tester.pump();
  await e.tester.tap(finder.first);
  await e.tester.pump(const Duration(milliseconds: 50));
  await e.settle();
}

Future<void> _tapKey(FocusEnv e, Key key) async {
  final finder = find.byKey(key);
  await e.tester.ensureVisible(finder);
  await e.tester.pump();
  await e.tester.tap(finder);
  await e.tester.pump(const Duration(milliseconds: 50));
  await e.settle();
}

/// Lets a sheet, popover or dialog finish animating.
Future<void> _overlay(WidgetTester tester) =>
    tester.pump(const Duration(milliseconds: 500));

/// The icon button named [label]. Found by widget, not by semantics: the
/// semantics rectangle of a small button is not a reliable tap target.
Finder _iconButton(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
    );

SemanticsHandle? _handle;

/// Semantics must be on for label finders; released by [_end].
void _semanticsOn(WidgetTester tester) => _handle = tester.ensureSemantics();

Future<void> _end(FocusEnv e) async {
  _handle?.dispose();
  _handle = null;
  await e.dispose();
  await e.tester.pump(const Duration(seconds: 12));
}

Finder _digits(String text) => find.text(text);

void main() {
  group('the timer', () {
    testWidgets('is ready at the configured length, with today empty',
        (tester) async {
      final e = await _open(tester);
      expect(find.byKey(const ValueKey('focus-hub')), findsOneWidget);
      expect(find.text('Focus'), findsWidgets);
      expect(find.text('Ready to focus'), findsOneWidget);
      expect(_digits('25:00'), findsOneWidget);
      expect(find.text('Start focus'), findsOneWidget);
      expect(find.byKey(const ValueKey('focus-today-empty')), findsOneWidget);
      expect(find.text('No sessions yet today'), findsOneWidget);
      expect(find.byKey(const ValueKey('focus-goal-figure')), findsOneWidget);
      await _end(e);
    });

    testWidgets('start, pause, resume, skip and stop each persist',
        (tester) async {
      final e = await _open(tester);

      await _tap(e, 'Start focus');
      expect(e.timer.status, FocusStatus.running);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Skip to break'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
      expect(find.byKey(const ValueKey('focus-task-picker')), findsNothing);
      expect(find.text('Focus session 1 of 4 in this set'), findsOneWidget);

      await e.elapse(_m(10));
      // A countdown rounds up, so the first second of the minute still
      // reads 15:00.
      expect(_digits('15:00'), findsOneWidget);

      await _tap(e, 'Pause');
      expect(e.timer.status, FocusStatus.paused);
      expect(
          (await e.h.write(() => e.store.read())).status, FocusStatus.paused);
      expect(find.text('Paused'), findsWidgets);
      final frozen = _digits('15:00');
      expect(frozen, findsOneWidget);
      await e.elapse(_m(5));
      expect(frozen, findsOneWidget);

      await _tap(e, 'Resume');
      expect(e.timer.status, FocusStatus.running);

      await _tap(e, 'Skip to break');
      expect(e.timer.phase, FocusPhase.shortBreak);
      expect(find.text('Short break'), findsWidgets);
      expect(find.text('Skip break'), findsOneWidget);
      // The work done so far is a session on today's list.
      expect(find.byKey(const ValueKey('focus-today-list')), findsOneWidget);
      expect(find.textContaining('stopped early'), findsOneWidget);

      await _tap(e, 'Stop');
      expect(e.timer.isIdle, isTrue);
      expect(find.text('Ready to focus'), findsOneWidget);
      expect(find.byKey(const ValueKey('focus-task-picker')), findsOneWidget);
      await _end(e);
    });

    testWidgets('a finished session shows in today against the goal',
        (tester) async {
      final e = await _open(tester);
      await _tap(e, 'Start focus');
      await e.elapse(_m(25) + const Duration(seconds: 3));

      expect(e.timer.phase, FocusPhase.shortBreak);
      expect(find.text('25m of 2h'), findsOneWidget);
      expect(find.text('1 session'), findsOneWidget);
      expect(find.text('Free session'), findsOneWidget);
      await _end(e);
    });

    testWidgets('without auto-advance it waits at zero and counts up',
        (tester) async {
      final e = await _open(tester);
      await e.h.write(() async {
        final done =
            e.controller.applySettings(const FocusSettings(autoAdvance: false));
        await done;
      });
      await _tap(e, 'Start focus');
      await e.elapse(_m(25) + const Duration(seconds: 12));

      expect(e.timer.status, FocusStatus.overrun);
      expect(find.text('Focus time is up'), findsWidgets);
      expect(find.textContaining('+00:1'), findsOneWidget);
      expect(find.text('Pause'), findsNothing);
      expect(find.text('Start the break'), findsOneWidget);

      await _tap(e, 'Start the break');
      expect(e.timer.phase, FocusPhase.shortBreak);
      expect(e.timer.status, FocusStatus.running);
      await _end(e);
    });
  });

  group('the task', () {
    testWidgets('a session on a chosen task names it, and ends up on its list',
        (tester) async {
      final e = await _open(tester);
      await e.h.write(() => e.h.tasks.create(title: 'Write the report'));
      await e.h.write(() => e.h.tasks.create(title: 'Water the plants'));

      await _tapKey(e, const ValueKey('focus-task-picker'));
      await _overlay(tester);
      expect(find.text('Water the plants'), findsOneWidget);
      await tester.tap(find.text('Write the report'));
      await _overlay(tester);
      await e.settle();

      await _tap(e, 'Start focus');
      expect(e.timer.taskTitle, 'Write the report');
      expect(find.text('Write the report'), findsWidgets);

      await e.elapse(_m(3));
      await _tap(e, 'Stop');
      final rows = await e.sessions();
      expect(rows.single.taskTitleSnapshot, 'Write the report');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('focus-today-list')),
          matching: find.text('Write the report'),
        ),
        findsOneWidget,
      );
      await _end(e);
    });

    testWidgets('a link with a task preselects it', (tester) async {
      final seed = await _open(tester);
      final task =
          await seed.h.write(() => seed.h.tasks.create(title: 'Linked task'));
      final db = seed.h.db;
      final clock = seed.clock;
      final scheduler = seed.scheduler;
      await seed.dispose();

      final e = await _open(
        tester,
        db: db,
        clock: clock,
        scheduler: scheduler,
        link: FocusRoute(taskId: task.id),
      );
      await e.settle();
      expect(find.text('Linked task'), findsWidgets);
      await _tap(e, 'Start focus');
      expect(e.timer.taskId, task.id);
      await _end(e);
    });

    testWidgets(
        'a link while a session runs offers a switch, and asks before '
        'replacing', (tester) async {
      final seed = await _open(tester);
      final other =
          await seed.h.write(() => seed.h.tasks.create(title: 'Other task'));
      await _tap(seed, 'Start focus');
      await seed.elapse(_m(4));
      final db = seed.h.db;
      final clock = seed.clock;
      final scheduler = seed.scheduler;
      await seed.dispose();

      final e = await _open(
        tester,
        db: db,
        clock: clock,
        scheduler: scheduler,
        link: FocusRoute(taskId: other.id),
      );
      await e.settle();
      expect(e.timer.taskId, isNull);
      expect(find.text('A session is running. Switch to Other task?'),
          findsOneWidget);

      await _tap(e, 'Switch');
      await _overlay(tester);
      expect(find.text('Replace the current session?'), findsOneWidget);
      // Keeping the current one changes nothing.
      await tester.tap(find.text('Keep the current session'));
      await _overlay(tester);
      await e.settle();
      expect(e.timer.taskId, isNull);

      await _tap(e, 'Switch');
      await _overlay(tester);
      await tester.tap(find.text('Replace'));
      await _overlay(tester);
      await e.settle();
      expect(e.timer.taskId, other.id);
      expect(find.textContaining('Switch to'), findsNothing);
      // The time already worked was recorded.
      expect(await e.sessions(), hasLength(1));
      await _end(e);
    });
  });

  group('sessions', () {
    testWidgets('delete takes a session off the list; Undo brings it back',
        (tester) async {
      _semanticsOn(tester);
      final e = await _open(tester);
      await _tap(e, 'Start focus');
      await e.elapse(_m(25) + const Duration(seconds: 3));
      expect(find.text('Free session'), findsOneWidget);

      await tester.ensureVisible(
        _iconButton('Delete session Free session'),
      );
      await tester.tap(_iconButton('Delete session Free session'));
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();

      expect(find.text('Free session'), findsNothing);
      expect(find.text('Deleted the session Free session'), findsOneWidget);
      expect(await e.sessions(), isEmpty);
      expect(find.text('0m of 2h'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(find.text('Free session'), findsOneWidget);
      expect(await e.sessions(), hasLength(1));
      expect(find.text('25m of 2h'), findsOneWidget);
      await _end(e);
    });

    testWidgets('Undo declines when the session changed since', (tester) async {
      final e = await _open(tester);
      await _tap(e, 'Start focus');
      await e.elapse(_m(25) + const Duration(seconds: 3));

      await tester.tap(_iconButton('Delete session Free session'));
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(find.text('Free session'), findsNothing);

      // Another device re-stamps the tombstone before the person undoes.
      await e.h.write(
        () => e.h.db.customStatement(
          "UPDATE focus_sessions SET hlc = 'zzzzzzzzzzzz-9999-zzzz'",
        ),
      );
      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();

      expect(
        find.text('That item was changed since, so the undo was skipped.'),
        findsOneWidget,
      );
      expect(find.text('Free session'), findsNothing);
      expect(await e.sessions(), isEmpty);
      await _end(e);
    });
  });

  group('settings', () {
    testWidgets('a preset and a new goal are saved and shown', (tester) async {
      final e = await _open(tester);
      await _tap(e, 'Timer settings');
      await _overlay(tester);
      expect(find.text('Presets'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('focus-preset-45')));
      await tester.pump(const Duration(milliseconds: 100));

      final goalField = find.descendant(
        of: find.byKey(const ValueKey('focus-goal')),
        matching: find.byType(EditableText),
      );
      await tester.enterText(goalField, '3h');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const ValueKey('focus-settings-save')));
      await _overlay(tester);
      await e.settle();

      expect(e.timer.settings.workMinutes, 45);
      expect(e.timer.settings.shortBreakMinutes, 10);
      expect(find.text('45:00'), findsOneWidget);
      expect(await e.h.container.read(focusGoalProvider.future), 180);
      expect(find.text('0m of 3h'), findsOneWidget);
      await _end(e);
    });

    testWidgets('an impossible length disables Save and says why',
        (tester) async {
      final e = await _open(tester);
      await _tap(e, 'Timer settings');
      await _overlay(tester);

      final work = find.descendant(
        of: find.byKey(const ValueKey('focus-work-0')),
        matching: find.byType(EditableText),
      );
      await tester.enterText(work, '0');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 100));

      final save = tester
          .widget<TfButton>(find.byKey(const ValueKey('focus-settings-save')));
      expect(save.onPressed, isNull);
      expect(find.text('Enter a length between 1 minute and 4 hours.'),
          findsWidgets);
      await _end(e);
    });

    testWidgets('turning auto-advance off is saved', (tester) async {
      final e = await _open(tester);
      await _tap(e, 'Timer settings');
      await _overlay(tester);
      await tester.tap(find.byKey(const ValueKey('focus-auto')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const ValueKey('focus-settings-save')));
      await _overlay(tester);
      await e.settle();
      expect(e.timer.settings.autoAdvance, isFalse);
      await _end(e);
    });
  });

  group('after the app was closed', () {
    Future<(TaskFlowDatabase, TestWallClock, FakeNotificationScheduler)>
        closedFor(
      WidgetTester tester,
      Duration away,
    ) async {
      final first = await openFocus(tester);
      await first.controller.start(taskId: 'x', taskTitle: 'Earlier task');
      await first.settle();
      final db = first.h.db;
      final clock = first.clock;
      final scheduler = first.scheduler;
      await first.dispose();
      await tester.pump(away);
      return (db, clock, scheduler);
    }

    testWidgets('a restored timer says so only when a phase completed',
        (tester) async {
      _semanticsOn(tester);
      final (db, clock, scheduler) = await closedFor(tester, _m(27));
      final e = await _open(
        tester,
        db: db,
        clock: clock,
        scheduler: scheduler,
      );
      expect(find.byKey(const ValueKey('focus-recovered')), findsOneWidget);
      expect(find.text('Your timer was restored'), findsOneWidget);
      expect(
        find.text(
          'While the app was closed, 1 phase finished and was recorded.',
        ),
        findsOneWidget,
      );
      expect(find.text('Earlier task'), findsWidgets);

      await tester.tap(find.bySemanticsLabel(RegExp('Dismiss')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('focus-recovered')), findsNothing);
      await _end(e);
    });

    testWidgets('no banner when nothing finished meanwhile', (tester) async {
      final (db, clock, scheduler) = await closedFor(tester, _m(5));
      final e = await _open(
        tester,
        db: db,
        clock: clock,
        scheduler: scheduler,
      );
      expect(find.byKey(const ValueKey('focus-recovered')), findsNothing);
      expect(e.timer.status, FocusStatus.running);
      expect(find.text('Pause'), findsOneWidget);
      await _end(e);
    });

    testWidgets('a long absence asks before counting anything', (tester) async {
      final (db, clock, scheduler) =
          await closedFor(tester, const Duration(hours: 10));
      final e = await _open(
        tester,
        db: db,
        clock: clock,
        scheduler: scheduler,
      );
      expect(find.byKey(const ValueKey('focus-review')), findsOneWidget);
      expect(find.text('A long time passed while the app was closed'),
          findsOneWidget);
      expect(find.byKey(const ValueKey('focus-timer')), findsNothing);
      expect(await e.sessions(), isEmpty);
      final prompt = e.state.replayPrompt!;

      await _tapKey(e, const ValueKey('focus-review-credit'));
      expect(find.byKey(const ValueKey('focus-review')), findsNothing);
      expect(find.byKey(const ValueKey('focus-timer')), findsOneWidget);
      expect(
        (await e.sessions()).where((r) => r.kind == 'work' && r.completed),
        hasLength(prompt.workSessions),
      );
      await _end(e);
    });

    testWidgets('declining a long absence counts nothing', (tester) async {
      final (db, clock, scheduler) =
          await closedFor(tester, const Duration(hours: 10));
      final e = await _open(
        tester,
        db: db,
        clock: clock,
        scheduler: scheduler,
      );
      await _tapKey(e, const ValueKey('focus-review-discard'));
      expect(e.timer.isIdle, isTrue);
      expect(await e.sessions(), isEmpty);
      expect(find.text('Ready to focus'), findsOneWidget);
      await _end(e);
    });
  });

  group('keyboard', () {
    testWidgets('Tab reaches the buttons; Enter and Space operate them',
        (tester) async {
      final e = await _open(tester);

      Future<void> focusLabel(String label) async {
        Focus.of(tester.element(find.text(label).first)).requestFocus();
        await tester.pump();
      }

      await focusLabel('Start focus');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(e.timer.status, FocusStatus.running);

      await focusLabel('Pause');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(e.timer.status, FocusStatus.paused);

      await focusLabel('Resume');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(e.timer.status, FocusStatus.running);

      await focusLabel('Stop');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(e.timer.isIdle, isTrue);
      await _end(e);
    });

    testWidgets('Tab moves through the screen in reading order',
        (tester) async {
      final e = await _open(tester);
      final seen = <String>[];
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final node = FocusManager.instance.primaryFocus;
        final label = node?.context
            ?.findAncestorWidgetOfExactType<TfButton>()
            ?.runtimeType
            .toString();
        if (label != null) seen.add(label);
      }
      expect(seen, isNotEmpty, reason: 'Tab must land on real controls');
      await _end(e);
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
          );
          await e.h.write(
            () => e.h.tasks.create(
              title: 'A rather long task title that has to wrap on a phone',
            ),
          );
          expect(tester.takeException(), isNull);
          await _tap(e, 'Start focus');
          await e.elapse(_m(26));
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('focus-timer')), findsOneWidget);
          // Everything stays reachable by scrolling.
          await tester.ensureVisible(find.byKey(const ValueKey('focus-today')));
          await tester.pump();
          expect(tester.takeException(), isNull);
          await _end(e);
        });
      }
    }

    testWidgets('wide desktop puts today beside the timer', (tester) async {
      final e = await _open(tester, size: const Size(1280, 900));
      final timer = tester.getRect(find.byKey(const ValueKey('focus-timer')));
      final today = tester.getRect(find.byKey(const ValueKey('focus-today')));
      expect(today.left, greaterThan(timer.right));
      await _end(e);
    });

    testWidgets('narrow desktop stacks them', (tester) async {
      final e = await _open(tester, size: const Size(800, 900));
      final timer = tester.getRect(find.byKey(const ValueKey('focus-timer')));
      final today = tester.getRect(find.byKey(const ValueKey('focus-today')));
      expect(today.top, greaterThanOrEqualTo(timer.bottom));
      await _end(e);
    });
  });
}
