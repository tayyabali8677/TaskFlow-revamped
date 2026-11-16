/// S-85 Appearance (P7-T35): every control applies at once and is stored per
/// device, a custom colour is contrast-checked and says when it was adjusted,
/// reset forgets the choices, and the page has loading, error and
/// write-failure states. Checked at phone width and 2x text for both platform
/// kinds, light and dark, and by keyboard alone.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/theme/appearance.dart';
import 'package:taskflow/src/di/appearance_providers.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/locale_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/theme_providers.dart';
import 'package:taskflow/src/features/settings/appearance/appearance_screen.dart';
import 'package:taskflow/src/features/settings/appearance/theme_picker.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/appearance_providers_test.dart' show FlakyStore;
import '../../../support/pump_app.dart';

Future<({AppHarness app, FlakyStore store})> _pump(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  // Tall enough that the lazy list builds the whole page: eight theme cards
  // (P11) push the accent and reset controls well below the fold.
  Size size = const Size(1280, 4200),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  FlakyStore? store,
  Future<PreferenceStore> Function()? open,
  Locale? locale,
}) async {
  final prefs = store ?? FlakyStore();
  final app = await pumpApp(
    tester,
    home: const AppearanceScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    locale: locale,
    overrides: [
      preferenceStoreProvider.overrideWith(
        (ref) => open != null ? open() : Future.value(prefs),
      ),
    ],
  );
  return (app: app, store: prefs);
}

AppearanceSettings _settings(AppHarness app) =>
    app.container.read(appearanceProvider);

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  // The page is a lazy list: scroll down to build the control first.
  if (find.text(text).evaluate().isEmpty) {
    await _reveal(tester, find.text(text));
  }
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump(const Duration(milliseconds: 100));
}

/// Scrolls the page down until [finder] is built (the list is lazy).
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey('appearance-screen')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pump();
}

