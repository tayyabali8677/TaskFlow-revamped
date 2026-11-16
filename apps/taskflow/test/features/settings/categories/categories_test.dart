/// Categories (P7-T36, S-86): the categories your tasks carry, rename, merge,
/// remove, guarded Undo, the read-only priorities and statuses, the hub row,
/// the keyboard, and phone size on both platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/category_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/settings/categories/categories_providers.dart';
import 'package:taskflow/src/features/settings/categories/categories_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/settings_hub.dart';
import '../../../support/overlay_helpers.dart';
import '../../../support/pump_app.dart';
import '../../../support/seed.dart';

/// Every test unmounts the screen at the end so no live stream stays open.
void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

CategoryRepository repoOf(AppHarness a) =>
    a.container.read(categoryRepositoryProvider);

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1000, 1800),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  final app = await pumpApp(
    t,
    home: const CategoriesScreen(),
    seed: seed,
    size: size,
    platform: platform,
    textScale: textScale,
    overrides: overrides,
  );
  await app.settle();
  return app;
}

Future<void> tapVisible(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
}

Finder inRow(String name, String key) => find.descendant(
      of: find.byKey(ValueKey('category-$name')),
      matching: find.byKey(ValueKey(key)),
    );

Finder dialogField() => find.descendant(
      of: find.byType(TfDialog),
      matching: find.byType(EditableText),
    );

Future<TaskRow> task(Seeder s, String title, String? category,
        {bool done = false}) async =>
    s.task(title, category: category, completed: done);

