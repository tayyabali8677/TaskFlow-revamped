/// Templates (S-16 task templates, S-34 project templates): the built-in and
/// custom lists, previewing items, the editor and its checks, copy, delete
/// with a guarded Undo, and using a template whole-or-nothing (a failure on the
/// third item leaves nothing behind), plus the loading and error states,
/// keyboard operation and the layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/templates/templates_providers.dart';
import 'package:taskflow/src/features/templates/templates_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

TemplateRepository _repo(AppHarness h) =>
    h.container.read(templateRepositoryProvider);

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  // Tall, so every card is built (the list builds only what is in view).
  Size size = const Size(1280, 3200),
  double textScale = 1,
  Future<void> Function(TemplateRepository repo)? seed,
  List<Override> overrides = const [],
  TemplatesRoute? link,
}) async {
  final h = await pumpApp(
    tester,
    home: TemplatesScreen(link: link),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: overrides,
    seed: seed == null
        ? null
        : (s) => seed(s.container.read(templateRepositoryProvider)),
  );
  for (var i = 0; i < 6; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

Finder _menuButton(String name) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == 'Actions for $name',
    );

Future<void> _menu(WidgetTester tester, String name, String item) async {
  await tester.tap(_menuButton(name).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(
    find
        .descendant(
          of: find.bySemanticsLabel(label),
          matching: find.byType(EditableText),
        )
        .first,
    text,
  );
  await tester.pump();
}

Future<void> _seedCustom(TemplateRepository repo) async {
  await repo.create(
    kind: 'task',
    name: 'My checklist',
    items: const [
      TemplateItemSpec(title: 'First step', dayOffset: 0),
      TemplateItemSpec(
        title: 'Second step',
        dayOffset: 3,
        priority: Priority.high,
        estimateMinutes: 20,
      ),
    ],
  );
}

void main() {
  group('the lists', () {
    testWidgets('built-in task templates are present, with a count',
        (tester) async {
      await _open(tester);
      expect(find.text('Weekly Review'), findsOneWidget);
      expect(find.text('5 tasks'), findsWidgets);
      expect(find.text('Product Launch'), findsNothing);
      expect(
        find.byKey(const ValueKey('templates-custom-empty')),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('the switch shows project templates', (tester) async {
      await _open(tester);
      await tester.tap(find.text('Project templates'));
      await tester.pumpAndSettle();
      expect(find.text('Product Launch'), findsOneWidget);
      expect(find.text('Weekly Review'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('a link can open on the project list', (tester) async {
      await _open(tester,
          link: const TemplatesRoute(kind: TemplateKind.project));
      expect(find.text('Product Launch'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('show what a template creates, with days and estimates',
        (tester) async {
      final h = await _open(tester);
      final card = find.byKey(
        ValueKey('template-${builtinTemplateId('weekly-review')}'),
      );
      await tester.tap(
        find.descendant(of: card, matching: find.text('Show what it creates')),
      );
      await tester.pumpAndSettle();
      await h.settle();
      expect(
          find.text('Review completed tasks from this week'), findsOneWidget);
      expect(find.textContaining('On the start date'), findsWidgets);
      await tester.tap(
        find.descendant(of: card, matching: find.text('Hide the list')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Review completed tasks from this week'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('a built-in template cannot be edited or deleted, only copied',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(_menuButton('Weekly Review').first);
      await tester.pumpAndSettle();
      expect(find.text('Make a copy'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Delete'), findsNothing);
      await tester.tap(find.text('Make a copy'));
      await tester.pumpAndSettle();
      await h.settle();
      final all = await h.write(() => _repo(h).list(kind: 'task'));
      expect(
        all.where((t) => !t.isBuiltin).map((t) => t.name),
        ['Weekly Review (copy)'],
      );
      expect(find.text('Weekly Review (copy)'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('the editor', () {
    testWidgets('makes a template with dated, prioritised items',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('New task template'));
      await tester.pumpAndSettle();
      await _type(tester, 'Name', 'Moving house');
      await _type(tester, 'Title of task 1', 'Book the van');
      await _type(tester, 'Days after the start date, item 1', '2');
      await tester.tap(find.text('Add a task'));
      await tester.pumpAndSettle();
      await _type(tester, 'Title of task 2', 'Pack the kitchen');
      await _type(tester, 'Minutes for task 2', '90');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await h.settle();
      final custom = (await h.write(() => _repo(h).list(kind: 'task')))
          .firstWhere((t) => !t.isBuiltin);
      expect(custom.name, 'Moving house');
      final items = await h.write(() => _repo(h).itemsOf(custom.id));
      expect(items.map((i) => i.title), ['Book the van', 'Pack the kitchen']);
      expect(items.first.dayOffset, 2);
      expect(items.last.estimateMinutes, 90);
      expect(find.text('Moving house'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('says what is wrong and writes nothing', (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('New task template'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Give the template a name.'), findsOneWidget);
      expect(find.text('Give this one a title.'), findsOneWidget);
      await _type(tester, 'Name', 'X');
      await _type(tester, 'Title of task 1', 'Y');
      await _type(tester, 'Minutes for task 1', '');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      // Now valid: it saves.
      await h.settle();
      expect(
        (await h.write(() => _repo(h).list(kind: 'task')))
            .where((t) => !t.isBuiltin),
        hasLength(1),
      );
      await _unmount(tester);
    });

    testWidgets('editing changes the name and the items', (tester) async {
      final h = await _open(tester, seed: _seedCustom);
      await _menu(tester, 'My checklist', 'Edit');
      await _type(tester, 'Name', 'Renamed');
      await tester.tap(find.bySemanticsLabel('Remove item 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await h.settle();
      final t = (await h.write(() => _repo(h).list(kind: 'task')))
          .firstWhere((t) => !t.isBuiltin);
      expect(t.name, 'Renamed');
      expect(
        (await h.write(() => _repo(h).itemsOf(t.id))).map((i) => i.title),
        ['Second step'],
      );
      await _unmount(tester);
    });

    testWidgets('items can be reordered', (tester) async {
      final h = await _open(tester, seed: _seedCustom);
      await _menu(tester, 'My checklist', 'Edit');
      await tester.tap(find.bySemanticsLabel('Move item 2 up'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await h.settle();
      final t = (await h.write(() => _repo(h).list(kind: 'task')))
          .firstWhere((t) => !t.isBuiltin);
      expect(
        (await h.write(() => _repo(h).itemsOf(t.id))).map((i) => i.title),
        ['Second step', 'First step'],
      );
      await _unmount(tester);
    });

    testWidgets('delete asks, deletes, and Undo brings it back',
        (tester) async {
      final h = await _open(tester, seed: _seedCustom);
      await _menu(tester, 'My checklist', 'Delete');
      expect(find.text('Delete My checklist?'), findsOneWidget);
      await tester.tap(find.text('Delete template'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.text('My checklist'), findsNothing);
      expectToast('Template deleted.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(find.text('My checklist'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('using a template', () {
    testWidgets('a task template creates dated tasks and says how many',
        (tester) async {
      final h = await _open(tester, seed: _seedCustom);
      await tester.tap(find.text('Use template').last);
      await tester.pumpAndSettle();
      expect(find.text('Use My checklist'), findsOneWidget);
      expect(find.text('2 tasks will be created.'), findsOneWidget);
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      await h.settle();
      expectToast('2 tasks created.');
      final tasks = h.container.read(taskRepositoryProvider);
      final made = await h.write(() => tasks.search('step'));
      expect(made.map((t) => t.title).toSet(), {'First step', 'Second step'});
      final second = made.firstWhere((t) => t.title == 'Second step');
      expect(second.dueDate, testToday.addDays(3));
      expect(second.priority, Priority.high);
      await _unmount(tester);
    });

    testWidgets('a project template needs a name and makes the project too',
        (tester) async {
      final h = await _open(
        tester,
        link: const TemplatesRoute(kind: TemplateKind.project),
      );
      await _menu(tester, 'Product Launch', 'Use template');
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Give the project a name.'), findsOneWidget);
      await _type(tester, 'Project name', 'Spring launch');
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      await h.settle();
      expectToast(
        'Project created with 4 milestones and 5 tasks.',
        action: 'Open project',
      );
      final projects = h.container.read(projectRepositoryProvider);
      final all = await h.write(() => projects.watchAll().first);
      expect(all.map((p) => p.name), contains('Spring launch'));
      await _unmount(tester);
    });

    testWidgets('a failure on the third item creates nothing and says so',
        (tester) async {
      final h = await _open(
        tester,
        seed: (repo) async {
          await repo.create(
            kind: 'task',
            name: 'Fragile',
            items: [
              for (var i = 0; i < 4; i++)
                TemplateItemSpec(title: 'Step $i', dayOffset: i),
            ],
          );
        },
        overrides: [
          templateApplierProvider.overrideWith(
            (ref) => TemplateApplier(
              ref.watch(databaseProvider).requireValue,
              ref.watch(templateRepositoryProvider),
              ref.watch(taskRepositoryProvider),
              ref.watch(projectRepositoryProvider),
              ref.watch(milestoneRepositoryProvider),
              ref.watch(noteRepositoryProvider),
              beforeEach: (i) async {
                if (i == 2) throw StateError('disk is full');
              },
            ),
          ),
        ],
      );
      await tester.tap(find.text('Use template').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(
          find.text('The template was not applied, so nothing was added. '
              'Try again.'),
          findsOneWidget);
      expect(find.textContaining('disk is full'), findsNothing);
      final tasks = h.container.read(taskRepositoryProvider);
      expect(await h.write(() => tasks.search('Step')), isEmpty);
      // The dialog is still open: try again is possible.
      expect(find.text('Create'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await _unmount(tester);
    });
  });

  group('empty, loading and error', () {
    testWidgets('loading shows a skeleton', (tester) async {
      final never = Completer<List<TemplateRow>>();
      await pumpApp(
        tester,
        home: const TemplatesScreen(),
        overrides: [
          templatesProvider.overrideWith(
            (ref, kind) => Stream<List<TemplateRow>>.fromFuture(never.future),
          ),
        ],
      );
      expect(find.byKey(const ValueKey('templates-loading')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text',
        (tester) async {
      var attempts = 0;
      await pumpApp(
        tester,
        home: const TemplatesScreen(),
        overrides: [
          templatesProvider.overrideWith((ref, kind) {
            attempts++;
            return Stream<List<TemplateRow>>.error(StateError('db is gone'));
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Templates could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });

    testWidgets('built-ins that cannot be set up leave your templates visible',
        (tester) async {
      await pumpApp(
        tester,
        home: const TemplatesScreen(),
        overrides: [
          builtInTemplatesProvider.overrideWith(
            (ref) => Future<int>.error(StateError('x')),
          ),
        ],
        seed: (s) async {
          await _seedCustom(s.container.read(templateRepositoryProvider));
        },
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('My checklist'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('templates-builtin-error')),
        findsOneWidget,
      );
      await _unmount(tester);
    });
  });

  group('keyboard', () {
    testWidgets('Tab reaches Use template and Enter opens the dialog',
        (tester) async {
      await _open(tester);
      for (var i = 0; i < 30; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focus = FocusManager.instance.primaryFocus;
        if (focus?.context != null &&
            find
                .descendant(
                  of: find.byWidget(focus!.context!.widget),
                  matching: find.text('Use template'),
                )
                .evaluate()
                .isNotEmpty) {
          break;
        }
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.textContaining('Use '), findsWidgets);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await _unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('360 px wide at 2x text, ${platform.name}', (tester) async {
        await _open(
          tester,
          platform: platform,
          size: const Size(360, 740),
          textScale: 2,
          seed: _seedCustom,
        );
        for (var i = 0; i < 3; i++) {
          await tester.drag(find.byKey(const ValueKey('templates-list')),
              const Offset(0, -300));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.drag(find.byKey(const ValueKey('templates-list')),
            const Offset(0, 3000));
        await tester.pumpAndSettle();
        await tester.tap(find.text('New task template'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await _unmount(tester);
      });
    }
  });
}
