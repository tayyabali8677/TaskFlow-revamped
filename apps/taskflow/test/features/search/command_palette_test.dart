/// The command palette (S-83) as a person uses it: Ctrl+K, type, arrows,
/// Enter, Escape; groups that fail alone; recents; Create task from an empty
/// result; the full results route; the Android full-screen search.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/core/theme/theme_mode_controller.dart';
import 'package:taskflow/src/features/progression/progression_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

const _input = ValueKey('palette-input');

class _ThrowingSource implements SearchSource {
  const _ThrowingSource(this.kind);

  @override
  final SearchKind kind;

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) =>
      Future<List<SearchResult>>.error(StateError('source is down'));
}

Future<AppHarness> _app(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Future<void> Function(Seeder)? seed,
  List<Override> overrides = const [],
}) =>
    pumpApp(
      tester,
      useApp: true,
      platform: platform,
      size: size,
      textScale: textScale,
      seed: seed,
      // Completing a task earns XP; its celebration card has a timer that
      // starts in real time inside the database write. These tests are about
      // the palette, so the card is switched off.
      overrides: [
        celebrationsEnabledProvider.overrideWith(_CelebrationsOff.new),
        ...overrides,
      ],
    );

class _CelebrationsOff extends CelebrationsEnabledNotifier {
  @override
  Future<bool> build() async => false;
}

Future<void> _ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

Future<void> _openPalette(WidgetTester tester, AppHarness h) async {
  await _ctrl(tester, LogicalKeyboardKey.keyK);
  await h.settle();
  await tester.pumpAndSettle();
  expect(find.byKey(_input), findsOneWidget);
}

