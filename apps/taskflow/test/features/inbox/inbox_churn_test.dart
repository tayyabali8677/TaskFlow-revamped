/// Inbox audit follow-ups: triage buttons act on the task they were showing
/// after the list churns, and bulk triage is all-or-nothing.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/inbox/inbox_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';

GoRouter _router() => GoRouter(
      initialLocation: '/inbox',
      routes: [
        GoRoute(
          path: '/inbox',
          builder: (_, __) => const Scaffold(body: InboxScreen()),
        ),
      ],
    );

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pump(const Duration(seconds: 15));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

Finder k(String key) => find.byKey(ValueKey(key));

/// Three inbox tasks; returns them by title.
Future<(AppHarness, Map<String, TaskRow>)> open(
  WidgetTester t, {
  Size size = const Size(1280, 900),
  TfPlatformKind platform = TfPlatformKind.desktop,
}) async {
  final made = <String, TaskRow>{};
  final router = _router();
  addTearDown(router.dispose);
  final app = await pumpApp(
    t,
    router: router,
    size: size,
    platform: platform,
    seed: (s) async {
      for (final title in ['Alpha', 'Bravo', 'Charlie']) {
        made[title] = await s.task(title);
      }
    },
  );
  await app.settle();
  await t.pumpAndSettle();
  return (app, made);
}

Future<List<TaskRow>> allRows(AppHarness app) async {
  final rows = await app.write(() => app.tasks.listForProject(null));
  return rows.toList()..sort((a, b) => a.id.compareTo(b.id));
}

Future<void> failUpdateOf(AppHarness app, String id) => app.write(
      () => app.db.customStatement(
        "CREATE TRIGGER boom BEFORE UPDATE ON tasks WHEN NEW.id = '$id' "
        "BEGIN SELECT RAISE(ABORT, 'injected'); END",
      ),
    );

Future<void> selectAll(WidgetTester t, AppHarness app) async {
  await t.tap(find.widgetWithText(TfTaskRow, 'Charlie'));
  await t.pump();
  // The row opens in the pane; select through the keyboard.
  final el = t.element(find
      .descendant(
        of: find.widgetWithText(TfTaskRow, 'Charlie'),
        matching: find.byType(Text),
      )
      .first);
  Focus.of(el).requestFocus();
  await t.pump();
  for (var i = 0; i < 3; i++) {
    await t.sendKeyEvent(LogicalKeyboardKey.keyX);
    await t.pump();
    if (i < 2) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pump();
    }
  }
  await app.settle();
  expect(find.textContaining('3 selected'), findsWidgets);
}

void main() {
  group('triage buttons after list churn', () {
    tw(
        'the task being sorted completing elsewhere: the pane never shows one '
        'task and acts on another', (t) async {
      final (app, made) = await open(t);
      await t.tap(find.widgetWithText(TfTaskRow, 'Bravo'));
      await app.settle();
      expect(k('triage-${made['Bravo']!.id}'), findsOneWidget);

      await app.write(() => app.tasks.setStatus(
            made['Bravo']!.id,
            TaskStatus.completed,
          ));
      // The gone task is not a target any more. Whatever the pane shows now
      // is one single task, titled as such, and the buttons act on it.
      expect(k('triage-${made['Bravo']!.id}'), findsNothing);
      final shown = [
        for (final e in made.entries)
          if (k('triage-${e.value.id}').evaluate().isNotEmpty) e.key,
      ];
      expect(shown.length, lessThanOrEqualTo(1));
      if (shown.isEmpty) {
        expect(find.text('Choose a task to sort it.'), findsOneWidget);
      } else {
        expect(
          find.descendant(
            of: k('triage-pane'),
            matching: find.text(shown.single),
          ),
          findsOneWidget,
        );
        await t.tap(k('triage-today'));
        await app.settle();
        final rows = await allRows(app);
        expect(
          [
            for (final r in rows)
              if (r.dueDate == testToday) r.title
          ],
          shown,
        );
      }
    });

    tw('a new capture on top does not retarget the pane', (t) async {
      final (app, made) = await open(t);
      // The default target is the first row; remember which one that is.
      final shown = [
        for (final e in made.entries)
          if (k('triage-${e.value.id}').evaluate().isNotEmpty) e.value,
      ].single;
      await app.write(() => app.tasks.create(title: 'Fresh capture'));
      expect(k('triage-${shown.id}'), findsOneWidget);
      await t.tap(k('triage-today'));
      await app.settle();
      final rows = await allRows(app);
      expect(
        [
          for (final r in rows)
            if (r.dueDate == testToday) r.title
        ],
        [shown.title],
      );
    });

    tw('a reorder (oldest first) does not retarget the pane', (t) async {
      final (app, made) = await open(t);
      await t.tap(find.widgetWithText(TfTaskRow, 'Bravo'));
      await app.settle();
      await t.tap(find.text('Oldest first'));
      await app.settle();
      expect(k('triage-${made['Bravo']!.id}'), findsOneWidget);
      await t.tap(k('triage-today'));
      await app.settle();
      final rows = await allRows(app);
      expect(
        [
          for (final r in rows)
            if (r.dueDate == testToday) r.title
        ],
        ['Bravo'],
      );
    });

    tw('after sorting a task the pane moves to its neighbour', (t) async {
      final (app, made) = await open(t);
      await t.tap(find.widgetWithText(TfTaskRow, 'Bravo'));
      await app.settle();
      await t.tap(k('triage-someday'));
      await app.settle();
      final shownNow = [
        for (final e in made.entries)
          if (k('triage-${e.value.id}').evaluate().isNotEmpty) e.key,
      ];
      expect(shownNow, hasLength(1));
      expect(shownNow.single, isNot('Bravo'));
    });

    tw('narrow sheet: the task vanishing makes the buttons change nothing',
        (t) async {
      final (app, made) = await open(t, size: const Size(390, 800));
      await t.tap(find.widgetWithText(TfTaskRow, 'Bravo'));
      await t.pumpAndSettle();
      expect(find.text('Sort this task'), findsOneWidget);
      await app.write(() => app.tasks.delete(made['Bravo']!.id));
      final before = await allRows(app);
      await t.tap(k('triage-today'));
      await app.settle();
      await t.pumpAndSettle();
      final after = await allRows(app);
      // The deleted target was not resurrected and nothing else moved.
      expect(after, before);
      // The refusal is reported, not swallowed.
      expect(find.text('1 task was not changed'), findsOneWidget);
    });
  });

  group('bulk triage is all or nothing', () {
    for (final which in ['second', 'last']) {
      tw('a failure at the $which id leaves every row identical', (t) async {
        final (app, made) = await open(t);
        final ids = [for (final r in made.values) r.id]..sort();
        await failUpdateOf(app, which == 'second' ? ids[1] : ids.last);
        final before = await allRows(app);
        await selectAll(t, app);

        await t.tap(find.widgetWithText(TfButton, 'Someday'));
        await app.settle();
        await t.pumpAndSettle();

        expect(await allRows(app), before);
        expect(
          find.text(
            'The change could not be saved, so none of the tasks were changed.',
          ),
          findsOneWidget,
        );
        // Still all in the inbox, still selected so the person can retry.
        expect(find.textContaining('3 selected'), findsWidgets);
      });
    }

    tw('the same bulk without a failure changes all three', (t) async {
      final (app, _) = await open(t);
      await selectAll(t, app);
      await t.tap(find.widgetWithText(TfButton, 'Someday'));
      await app.settle();
      expect((await allRows(app)).every((r) => r.isSomeday), isTrue);
    });
  });
}
