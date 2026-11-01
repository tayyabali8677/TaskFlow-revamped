/// Tags (S-15): usage counts, create, inline rename with clash messages
/// (including Urdu and Arabic spelling variants), merge with a preview, delete
/// with counts and Undo, search, sort, and "show tasks".
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tags/tags_providers.dart';
import 'package:taskflow/src/features/tags/tags_screen.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

/// urgent: 2 tasks, errand: 1 task shared with urgent, later: unused.
Future<void> _world(Seeder s) async {
  final urgent = await s.tag('urgent');
  final errand = await s.tag('errand');
  await s.tag('later');
  await s.task('One', tags: [urgent]);
  await s.task('Two', tags: [urgent, errand]);
  await s.task('Three', tags: [errand]);
}

Future<AppHarness> _pump(
  WidgetTester tester, {
  Future<void> Function(Seeder s)? seed = _world,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  TfPlatformKind platform = TfPlatformKind.desktop,
  GoRouter? router,
}) =>
    router == null
        ? pumpApp(
            tester,
            home: const TagsScreen(),
            seed: seed,
            size: size,
            textScale: textScale,
            brightness: brightness,
            platform: platform,
          )
        : pumpApp(
            tester,
            router: router,
            seed: seed,
            size: size,
            textScale: textScale,
            brightness: brightness,
            platform: platform,
          );

Future<void> _menu(AppHarness app, String tag) async {
  final button = find.bySemanticsLabel('Actions for $tag');
  await app.tester.ensureVisible(button);
  await app.tester.pumpAndSettle();
  await app.tester.tap(button);
  await app.tester.pumpAndSettle();
}

Finder get _addField => find.byWidgetPredicate(
      (w) => w is TfTextField && w.semanticLabel == 'New tag name',
    );

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(
    find.descendant(of: field, matching: find.byType(EditableText)),
    text,
  );
  await tester.pump();
}

