/// The Inbox (P1-T13): the smart-view rule, triage writes with Undo, keyboard
/// triage, bulk triage, search, the zero and first-use states, layouts.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/inbox/inbox_screen.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';

GoRouter _router() => GoRouter(
      initialLocation: '/inbox',
      routes: [
        GoRoute(
          path: '/inbox',
          builder: (_, __) => const Scaffold(body: InboxScreen()),
        ),
        GoRoute(
          path: '/tasks/:id',
          builder: (_, s) => Text('detail ${s.pathParameters['id']}'),
        ),
      ],
    );

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 900),
  TfPlatformKind platform = TfPlatformKind.desktop,
}) async {
  final router = _router();
  addTearDown(router.dispose);
  final app = await pumpApp(
    t,
    router: router,
    size: size,
    platform: platform,
    seed: seed ??
        (s) async {
          final launch = await s.project('Launch');
          await s.task('Filed', project: launch);
          await s.task('Call the bank');
          await s.task('Book dentist');
          await s.task('Parked', someday: true);
        },
  );
  await app.settle();
  await t.pumpAndSettle();
  return app;
}

Finder k(String key) => find.byKey(ValueKey(key));

Future<Set<String>> titles(AppHarness app) async {
  final rows = await app.write(
    () => app.tasks.watchSmartView(SmartView.inbox, today: testToday).first,
  );
  return {for (final r in rows) r.title};
}

Future<void> focusRow(WidgetTester t, String title) async {
  final el = t.element(find
      .descendant(
        of: find.widgetWithText(TfTaskRow, title),
        matching: find.byType(Text),
      )
      .first);
  Focus.of(el).requestFocus();
  await t.pump();
}

