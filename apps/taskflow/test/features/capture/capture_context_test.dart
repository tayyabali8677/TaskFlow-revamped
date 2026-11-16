/// P16-K3: quick capture starts from where it was opened. From Today it is due
/// today, from a project's page it is in that project; the person's own
/// choice (a chip, a date in the text) wins, and a default alone is not an
/// edit, so closing an untouched capture asks nothing.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

Future<AppHarness> _at(
  WidgetTester tester,
  String Function(Seeder s, Map<String, String> ids) path, {
  Future<void> Function(Seeder s, Map<String, String> ids)? seed,
}) async {
  final ids = <String, String>{};
  late Seeder seeder;
  final app = await pumpApp(
    tester,
    useApp: true,
    size: const Size(1280, 900),
    seed: (s) async {
      seeder = s;
      await seed?.call(s, ids);
    },
  );
  app.container.read(appRouterProvider).go(path(seeder, ids));
  await app.settle();
  await tester.pumpAndSettle();
  return app;
}

Future<void> _ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

Future<void> _openCapture(WidgetTester tester, AppHarness app) async {
  await _ctrl(tester, LogicalKeyboardKey.keyN);
  await app.settle();
  await tester.pumpAndSettle();
  expect(_key('capture-title'), findsOneWidget);
}

bool _selected(WidgetTester tester, String key) =>
    tester.widget<TfChip>(_key(key)).selected;

Future<void> _addAndClose(
    WidgetTester tester, AppHarness app, String title) async {
  await tester.enterText(_key('capture-title'), title);
  await tester.pump();
  await _ctrl(tester, LogicalKeyboardKey.enter);
  await app.settle();
  await tester.pumpAndSettle();
}

Future<TaskRow> _only(AppHarness app, String title) async {
  final all = await app.write(() => app.db.select(app.db.tasks).get());
  return all.singleWhere((t) => t.title == title);
}

void main() {
  group('captureContextOf', () {
    final today = LocalDate(2026, 11, 1);

    test('Today: due today, no project', () {
      expect(
          captureContextOf('/today', today), (dueDate: today, projectId: null));
    });

    test("a project's page: that project, no date", () {
      expect(captureContextOf('/projects/p-1', today),
          (dueDate: null, projectId: 'p-1'));
    });

    test('anywhere else: nothing', () {
      for (final path in ['/tasks', '/projects', '/inbox', '/calendar', '/']) {
        expect(captureContextOf(path, today), (dueDate: null, projectId: null),
            reason: path);
      }
    });
  });

  testWidgets('from Today the task is due today', (tester) async {
    final app = await _at(tester, (_, __) => '/today');
    await _openCapture(tester, app);
    expect(_selected(tester, 'capture-due-today'), isTrue);
    await _addAndClose(tester, app, 'Buy milk');
    expect((await _only(app, 'Buy milk')).dueDate, testToday);
  });

  testWidgets('from Today, the default alone is not an edit', (tester) async {
    final app = await _at(tester, (_, __) => '/today');
    await _openCapture(tester, app);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await app.settle();
    await tester.pumpAndSettle();
    // Closed at once: no "discard?" question for a date nobody chose.
    expect(_key('capture-title'), findsNothing);
    expect(find.byType(TfDialog), findsNothing);
  });

  testWidgets('from Today, a date in the text wins', (tester) async {
    final app = await _at(tester, (_, __) => '/today');
    await _openCapture(tester, app);
    await _addAndClose(tester, app, 'Call mum tomorrow');
    expect((await _only(app, 'Call mum')).dueDate, testToday.addDays(1));
  });

  testWidgets('from Today, turning the chip off leaves no date',
      (tester) async {
    final app = await _at(tester, (_, __) => '/today');
    await _openCapture(tester, app);
    await tester.tap(_key('capture-due-today'));
    await tester.pumpAndSettle();
    expect(_selected(tester, 'capture-due-today'), isFalse);
    await _addAndClose(tester, app, 'Someday thing');
    expect((await _only(app, 'Someday thing')).dueDate, isNull);
  });

  testWidgets('from Today, Tomorrow chosen by hand wins', (tester) async {
    final app = await _at(tester, (_, __) => '/today');
    await _openCapture(tester, app);
    await tester.tap(_key('capture-due-tomorrow'));
    await tester.pumpAndSettle();
    await _addAndClose(tester, app, 'Pay rent');
    expect((await _only(app, 'Pay rent')).dueDate, testToday.addDays(1));
  });

  testWidgets("from a project's page the task is in that project",
      (tester) async {
    final app = await _at(
      tester,
      (_, ids) => '/projects/${ids['p']}',
      seed: (s, ids) async => ids['p'] = (await s.project('Launch')).id,
    );
    await _openCapture(tester, app);
    expect(_selected(tester, 'capture-due-today'), isFalse);
    await _addAndClose(tester, app, 'Draft the notes');
    final task = await _only(app, 'Draft the notes');
    expect(task.projectId, isNotNull);
    expect(task.dueDate, isNull);
  });

  testWidgets('from Tasks nothing is preset', (tester) async {
    final app = await _at(tester, (_, __) => '/tasks');
    await _openCapture(tester, app);
    expect(_selected(tester, 'capture-due-today'), isFalse);
    await _addAndClose(tester, app, 'Plain one');
    final task = await _only(app, 'Plain one');
    expect(task.dueDate, isNull);
    expect(task.projectId, isNull);
  });
}