void main() {
  testWidgets('lists tags with live usage counts', (tester) async {
    final app = await _pump(tester);
    expect(find.text('urgent'), findsOneWidget);
    expect(find.text('2 tasks'), findsNWidgets(2));
    expect(find.text('0 tasks'), findsOneWidget);
    // A new tag appears live, with its own zero.
    await app.write(() => app.tags.create(name: 'fresh'));
    expect(find.text('fresh'), findsOneWidget);
    expect(find.text('0 tasks'), findsNWidgets(2));
    // A task joining a project changes nothing here; completing is not a tag
    // change. Usage follows memberships only.
  });

  testWidgets('first use explains tags', (tester) async {
    await _pump(tester, seed: null);
    expect(find.text('No tags yet'), findsOneWidget);
  });

  group('create', () {
    testWidgets('adds a tag', (tester) async {
      final app = await _pump(tester);
      await _type(tester, _addField, 'waiting');
      await tester.tap(find.widgetWithText(TfButton, 'Add tag'));
      await app.settle();
      expect(find.text('waiting'), findsOneWidget);
    });

    testWidgets('a blank name is refused', (tester) async {
      await _pump(tester);
      await tester.tap(find.widgetWithText(TfButton, 'Add tag'));
      await tester.pumpAndSettle();
      expect(find.text('Give the tag a name.'), findsOneWidget);
    });

    testWidgets('a near-duplicate is refused with the existing name',
        (tester) async {
      final app = await _pump(tester);
      await _type(tester, _addField, '  URGENT ');
      await tester.tap(find.widgetWithText(TfButton, 'Add tag'));
      await app.settle();
      expect(find.textContaining('already exists'), findsOneWidget);
      final all = await app.write(() => app.tags.list());
      expect(all.where((t) => t.name.toLowerCase().contains('urgent')),
          hasLength(1));
    });

    testWidgets('Arabic and Persian spelling variants clash', (tester) async {
      final app = await _pump(
        tester,
        seed: (s) async {
          await s.tag('کتاب خانه'); // Persian kaf
        },
      );
      await _type(tester, _addField, 'كتاب خانه'); // Arabic kaf
      await tester.tap(find.widgetWithText(TfButton, 'Add tag'));
      await app.settle();
      expect(
          find.textContaining('too close to the existing tag'), findsOneWidget);
      expect(find.text('Keep "کتاب خانه" instead'), findsOneWidget);
      final all = await app.write(() => app.tags.list());
      expect(all, hasLength(1));
    });
  });

  group('rename', () {
    testWidgets('renames inline', (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'later');
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await _type(
        tester,
        find.byWidgetPredicate(
          (w) => w is TfTextField && w.semanticLabel == 'Rename later',
        ),
        'someday',
      );
      await tester.tap(find.widgetWithText(TfButton, 'Save'));
      await app.settle();
      expect(find.text('someday'), findsOneWidget);
      expect(find.text('later'), findsNothing);
    });

    testWidgets('a clash shows the message and offers a merge instead',
        (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'later');
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await _type(
        tester,
        find.byWidgetPredicate(
          (w) => w is TfTextField && w.semanticLabel == 'Rename later',
        ),
        'Errand',
      );
      await tester.tap(find.widgetWithText(TfButton, 'Save'));
      await app.settle();
      expect(find.textContaining('already exists'), findsOneWidget);
      expect(
        find.text('Merge "later" into "errand" instead'),
        findsOneWidget,
      );
      await tester.tap(find.text('Merge "later" into "errand" instead'));
      await tester.pumpAndSettle();
      expect(find.text('Merge later'), findsOneWidget);
    });
  });

  testWidgets('rename clashes with an Arabic/Urdu variant of another tag',
      (tester) async {
    final app = await _pump(
      tester,
      seed: (s) async {
        await s.tag('later');
        await s.tag('پاکستانی'); // Farsi/Urdu yeh U+06CC
      },
    );
    await _menu(app, 'later');
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await _type(
      tester,
      find.byWidgetPredicate(
        (w) => w is TfTextField && w.semanticLabel == 'Rename later',
      ),
      'پاکستاني', // Arabic yeh U+064A
    );
    await tester.tap(find.widgetWithText(TfButton, 'Save'));
    await app.settle();
    expect(
        find.textContaining('too close to the existing tag'), findsOneWidget);
    expect(find.text('Merge "later" into "پاکستانی" instead'), findsOneWidget);
    final all = await app.write(() => app.tags.list());
    expect(all.map((t) => t.name), contains('later'));
  });

  group('merge', () {
    testWidgets('previews the exact counts, merges, and says it is final',
        (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'errand');
      await tester.tap(find.text('Merge into another tag'));
      await tester.pumpAndSettle();
      expect(find.text('A merge cannot be undone.'), findsOneWidget);

      await tester.tap(find.byType(TfSelect<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('urgent (2 tasks)').last);
      await tester.pumpAndSettle();

      // errand has tasks Two and Three; Two already has urgent.
      expect(find.text('Tasks that gain urgent'), findsOneWidget);
      expect(_countNextTo(tester, 'Tasks that gain urgent'), '1');
      expect(_countNextTo(tester, 'Tasks that already have urgent'), '1');
      // The counts are on screen before the confirm button, and nothing has
      // been merged yet.
      expect(
        tester.getTopLeft(find.text('Tasks that gain urgent')).dy,
        lessThan(
          tester.getTopLeft(find.widgetWithText(TfButton, 'Merge tags')).dy,
        ),
      );
      expectNoToast('Merged errand into urgent. 1 task gained urgent.');
      expect(
        (await app.write(() => app.tags.list())).map((t) => t.name),
        contains('errand'),
      );

      await tester.tap(find.widgetWithText(TfButton, 'Merge tags'));
      await app.settle();
      expect(find.text('errand'), findsNothing);
      expectToast('Merged errand into urgent. 1 task gained urgent.');
      final usage = await app.write(() => app.tags.usageCounts());
      final urgent = (await app.write(() => app.tags.list()))
          .firstWhere((t) => t.name == 'urgent');
      expect(usage[urgent.id]!.tasks, 3);
    });

    testWidgets('confirm stays disabled until a target is chosen',
        (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'errand');
      await tester.tap(find.text('Merge into another tag'));
      await tester.pumpAndSettle();
      final button = tester.widget<TfButton>(
        find.widgetWithText(TfButton, 'Merge tags'),
      );
      expect(button.onPressed, isNull);
      expect(button.disabledReason, 'Choose which tag to keep first.');
    });
  });

  group('delete', () {
    testWidgets('shows the affected count, deletes, and Undo restores',
        (tester) async {
      final app = await _pump(tester);
      await _menu(app, 'urgent');
      await tester.tap(find.text('Delete tag'));
      await tester.pumpAndSettle();
      expect(find.text('Delete urgent?'), findsOneWidget);
      expect(_countNextTo(tester, 'Tasks losing this tag'), '2');
      await tester.tap(find.widgetWithText(TfButton, 'Delete tag'));
      await app.settle();
      expect(find.text('urgent'), findsNothing);
      expectToast('Deleted urgent.', action: 'Undo');

      await tapToastAction(tester, 'Undo');
      await app.settle();
      expect(find.text('urgent'), findsOneWidget);
      expect(find.text('2 tasks'), findsNWidgets(2));
    });
  });

  testWidgets('Undo of a delete declines when the tag changed since',
      (tester) async {
    final app = await _pump(tester);
    await _menu(app, 'later');
    await tester.tap(find.text('Delete tag'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TfButton, 'Delete tag'));
    await app.settle();
    expectToast('Deleted later.', action: 'Undo');
    await app.write(
      () => app.db.customStatement(
        "UPDATE tags SET hlc = 'zzzz-newer' WHERE name = 'later'",
      ),
    );
    await tapToastAction(tester, 'Undo');
    await app.settle();
    expectToast('That item was changed since, so the undo was skipped.');
    expect(find.text('later'), findsNothing);
  });

  group('accessibility and lifecycle', () {
    testWidgets('Android targets are at least 48px', (tester) async {
      await _pump(
        tester,
        size: const Size(360, 640),
        platform: TfPlatformKind.android,
      );
      final target = find.bySemanticsLabel('Actions for urgent');
      expect(target, findsWidgets);
      final size = tester.getSize(target.first);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('providers dispose with the screen (no leaked subscription)',
        (tester) async {
      var disposed = 0;
      var listened = 0;
      final app = await pumpApp(
        tester,
        home: const TagsScreen(),
        seed: _world,
        overrides: [
          tagsAllProvider.overrideWith((ref) {
            listened++;
            ref.onDispose(() => disposed++);
            return ref.watch(tagRepositoryProvider).watchAll();
          }),
          tagUsageProvider.overrideWith((ref) {
            listened++;
            ref.onDispose(() => disposed++);
            return ref.watch(tagRepositoryProvider).watchUsageCounts();
          }),
        ],
      );
      expect(listened, 2);
      expect(disposed, 0);
      // Same scope, screen gone: only the screen's subscriptions end.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: app.container,
          child: const SizedBox(),
        ),
      );
      await app.settle();
      expect(disposed, 2);
    });
  });

  group('find and order', () {
    testWidgets('search narrows and no results can be cleared', (tester) async {
      final app = await _pump(tester);
      await _type(
        tester,
        find.byType(TfSearchField),
        'err',
      );
      await app.settle();
      expect(find.text('urgent'), findsNothing);
      expect(find.text('errand'), findsOneWidget);
      await _type(tester, find.byType(TfSearchField), 'zzz');
      await app.settle();
      expect(find.text('No tags match'), findsOneWidget);
      await tester.tap(find.text('Clear search').last);
      await app.settle();
      expect(find.text('urgent'), findsOneWidget);
    });

    testWidgets('sorting by usage puts the most used first', (tester) async {
      final app = await _pump(
        tester,
        seed: (s) async {
          await s.tag('aaa');
          final busy = await s.tag('zzz');
          await s.task('X', tags: [busy]);
        },
      );
      double y(String t) => tester.getTopLeft(find.text(t)).dy;
      expect(y('aaa'), lessThan(y('zzz')));
      await tester.tap(find.text('Most used'));
      await app.settle();
      expect(y('zzz'), lessThan(y('aaa')));
    });

    testWidgets('Show tasks opens the Tasks list filtered to the tag',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/tags',
        routes: [
          GoRoute(
              path: '/tags',
              builder: (_, __) => const Scaffold(body: TagsScreen())),
          GoRoute(
            path: '/tasks',
            builder: (_, state) => Text('tasks ${state.uri.query}'),
          ),
        ],
      );
      final app = await _pump(tester, router: router);
      await _menu(app, 'urgent');
      await tester.tap(find.text('Show tasks'));
      await tester.pumpAndSettle();
      final id = (await app.write(() => app.tags.list()))
          .firstWhere((t) => t.name == 'urgent')
          .id;
      expect(find.text('tasks tag=$id'), findsOneWidget);
    });
  });

  testWidgets('360x640 at 2x text in dark renders without overflow',
      (tester) async {
    await _pump(
      tester,
      size: const Size(360, 640),
      textScale: 2,
      brightness: Brightness.dark,
      platform: TfPlatformKind.android,
    );
    await tester.scrollUntilVisible(
      find.text('urgent'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}

/// The figure shown beside [label] in a consequence list.
String? _countNextTo(WidgetTester tester, String label) {
  final row = find.ancestor(of: find.text(label), matching: find.byType(Row));
  final texts = tester
      .widgetList<Text>(
          find.descendant(of: row.first, matching: find.byType(Text)))
      .map((t) => t.data)
      .toList();
  return texts.length > 1 ? texts[1] : null;
}
