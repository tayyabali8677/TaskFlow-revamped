/// Areas (S-27): list, reorder with a tap alternative, delete that keeps the
/// projects, and the area detail route.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/areas/area_form.dart';
import 'package:taskflow/src/features/areas/areas_providers.dart';
import 'package:taskflow/src/features/areas/areas_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Future<AreaRow> _worldRow(Seeder s) async {
  final work = await s.area('Work', position: 0);
  await s.area('Home', position: 1);
  await s.area('Health', position: 2);
  final launch = await s.project('Launch', area: work);
  await s.project('Website', area: work, position: 2);
  await s.task('Send invoice', project: launch);
  await s.task('Write notes', project: launch);
  return work;
}

Future<void> _world(Seeder s) => _worldRow(s);

Future<AppHarness> _pump(
  WidgetTester tester, {
  Future<void> Function(Seeder s)? seed = _world,
  Widget home = const AreasScreen(),
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  TfPlatformKind platform = TfPlatformKind.desktop,
}) =>
    pumpApp(
      tester,
      home: home,
      seed: seed,
      size: size,
      textScale: textScale,
      brightness: brightness,
      platform: platform,
    );

Future<void> _menu(AppHarness app, String area) async {
  final button = find.bySemanticsLabel('Actions for $area');
  await app.tester.ensureVisible(button);
  await app.tester.pumpAndSettle();
  await app.tester.tap(button);
  await app.tester.pumpAndSettle();
}

List<String> _names(AppHarness app) => [
      for (final t in app.tester.widgetList<Text>(
        find.descendant(
          of: find.byWidgetPredicate(
            (w) => w.key is ValueKey && '${w.key}'.contains('area-row:'),
          ),
          matching: find.byType(Text),
        ),
      ))
        if (t.data == 'Work' || t.data == 'Home' || t.data == 'Health') t.data!,
    ];