void main() {
  group('the list', () {
    tw('no categories says how to get one', (t) async {
      await open(t, seed: (s) async {
        await s.task('Plain');
      });
      expect(find.byKey(const ValueKey('categories-empty')), findsOneWidget);
      expect(find.textContaining('Add #work to a task'), findsOneWidget);
    });

    tw('each category with its task count and how many are open', (t) async {
      await open(t, seed: (s) async {
        await task(s, 'a', 'work');
        await task(s, 'b', 'work');
        await task(s, 'c', 'work', done: true);
        await task(s, 'd', 'home');
      });
      expect(find.byKey(const ValueKey('category-work')), findsOneWidget);
      expect(find.byKey(const ValueKey('category-home')), findsOneWidget);
      expect(find.text('3 tasks, 2 open'), findsOneWidget);
      expect(find.text('1 task, 1 open'), findsOneWidget);
      // A to Z.
      expect(
          t.getTopLeft(find.byKey(const ValueKey('category-home'))).dy,
          lessThan(
              t.getTopLeft(find.byKey(const ValueKey('category-work'))).dy));
    });

    tw('a category follows the tasks live', (t) async {
      late TaskRow a;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'work');
      });
      await app
          .write(() => app.tasks.update(a.id, category: const Value('play')));
      expect(find.byKey(const ValueKey('category-work')), findsNothing);
      expect(find.byKey(const ValueKey('category-play')), findsOneWidget);
    });

    tw('priorities and statuses are listed and said to be fixed', (t) async {
      await open(t);
      final priorities = find.byKey(const ValueKey('categories-priorities'));
      final statuses = find.byKey(const ValueKey('categories-statuses'));
      for (final name in ['Very high', 'High', 'Medium', 'Low', 'Very low']) {
        expect(find.descendant(of: priorities, matching: find.text(name)),
            findsOneWidget,
            reason: name);
      }
      expect(
        find.descendant(of: statuses, matching: find.byType(TfChip)),
        findsNWidgets(TaskStatus.values.length),
      );
      expect(
          find.text(
              'Custom statuses and renaming priorities are not part of this version.'),
          findsOneWidget);
    });

    tw('a failing load shows Try again', (t) async {
      await open(t, overrides: [
        categoryUsageProvider.overrideWith(
          (ref) => Stream<List<CategoryUsage>>.error(StateError('boom')),
        ),
      ]);
      expect(find.text('Try again'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('categories-priorities')), findsOneWidget,
          reason: 'the rest of the page is still there');
    });

    tw('while loading it shows a skeleton, not an empty list', (t) async {
      await open(t, overrides: [
        categoryUsageProvider
            .overrideWith((ref) => const Stream<List<CategoryUsage>>.empty()),
      ]);
      expect(find.byType(TfSkeletonList), findsOneWidget);
      expect(find.byKey(const ValueKey('categories-empty')), findsNothing);
    });
  });

  group('rename', () {
    tw('renames every task that carries it, then Undo puts them back',
        (t) async {
      late TaskRow a;
      late TaskRow b;
      late TaskRow other;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'wrk');
        b = await task(s, 'b', 'wrk');
        other = await task(s, 'c', 'home');
      });
      await tapVisible(t, inRow('wrk', 'category-rename'));
      await t.pumpAndSettle();
      expect(find.text('Rename wrk'), findsOneWidget);
      expect(find.text('2 tasks change.'), findsOneWidget);
      await t.enterText(dialogField(), 'Work');
      await tapVisible(t, find.byKey(const ValueKey('category-rename-save')));
      await t.pumpAndSettle();
      await app.settle();
      expect((await app.write(() => app.tasks.find(a.id)))!.category, 'Work');
      expect((await app.write(() => app.tasks.find(b.id)))!.category, 'Work');
      expect(
          (await app.write(() => app.tasks.find(other.id)))!.category, 'home');
      expect(find.text('Renamed wrk to Work on 2 tasks.'), findsOneWidget);
      expect(find.byKey(const ValueKey('category-Work')), findsOneWidget);
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect((await app.write(() => app.tasks.find(a.id)))!.category, 'wrk');
      expect(find.byKey(const ValueKey('category-wrk')), findsOneWidget);
    });

    tw('a blank or over-long name is refused and nothing changes', (t) async {
      late TaskRow a;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'work');
      });
      await tapVisible(t, inRow('work', 'category-rename'));
      await t.pumpAndSettle();
      await t.enterText(dialogField(), '   ');
      await tapVisible(t, find.byKey(const ValueKey('category-rename-save')));
      await t.pumpAndSettle();
      expect(find.text('Give the category a name.'), findsOneWidget);
      await t.enterText(dialogField(), 'x' * 61);
      await tapVisible(t, find.byKey(const ValueKey('category-rename-save')));
      await t.pumpAndSettle();
      expect(find.text('Keep it to 60 characters or fewer.'), findsOneWidget);
      expect((await app.write(() => app.tasks.find(a.id)))!.category, 'work');
    });

    tw('typing the name of another category says it will merge', (t) async {
      final app = await open(t, seed: (s) async {
        await task(s, 'a', 'work');
        await task(s, 'b', 'Work');
        await task(s, 'c', 'Work');
      });
      await tapVisible(t, inRow('work', 'category-rename'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('category-merge-note')), findsNothing);
      await t.enterText(dialogField(), 'work');
      await t.pump();
      await t.enterText(dialogField(), 'WORK');
      await t.pump();
      expect(find.byKey(const ValueKey('category-merge-note')), findsOneWidget);
      expect(
          find.text(
              'Work already exists with 2 tasks. These tasks will join it.'),
          findsOneWidget);
      await tapVisible(t, find.byKey(const ValueKey('category-rename-save')));
      await t.pumpAndSettle();
      await app.settle();
      final usage = await app.write(() => repoOf(app).usage());
      expect(usage.single.name, 'Work', reason: 'the existing spelling wins');
      expect(usage.single.total, 3);
    });

    tw('keeping the name closes the dialog without writing', (t) async {
      late TaskRow a;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'work');
      });
      final before = (await app.write(() => app.tasks.find(a.id)))!.hlc;
      await tapVisible(t, inRow('work', 'category-rename'));
      await t.pumpAndSettle();
      await tapVisible(t, find.byKey(const ValueKey('category-rename-save')));
      await t.pumpAndSettle();
      expect(find.byType(TfDialog), findsNothing);
      expect((await app.write(() => app.tasks.find(a.id)))!.hlc, before);
    });

    tw('Undo leaves a task that was edited since, and says so', (t) async {
      late TaskRow a;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'wrk');
      });
      await tapVisible(t, inRow('wrk', 'category-rename'));
      await t.pumpAndSettle();
      await t.enterText(dialogField(), 'Work');
      await tapVisible(t, find.byKey(const ValueKey('category-rename-save')));
      await t.pumpAndSettle();
      await app.settle();
      await app.write(
          () => app.tasks.update(a.id, title: const Value('edited elsewhere')));
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(find.text('That item was changed since, so the undo was skipped.'),
          findsOneWidget);
      expect((await app.write(() => app.tasks.find(a.id)))!.category, 'Work');
    });

    tw('Cancel changes nothing', (t) async {
      late TaskRow a;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'work');
      });
      await tapVisible(t, inRow('work', 'category-rename'));
      await t.pumpAndSettle();
      await t.enterText(dialogField(), 'other');
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect((await app.write(() => app.tasks.find(a.id)))!.category, 'work');
    });
  });

  group('remove', () {
    tw('with no target the tasks keep everything but the category, Undo restores',
        (t) async {
      late TaskRow a;
      late TaskRow b;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'work');
        b = await task(s, 'b', 'work');
        await task(s, 'c', 'home');
      });
      await tapVisible(t, inRow('work', 'category-remove'));
      await t.pumpAndSettle();
      expect(find.text('Remove work?'), findsOneWidget);
      expect(find.textContaining('2 tasks have this category'), findsOneWidget);
      expect(
          find.text(
              'Tasks with no category and no project go back to the Inbox.'),
          findsOneWidget);
      await tapVisible(
          t, find.byKey(const ValueKey('category-remove-confirm')));
      await t.pumpAndSettle();
      await app.settle();
      for (final id in [a.id, b.id]) {
        final row = (await app.write(() => app.tasks.find(id)))!;
        expect(row.category, isNull);
      }
      expect((await app.write(() => app.tasks.find(a.id)))!.title, 'a');
      expect(find.byKey(const ValueKey('category-work')), findsNothing);
      expect(find.text('Removed work from 2 tasks.'), findsOneWidget);
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect((await app.write(() => app.tasks.find(a.id)))!.category, 'work');
      expect(find.byKey(const ValueKey('category-work')), findsOneWidget);
    });

    tw('choosing another category moves the tasks into it (a merge)',
        (t) async {
      final app = await open(t, seed: (s) async {
        await task(s, 'a', 'work');
        await task(s, 'b', 'home');
      });
      await tapVisible(t, inRow('work', 'category-remove'));
      await t.pumpAndSettle();
      t
          .widget<TfSelect<String>>(find.byType(TfSelect<String>))
          .onChanged!('home');
      await t.pumpAndSettle();
      expect(
          find.text(
              'home already exists with 1 task. These tasks will join it.'),
          findsOneWidget);
      expect(find.text('Move tasks'), findsOneWidget);
      await tapVisible(
          t, find.byKey(const ValueKey('category-remove-confirm')));
      await t.pumpAndSettle();
      await app.settle();
      final usage = await app.write(() => repoOf(app).usage());
      expect(usage.single.name, 'home');
      expect(usage.single.total, 2);
      expect(find.text('Moved 1 task from work to home.'), findsOneWidget);
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect((await app.write(() => repoOf(app).usage())).map((u) => u.name),
          ['home', 'work']);
    });

    tw('the only category has no one to move to, only "No category"',
        (t) async {
      await open(t, seed: (s) async {
        await task(s, 'a', 'work');
      });
      await tapVisible(t, inRow('work', 'category-remove'));
      await t.pumpAndSettle();
      final select = t.widget<TfSelect<String>>(find.byType(TfSelect<String>));
      expect(select.options.map((o) => o.label), ['No category']);
    });

    tw('Cancel changes nothing', (t) async {
      late TaskRow a;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'work');
      });
      await tapVisible(t, inRow('work', 'category-remove'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect((await app.write(() => app.tasks.find(a.id)))!.category, 'work');
    });
  });

  group('the hub', () {
    tw('Settings lists Categories and the row opens it', (t) async {
      final app = await pumpApp(t, useApp: true, size: const Size(1280, 2000));
      app.container.read(appRouterProvider).go('/settings');
      await app.settle();
      // Categories is one of the rows under More settings (P16-K5).
      await openMoreSettings(t);
      final row = find.text('Rename or merge the categories on your tasks');
      await revealInSettingsHub(t, row);
      await t.tap(row);
      await app.settle();
      expect(app.container.read(appRouterProvider).state.uri.path,
          '/settings/categories');
      expect(find.byType(CategoriesScreen), findsOneWidget);
    });

    tw('Settings search finds it by a related word', (t) async {
      final app = await pumpApp(t, useApp: true, size: const Size(1280, 2000));
      app.container.read(appRouterProvider).go('/settings');
      await app.settle();
      final field = find.descendant(
        of: find.byType(ListView),
        matching: find.byType(EditableText),
      );
      await t.enterText(field.first, 'merge');
      await app.settle();
      expect(find.text('Categories'), findsWidgets);
    });
  });

  group('keyboard', () {
    tw('Tab reaches Rename, Enter opens it, Enter in the field saves',
        (t) async {
      late TaskRow a;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'wrk');
      });
      var guard = 0;
      bool onRename() {
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused == null) return false;
        var found = false;
        focused.visitAncestorElements((e) {
          if (e.widget.key == const ValueKey('category-rename')) found = true;
          return !found;
        });
        return found;
      }

      while (!onRename() && guard++ < 20) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      expect(onRename(), isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.byType(TfDialog), findsOneWidget);
      await t.enterText(dialogField(), 'Work');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      await app.settle();
      expect((await app.write(() => app.tasks.find(a.id)))!.category, 'Work');
    });

    tw('Escape closes a dialog without writing', (t) async {
      late TaskRow a;
      final app = await open(t, seed: (s) async {
        a = await task(s, 'a', 'work');
      });
      await tapVisible(t, inRow('work', 'category-rename'));
      await t.pumpAndSettle();
      await pressEscape(t);
      expect(find.byType(TfDialog), findsNothing);
      expect((await app.write(() => app.tasks.find(a.id)))!.category, 'work');
    });
  });

  group('phone size and large text', () {
    for (final platform in TfPlatformKind.values) {
      tw('360 px at 2x text on ${platform.name}: the page and both dialogs',
          (t) async {
        await open(t,
            size: const Size(360, 700),
            platform: platform,
            textScale: 2, seed: (s) async {
          await task(s, 'a', 'A category with a rather long name indeed');
          await task(s, 'b', 'home');
          await task(s, 'c', 'home', done: true);
        });
        expect(t.takeException(), isNull);
        await tapVisible(t, inRow('home', 'category-rename'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.byType(TfDialog), findsOneWidget);
        await pressEscape(t);
        await tapVisible(t, inRow('home', 'category-remove'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await pressEscape(t);
        await t.drag(find.byKey(const ValueKey('categories-list')),
            const Offset(0, -3000));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }
  });
}
