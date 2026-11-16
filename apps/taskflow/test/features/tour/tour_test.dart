/// The guided tour (S-93, C-53, P15-T08): steps and modules, the controller
/// and the first-run offer, and the overlay on both shells: never blocks a
/// tap, Escape and Skip end it, a missing target is said, 360 px at 2x
/// text, right to left, dark, reduced motion and Help.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/settings/help/help_screen.dart';
import 'package:taskflow/src/features/tour/tour_controller.dart';
import 'package:taskflow/src/features/tour/tour_layer.dart';
import 'package:taskflow/src/features/tour/tour_steps.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/shell_support.dart';

ProviderContainer _container(GoRouter router) => ProviderScope.containerOf(
      router.routerDelegate.navigatorKey.currentContext!,
    );

Future<void> _start(WidgetTester tester, GoRouter router) async {
  _container(router).read(tourControllerProvider.notifier).start();
  await tester.pumpAndSettle();
}

Finder get _bubble => find.bySemanticsLabel('Guided tour');

Future<void> _walkAll(WidgetTester tester) async {
  for (var i = 0; i < tourSteps.length; i++) {
    expect(tester.takeException(), isNull);
    final next = find.text('Next');
    if (next.evaluate().isEmpty) break;
    await tester.tap(next);
    await tester.pumpAndSettle();
  }
  expect(find.text('That is the tour'), findsOneWidget);
  await tester.tap(find.text('Done'));
  await tester.pumpAndSettle();
  expect(find.text('That is the tour'), findsNothing);
}