void main() {
  testWidgets('lists areas in order with project and open task counts',
      (tester) async {
    final app = await _pump(tester);
    expect(_names(app), ['Work', 'Home', 'Health']);
    expect(find.text('2 projects · 2 open tasks'), findsOneWidget);
    expect(find.text('0 projects · 0 open tasks'), findsNWidgets(2));
  });

  testWidgets('empty state explains areas and that projects may have none',
      (tester) async {
    await _pump(tester, seed: null);
    expect(find.text('No areas yet'), findsOneWidget);
    expect(find.textContaining('without any area'), findsOneWidget);
  });

  group('reorder', () {
    testWidgets('Move down persists and the list follows', (tester) async {
      final app = await _pump(tester);
      await tester.tap(find.bySemanticsLabel('Move Work down'));
      await app.settle();
      expect(_names(app), ['Home', 'Work', 'Health']);
      final stored = await app.write(() => app.areas.list());
      expect(stored.map((a) => a.name), ['Home', 'Work', 'Health']);
    });

    testWidgets('the ends cannot move further, via the menu too',
        (tester) async {
      final app = await _pump(tester);
      final up = tester.widget<TfIconButton>(
        find.ancestor(
          of: find.bySemanticsLabel('Move Work up'),
          matching: find.byType(TfIconButton),
        ),
      );
      expect(up.onPressed, isNull);

      await _menu(app, 'Health');
      await tester.tap(find.text('Move up'));
      await app.settle();
      expect(_names(app), ['Work', 'Health', 'Home']);
    });

    testWidgets('Tab to Move down and press Enter reorders (no dragging)',
        (tester) async {
      final app = await _pump(tester);
      bool onMoveDown() {
        final ctx = FocusManager.instance.primaryFocus?.context;
        var found = false;
        ctx?.visitAncestorElements((e) {
          final w = e.widget;
          if (w is Semantics && w.properties.label == 'Move Work down') {
            found = true;
            return false;
          }
          return true;
        });
        return found;
      }

      for (var i = 0; i < 40 && !onMoveDown(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(onMoveDown(), isTrue, reason: 'Move down is keyboard reachable');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await app.settle();
      expect(_names(app), ['Home', 'Work', 'Health']);
    });

    testWidgets('on a phone the menu offers Move up and Move down',
        (tester) async {
      final app = await _pump(
        tester,
        size: const Size(360, 640),
        platform: TfPlatformKind.android,
      );
      expect(find.bySemanticsLabel('Move Work down'), findsNothing);
      await _menu(app, 'Work');
      await tester.tap(find.text('Move down'));
      await app.settle();
      expect(_names(app), ['Home', 'Work', 'Health']);
    });
  });

  group('create and rename', () {
    testWidgets('inline create validates the name, then adds last',
        (tester) async {
      final app = await _pump(tester);
      await tester.tap(find.widgetWithText(TfButton, 'Add area'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfButton, 'Create area'));
      await tester.pumpAndSettle();
      expect(find.text('Give the area a name.'), findsOneWidget);

      await tester.enterText(
        find
            .descendant(
              of: find.byType(AreaForm),
              matching: find.byType(EditableText),
            )
            .first,
        'Finance',
      );
      await tester.tap(find.widgetWithText(TfButton, 'Create area'));
      await app.settle();
      expect(_names(app).length, 3);
      final stored = await app.write(() => app.areas.list());
      expect(stored.last.name, 'Finance');
    });

    testWidgets('rename inline saves', (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'Home');
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      final field = find
          .descendant(
            of: find.byType(AreaForm),
            matching: find.byType(EditableText),
          )
          .first;
      await tester.enterText(field, 'Household');
      await tester.tap(find.widgetWithText(TfButton, 'Save'));
      await app.settle();
      final stored = await app.write(() => app.areas.list());
      expect(stored.map((a) => a.name), contains('Household'));
    });
  });

  group('delete keeps the projects', () {
    testWidgets('explains the consequence, unassigns, deletes, Undo restores',
        (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'Work');
      await tester.tap(find.text('Delete area'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Work?'), findsOneWidget);
      expect(find.textContaining('their tasks are kept'), findsOneWidget);
      expect(find.text('Projects moved to No area'), findsOneWidget);
      // The cascading delete is never offered.
      expect(find.textContaining('Delete projects'), findsNothing);

      await tester.tap(
        find.widgetWithText(TfButton, 'Move projects out and delete area'),
      );
      await app.settle();
      expect(_names(app), ['Home', 'Health']);
      final loose = await app.write(() => app.projects.listForArea(null));
      expect(loose.map((p) => p.name), containsAll(['Launch', 'Website']));
      expectToast(
        'Deleted Work. Its 2 projects are now in No area.',
        action: 'Undo',
      );

      await tapToastAction(tester, 'Undo');
      await app.settle();
      expect(_names(app), ['Work', 'Home', 'Health']);
      final back = await app.write(() async {
        final work = (await app.areas.list()).firstWhere(
          (a) => a.name == 'Work',
        );
        return app.projects.listForArea(work.id);
      });
      expect(back.map((p) => p.name), containsAll(['Launch', 'Website']));
    });

    testWidgets(
        'Undo leaves a project that changed since where the user put it',
        (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'Work');
      await tester.tap(find.text('Delete area'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(TfButton, 'Move projects out and delete area'),
      );
      await app.settle();

      // The user files Website under Home and then clears it again: still
      // unassigned, but no longer as the delete left it.
      final home = (await app.write(() => app.areas.list()))
          .firstWhere((a) => a.name == 'Home');
      final website = (await app.write(() => app.projects.listForArea(null)))
          .firstWhere((p) => p.name == 'Website');
      await app.write(() => app.projects.moveToArea(website.id, home.id));
      await app.write(() => app.projects.moveToArea(website.id, null));

      await tapToastAction(tester, 'Undo');
      await app.settle();
      final names = await app.write(() async {
        final work = (await app.areas.list()).firstWhere(
          (a) => a.name == 'Work',
        );
        return (
          (await app.projects.listForArea(work.id)).map((p) => p.name),
          (await app.projects.listForArea(null)).map((p) => p.name),
        );
      });
      expect(names.$1, ['Launch']);
      expect(names.$2, contains('Website'));
    });

    testWidgets('Undo declines, with a message, when the area changed since',
        (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'Health');
      await tester.tap(find.text('Delete area'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfButton, 'Delete area'));
      await app.settle();
      await app.write(
        () => app.db.customStatement(
          "UPDATE areas SET hlc = 'zzzz-newer' WHERE name = 'Health'",
        ),
      );
      await tapToastAction(tester, 'Undo');
      await app.settle();
      expectToast('That item was changed since, so the undo was skipped.');
      expect(_names(app), ['Work', 'Home']);
    });

    testWidgets('an empty area says only the area is deleted', (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'Health');
      await tester.tap(find.text('Delete area'));
      await tester.pumpAndSettle();
      expect(find.textContaining('has no projects'), findsOneWidget);
      await tester.tap(find.widgetWithText(TfButton, 'Delete area'));
      await app.settle();
      expect(_names(app), ['Work', 'Home']);
    });
  });

  group('area detail', () {
    late String workId;

    testWidgets('shows the area and its projects', (tester) async {
      await _pump(
        tester,
        home: Builder(builder: (_) => AreasScreen(areaId: workId)),
        seed: (s) async => workId = (await _worldRow(s)).id,
      );
      expect(find.text('Work'), findsWidgets);
      expect(find.text('Launch'), findsOneWidget);
      expect(find.text('Website'), findsOneWidget);
    });

    testWidgets('a malformed id is unavailable', (tester) async {
      await _pump(
        tester,
        seed: null,
        home: const AreasScreen(areaId: 'nope'),
      );
      expect(find.text('This is no longer available'), findsOneWidget);
    });

    testWidgets('an unknown id is unavailable', (tester) async {
      await _pump(
        tester,
        seed: null,
        home: const AreasScreen(areaId: '018f0000-0000-7000-8000-000000000000'),
      );
      expect(find.text('This is no longer available'), findsOneWidget);
    });
  });

  group('accessibility and lifecycle', () {
    testWidgets('Android targets are at least 48px', (tester) async {
      await _pump(
        tester,
        size: const Size(360, 640),
        platform: TfPlatformKind.android,
      );
      final target = find.bySemanticsLabel('Actions for Work');
      expect(target, findsWidgets);
      final size = tester.getSize(target.first);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('providers dispose with the screen (no leaked subscription)',
        (tester) async {
      var disposed = 0;
      final app = await pumpApp(
        tester,
        home: const AreasScreen(),
        seed: _world,
        overrides: [
          areasWithCountsProvider.overrideWith((ref) {
            ref.onDispose(() => disposed++);
            return ref.watch(areaRepositoryProvider).watchWithCounts();
          }),
        ],
      );
      expect(disposed, 0);
      // Same scope, screen gone: only the screen's subscriptions end.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: app.container,
          child: const SizedBox(),
        ),
      );
      await app.settle();
      expect(disposed, 1);
    });
  });

  group('layouts', () {
    testWidgets('360x640 at 2x text, dark', (tester) async {
      await _pump(
        tester,
        size: const Size(360, 640),
        textScale: 2,
        brightness: Brightness.dark,
        platform: TfPlatformKind.android,
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Work'), 200);
      expect(tester.takeException(), isNull);
      expect(find.text('Work'), findsOneWidget);
    });
  });
}