void main() {
  testWidgets('shows every control with the defaults', (tester) async {
    final h = await _pump(tester);
    expect(find.text('Appearance'), findsOneWidget);
    for (final label in [
      'Theme',
      'Density',
      'Text size',
      'Accent colour',
      'Preview',
      'Light',
      'Dark',
      'System',
      'Comfortable',
      'Compact',
      '100%',
      'Reset to defaults',
    ]) {
      await _reveal(tester, find.text(label).first);
      expect(find.text(label), findsWidgets, reason: label);
    }
    // The swatches carry their names as spoken labels.
    expect(find.bySemanticsLabel('Theme default, selected'), findsOneWidget);
    expect(find.bySemanticsLabel('Teal'), findsOneWidget);
    expect(_settings(h.app), AppearanceSettings.defaults);
  });

  testWidgets('theme, density and text size apply at once and are stored',
      (tester) async {
    final h = await _pump(tester);

    await _tapText(tester, 'Dark');
    expect(_settings(h.app).themeMode, ThemeMode.dark);
    expect(h.store.values[AppearanceKeys.themeMode], 'dark');

    await _tapText(tester, 'Compact');
    expect(_settings(h.app).density, TfDensity.compact);
    expect(h.store.values[AppearanceKeys.density], 'compact');

    await _tapText(tester, '130%');
    expect(_settings(h.app).textScale, 1.3);
    expect(h.store.values[AppearanceKeys.textScale], '1.3');
  });

  testWidgets('a curated accent is chosen by its swatch', (tester) async {
    final h = await _pump(tester);
    final blue = find.bySemanticsLabel('Blue');
    await tester.ensureVisible(blue);
    await tester.tap(blue);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(_settings(h.app).accent, 'blue');
    expect(h.store.values[AppearanceKeys.accent], 'blue');
    expect(find.bySemanticsLabel('Blue, selected'), findsOneWidget);
  });

  group('custom colour', () {
    testWidgets('a bad value is explained and not applied', (tester) async {
      final h = await _pump(tester);
      await tester.enterText(find.byType(EditableText), '#12');
      await tester.pump();
      expect(find.text('Use six hex digits, such as #B8735A.'), findsOneWidget);
      expect(_settings(h.app).accent, defaultAccentId);
    });

    testWidgets('a good value applies, is stored clean, and the error clears',
        (tester) async {
      final h = await _pump(tester);
      await tester.enterText(find.byType(EditableText), '#12');
      await tester.pump();
      await tester.enterText(find.byType(EditableText), '1b3a63');
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(find.text('Use six hex digits, such as #B8735A.'), findsNothing);
      expect(_settings(h.app).accent, '#1B3A63');
      expect(h.store.values[AppearanceKeys.accent], '#1B3A63');
      // Dark enough already: nothing was moved, nothing is said.
      expect(find.textContaining('Adjusted to'), findsNothing);
    });

    testWidgets(
        'a colour that cannot be read on the page is adjusted and '
        'says so', (tester) async {
      await _pump(tester);
      await tester.enterText(find.byType(EditableText), '#FFFF00');
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(find.textContaining('Adjusted to #'), findsOneWidget);
      expect(
        find.text('Adjusted to #FFFF00 so text on it stays readable.'),
        findsNothing,
        reason: 'the adjusted value, not the requested one, is named',
      );
    });

    testWidgets('choosing a swatch empties the custom field', (tester) async {
      final h = await _pump(tester);
      await tester.enterText(find.byType(EditableText), '#336699');
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      final green = find.bySemanticsLabel('Green');
      await tester.ensureVisible(green);
      await tester.tap(green);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(_settings(h.app).accent, 'green');
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        isEmpty,
      );
    });
  });

  testWidgets('reset goes back to the defaults, forgets the keys and says so',
      (tester) async {
    final h = await _pump(tester);
    await _tapText(tester, 'Dark');
    await _tapText(tester, '150%');
    expect(h.store.values, isNotEmpty);

    await _tapText(tester, 'Reset to defaults');
    expect(_settings(h.app), AppearanceSettings.defaults);
    expect(h.store.values, isEmpty);
    expect(find.text('Appearance is back to the defaults.'), findsOneWidget);
    // Let the toast time out so nothing is left pending.
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a custom colour saved earlier shows in the field once loaded',
      (tester) async {
    final store = FlakyStore()..values[AppearanceKeys.accent] = '#336699';
    await _pump(tester, store: store);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      '#336699',
    );
  });

  group('states', () {
    testWidgets('loading: the controls are there and a skeleton says so',
        (tester) async {
      final gate = Completer<PreferenceStore>();
      await _pump(tester, open: () => gate.future);
      expect(find.bySemanticsLabel('Loading your appearance settings'),
          findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      gate.complete(FlakyStore());
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('Loading your appearance settings'),
          findsNothing);
    });

    testWidgets('error: plain words, no exception text, retry works',
        (tester) async {
      var fail = true;
      final h = await _pump(
        tester,
        open: () async {
          if (fail) throw StateError('database is locked');
          return FlakyStore()..values[AppearanceKeys.themeMode] = 'dark';
        },
      );
      expect(
          find.text('Your saved appearance could not be read'), findsOneWidget);
      expect(find.textContaining('database is locked'), findsNothing);
      expect(find.textContaining('StateError'), findsNothing);
      expect(_settings(h.app), AppearanceSettings.defaults);

      fail = false;
      await _tapText(tester, 'Try again');
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
          find.text('Your saved appearance could not be read'), findsNothing);
      expect(_settings(h.app).themeMode, ThemeMode.dark);
    });

    testWidgets('a write that fails is put back with the standard toast',
        (tester) async {
      final store = FlakyStore();
      final h = await _pump(tester, store: store);
      store.failWrites = true;
      await _tapText(tester, 'Dark');
      expect(_settings(h.app).themeMode, ThemeMode.system);
      expect(
        find.text('That change could not be saved. It was put back.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 10));
    });
  });

  group('theme picker (P10-T03)', () {
    testWidgets('grouped, named, each with a light and a dark preview',
        (tester) async {
      await _pump(tester);
      expect(find.text('Colour theme'), findsOneWidget);
      expect(find.text('Recommended'), findsOneWidget);
      expect(find.text('Previous looks'), findsOneWidget);
      for (final p in TfPalettes.all) {
        expect(find.text(p.name), findsOneWidget, reason: p.id);
        for (final mode in ['light', 'dark']) {
          expect(
            find.byKey(ValueKey('theme-preview-${p.id}-$mode')),
            findsOneWidget,
          );
        }
      }
      expect(find.text('Evergreen on warm paper, with one tangerine signal.'),
          findsOneWidget);
      // Recommended comes first, then Previous looks.
      expect(
        tester.getTopLeft(find.text('Grove')).dy,
        lessThan(tester.getTopLeft(find.text('Previous looks')).dy),
      );
      // Within a group the cards keep reading order: two to a row from
      // 840 px of content (P12-T06), so Classic is beside Tidewater (to its
      // right, left to right) or below it.
      final tide = tester.getTopLeft(find.text('Tidewater (current)'));
      final classic = tester.getTopLeft(find.text('Classic'));
      expect(
        classic.dy > tide.dy || (classic.dy == tide.dy && classic.dx > tide.dx),
        isTrue,
        reason: 'Tidewater $tide, Classic $classic',
      );
    });

    testWidgets('the previews draw each palette\'s own tokens in both modes',
        (tester) async {
      await _pump(tester);
      for (final p in TfPalettes.all) {
        final light = tester.widget<MiniToday>(
          find.byKey(ValueKey('theme-preview-${p.id}-light')),
        );
        final dark = tester.widget<MiniToday>(
          find.byKey(ValueKey('theme-preview-${p.id}-dark')),
        );
        expect(light.colors, same(p.light));
        expect(dark.colors, same(p.dark));
        expect(light.fonts, same(p.fonts));
        // The sidebar strip, the button and the chart lead are the
        // palette's, not the screen's.
        bool hasFill(String key, Color colour) => tester
            .widgetList<Container>(find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(Container),
            ))
            .any((c) =>
                c.color == colour ||
                (c.decoration is BoxDecoration &&
                    (c.decoration! as BoxDecoration).color == colour));
        for (final (mode, set) in [('light', p.light), ('dark', p.dark)]) {
          final key = 'theme-preview-${p.id}-$mode';
          expect(hasFill(key, set.sidebar.background), isTrue, reason: key);
          expect(hasFill(key, set.primary), isTrue, reason: key);
          expect(hasFill(key, set.chart.first), isTrue, reason: key);
        }
      }
    });

    testWidgets('one label per card; the default is selected with a check',
        (tester) async {
      await _pump(tester);
      final grove = find.bySemanticsLabel(
          'Grove. Evergreen on warm paper, with one tangerine signal.');
      expect(grove, findsOneWidget);
      expect(
        tester.getSemantics(grove),
        isSemantics(isButton: true, isSelected: true),
      );
      final classic =
          find.bySemanticsLabel('Classic. The first navy and copper look.');
      expect(
        tester.getSemantics(classic),
        isSemantics(isButton: true, isSelected: false),
      );
      // Not colour alone: a check and a word on the chosen card only.
      expect(find.byKey(const ValueKey('theme-check-grove')), findsOneWidget);
      expect(find.byKey(const ValueKey('theme-check-classic')), findsNothing);
      expect(find.text('In use'), findsOneWidget);
    });

    testWidgets('choosing a theme applies at once and is stored',
        (tester) async {
      final h = await _pump(tester);
      final card = find.byKey(const ValueKey('theme-classic'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(h.app.container.read(themeProvider), 'classic');
      expect(h.store.values[ThemeKeys.theme], 'classic');
      expect(find.byKey(const ValueKey('theme-check-classic')), findsOneWidget);
      expect(find.byKey(const ValueKey('theme-check-grove')), findsNothing);
    });

    testWidgets('Enter or Space on a focused card chooses it', (tester) async {
      final h = await _pump(tester);
      // Back button, then the eight cards in picker order: Grove, Alpine
      // Ledger, Velvet Graphite, Ember Moss, Kiln, Etch, Hero, Tidewater.
      for (var i = 0; i < 9; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(h.app.container.read(themeProvider), 'tidewater');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(h.app.container.read(themeProvider), 'classic');
    });

    testWidgets('reset keeps the theme and the language', (tester) async {
      final store = FlakyStore()
        ..values[ThemeKeys.theme] = 'classic'
        ..values[LanguageKeys.language] = 'es';
      final h = await _pump(tester, store: store, locale: const Locale('en'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(h.app.container.read(themeProvider), 'classic');
      await _tapText(tester, 'Dark');
      await _tapText(tester, 'Reset to defaults');
      expect(_settings(h.app), AppearanceSettings.defaults);
      expect(h.app.container.read(themeProvider), 'classic');
      expect(store.values, {
        ThemeKeys.theme: 'classic',
        LanguageKeys.language: 'es',
      });
      await tester.pump(const Duration(seconds: 10));
    });

    for (final (name, locale) in const [
      ('Arabic', Locale('ar')),
      ('Urdu', Locale('ur')),
    ]) {
      testWidgets('$name (RTL) at 360 px and 2x text: no overflow, mirrored',
          (tester) async {
        await _pump(
          tester,
          platform: TfPlatformKind.android,
          size: const Size(360, 640),
          textScale: 2,
          locale: locale,
        );
        expect(tester.takeException(), isNull);
        final card = find.byKey(const ValueKey('theme-grove'));
        await _reveal(tester, card);
        await tester.ensureVisible(card);
        await tester.pump();
        expect(tester.takeException(), isNull);
        final preview = find.byKey(const ValueKey('theme-preview-grove-light'));
        final dark = find.byKey(const ValueKey('theme-preview-grove-dark'));
        // The light preview leads, so in RTL it is on the right.
        expect(tester.getCenter(preview).dx,
            greaterThan(tester.getCenter(dark).dx));
        expect(
          Directionality.of(tester.element(preview)),
          TextDirection.rtl,
        );
      });
    }

    testWidgets('desktop: preview and words side by side in one column',
        (tester) async {
      // Below 840 px of content the cards are one to a row, each wide enough
      // for its preview beside its words.
      await _pump(tester, size: const Size(860, 1600));
      final preview = find.byKey(const ValueKey('theme-preview-grove-dark'));
      final name = find.text('Grove');
      expect(
          tester.getTopRight(preview).dx, lessThan(tester.getTopLeft(name).dx));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a wide window: two cards to a row, each stacked',
        (tester) async {
      await _pump(tester, size: const Size(1280, 2400));
      final grove =
          tester.getTopLeft(find.byKey(const ValueKey('theme-grove')));
      final tide =
          tester.getTopLeft(find.byKey(const ValueKey('theme-tidewater')));
      final classic =
          tester.getTopLeft(find.byKey(const ValueKey('theme-classic')));
      expect(classic.dy, tide.dy, reason: 'Previous looks share a row');
      expect(classic.dx, greaterThan(tide.dx + 300));
      expect(grove.dx, tide.dx);
      final preview = find.byKey(const ValueKey('theme-preview-grove-dark'));
      expect(
        tester.getBottomLeft(preview).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.text('Grove')).dy),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final dark in [false, true]) {
        testWidgets(
            '360 wide, 2x text, ${platform.name}, '
            '${dark ? 'dark' : 'light'}: no overflow, targets reachable',
            (tester) async {
          await _pump(
            tester,
            platform: platform,
            size: const Size(360, 640),
            textScale: 2,
            brightness: dark ? Brightness.dark : Brightness.light,
          );
          expect(tester.takeException(), isNull);
          // Scroll the whole page; nothing may overflow on the way.
          final list = find.byKey(const ValueKey('appearance-screen'));
          final reset = find.text('Reset to defaults');
          for (var i = 0; i < 80 && reset.evaluate().isEmpty; i++) {
            await tester.drag(list, const Offset(0, -300));
            await tester.pump();
          }
          expect(tester.takeException(), isNull);
          expect(reset, findsOneWidget);
          final box = tester.getSize(
            find.ancestor(of: reset, matching: find.byType(TfButton)),
          );
          expect(box.height, greaterThanOrEqualTo(40));
        });
      }
    }

    testWidgets('a swatch is a 48px target on a phone', (tester) async {
      await _pump(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 640),
      );
      final blue = find.byKey(const ValueKey('accent-blue'));
      await tester.scrollUntilVisible(blue, 100,
          scrollable: find.byType(Scrollable).first);
      expect(tester.getSize(blue).shortestSide, greaterThanOrEqualTo(48));
    });
  });

  group('keyboard', () {
    testWidgets('the theme control works by keys alone', (tester) async {
      final h = await _pump(tester);
      // Back button first, the nine theme cards, then the light or dark
      // control (selected segment).
      for (var i = 0; i < 11; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(_settings(h.app).themeMode, ThemeMode.dark);
    });

    testWidgets('a swatch is a focus stop and Enter chooses it',
        (tester) async {
      final h = await _pump(tester);
      Key? focusedSwatch() => FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<InkWell>()
          ?.key;
      // Walk the tab order to the first swatch.
      for (var i = 0;
          i < 24 && focusedSwatch() != const ValueKey('accent-theme');
          i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(focusedSwatch(), const ValueKey('accent-theme'),
          reason: 'the swatches are reachable by Tab, Theme default first');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focusedSwatch(), const ValueKey('accent-teal-accent'));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focusedSwatch(), const ValueKey('accent-copper'));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focusedSwatch(), const ValueKey('accent-navy'));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(_settings(h.app).accent, 'navy');
    });
  });

  group('in the real app', () {
    testWidgets(
        'the screen is routed under Settings and a change repaints '
        'the whole app', (tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'taskflow',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
      );
      final store = FlakyStore();
      final h = await pumpApp(
        tester,
        useApp: true,
        overrides: [
          preferenceStoreProvider.overrideWith((ref) async => store),
        ],
      );
      h.container.read(appRouterProvider).go('/settings/$appearancePath');
      await h.settle();
      expect(find.byType(AppearanceScreen), findsOneWidget);

      Brightness shown() =>
          Theme.of(tester.element(find.byType(AppearanceScreen))).brightness;
      expect(shown(), Brightness.light);

      await _tapText(tester, 'Dark');
      await h.settle();
      expect(shown(), Brightness.dark);

      await _tapText(tester, '150%');
      await h.settle();
      final scale = MediaQuery.textScalerOf(
        tester.element(find.byType(AppearanceScreen)),
      ).scale(10);
      expect(scale, closeTo(15, 0.01));

      // The theme switches live, with no restart, under the dark mode.
      final classic = find.byKey(const ValueKey('theme-classic'));
      await tester.scrollUntilVisible(classic, -200,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('appearance-screen')),
                matching: find.byType(Scrollable),
              )
              .first);
      await tester.ensureVisible(classic);
      await tester.pumpAndSettle();
      await tester.tap(classic);
      await h.settle();
      expect(
        TfColorSet.of(tester.element(find.byType(AppearanceScreen))),
        same(classicDark),
      );

      // A custom accent applies on top of the chosen theme.
      final blue = find.bySemanticsLabel('Blue');
      await _reveal(tester, blue);
      await tester.ensureVisible(blue);
      await tester.tap(blue);
      await h.settle();
      final element = tester.element(find.byType(AppearanceScreen));
      expect(TfPaletteTheme.of(element), TfPalettes.classic);
      final set = TfColorSet.of(element);
      expect(set.background, classicDark.background);
      expect(set.sidebar, same(classicDark.sidebar));
      expect(set.accentFill, isNot(classicDark.accentFill),
          reason: 'the blue accent stays on top of the new theme');
      expect(Theme.of(element).scaffoldBackgroundColor, classicDark.background);
      expect(store.values[ThemeKeys.theme], 'classic');

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a saved choice is in force when the app starts',
        (tester) async {
      final store = FlakyStore()
        ..values[AppearanceKeys.themeMode] = 'dark'
        ..values[AppearanceKeys.density] = 'compact';
      final h = await pumpApp(
        tester,
        useApp: true,
        overrides: [
          preferenceStoreProvider.overrideWith((ref) async => store),
        ],
      );
      await h.settle();
      final context = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(TfDensityScope.of(context), TfDensity.compact);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
