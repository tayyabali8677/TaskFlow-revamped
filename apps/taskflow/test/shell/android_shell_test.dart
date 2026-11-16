import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/search/command_palette_launcher.dart';
import 'package:taskflow/src/shell/android_shell.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/shell_support.dart';

class _FakePalette implements CommandPaletteLauncher {
  final List<PaletteRequest> requests = [];

  @override
  Future<void> open(BuildContext context, PaletteRequest request) async {
    requests.add(request);
  }
}

Finder _bottom(String name) => find.byKey(ValueKey('bottom-$name'));
Finder _more(TfDestination d) => find.byKey(ValueKey('more-${d.name}'));

Future<GoRouter> _pump(
  WidgetTester tester, {
  Size size = const Size(411, 891),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  String initialLocation = '/today',
  List<Override> overrides = const [],
}) =>
    pumpShell(
      tester,
      overrides: overrides,
      platform: TfPlatformKind.android,
      size: size,
      textScale: textScale,
      brightness: brightness,
      initialLocation: initialLocation,
    );

const _moreOrder = [
  TfDestination.inbox,
  TfDestination.projects,
  TfDestination.habits,
  TfDestination.notes,
  TfDestination.finance,
  TfDestination.analytics,
  TfDestination.automations,
  TfDestination.settings,
];

Rect _barRect(WidgetTester tester) {
  var rect = tester.getRect(_bottom('today'));
  for (final name in ['tasks', 'calendar', 'focus', 'more']) {
    rect = rect.expandToInclude(tester.getRect(_bottom(name)));
  }
  return rect;
}