void main() {
  tw('lists only inbox tasks, with a count', (t) async {
    await open(t);
    expect(find.text('Call the bank'), findsWidgets);
    expect(find.text('Book dentist'), findsWidgets);
    expect(find.text('Filed'), findsNothing);
    expect(find.text('Parked'), findsNothing);
    expect(find.text('2 items'), findsOneWidget);
  });

  tw('desktop shows the triage panel for the first task', (t) async {
    await open(t);
    expect(k('triage-pane'), findsOneWidget);
    expect(k('triage-someday'), findsOneWidget);
  });

  tw('Someday takes the task out of the inbox, Undo brings it back', (t) async {
    final app = await open(t);
    await t.tap(find.widgetWithText(TfTaskRow, 'Book dentist'));
    await app.settle();
    await t.tap(k('triage-someday'));
    await app.settle();
    expect(await titles(app), {'Call the bank'});
    await t.tap(find.text('Undo'));
    await app.settle();
    expect(await titles(app), {'Call the bank', 'Book dentist'});
  });

  tw('Complete takes it out', (t) async {
    final app = await open(t);
    await t.tap(find.widgetWithText(TfTaskRow, 'Book dentist'));
    await app.settle();
    await t.tap(k('triage-complete'));
    await app.settle();
    expect(await titles(app), {'Call the bank'});
  });

  tw('Today sets the due date and writes through the repository', (t) async {
    final app = await open(t);
    await t.tap(find.widgetWithText(TfTaskRow, 'Book dentist'));
    await app.settle();
    await t.tap(k('triage-today'));
    await app.settle();
    final rows = await app.write(() => app.tasks.listForProject(null));
    expect(
      rows.firstWhere((r) => r.title == 'Book dentist').dueDate,
      testToday,
    );
  });

  tw('assigning a project files the task', (t) async {
    final app = await open(t);
    await t.tap(find.widgetWithText(TfTaskRow, 'Book dentist'));
    await app.settle();
    await t.tap(k('triage-project'));
    await t.pumpAndSettle();
    await t.tap(find.text('Launch').last);
    await app.settle();
    expect(await titles(app), {'Call the bank'});
  });

  tw('delete confirms, removes, and Undo restores', (t) async {
    final app = await open(t);
    await t.tap(find.widgetWithText(TfTaskRow, 'Book dentist'));
    await app.settle();
    await t.tap(k('triage-delete'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TfButton, 'Delete').last);
    await app.settle();
    expect(await titles(app), {'Call the bank'});
    await t.tap(find.text('Undo'));
    await app.settle();
    expect(await titles(app), {'Call the bank', 'Book dentist'});
  });

  tw('keyboard: s sends the focused task to Someday and focus moves on',
      (t) async {
    final app = await open(t);
    await focusRow(t, 'Call the bank');
    await t.sendKeyEvent(LogicalKeyboardKey.keyS);
    await app.settle();
    final remaining = await titles(app);
    expect(remaining.length, 1);
    // The next row took the keyboard focus.
    final focused = FocusManager.instance.primaryFocus;
    expect(focused, isNotNull);
    expect(focused!.debugLabel, startsWith('row inbox/'));
  });

  tw('keyboard: 1 sets very high priority; keys are ignored while typing',
      (t) async {
    final app = await open(t);
    await focusRow(t, 'Call the bank');
    await t.sendKeyEvent(LogicalKeyboardKey.digit1);
    await app.settle();
    final rows = await app.write(() => app.tasks.listForProject(null));
    expect(
      rows.firstWhere((r) => r.title == 'Call the bank').priority,
      Priority.veryHigh,
    );
    // Typing "s" in the search field must not move anything.
    await t.tap(find.descendant(
      of: k('inbox-search'),
      matching: find.byType(EditableText),
    ));
    await t.enterText(
      find.descendant(
        of: k('inbox-search'),
        matching: find.byType(EditableText),
      ),
      's',
    );
    await app.settle();
    expect(await titles(app), {'Call the bank', 'Book dentist'});
  });

  tw('keyboard: x selects, then t applies to the whole selection', (t) async {
    final app = await open(t);
    await focusRow(t, 'Book dentist');
    await t.sendKeyEvent(LogicalKeyboardKey.keyX);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.keyX);
    await app.settle();
    expect(find.textContaining('2 selected'), findsWidgets);
    await t.sendKeyEvent(LogicalKeyboardKey.keyT);
    await app.settle();
    final rows = await app.write(() => app.tasks.listForProject(null));
    expect(
      rows
          .where((r) => r.title == 'Call the bank' || r.title == 'Book dentist')
          .every((r) => r.dueDate == testToday),
      isTrue,
    );
  });

  tw('bulk bar: select two and move them to Someday at once', (t) async {
    final app = await open(t);
    await focusRow(t, 'Book dentist');
    await t.sendKeyEvent(LogicalKeyboardKey.keyX);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.keyX);
    await app.settle();
    await t.tap(find.widgetWithText(TfButton, 'Someday'));
    await app.settle();
    expect(await titles(app), isEmpty);
  });

  tw('search narrows the list and says when nothing matches', (t) async {
    final app = await open(t);
    final field = find.descendant(
      of: k('inbox-search'),
      matching: find.byType(EditableText),
    );
    await t.enterText(field, 'dentist');
    await t.pump(const Duration(milliseconds: 300));
    await app.settle();
    expect(find.text('Call the bank'), findsNothing);
    await t.enterText(field, 'zzz');
    await t.pump(const Duration(milliseconds: 300));
    await app.settle();
    expect(find.text('No matches'), findsOneWidget);
  });

  tw('sort: oldest first reverses the order', (t) async {
    final app = await open(t);
    final before =
        t.getTopLeft(find.widgetWithText(TfTaskRow, 'Call the bank'));
    await t.tap(find.text('Oldest first'));
    await app.settle();
    final after = t.getTopLeft(find.widgetWithText(TfTaskRow, 'Call the bank'));
    expect(after.dy, isNot(before.dy));
  });

  tw('inbox zero is an earned state', (t) async {
    await open(t, seed: (s) async {
      await s.task('Old chore', completed: true);
    });
    expect(k('inbox-zero'), findsOneWidget);
    expect(find.text('Inbox zero'), findsOneWidget);
  });

  tw('first use is not inbox zero', (t) async {
    await open(t, seed: (s) async {});
    expect(k('inbox-zero'), findsNothing);
    expect(find.text('Nothing captured yet'), findsOneWidget);
  });

  tw('a change elsewhere shows up without a refresh', (t) async {
    final app = await open(t);
    await app.write(() => app.tasks.create(title: 'Fresh capture'));
    expect(find.text('Fresh capture'), findsWidgets);
    expect(find.text('3 items'), findsOneWidget);
  });

  tw('narrow: no side panel; tapping opens the triage sheet', (t) async {
    final app = await open(t, size: const Size(390, 800));
    expect(k('triage-pane'), findsNothing);
    await t.tap(find.widgetWithText(TfTaskRow, 'Book dentist'));
    await t.pumpAndSettle();
    expect(find.text('Sort this task'), findsOneWidget);
    await t.tap(k('triage-someday'));
    await app.settle();
    await t.pumpAndSettle();
    expect(await titles(app), {'Call the bank'});
    expect(find.text('Sort this task'), findsNothing);
  });

  tw('Android: swipe right sends to Today, left to Someday', (t) async {
    final app = await open(
      t,
      size: const Size(390, 800),
      platform: TfPlatformKind.android,
    );
    await t.drag(
      find.widgetWithText(TfTaskRow, 'Book dentist'),
      const Offset(400, 0),
    );
    await app.settle();
    await t.pumpAndSettle();
    final rows = await app.write(() => app.tasks.listForProject(null));
    expect(
      rows.firstWhere((r) => r.title == 'Book dentist').dueDate,
      testToday,
    );
    await t.drag(
      find.widgetWithText(TfTaskRow, 'Call the bank'),
      const Offset(-400, 0),
    );
    await app.settle();
    await t.pumpAndSettle();
    expect(await titles(app), isNot(contains('Call the bank')));
  });
}
