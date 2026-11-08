/// S-93 Help (P7-T42): searchable topics with a link to the screen each one is
/// about, a two-pane layout on a wide window and list-then-topic on a narrow
/// one, the keyboard reference, and the version line.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/settings/help/help_screen.dart';
import 'package:taskflow/src/features/settings/help/help_topics.dart';
import 'package:taskflow/src/features/settings/shortcuts/shortcuts_reference.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';

import '../../../support/pump_app.dart';

final _en = AppLocalizationsEn();

HelpTopic _topic(String id, String title, String body) => HelpTopic(
      id: id,
      group: HelpGroup.start,
      title: (_) => title,
      body: (_) => body,
    );

void main() {
  group('the topics', () {
    test('ids are unique and every topic has a title and a body', () {
      final ids = [for (final t in helpTopics) t.id];
      expect(ids.toSet(), hasLength(ids.length));
      for (final t in helpTopics) {
        expect(t.title(_en).trim(), isNotEmpty, reason: t.id);
        expect(t.body(_en).trim(), isNotEmpty, reason: t.id);
      }
    });

    test('every jump-to-screen link is a real route', () {
      final router = buildAppRouter();
      addTearDown(router.dispose);
      for (final t in helpTopics) {
        final target = t.target;
        if (target == null) continue;
        final match = router.configuration.findMatch(Uri.parse(target.path));
        expect(match.isError, isFalse, reason: '${t.id}: ${target.path}');
        expect(target.screenName(_en).trim(), isNotEmpty, reason: t.id);
      }
    });

    test('every group has a name and at least one topic', () {
      for (final g in HelpGroup.values) {
        expect(helpGroupTitle(_en, g), isNotEmpty);
        expect(helpTopics.where((t) => t.group == g), isNotEmpty,
            reason: g.name);
      }
    });

    test('topics of a group sit together, in reading order', () {
      final seen = <HelpGroup>{};
      HelpGroup? last;
      for (final t in helpTopics) {
        if (t.group != last) {
          expect(seen.contains(t.group), isFalse,
              reason: '${t.group.name} is split');
          seen.add(t.group);
          last = t.group;
        }
      }
    });

    test('lookup by id', () {
      expect(helpTopicById('tasks')?.id, 'tasks');
      expect(helpTopicById('nope'), isNull);
      expect(helpTopicById(null), isNull);
    });
  });

  group('ranking', () {
    final topics = [
      _topic('a', 'Garden notes', 'Plants and the weather.'),
      _topic('b', 'Weather', 'How the weather shapes your garden.'),
      _topic('c', 'Reminders and alerts', 'Notes about quiet hours.'),
      _topic('d', 'Tasks', 'Weather and garden are not here, only tasks.'),
    ];
    List<String> ids(String q) =>
        [for (final t in rankHelpTopics(_en, q, topics: topics)) t.id];

    test('an empty query is every topic in reading order', () {
      expect(ids(''), ['a', 'b', 'c', 'd']);
      expect(ids('   '), ['a', 'b', 'c', 'd']);
    });

    test('a title hit outranks a body hit', () {
      expect(ids('weather').first, 'b');
      expect(ids('weather'), ['b', 'a', 'd']);
    });

    test('a title that starts with the word outranks one that only has it', () {
      expect(ids('notes').first, 'a');
      expect(ids('notes'), ['a', 'c']);
    });

    test('every word must appear, in the title or the body', () {
      expect(ids('weather garden'), ['b', 'a', 'd']);
      expect(ids('weather zebra'), isEmpty);
    });

    test('case and surrounding spaces do not matter', () {
      expect(ids('  WEATHER '), ids('weather'));
    });

    test('ties keep reading order', () {
      final same = [
        _topic('x', 'Alpha', 'Common.'),
        _topic('y', 'Beta', 'Common.'),
        _topic('z', 'Gamma', 'Common.'),
      ];
      expect([
        for (final t in rankHelpTopics(_en, 'common', topics: same)) t.id,
      ], [
        'x',
        'y',
        'z'
      ]);
    });

    test('searching any real title finds that topic first', () {
      for (final t in helpTopics) {
        final found = rankHelpTopics(_en, t.title(_en));
        expect(found.first.id, t.id, reason: t.title(_en));
      }
    });

    test('a word only in the body still finds its topic', () {
      final found = rankHelpTopics(_en, 'quiet hours');
      expect(found.map((t) => t.id), contains('repeat'));
    });
  });

  group('the screen', () {
    Future<AppHarness> pumpHelp(
      WidgetTester tester, {
      String? topic,
      Size size = const Size(1200, 2400),
      double textScale = 1,
      Brightness brightness = Brightness.light,
      TfPlatformKind platform = TfPlatformKind.desktop,
    }) async {
      PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'taskflow',
        version: '1.2.3',
        buildNumber: '45',
        buildSignature: '',
      );
      final app = await pumpApp(
        tester,
        useApp: true,
        size: size,
        textScale: textScale,
        brightness: brightness,
        platform: platform,
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ],
      );
      final location =
          topic == null ? '/settings/help' : '/settings/help?topic=$topic';
      app.container.read(appRouterProvider).go(location);
      await app.settle();
      return app;
    }

    String location(AppHarness app) => app.container
        .read(appRouterProvider)
        .routeInformationProvider
        .value
        .uri
        .toString();

    testWidgets(
        'wide: groups and topics on the left, the first topic on the '
        'right, and the version line', (tester) async {
      final app = await pumpHelp(tester);
      expect(find.byType(HelpScreen), findsOneWidget);
      for (final g in HelpGroup.values) {
        expect(find.text(helpGroupTitle(_en, g)), findsWidgets);
      }
      // The first topic is open beside the list.
      expect(find.text(helpTopics.first.body(_en)), findsOneWidget);
      expect(find.text('Version 1.2.3, build 45'), findsOneWidget);
      await app.dispose();
    });

    testWidgets('wide: choosing a topic opens it in place and keeps the list',
        (tester) async {
      final app = await pumpHelp(tester);
      await tester.tap(find.text('Backups and moving your data'));
      await app.settle();
      expect(location(app), '/settings/help?topic=backup');
      expect(find.text(helpTopicById('backup')!.body(_en)), findsOneWidget);
      expect(find.text('Quick capture'), findsOneWidget, reason: 'list stays');
      await app.dispose();
    });

    testWidgets('the jump-to-screen button goes there', (tester) async {
      final app = await pumpHelp(tester, topic: 'tasks');
      await tester.tap(find.text('Open Tasks'));
      await app.settle();
      expect(location(app), '/tasks');
      await app.dispose();
    });

    testWidgets('a settings topic jumps into Settings', (tester) async {
      final app = await pumpHelp(tester, topic: 'appearance');
      await tester.tap(find.text('Open Appearance'));
      await app.settle();
      expect(location(app), '/settings/appearance');
      await app.dispose();
    });

    testWidgets('the shortcuts topic opens the reference', (tester) async {
      final app = await pumpHelp(tester, topic: 'shortcuts');
      await tester.tap(find.text('Show the shortcuts'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ShortcutsReferenceBody), findsOneWidget);
      await app.dispose();
    });

    testWidgets('an unknown topic id falls back to the list', (tester) async {
      final app = await pumpHelp(
        tester,
        topic: 'no-such-topic',
        size: const Size(400, 800),
      );
      expect(find.text('Where your data lives'), findsOneWidget);
      expect(find.text('All topics'), findsNothing);
      await app.dispose();
    });

    group('search', () {
      Finder box() => find.descendant(
            of: find.byType(HelpScreen),
            matching: find.byType(EditableText),
          );

      testWidgets('ranks by title first and shows no group headings',
          (tester) async {
        final app = await pumpHelp(tester);
        await tester.enterText(box(), 'backup');
        await app.settle();
        expect(find.text(helpGroupTitle(_en, HelpGroup.tasks)), findsNothing);
        expect(find.text('Backups and moving your data'), findsWidgets);
        expect(find.text('Where your data lives'), findsNothing);
        await app.dispose();
      });

      testWidgets('a search with no match says so and can be cleared',
          (tester) async {
        final app = await pumpHelp(tester);
        await tester.enterText(box(), 'zebra');
        await app.settle();
        expect(find.text('No help topic matches "zebra"'), findsOneWidget);
        await tester.tap(find.text('Show all topics'));
        await app.settle();
        expect(find.text('No help topic matches "zebra"'), findsNothing);
        expect(find.text('Where your data lives'), findsWidgets);
        await app.dispose();
      });

      testWidgets('the best hit is shown on the right', (tester) async {
        final app = await pumpHelp(tester);
        await tester.enterText(box(), 'reminders');
        await app.settle();
        expect(
          find.text(helpTopicById('repeat')!.body(_en)),
          findsOneWidget,
        );
        await app.dispose();
      });
    });

    group('narrow', () {
      testWidgets(
          'the list first; a topic opens as its own page and back '
          'returns to the list', (tester) async {
        final app = await pumpHelp(tester, size: const Size(400, 800));
        expect(find.text('Where your data lives'), findsOneWidget);
        expect(find.text(helpTopics.first.body(_en)), findsNothing);

        await tester.tap(find.text('Where your data lives'));
        await app.settle();
        expect(find.text(helpTopics.first.body(_en)), findsOneWidget);
        expect(find.text('All topics'), findsOneWidget);
        expect(find.text('Quick capture'), findsNothing, reason: 'no list');

        await tester.tap(find.text('All topics'));
        await app.settle();
        expect(find.text(helpTopics.first.body(_en)), findsNothing);
        expect(find.text('Quick capture'), findsOneWidget);
        await app.dispose();
      });

      testWidgets('the system back button does the same', (tester) async {
        final app = await pumpHelp(tester, size: const Size(400, 800));
        await tester.tap(find.text('Where your data lives'));
        await app.settle();
        await tester.binding.handlePopRoute();
        await app.settle();
        expect(find.text(helpTopics.first.body(_en)), findsNothing);
        expect(find.text('Quick capture'), findsOneWidget);
        await app.dispose();
      });
    });

    testWidgets('a version that cannot be read says so instead of failing',
        (tester) async {
      final info = Completer<PackageInfo>();
      final app = await pumpApp(
        tester,
        home: HelpScreen(packageInfo: info.future),
        size: const Size(1200, 2400),
      );
      expect(find.textContaining('Version information'), findsNothing);
      info.completeError(StateError('no plugin'));
      await app.settle();
      expect(
          find.text('Version information is not available.'), findsOneWidget);
      expect(find.textContaining('StateError'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('keys alone: Tab to a topic and Enter opens it',
        (tester) async {
      final app = await pumpHelp(tester);
      bool onTopic() {
        final focused = FocusManager.instance.primaryFocus?.context;
        return focused != null &&
            focused.findAncestorWidgetOfExactType<InkWell>() != null &&
            focused.findAncestorWidgetOfExactType<HelpScreen>() != null;
      }

      for (var i = 0; i < 12 && !onTopic(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(onTopic(), isTrue, reason: 'a topic row is reachable by Tab');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await app.settle();
      expect(location(app), startsWith('/settings/help?topic='));
      await app.dispose();
    });

    group('layout', () {
      for (final platform in TfPlatformKind.values) {
        for (final dark in [false, true]) {
          testWidgets(
              '360 wide, 2x text, ${platform.name}, '
              '${dark ? 'dark' : 'light'}: list and topic', (tester) async {
            final app = await pumpHelp(
              tester,
              size: const Size(360, 700),
              textScale: 2,
              brightness: dark ? Brightness.dark : Brightness.light,
              platform: platform,
            );
            final list = find.byKey(const ValueKey('help-list'));
            expect(list, findsOneWidget);
            for (var i = 0; i < 25; i++) {
              await tester.drag(list, const Offset(0, -300));
              await tester.pump();
            }
            expect(tester.takeException(), isNull);

            app.container
                .read(appRouterProvider)
                .go('/settings/help?topic=finance');
            await app.settle();
            final topic = find.byKey(const ValueKey('help-topic'));
            expect(topic, findsOneWidget);
            await tester.drag(topic, const Offset(0, -300));
            await tester.pump();
            expect(tester.takeException(), isNull);
            await app.dispose();
          });
        }
      }

      testWidgets('wide at 2x text has no overflow', (tester) async {
        final app = await pumpHelp(
          tester,
          size: const Size(1000, 700),
          textScale: 2,
          topic: 'finance',
        );
        expect(tester.takeException(), isNull);
        await app.dispose();
      });
    });
  });
}