void main() {
  group('steps', () {
    test('a hidden module removes its step, the rest keep their order', () {
      final all = tourStepsFor(TfDestination.values.toSet());
      expect([for (final s in all) s.id],
          ['welcome', 'navigation', 'capture', 'search', 'focus', 'replay']);
      final noFocus = tourStepsFor(
        TfDestination.values.toSet()..remove(TfDestination.focus),
      );
      expect([for (final s in noFocus) s.id],
          ['welcome', 'navigation', 'capture', 'search', 'replay']);
    });
  });

  group('controller and offer', () {
    ProviderContainer make({
      bool offer = true,
      bool setupDone = true,
      MemoryPreferenceStore? store,
      String hidden = '',
    }) {
      final prefs = store ?? MemoryPreferenceStore();
      if (setupDone) prefs.values[onboardingCompletedKey] = '2026-11-01';
      if (hidden.isNotEmpty) prefs.values[modulesHiddenKey] = hidden;
      final c = ProviderContainer(overrides: [
        preferenceStoreProvider.overrideWith((ref) async => prefs),
        tourOfferEnabledProvider.overrideWithValue(offer),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    test('next, back and finish; Done on the last step ends it', () {
      final c = make();
      final t = c.read(tourControllerProvider.notifier);
      expect(c.read(tourControllerProvider).running, isFalse);
      t.start();
      expect(c.read(tourControllerProvider).step!.id, 'welcome');
      t.back();
      expect(c.read(tourControllerProvider).index, 0);
      t.next();
      t.next();
      expect(c.read(tourControllerProvider).step!.id, 'capture');
      t.back();
      expect(c.read(tourControllerProvider).step!.id, 'navigation');
      for (var i = 0; i < 10; i++) {
        t.next();
      }
      expect(c.read(tourControllerProvider).running, isFalse);
    });

    test('starting uses the modules shown now', () async {
      final c = make(hidden: AppModule.focus.name);
      await c.read(moduleSelectionProvider.future);
      c.read(tourControllerProvider.notifier).start();
      expect(
        [for (final s in c.read(tourControllerProvider).steps) s.id],
        isNot(contains('focus')),
      );
    });

    test('the offer shows once, after setup, only when this build offers it',
        () async {
      expect(await make(offer: false).read(tourOfferProvider.future), isFalse);
      expect(
          await make(setupDone: false).read(tourOfferProvider.future), isFalse);
      final store = MemoryPreferenceStore();
      final c = make(store: store);
      expect(await c.read(tourOfferProvider.future), isTrue);
      c.read(tourControllerProvider.notifier).decline();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(store.values[tourSeenKey], isNotNull);
      expect(await c.read(tourOfferProvider.future), isFalse);
    });

    test('starting counts as seen', () async {
      final store = MemoryPreferenceStore();
      final c = make(store: store);
      c.read(tourControllerProvider.notifier).start();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(store.values[tourSeenKey], isNotNull);
    });

    test('the palette command starts the tour', () {
      final ids = [
        for (final b in defaultPaletteCommandBuilders)
          for (final cmd in b(AppLocalizationsEn())) cmd.id,
      ];
      expect(ids, contains(PaletteCommandIds.startTour));
    });
  });

  group('on the desktop shell', () {
    testWidgets('spotlights each target, lets taps through, Done ends it',
        (tester) async {
      final router = await pumpShell(
        tester,
        platform: TfPlatformKind.desktop,
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ],
      );
      await _start(tester, router);
      expect(find.text('Welcome to TaskFlow'), findsOneWidget);
      expect(find.text('Step 1 of 6'), findsOneWidget);
      expect(_bubble, findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Everything has a place'), findsOneWidget);
      expect(find.byKey(const ValueKey('tour-missing')), findsNothing);

      // The scrim does not block: a tap on the sidebar still navigates.
      await tester.tap(find.byKey(const ValueKey('nav-tasks')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('screen-tasks')), findsOneWidget);
      expect(find.text('Everything has a place'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Add anything fast'), findsOneWidget);
      expect(find.byKey(const ValueKey('tour-missing')), findsNothing);
      await _walkAll(tester);
    });

    testWidgets('Escape ends the tour wherever focus is; Skip too',
        (tester) async {
      final router = await pumpShell(
        tester,
        platform: TfPlatformKind.desktop,
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ],
      );
      await _start(tester, router);
      // The primary action has focus.
      final focused = FocusManager.instance.primaryFocus?.context;
      expect(
        focused?.findAncestorWidgetOfExactType<TfButton>()?.label ??
            (focused?.widget is TfButton
                ? (focused!.widget as TfButton).label
                : null),
        'Next',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_bubble, findsNothing);

      await _start(tester, router);
      await tester.tap(find.text('Skip tour'));
      await tester.pumpAndSettle();
      expect(_bubble, findsNothing);
    });

    testWidgets('Tab is not trapped in the bubble', (tester) async {
      final router = await pumpShell(
        tester,
        platform: TfPlatformKind.desktop,
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ],
      );
      await _start(tester, router);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      var left = false;
      for (var i = 0; i < 8 && !left; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final ctx = FocusManager.instance.primaryFocus?.context;
        final inBubble = ctx != null &&
            find
                .ancestor(
                  of: find.byElementPredicate((e) => e == ctx),
                  matching: find.byWidgetPredicate((w) =>
                      w is Semantics && w.properties.label == 'Guided tour'),
                )
                .evaluate()
                .isNotEmpty;
        if (!inBubble) left = true;
      }
      expect(left, isTrue);
    });

    testWidgets('a target that is not on screen is said, not faked',
        (tester) async {
      // A layer with no anchors under it: every target is missing.
      final app = await pumpApp(
        tester,
        home: const TourLayer(child: Scaffold(body: SizedBox.expand())),
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ],
      );
      app.container.read(tourControllerProvider.notifier).start();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tour-missing')), findsNothing);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tour-missing')), findsOneWidget);
      await app.dispose();
    });

    testWidgets('the first-run card starts the tour or goes away',
        (tester) async {
      final store = MemoryPreferenceStore()
        ..values[onboardingCompletedKey] = '2026-11-01';
      await pumpShell(
        tester,
        platform: TfPlatformKind.desktop,
        overrides: [
          preferenceStoreProvider.overrideWith((ref) async => store),
          tourOfferEnabledProvider.overrideWithValue(true),
        ],
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text('New here?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('tour-offer-later')));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text('New here?'), findsNothing);
      expect(store.values[tourSeenKey], isNotNull);
    });

    testWidgets('reduced motion: the bubble is there at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final router = await pumpShell(
        tester,
        platform: TfPlatformKind.desktop,
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ],
      );
      _container(router).read(tourControllerProvider.notifier).start();
      await tester.pump();
      await tester.pump();
      final opacity = tester.widget<Opacity>(find
          .ancestor(
            of: find.text('Welcome to TaskFlow'),
            matching: find.byType(Opacity),
          )
          .first);
      expect(opacity.opacity, 1);
      await tester.pumpAndSettle();
    });
  });

  group('on Android', () {
    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('360 px at 2x text, $name: every step fits', (tester) async {
        final router = await pumpShell(
          tester,
          platform: TfPlatformKind.android,
          size: const Size(360, 740),
          textScale: 2,
          brightness: brightness,
          overrides: [
            preferenceStoreProvider
                .overrideWith((ref) async => MemoryPreferenceStore()),
          ],
        );
        await _start(tester, router);
        await _walkAll(tester);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('right to left: the bubble reads in Arabic and fits',
        (tester) async {
      final router = buildShellTestRouter();
      addTearDown(router.dispose);
      await pumpApp(
        tester,
        router: router,
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
        locale: const Locale('ar'),
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ],
      );
      await tester.pumpAndSettle();
      await _start(tester, router);
      expect(find.text('مرحبًا بك في TaskFlow'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('مرحبًا بك في TaskFlow'))),
        TextDirection.rtl,
      );
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('التالي'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.text('تم'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('جولة إرشادية'), findsNothing);
    });
  });

  testWidgets('Help starts the tour', (tester) async {
    final app = await pumpApp(
      tester,
      home: TourLayer(
        child: Scaffold(
          body: HelpScreen(
            packageInfo: Future.value(PackageInfo(
              appName: 'TaskFlow',
              packageName: 'taskflow',
              version: '1.0.0',
              buildNumber: '1',
            )),
          ),
        ),
      ),
      overrides: [
        preferenceStoreProvider
            .overrideWith((ref) async => MemoryPreferenceStore()),
      ],
    );
    await tester.tap(find.byKey(const ValueKey('help-tour')));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to TaskFlow'), findsOneWidget);
    await app.dispose();
  });
}
