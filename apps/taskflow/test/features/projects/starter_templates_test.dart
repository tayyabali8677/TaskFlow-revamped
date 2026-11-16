/// P16-K4: starter templates for a first project. The empty Projects screen
/// and the new-project form offer the built-in project templates; nothing is
/// created until the person confirms the apply dialog with a name.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/view_state/view_state_store.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/projects/projects_screen.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';

Future<AppHarness> _pump(
  WidgetTester tester, {
  Size size = const Size(1280, 1400),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
}) async {
  final app = await pumpApp(
    tester,
    overrides: [
      viewStateStoreProvider.overrideWith((ref) async {
        final prefs = await ref.watch(preferenceStoreProvider.future);
        return ViewStateStore(prefs, debounce: Duration.zero);
      }),
    ],
    home: const ProjectsScreen(),
    size: size,
    platform: platform,
    textScale: textScale,
  );
  await app.settle();
  await tester.pumpAndSettle();
  return app;
}

Future<int> _count(AppHarness app, String table) => app.write(() async {
      final rows = await app.db
          .customSelect('SELECT COUNT(*) AS n FROM $table '
              'WHERE deleted_at IS NULL')
          .get();
      return rows.single.read<int>('n');
    });

Finder _use(String name) => find.bySemanticsLabel('Use the $name template');

void main() {
  testWidgets('the empty screen lists the built-in project templates',
      (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _pump(tester);
    expect(find.text('No projects yet'), findsOneWidget);
    expect(find.text('Start from a template'), findsOneWidget);
    for (final name in [
      'Product Launch',
      'Event Planning',
      'Moving Home',
      'Course or Exam',
      'Job Search',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
      expect(_use(name), findsOneWidget, reason: name);
    }
    // Showing them writes nothing but the built-in rows themselves.
    expect(await _count(app, 'projects'), 0);
    expect(await _count(app, 'tasks'), 0);
    handle.dispose();
  });

  testWidgets('Use asks first; Cancel creates nothing', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _pump(tester);
    await tester.ensureVisible(_use('Moving Home'));
    await tester.pumpAndSettle();
    await tester.tap(_use('Moving Home'));
    await app.settle();
    await tester.pumpAndSettle();
    expect(find.text('Use Moving Home'), findsOneWidget);
    await tester.tap(find.widgetWithText(TfButton, 'Cancel'));
    await app.settle();
    await tester.pumpAndSettle();
    expect(await _count(app, 'projects'), 0);
    expect(await _count(app, 'tasks'), 0);
    handle.dispose();
  });

  testWidgets('Use, a name and Create make the project with its plan',
      (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _pump(tester);
    await tester.ensureVisible(_use('Course or Exam'));
    await tester.pumpAndSettle();
    await tester.tap(_use('Course or Exam'));
    await app.settle();
    await tester.pumpAndSettle();
    // A project template needs a name the person gives it.
    await tester.tap(find.widgetWithText(TfButton, 'Create'));
    await tester.pumpAndSettle();
    expect(find.text('Give the project a name.'), findsOneWidget);
    expect(await _count(app, 'projects'), 0);
    await tester.enterText(
      find.descendant(
        of: find.byType(TfDialog),
        matching: find.byType(EditableText),
      ),
      'Maths final',
    );
    await tester.tap(find.widgetWithText(TfButton, 'Create'));
    await app.settle();
    await tester.pumpAndSettle();
    final projects = await app.write(() => app.projects.listForArea(null));
    expect(projects.map((p) => p.name), ['Maths final']);
    expect(await _count(app, 'tasks'), 5);
    expect(await _count(app, 'milestones'), 3);
    expect(find.text('Start from a template'), findsNothing);
    handle.dispose();
  });

  testWidgets('the new-project form offers the templates until a name is typed',
      (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _pump(tester);
    await tester.tap(find.widgetWithText(TfButton, 'Add project').first);
    await tester.pumpAndSettle();
    final link = find.byKey(const ValueKey('project-form-from-template'));
    expect(link, findsOneWidget);
    await tester.tap(link);
    await app.settle();
    await tester.pumpAndSettle();
    // The form closed; the picker is open over the screen.
    expect(
        find.byKey(const ValueKey('project-form-from-template')), findsNothing);
    expect(find.text('Start from a template'), findsWidgets);
    final inDialog = find.descendant(
      of: find.byType(TfDialog),
      matching: find.bySemanticsLabel('Use the Job Search template'),
    );
    expect(inDialog, findsOneWidget);
    await tester.tap(inDialog);
    await app.settle();
    await tester.pumpAndSettle();
    expect(find.text('Use Job Search'), findsOneWidget);
    expect(await _count(app, 'projects'), 0);
    handle.dispose();
  });

  testWidgets('typing a name hides the link, so nothing typed is lost',
      (tester) async {
    await _pump(tester);
    await tester.tap(find.widgetWithText(TfButton, 'Add project').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'Garden');
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey('project-form-from-template')), findsNothing);
  });

  testWidgets('phone at 2x text: no overflow, targets of 48 px',
      (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      size: const Size(360, 740),
      platform: TfPlatformKind.android,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    await tester.drag(
        find.byKey(const ValueKey('projects-list')), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