void main() {
  group('bottom navigation', () {
    testWidgets('has five items: Today, Tasks, Calendar, Focus, More', (
      tester,
    ) async {
      await _pump(tester);
      final items = tester
          .widgetList<TfNavItem>(find.byType(TfNavItem))
          .map((i) => i.label)
          .toList();
      expect(items, ['Today', 'Tasks', 'Calendar', 'Focus', 'More']);

      final xs = [
        for (final n in ['today', 'tasks', 'calendar', 'focus', 'more'])
          tester.getCenter(_bottom(n)).dx,
      ];
      expect([...xs]..sort(), xs, reason: 'left to right in that order');
    });

    testWidgets('Today is selected on launch', (tester) async {
      await _pump(tester);
      expect(tester.widget<TfNavItem>(_bottom('today')).selected, isTrue);
      expect(tester.widget<TfNavItem>(_bottom('more')).selected, isFalse);
    });

    testWidgets('tapping Tasks, Calendar and Focus navigates', (tester) async {
      final router = await _pump(tester);
      for (final name in ['tasks', 'calendar', 'focus', 'today']) {
        await tester.tap(_bottom(name));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/$name');
        expect(tester.widget<TfNavItem>(_bottom(name)).selected, isTrue);
      }
    });

    testWidgets('items are at least 48px tall and wide', (tester) async {
      await _pump(tester, size: const Size(360, 640));
      for (final n in ['today', 'tasks', 'calendar', 'focus', 'more']) {
        final size = tester.getSize(_bottom(n));
        expect(size.height, greaterThanOrEqualTo(48), reason: n);
        expect(size.width, greaterThanOrEqualTo(48), reason: n);
      }
    });

    testWidgets(
        'no notification bell and a search button that opens the '
        'full-screen search', (tester) async {
      final palette = _FakePalette();
      await _pump(
        tester,
        overrides: [commandPaletteLauncherProvider.overrideWithValue(palette)],
      );
      expect(find.byIcon(Icons.notifications), findsNothing);
      final buttons = tester.widgetList<TfIconButton>(
        find.byType(TfIconButton),
      );
      expect(buttons, hasLength(1));
      expect(buttons.single.onPressed, isNotNull);
      expect(find.text('TaskFlow'), findsOneWidget);

      await tester.tap(find.byType(TfIconButton));
      await tester.pumpAndSettle();
      expect(palette.requests.single.asSheet, isTrue);
    });
  });

  group('More sheet', () {
    testWidgets('lists exactly the other eight destinations in order', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(_bottom('more'));
      await tester.pumpAndSettle();

      final rows = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('more-'),
      );
      expect(rows, findsNWidgets(8));
      final listed = [
        for (final d in _moreOrder) tester.getTopLeft(_more(d)).dy,
      ];
      expect([...listed]..sort(), listed, reason: 'top to bottom in order');
      expect(androidMoreDestinations, _moreOrder);
      for (final d in _moreOrder) {
        final label = tester.widget<TfNavItem>(_more(d)).label;
        expect(label, d.name[0].toUpperCase() + d.name.substring(1));
        expect(tester.getSize(_more(d)).height, greaterThanOrEqualTo(48));
      }
    });

    testWidgets('the last row can scroll clear of a system navigation bar', (
      tester,
    ) async {
      // A three-button navigation bar: the sheet must leave room for it.
      tester.view.viewPadding = const FakeViewPadding(bottom: 144);
      tester.view.padding = const FakeViewPadding(bottom: 144);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      await _pump(tester, size: const Size(411, 640));
      await tester.tap(_bottom('more'));
      await tester.pumpAndSettle();

      final last = _more(_moreOrder.last);
      await tester.scrollUntilVisible(
        last,
        100,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      final barTop = 640 - 144 / tester.view.devicePixelRatio;
      expect(tester.getBottomLeft(last).dy, lessThanOrEqualTo(barTop));
    });

    testWidgets('choosing Finance routes there and highlights More', (
      tester,
    ) async {
      final router = await _pump(tester);
      await tester.tap(_bottom('more'));
      await tester.pumpAndSettle();
      await tester.tap(_more(TfDestination.finance));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/finance');
      expect(
        find.byKey(const ValueKey('more-finance')),
        findsNothing,
        reason: 'sheet closed',
      );
      expect(tester.widget<TfNavItem>(_bottom('more')).selected, isTrue);
      for (final n in ['today', 'tasks', 'calendar', 'focus']) {
        expect(tester.widget<TfNavItem>(_bottom(n)).selected, isFalse);
      }
    });

    testWidgets('every More destination is reachable', (tester) async {
      final router = await _pump(tester);
      for (final d in _moreOrder) {
        await tester.tap(_bottom('more'));
        await tester.pumpAndSettle();
        await tester.tap(_more(d));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/${d.name}');
        expect(tester.widget<TfNavItem>(_bottom('more')).selected, isTrue);
      }
    });

    testWidgets('the current destination is marked inside the sheet', (
      tester,
    ) async {
      await _pump(tester, initialLocation: '/notes');
      await tester.tap(_bottom('more'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TfNavItem>(_more(TfDestination.notes)).selected,
        isTrue,
      );
      expect(
        tester.widget<TfNavItem>(_more(TfDestination.inbox)).selected,
        isFalse,
      );
    });

    testWidgets('selecting Today highlights Today', (tester) async {
      final router = await _pump(tester, initialLocation: '/finance');
      expect(tester.widget<TfNavItem>(_bottom('more')).selected, isTrue);
      await tester.tap(_bottom('today'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/today');
      expect(tester.widget<TfNavItem>(_bottom('today')).selected, isTrue);
      expect(tester.widget<TfNavItem>(_bottom('more')).selected, isFalse);
    });
  });

  group('add button', () {
    testWidgets('is present, at least 48px, and clear of the bottom bar', (
      tester,
    ) async {
      await _pump(tester);
      final fab = find.byKey(const ValueKey('shell-fab'));
      expect(fab, findsOneWidget);
      final rect = tester.getRect(fab);
      expect(rect.width, greaterThanOrEqualTo(48));
      expect(rect.height, greaterThanOrEqualTo(48));
      expect(rect.overlaps(_barRect(tester)), isFalse);
      expect(rect.bottom, lessThanOrEqualTo(_barRect(tester).top));
      // Bottom right.
      expect(rect.center.dx, greaterThan(411 / 2));
    });

    testWidgets('opens quick capture and Close dismisses it', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byKey(const ValueKey('shell-fab')));
      await tester.pumpAndSettle();
      expect(find.text('Quick capture'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Quick capture'), findsNothing);
    });

    testWidgets('has an accessible name', (tester) async {
      await _pump(tester);
      expect(find.bySemanticsLabel('Quick add'), findsOneWidget);
    });
  });

  group('insets', () {
    testWidgets('top bar and bottom bar stay inside the system insets', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 40, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 40, bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await _pump(tester);

      expect(
        tester.getTopLeft(find.text('TaskFlow')).dy,
        greaterThanOrEqualTo(40),
      );
      expect(_barRect(tester).bottom, lessThanOrEqualTo(891 - 34));
      expect(tester.takeException(), isNull);
    });
  });

  group('back', () {
    testWidgets('from another destination, back returns to Today', (
      tester,
    ) async {
      final router = await _pump(tester, initialLocation: '/finance');
      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(handled, isTrue);
      expect(router.state.uri.path, '/today');
      expect(tester.widget<TfNavItem>(_bottom('today')).selected, isTrue);
    });

    testWidgets('on Today, back is left to the system (leaves the app)', (
      tester,
    ) async {
      await _pump(tester);
      final handled = await tester.binding.handlePopRoute();
      expect(handled, isFalse);
    });

    testWidgets(
        'the system back gesture is left to the shell on another destination '
        '(predictive back, P16-L3)', (tester) async {
      final router = await _pump(tester, initialLocation: '/finance');
      // The Android embedding starts a gesture; the shell blocks the pop
      // (back goes to Today), so no route is dragged.
      const codec = StandardMethodCodec();
      bool? started;
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        codec.encodeMethodCall(const MethodCall('startBackGesture', {
          'touchOffset': <double>[5.0, 300.0],
          'progress': 0.0,
          'swipeEdge': 0,
        })),
        (data) => started = codec.decodeEnvelope(data!) as bool?,
      );
      expect(started, isFalse);
      // Then the system falls back to a plain back, which the shell handles.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/today');
    });

    testWidgets('back closes the More sheet first and stays put', (
      tester,
    ) async {
      final router = await _pump(tester, initialLocation: '/tasks');
      await tester.tap(_bottom('more'));
      await tester.pumpAndSettle();
      expect(_more(TfDestination.inbox), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_more(TfDestination.inbox), findsNothing);
      expect(router.state.uri.path, '/tasks');
    });

    testWidgets('back closes the capture sheet first', (tester) async {
      final router = await _pump(tester, initialLocation: '/tasks');
      await tester.tap(find.byKey(const ValueKey('shell-fab')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Quick capture'), findsNothing);
      expect(router.state.uri.path, '/tasks');
    });
  });

  group('layout', () {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        for (final size in [const Size(360, 640), const Size(411, 891)]) {
          testWidgets(
            'no overflow at ${size.width.toInt()}x${size.height.toInt()}, '
            '${scale}x text, ${brightness.name}',
            (tester) async {
              await _pump(
                tester,
                size: size,
                textScale: scale,
                brightness: brightness,
              );
              expect(tester.takeException(), isNull);

              await tester.tap(_bottom('more'));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              await tester.tap(_more(TfDestination.settings));
              await tester.pumpAndSettle();

              await tester.tap(find.byKey(const ValueKey('shell-fab')));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              expect(find.text('Quick capture'), findsOneWidget);
            },
          );
        }
      }
    }

    testWidgets('More sheet scrolls on a short screen', (tester) async {
      await _pump(tester, size: const Size(360, 400), textScale: 2);
      await tester.tap(_bottom('more'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        _more(TfDestination.settings),
        100,
        scrollable: find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        ),
      );
      expect(_more(TfDestination.settings), findsOneWidget);
    });
  });

  test('the five slots are four destinations plus More', () {
    expect(androidPrimaryDestinations, [
      TfDestination.today,
      TfDestination.tasks,
      TfDestination.calendar,
      TfDestination.focus,
    ]);
    expect(
      androidPrimaryDestinations.length + androidMoreDestinations.length,
      TfDestination.values.length,
    );
  });
}