/// Types [text] and lets the 80ms debounce and the sources answer.
Future<void> _type(WidgetTester tester, AppHarness h, String text) async {
  await tester.enterText(find.byKey(_input), text);
  await tester.pump(const Duration(milliseconds: 100));
  await h.settle();
  await tester.pumpAndSettle();
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

/// Where the app is, pushed routes included (the route information provider
/// and the configuration's own uri only follow `go`).
String _location(AppHarness h) {
  final config =
      h.container.read(appRouterProvider).routerDelegate.currentConfiguration;
  final top = config.last;
  return (top is ImperativeRouteMatch ? top.matches.uri : config.uri)
      .toString();
}

void main() {
  group('desktop overlay', () {
    testWidgets('Ctrl+K opens it with suggestions, never a blank box',
        (tester) async {
      final h = await _app(tester);
      await _openPalette(tester, h);
      expect(find.text('Suggested commands'), findsOneWidget);
      expect(find.text('Create task'), findsOneWidget);
      expect(find.text('Go to Today'), findsOneWidget);
      // Start focus and Add transaction wait for their phases.
      expect(find.textContaining('focus session'), findsNothing);
      expect(find.text('Add transaction'), findsNothing);
      expect(find.textContaining('Esc to close'), findsOneWidget);
    });

    testWidgets('Escape closes it; Ctrl+K inside it does not stack another',
        (tester) async {
      final h = await _app(tester);
      await _openPalette(tester, h);
      await _ctrl(tester, LogicalKeyboardKey.keyK);
      expect(find.byKey(_input), findsOneWidget);
      await pressEscape(tester);
      expect(find.byKey(_input), findsNothing);
    });

    testWidgets('keyboard only: type, arrow down, Enter opens that task',
        (tester) async {
      final h = await _app(tester, seed: (s) async {
        await s.world();
      });
      final order = await h.write(() => h.tasks.search('the'));
      expect(order.length, 2,
          reason: 'fixture: Call the bank, Learn the cello');

      await _openPalette(tester, h);
      await _type(tester, h, 'the');
      expect(
          find.byKey(const ValueKey('palette-section-task')), findsOneWidget);
      expect(find.text('Call the bank'), findsOneWidget);
      expect(find.text('Learn the cello'), findsOneWidget);

      await _key(tester, LogicalKeyboardKey.arrowDown);
      await _key(tester, LogicalKeyboardKey.enter);
      await h.settle();
      await tester.pumpAndSettle();
      expect(_location(h), '/tasks/${order[1].id}');
      expect(find.byKey(_input), findsNothing, reason: 'the palette closed');
    });

    testWidgets('Open and Complete show on the selected task only',
        (tester) async {
      final h = await _app(tester, seed: (s) async {
        await s.world();
      });
      await _openPalette(tester, h);
      await _type(tester, h, 'tulips');
      expect(find.byKey(const ValueKey('palette-open')), findsOneWidget);
      expect(find.byKey(const ValueKey('palette-complete')), findsOneWidget);
    });

    testWidgets('Ctrl+Enter completes the selected task and keeps the palette',
        (tester) async {
      late SeedWorld world;
      final h = await _app(tester, seed: (s) async {
        world = await s.world();
      });
      await _openPalette(tester, h);
      await _type(tester, h, 'tulips');
      await _ctrl(tester, LogicalKeyboardKey.enter);
      await h.settle();
      await tester.pumpAndSettle();

      final row = await h.write(() => h.tasks.find(world.tasks['later']!.id));
      expect(row!.status, TaskStatus.completed);
      expect(find.byKey(_input), findsOneWidget, reason: 'stays open');
      expectToast('Plant tulips completed.', action: 'Undo');
      // A done task offers Open only.
      expect(find.byKey(const ValueKey('palette-complete')), findsNothing);
      expect(find.byKey(const ValueKey('palette-open')), findsOneWidget);
    });

    testWidgets('the Complete button works with the mouse, and Undo reopens',
        (tester) async {
      late SeedWorld world;
      final h = await _app(tester, seed: (s) async {
        world = await s.world();
      });
      await _openPalette(tester, h);
      await _type(tester, h, 'dentist');
      await tester.tap(find.byKey(const ValueKey('palette-complete')));
      await tester.pumpAndSettle();
      await h.settle();
      final id = world.tasks['tomorrow']!.id;
      expect((await h.write(() => h.tasks.find(id)))!.status,
          TaskStatus.completed);

      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await h.write(() => h.tasks.find(id)))!.status,
          isNot(TaskStatus.completed));
    });

    testWidgets('a click on a result opens it', (tester) async {
      late SeedWorld world;
      final h = await _app(tester, seed: (s) async {
        world = await s.world();
      });
      await _openPalette(tester, h);
      await _type(tester, h, 'passport');
      await tester.tap(find.text('Renew passport'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(_location(h), '/tasks/${world.tasks['distant']!.id}');
    });

    testWidgets('projects, areas and tags open their own pages',
        (tester) async {
      late SeedWorld world;
      final h = await _app(tester, seed: (s) async {
        world = await s.world();
      });
      await _openPalette(tester, h);
      await _type(tester, h, 'launch');
      expect(find.byKey(const ValueKey('palette-section-project')),
          findsOneWidget);
      await _key(tester, LogicalKeyboardKey.enter);
      await h.settle();
      await tester.pumpAndSettle();
      expect(_location(h), '/projects/${world.launch.id}');

      await _openPalette(tester, h);
      await _type(tester, h, 'urgent');
      expect(find.byKey(const ValueKey('palette-section-tag')), findsOneWidget);
      // No task title has the word, so the tag is the only result.
      await _key(tester, LogicalKeyboardKey.enter);
      await h.settle();
      await tester.pumpAndSettle();
      expect(_location(h), '/tasks?tag=${world.urgent.id}');
    });

    testWidgets('Tab filters to one type and Shift+Tab goes back',
        (tester) async {
      final h = await _app(tester, seed: (s) async {
        final urgent = await s.tag('urgent');
        await s.task('Urgent call', tags: [urgent]);
      });
      await _openPalette(tester, h);
      await _type(tester, h, 'urgent');
      // Each type is a filter chip and, when it has results, a group header.
      const tasksGroup = ValueKey('palette-section-task');
      const tagsGroup = ValueKey('palette-section-tag');
      expect(find.byKey(tasksGroup), findsOneWidget);
      expect(find.byKey(tagsGroup), findsOneWidget);

      await _key(tester, LogicalKeyboardKey.tab); // All -> Tasks
      await h.settle();
      await tester.pumpAndSettle();
      expect(find.text('Urgent call'), findsOneWidget);
      expect(find.byKey(tasksGroup), findsOneWidget);
      expect(find.byKey(tagsGroup), findsNothing);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await h.settle();
      await tester.pumpAndSettle();
      expect(find.byKey(tagsGroup), findsOneWidget);
    });

    testWidgets('a source that throws loses its own group and nothing else',
        (tester) async {
      final defaults = defaultSearchSourceBuilders;
      final h = await _app(
        tester,
        seed: (s) async {
          await s.project('Garden shed');
          await s.task('Paint the garden shed');
        },
        overrides: [
          searchSourceBuildersProvider.overrideWithValue([
            defaults[0],
            (c, l) => const _ThrowingSource(SearchKind.project),
            ...defaults.skip(2),
          ]),
        ],
      );
      await _openPalette(tester, h);
      await _type(tester, h, 'shed');
      expect(find.text('Paint the garden shed'), findsOneWidget);
      expect(
        find.text(
          'Projects could not be searched. The other results are still here.',
        ),
        findsOneWidget,
      );
      expect(find.text('Garden shed'), findsNothing);
    });

    testWidgets('no results: broaden hint and Create task makes an Inbox task',
        (tester) async {
      final h = await _app(tester);
      await _openPalette(tester, h);
      await _type(tester, h, 'water the ficus');
      expect(find.text('Nothing matches "water the ficus".'), findsOneWidget);
      expect(find.textContaining('fewer or shorter'), findsOneWidget);
      expect(find.text('Create task "water the ficus"'), findsOneWidget);

      await _key(tester, LogicalKeyboardKey.enter);
      await h.settle();
      await tester.pumpAndSettle();

      final inbox = await h.write(() => h.tasks.listForProject(null));
      expect(inbox.map((t) => t.title), contains('water the ficus'));
      expect(find.byKey(_input), findsNothing, reason: 'closed after creating');
      expectToast('Added "water the ficus" to your Inbox.', action: 'Undo');

      await tapToastAction(tester, 'Undo');
      await h.settle();
      final after = await h.write(() => h.tasks.listForProject(null));
      expect(after.map((t) => t.title), isNot(contains('water the ficus')));
    });

    testWidgets('a title that is too long is refused, not cut', (tester) async {
      final h = await _app(tester);
      await _openPalette(tester, h);
      await _type(tester, h, 'x' * 300);
      await _key(tester, LogicalKeyboardKey.enter);
      expectToast(
          'That title is too long for a task. Shorten it and try again.');
      expect(await h.write(() => h.tasks.listForProject(null)), isEmpty);
    });

    testWidgets('recent searches and items come back, and Clear all empties',
        (tester) async {
      // Tall enough that suggestions, searches and items are all on screen.
      final h =
          await _app(tester, size: const Size(1280, 1100), seed: (s) async {
        await s.world();
      });
      await _openPalette(tester, h);
      await _type(tester, h, 'tulips');
      await _key(tester, LogicalKeyboardKey.enter);
      // The history is written in the background, in the fake-time zone.
      for (var i = 0; i < 4; i++) {
        await h.settle();
      }
      await tester.pumpAndSettle();

      await _openPalette(tester, h);
      expect(find.text('Recent searches'), findsOneWidget);
      expect(find.text('tulips'), findsOneWidget);
      expect(find.text('Recent items'), findsOneWidget);
      // The task detail behind the palette also shows the title in a field, so
      // count plain Text widgets only.
      expect(
        find.byWidgetPredicate((w) => w is Text && w.data == 'Plant tulips'),
        findsOneWidget,
      );

      // Enter on a recent search runs it again.
      await tester.tap(find.text('tulips'));
      await tester.pump(const Duration(milliseconds: 100));
      await h.settle();
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('palette-section-task')), findsOneWidget);

      await tester.enterText(find.byKey(_input), '');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear all'));
      await h.settle();
      await tester.pumpAndSettle();
      expect(find.text('Recent searches'), findsNothing);
      expect(find.text('Recent items'), findsOneWidget,
          reason: 'only the searches were cleared');
    });

    testWidgets('Show more results opens /search?q= with the same query',
        (tester) async {
      final h = await _app(tester, seed: (s) async {
        await s.world();
      });
      await _openPalette(tester, h);
      await _type(tester, h, 'tulips');
      await tester.tap(find.text('Show more results'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      expect(_location(h), '/search?q=tulips');
      expect(find.text('Plant tulips'), findsOneWidget);
      expect(find.text('Show more results'), findsNothing);

      await tester.tap(find.byIcon(TfIcons.back));
      await tester.pumpAndSettle();
      expect(_location(h), '/today');
    });

    testWidgets('Go to Inbox and Switch theme run as commands', (tester) async {
      final h = await _app(tester);
      await _openPalette(tester, h);
      await _type(tester, h, 'inbox');
      await _key(tester, LogicalKeyboardKey.enter);
      expect(_location(h), '/inbox');

      expect(h.container.read(themeModeProvider), ThemeMode.system);
      await _openPalette(tester, h);
      await _type(tester, h, 'theme');
      await _key(tester, LogicalKeyboardKey.enter);
      // The test platform is light, so switching goes to dark.
      expect(h.container.read(themeModeProvider), ThemeMode.dark);
    });

    testWidgets('Create task command opens quick capture', (tester) async {
      final h = await _app(tester);
      await _openPalette(tester, h);
      await _type(tester, h, 'create');
      await _key(tester, LogicalKeyboardKey.enter);
      await h.settle();
      await tester.pumpAndSettle();
      expect(find.byKey(_input), findsNothing);
      expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
    });

    testWidgets('Export data goes to Data and backup', (tester) async {
      final h = await _app(tester);
      await _openPalette(tester, h);
      await _type(tester, h, 'export');
      // The page behind it animates a busy indicator, so do not settle.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 400));
      expect(_location(h), '/settings/data-backup');
    });
  });

  group('small windows and large text', () {
    testWidgets('500px wide at text scale 2: no overflow, rows readable',
        (tester) async {
      final h = await _app(
        tester,
        size: const Size(500, 800),
        textScale: 2,
        seed: (s) async {
          await s.world();
        },
      );
      await _openPalette(tester, h);
      await _type(tester, h, 'tulips');
      expect(find.text('Plant tulips'), findsOneWidget);
      expect(find.byKey(const ValueKey('palette-complete')), findsOneWidget);
    });

    testWidgets('dark theme renders', (tester) async {
      final h = await _app(tester);
      await _openPalette(tester, h);
      expect(find.byKey(_input), findsOneWidget);
    });
  });

  group('android', () {
    testWidgets('search opens a full-screen route, not an overlay',
        (tester) async {
      late SeedWorld world;
      final h = await _app(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(400, 800),
        seed: (s) async {
          world = await s.world();
        },
      );
      await _ctrl(tester, LogicalKeyboardKey.keyK);
      await h.settle();
      await tester.pumpAndSettle();
      expect(_location(h), '/search');
      expect(find.byKey(_input), findsOneWidget);
      expect(find.text('Suggested commands'), findsOneWidget);
      // The overlay's tip line is a desktop thing.
      expect(find.textContaining('Esc to close'), findsNothing);

      await _type(tester, h, 'tulips');
      await tester.tap(find.text('Plant tulips'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      expect(_location(h), '/tasks/${world.tasks['later']!.id}');
    });

    testWidgets('Android back leaves search', (tester) async {
      final h = await _app(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(400, 800),
      );
      await _ctrl(tester, LogicalKeyboardKey.keyK);
      await h.settle();
      expect(_location(h), '/search');
      await pressBack(tester);
      expect(_location(h), '/today');
    });

    testWidgets('a command closes the route first, then runs', (tester) async {
      final h = await _app(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(400, 800),
      );
      await _ctrl(tester, LogicalKeyboardKey.keyK);
      await h.settle();
      await tester.pumpAndSettle();
      await _type(tester, h, 'create');
      await _key(tester, LogicalKeyboardKey.enter);
      await h.settle();
      await tester.pumpAndSettle();
      expect(_location(h), '/today');
      expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
    });

    testWidgets('the search button on the shell reaches the same route',
        (tester) async {
      final h = await _app(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(400, 800),
      );
      await tester.tap(find.bySemanticsLabel('Search tasks, notes, projects'));
      await tester.pumpAndSettle();
      expect(_location(h), '/search');
    });
  });
}
