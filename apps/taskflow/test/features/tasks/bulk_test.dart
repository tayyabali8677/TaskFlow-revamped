/// Selection and bulk actions (P1-T14), plus the remaining list behaviours:
/// reorder alternatives, Android gestures, error and loading states.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/core/selection/selection_controller.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/tasks/task_list_providers.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

GoRouter _router() => GoRouter(
      initialLocation: '/tasks',
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => Text('detail ${s.pathParameters['id']}'),
            ),
          ],
        ),
      ],
    );

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pump(const Duration(seconds: 12));
    });

Future<AppHarness> open(
  WidgetTester tester, {
  Future<void> Function(Seeder seed)? seed,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  List<Override> overrides = const [],
}) =>
    pumpApp(
      tester,
      router: _router(),
      seed: seed ?? (s) async => s.world(),
      platform: platform,
      size: size,
      overrides: overrides,
    );

/// Five tasks due today, in a fixed order (title sort).
Future<void> five(Seeder s) async {
  for (final n in ['A', 'B', 'C', 'D', 'E']) {
    await s.task('Task $n', dueInDays: 0);
  }
}

Future<void> sort(WidgetTester tester, String name) async {
  await tester.tap(find.textContaining('Sort:'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

Future<void> tapTitle(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pump();
}

Future<void> withKey(
  WidgetTester tester,
  LogicalKeyboardKey modifier,
  Future<void> Function() body,
) async {
  await tester.sendKeyDownEvent(modifier);
  await body();
  await tester.sendKeyUpEvent(modifier);
}

void main() {
  group('selection', () {
    tw('Ctrl+click starts selection, a plain click then toggles', (t) async {
      final app = await open(t, seed: five);
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      expect(find.textContaining('1 selected'), findsOneWidget);
      await tapTitle(t, 'Task B');
      expect(find.textContaining('2 selected'), findsOneWidget);
      await tapTitle(t, 'Task B');
      expect(find.textContaining('1 selected'), findsOneWidget);
      await app.settle();
    });

    tw('Shift+click selects the range', (t) async {
      await open(t, seed: five);
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task B'));
      await withKey(
          t, LogicalKeyboardKey.shiftLeft, () => tapTitle(t, 'Task D'));
      expect(find.textContaining('3 selected'), findsOneWidget);
    });

    tw('checkbox column appears in selection mode', (t) async {
      await open(t, seed: five);
      expect(find.bySemanticsLabel('Select Task A'), findsNothing);
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      expect(find.bySemanticsLabel('Select Task A'), findsOneWidget);
      expect(find.bySemanticsLabel('Select Task C'), findsOneWidget);
    });

    tw('Escape (the app-wide handler clears the registry) exits the mode',
        (t) async {
      final app = await open(t, seed: five);
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      expect(app.container.read(selectionRegistryProvider).clearAny(), isTrue);
      await t.pump();
      expect(find.textContaining('1 selected'), findsNothing);
    });

    tw('select all, invert and none from the bar', (t) async {
      await open(t, seed: five);
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      await t.tap(find.text('Select'));
      await t.pumpAndSettle();
      await t.tap(find.text('Invert selection'));
      await t.pumpAndSettle();
      expect(find.textContaining('4 selected'), findsOneWidget);
      await t.tap(find.text('Select'));
      await t.pumpAndSettle();
      await t.tap(find.text('Select all shown'));
      await t.pumpAndSettle();
      expect(find.textContaining('5 selected'), findsOneWidget);
    });

    tw('selection clears when the view changes', (t) async {
      await open(t, seed: five);
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      await t.tap(find.descendant(
        of: find.byType(TfTabs),
        matching: find.textContaining('Inbox'),
      ));
      await t.pump();
      expect(find.textContaining('1 selected'), findsNothing);
    });
  });

  group('bulk actions', () {
    tw('complete selected tasks and undo restores them', (t) async {
      final app = await open(t, seed: five);
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      await tapTitle(t, 'Task B');
      await t.tap(find.widgetWithText(TfButton, 'Complete'));
      await app.settle();
      // The row's exit (collapse) runs for `fast` before it is gone.
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('Task A'), findsNothing);
      expect(find.text('Task C'), findsOneWidget);
      expectToast('2 tasks completed.', action: 'Undo');
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(find.text('Task A'), findsOneWidget);
      expect(find.text('Task B'), findsOneWidget);
    });

    tw('set priority via the picker changes every selected task', (t) async {
      final app = await open(t, seed: five);
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      await tapTitle(t, 'Task B');
      await t.tap(find.widgetWithText(TfButton, 'Priority'));
      await t.pumpAndSettle();
      await t.tap(find.text('Very high').last);
      await app.settle();
      final rows = await app.write(() => app.tasks.listForProject(null));
      final high = rows.where((r) => r.priority == Priority.veryHigh);
      expect({for (final r in high) r.title}, {'Task A', 'Task B'});
      expectToast('Priority updated for 2 tasks.', action: 'Undo');
    });

    tw('delete confirms with summed counts and Undo restores', (t) async {
      final app = await open(t, seed: (s) async {
        final a = await s.task('Task A', dueInDays: 0);
        await s.subtask(a, 'x');
        await s.task('Task B', dueInDays: 0);
      });
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      await tapTitle(t, 'Task B');
      await t.tap(find.widgetWithText(TfButton, 'Delete'));
      await t.pumpAndSettle();
      expect(find.text('Delete 2 tasks?'), findsOneWidget);
      expect(find.text('Subtasks'), findsOneWidget);
      await t.tap(find.widgetWithText(TfButton, 'Delete').last);
      await app.settle();
      expect(find.text('Task A'), findsNothing);
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(find.text('Task A'), findsOneWidget);
      expect(find.text('Task B'), findsOneWidget);
    });

    tw('delete Undo skips and names a task changed since', (t) async {
      final app = await open(t, seed: (s) async {
        await s.task('Task A', dueInDays: 0);
        await s.task('Task B', dueInDays: 0);
      });
      final rows = await app.write(() => app.tasks.listForProject(null));
      final a = rows.firstWhere((r) => r.title == 'Task A');
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      await t.tap(find.widgetWithText(TfButton, 'Delete'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(TfButton, 'Delete').last);
      await app.settle();
      // The row's exit (collapse) runs for `fast` before it is gone.
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('Task A'), findsNothing);
      // Another device edits the tombstone: its stamp no longer matches.
      await app.write(() => app.db.customStatement(
          "UPDATE tasks SET hlc = 'zzzz-edited' WHERE id = '${a.id}'"));
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(find.text('Task A'), findsNothing);
      // The change is named, not hidden behind a generic refusal.
      expect(find.text('0 reverted, 1 skipped: Task A'), findsOneWidget);
    });

    tw('a failure on one task rolls back all and says why', (t) async {
      final app = await open(t, seed: five);
      final rows = await app.write(() => app.tasks.listForProject(null));
      final c = rows.firstWhere((r) => r.title == 'Task C');
      await app.write(() => app.db.customStatement(
            "CREATE TRIGGER boom BEFORE UPDATE ON tasks WHEN NEW.id = '${c.id}' "
            "BEGIN SELECT RAISE(ABORT, 'injected'); END",
          ));
      await withKey(
          t, LogicalKeyboardKey.controlLeft, () => tapTitle(t, 'Task A'));
      await tapTitle(t, 'Task C');
      await t.tap(find.widgetWithText(TfButton, 'Complete'));
      await app.settle();
      await t.pumpAndSettle();
      expect(
        find.text(
            'The change could not be saved, so none of the tasks were changed.'),
        findsOneWidget,
      );
      expect(find.text('2 tasks were not changed'), findsOneWidget);
      await t.tap(find.widgetWithText(TfButton, 'Close'));
      await t.pumpAndSettle();
      // Nothing changed, and the selection is kept for a retry.
      expect(find.text('Task A'), findsOneWidget);
      expect(find.textContaining('2 selected'), findsOneWidget);
      final after = await app.write(() => app.tasks.listForProject(null));
      expect(after.every((r) => r.status == TaskStatus.notStarted), isTrue);
    });
  });

  group('reorder alternatives', () {
    tw('Move down in the row menu reorders in manual sort', (t) async {
      final app = await open(t, seed: five);
      await sort(t, 'Manual');
      await app.settle();
      final before = t.getTopLeft(find.text('Task A')).dy;
      expect(find.byIcon(TfIcons.dragHandle), findsWidgets);
      // The menu alternative.
      final row = find.widgetWithText(TfTaskRow, 'Task A');
      await t.tapAt(t.getCenter(row), buttons: kSecondaryButton);
      await t.pumpAndSettle();
      await t.tap(find.text('Move down'));
      await app.settle();
      expect(t.getTopLeft(find.text('Task A')).dy, greaterThan(before));
    });

    tw('Alt+ArrowDown moves the focused task down', (t) async {
      final app = await open(t, seed: five);
      await sort(t, 'Manual');
      await app.settle();
      final el = t.element(find
          .descendant(
            of: find.widgetWithText(TfTaskRow, 'Task B'),
            matching: find.byType(Text),
          )
          .first);
      Focus.of(el).requestFocus();
      await t.pump();
      final before = t.getTopLeft(find.text('Task B')).dy;
      await withKey(t, LogicalKeyboardKey.altLeft, () async {
        await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      });
      await app.settle();
      expect(t.getTopLeft(find.text('Task B')).dy, greaterThan(before));
    });
  });

  group('android', () {
    tw('long press starts selection and shows a contextual bar', (t) async {
      final app = await open(
        t,
        seed: five,
        platform: TfPlatformKind.android,
        size: const Size(412, 915),
      );
      await t.longPress(find.text('Task A'));
      await app.settle();
      expect(find.textContaining('1 selected'), findsOneWidget);
      expect(find.bySemanticsLabel('Clear selection'), findsOneWidget);
      // Back exits the mode first.
      await pressBack(t);
      expect(find.textContaining('1 selected'), findsNothing);
    });

    tw('the row overflow offers every swipe action without a gesture',
        (t) async {
      final app = await open(
        t,
        seed: five,
        platform: TfPlatformKind.android,
        size: const Size(412, 915),
      );
      await t.tap(find.bySemanticsLabel('More actions').first);
      await t.pumpAndSettle();
      expect(find.text('Complete'), findsOneWidget);
      await t.tap(find.text('Complete'));
      await app.settle();
      // The row's exit (collapse) runs for `fast` before it is gone.
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('Task A'), findsNothing);
    });
  });

  group('error and loading', () {
    tw('a failed load shows a retry, never exception text', (t) async {
      var fail = true;
      await open(
        t,
        overrides: [
          taskListTasksProvider.overrideWith((ref) {
            if (fail) {
              return AsyncError(StateError('secret detail'), StackTrace.empty);
            }
            return const AsyncData(<TaskRow>[]);
          }),
        ],
      );
      expect(find.text('Could not load this screen'), findsOneWidget);
      expect(find.textContaining('secret detail'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      fail = false;
    });

    tw('loading shows a skeleton, not a false empty state', (t) async {
      await open(
        t,
        overrides: [
          taskListTasksProvider
              .overrideWith((ref) => const AsyncLoading<List<TaskRow>>()),
        ],
      );
      expect(find.byType(TfSkeletonList), findsOneWidget);
      expect(find.text('No tasks yet'), findsNothing);
    });
  });
}
