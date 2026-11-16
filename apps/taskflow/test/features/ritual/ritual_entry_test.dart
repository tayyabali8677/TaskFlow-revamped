/// The ways into the rituals: the typed routes, a deep link inside the shell,
/// and the card on Today that says where each ritual stands.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/ritual/ritual_today_card.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:taskflow/src/shell/app_shell.dart';

import '../../support/monday_weeks.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';
import 'ritual_harness.dart';

class _FakeState implements GoRouterState {
  _FakeState(this.uri);

  @override
  final Uri uri;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

GoRouterState _state(String location) => _FakeState(Uri.parse(location));

void main() {
  group('RitualRoute', () {
    test('is /ritual, with the kind when there is one', () {
      expect(const RitualRoute().location, '/ritual');
      expect(
        const RitualRoute(kind: RitualKind.evening).location,
        '/ritual?kind=evening',
      );
    });

    test('reads the kind back and ignores an unknown one', () {
      expect(
        RitualRoute.fromState(_state('/ritual?kind=weekly')).kind,
        RitualKind.weekly,
      );
      expect(RitualRoute.fromState(_state('/ritual?kind=noon')).kind, isNull);
      expect(RitualRoute.fromState(_state('/ritual')).kind, isNull);
    });
  });

  group('deep link', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('opens the named ritual inside the shell, ${platform.name}',
          (tester) async {
        final router = buildAppRouter(initialLocation: '/ritual?kind=evening');
        addTearDown(router.dispose);
        final h = await pumpApp(
          tester,
          router: router,
          overrides: [mondayWeeks],
          platform: platform,
          size: platform == TfPlatformKind.desktop
              ? const Size(1280, 2400)
              : const Size(412, 2400),
        );
        await waitLoaded(tester, h);
        expect(find.byType(AppShell), findsOneWidget);
        expect(find.text('Evening ritual'), findsOneWidget);
        await unmount(tester);
      });
    }

    testWidgets('a bare /ritual opens the hub', (tester) async {
      final router = buildAppRouter(initialLocation: '/ritual');
      addTearDown(router.dispose);
      final h = await pumpApp(
        tester,
        router: router,
        overrides: [mondayWeeks],
        size: const Size(1280, 2400),
      );
      await waitLoaded(tester, h);
      expect(find.text('Daily ritual'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('the Today card', () {
    Future<AppHarness> openCard(
      WidgetTester tester, {
      Future<void> Function(Seeder s)? seed,
    }) async {
      final h = await pumpApp(
        tester,
        home: const SingleChildScrollView(child: RitualTodayCard()),
        overrides: [mondayWeeks],
        seed: (s) async {
          if (seed != null) await seed(s);
        },
      );
      await waitLoaded(tester, h);
      return h;
    }

    testWidgets('offers the three rituals before anything is started',
        (tester) async {
      await openCard(tester);
      expect(find.text('Rituals'), findsOneWidget);
      expect(find.text('Start the morning ritual'), findsOneWidget);
      expect(find.text('Start the evening ritual'), findsOneWidget);
      expect(find.text('Weekly review'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('says where each ritual stands', (tester) async {
      await openCard(tester, seed: (s) async {
        final r = s.container.read(ritualRepositoryProvider);
        await r.start('morning', today);
        await r.complete('morning', today);
        await r.start('evening', today);
        final w = s.container.read(weeklyReviewRepositoryProvider);
        await w.start(monday);
      });
      expect(find.text('Morning ritual done'), findsOneWidget);
      expect(find.text('Resume the evening ritual'), findsOneWidget);
      expect(find.text('Resume the weekly review'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a finished week reads as done', (tester) async {
      await openCard(tester, seed: (s) async {
        final w = s.container.read(weeklyReviewRepositoryProvider);
        await w.start(monday);
        await w.complete(monday);
      });
      expect(find.text('Weekly review done'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('each button goes to its ritual', (tester) async {
      final router = buildAppRouter(initialLocation: '/today');
      addTearDown(router.dispose);
      final h = await pumpApp(
        tester,
        router: router,
        overrides: [mondayWeeks],
        size: const Size(1280, 2400),
      );
      await waitLoaded(tester, h);
      expect(find.byKey(const ValueKey('ritual-today')), findsOneWidget);
      await tester.tap(find.text('Start the evening ritual'));
      await tester.pump();
      await waitLoaded(tester, h);
      expect(find.text('Evening ritual'), findsOneWidget);
      router.go('/today');
      await tester.pump();
      await waitLoaded(tester, h);
      await tester.tap(find.text('Weekly review'));
      await tester.pump();
      await waitLoaded(tester, h);
      expect(find.text('Oct 26 to Nov 1'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('keeps working at 360 px wide and 2x text', (tester) async {
      for (final platform in TfPlatformKind.values) {
        await pumpApp(
          tester,
          platform: platform,
          size: const Size(360, 740),
          textScale: 2,
          home: const SingleChildScrollView(child: RitualTodayCard()),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await unmount(tester);
      }
    });
  });
}
