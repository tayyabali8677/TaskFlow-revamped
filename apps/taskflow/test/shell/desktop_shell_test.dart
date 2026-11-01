import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/shell/desktop_shell.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/shell_support.dart';

const _labels = {
  TfDestination.today: 'Today',
  TfDestination.inbox: 'Inbox',
  TfDestination.tasks: 'Tasks',
  TfDestination.calendar: 'Calendar',
  TfDestination.projects: 'Projects',
  TfDestination.habits: 'Habits',
  TfDestination.focus: 'Focus',
  TfDestination.notes: 'Notes',
  TfDestination.finance: 'Finance',
  TfDestination.analytics: 'Analytics',
  TfDestination.automations: 'Automations',
  TfDestination.settings: 'Settings',
};

Finder _item(TfDestination d) => find.byKey(ValueKey('nav-${d.name}'));

Future<GoRouter> _pump(
  WidgetTester tester, {
  double width = 1280,
  double height = 800,
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) =>
    pumpShell(
      tester,
      platform: TfPlatformKind.desktop,
      size: Size(width, height),
      textScale: textScale,
      brightness: brightness,
    );

void main() {
  group('sidebar widths', () {
    for (final (width, expanded) in [
      (1440.0, true),
      (1100.0, true),
      (700.0, false),
      (500.0, false),
    ]) {
      testWidgets('at $width px: 12 items, ${expanded ? 'labels' : 'rail'}', (
        tester,
      ) async {
        await _pump(tester, width: width);

        for (final d in TfDestination.values) {
          expect(_item(d), findsOneWidget, reason: d.name);
          final label = _labels[d]!;
          expect(
            find.descendant(of: _item(d), matching: find.text(label)),
            expanded ? findsOneWidget : findsNothing,
            reason: '$label label when ${expanded ? 'expanded' : 'collapsed'}',
          );
        }
        // No label text anywhere in the rail, apart from the top bar.
        expect(
          find.descendant(
            of: find.byType(TfNavItem),
            matching: find.byType(Text),
          ),
          expanded ? findsNWidgets(13) : findsNothing, // 12 rows + the toggle
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('quiet chrome: no tagline, no avatar, no bell', (tester) async {
    await _pump(tester);
    expect(find.textContaining('organized'), findsNothing);
    expect(find.textContaining('PLAN'), findsNothing);
    expect(find.byIcon(Icons.notifications), findsNothing);
    expect(find.text('TaskFlow'), findsOneWidget); // wordmark only
  });

  testWidgets('rows are 32px with a 2px gap', (tester) async {
    await _pump(tester);
    final today = tester.getRect(_item(TfDestination.today));
    final inbox = tester.getRect(_item(TfDestination.inbox));
    expect(today.height, 32);
    expect(inbox.top - today.bottom, 2);
    // One icon column: every row starts at the same x.
    for (final d in TfDestination.values) {
      expect(tester.getRect(_item(d)).left, today.left);
    }
  });

  testWidgets('toggle collapses and expands', (tester) async {
    await _pump(tester);
    final toggle = find.byKey(const ValueKey('sidebar-toggle'));
    expect(tester.getSize(find.byType(DesktopShell)).width, 1280);
    expect(find.text('Inbox'), findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsNothing);
    expect(find.text('TaskFlow'), findsNothing);
    expect(
      tester.getRect(_item(TfDestination.today)).width,
      lessThan(desktopRailWidth),
    );

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('TaskFlow'), findsOneWidget);
  });

  testWidgets('toggle is hidden when the rail is forced', (tester) async {
    await _pump(tester, width: 700);
    expect(find.byKey(const ValueKey('sidebar-toggle')), findsNothing);
  });

  testWidgets('a collapsed choice survives resizing and applies again', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('sidebar-toggle')));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(700, 800);
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsNothing);

    tester.view.physicalSize = const Size(1440, 800);
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsNothing, reason: 'still collapsed');
  });

  testWidgets('collapsed items show a tooltip on hover', (tester) async {
    await _pump(tester, width: 700);
    expect(find.text('Inbox'), findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(_item(TfDestination.inbox)));
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsOneWidget);

    await mouse.moveTo(const Offset(600, 400));
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsNothing);
  });

  testWidgets('every destination is reachable from the sidebar', (
    tester,
  ) async {
    final router = await _pump(tester);
    for (final (index, d) in TfDestination.values.indexed) {
      await tester.tap(_item(d));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/${d.name}', reason: d.name);
      expect(find.byKey(ValueKey('screen-${d.name}')), findsOneWidget);
      expect(
        tester
            .widget<StatefulNavigationShell>(
              find.byType(StatefulNavigationShell),
            )
            .currentIndex,
        index,
      );
      for (final other in TfDestination.values) {
        expect(
          tester.widget<TfNavItem>(_item(other)).selected,
          other == d,
          reason: 'only $d is selected',
        );
      }
    }
  });

  testWidgets('rail items navigate too', (tester) async {
    final router = await _pump(tester, width: 500);
    await tester.tap(_item(TfDestination.finance));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/finance');
  });

  group('keyboard', () {
    testWidgets(
        'Shift+Tab from the top bar enters the sidebar at the current item',
        (tester) async {
      await _pump(tester);
      await shiftTabIntoSidebar(tester);
      expect(focusedNavLabel(), 'Today');
    });

    testWidgets('arrows, Home and End move focus; Enter activates', (
      tester,
    ) async {
      final router = await _pump(tester);
      await shiftTabIntoSidebar(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(focusedNavLabel(), 'Inbox');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(focusedNavLabel(), 'Settings', reason: 'wraps');

      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(focusedNavLabel(), 'Today');
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(focusedNavLabel(), 'Settings');

      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      }
      await tester.pump();
      expect(focusedNavLabel(), 'Finance');
      expect(router.state.uri.path, '/today', reason: 'focus alone navigates');

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/finance');
    });

    testWidgets('the sidebar is one Tab stop', (tester) async {
      await _pump(tester);
      await shiftTabIntoSidebar(tester);
      expect(focusedNavLabel(), 'Today');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        focusedNavLabel(),
        'Collapse sidebar',
        reason: 'the next stop is the sidebar toggle, not the next row',
      );
    });

    testWidgets('Tab from a page with nothing focusable reaches the sidebar', (
      tester,
    ) async {
      await _pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focusedNavLabel(), 'Today');
    });

    testWidgets('the focused row shows a focus ring', (tester) async {
      await _pump(tester);
      await shiftTabIntoSidebar(tester);
      final decorated = tester.widget<AnimatedContainer>(
        find.descendant(
          of: _item(TfDestination.today),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final decoration = decorated.decoration! as BoxDecoration;
      expect(decoration.boxShadow, isNotEmpty);
    });

    testWidgets('Tab stop follows the selected destination', (tester) async {
      await _pump(tester);
      await tester.tap(_item(TfDestination.notes));
      await tester.pumpAndSettle();
      await shiftTabIntoSidebar(tester);
      expect(focusedNavLabel(), 'Notes');
    });
  });

  group('navy sidebar', () {
    for (final brightness in Brightness.values) {
      testWidgets('is the fixed navy in the ${brightness.name} theme', (
        tester,
      ) async {
        await _pump(tester, brightness: brightness);
        final box = tester.widget<Container>(
          find
              .ancestor(
                of: _item(TfDestination.today),
                matching: find.byType(Container),
              )
              .last,
        );
        expect(
            (box.decoration! as BoxDecoration).color, const Color(0xFF0F2747));
      });
    }

    testWidgets('only the active row is copper', (tester) async {
      await _pump(tester);
      Color? labelColour(TfDestination d) => tester
          .widget<Text>(
            find.descendant(of: _item(d), matching: find.byType(Text)),
          )
          .style
          ?.color;
      expect(labelColour(TfDestination.today), TfSidebarColors.textActive);
      expect(labelColour(TfDestination.inbox), TfSidebarColors.text);
    });
  });

  group('top bar', () {
    testWidgets('the search field launches the command palette overlay', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byKey(const ValueKey('shell-search')));
      await tester.pumpAndSettle();
      expect(find.text('Search and commands'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Search and commands'), findsNothing);
    });

    testWidgets(
        'Ctrl+K opens the palette and Ctrl+N opens capture, once '
        'at a time', (tester) async {
      await _pump(tester);
      tester
          .state<TfButtonState>(find.byType(TfButton))
          .focusNode
          .requestFocus();
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.pumpAndSettle();
      expect(find.text('Search and commands'), findsOneWidget);

      // A modal is open: the second shortcut does nothing.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
      await tester.pumpAndSettle();
      expect(find.text('Quick add'), findsNothing);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.control);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      tester
          .state<TfButtonState>(find.byType(TfButton))
          .focusNode
          .requestFocus();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
      await tester.pumpAndSettle();
      expect(find.text('Quick add'), findsOneWidget);
    });

    testWidgets('New opens the capture placeholder and Close dismisses it', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('New'));
      await tester.pumpAndSettle();
      expect(find.text('Quick add'), findsOneWidget);
      expect(
        find.text('Quick capture arrives in a later phase.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Quick add'), findsNothing);
    });
  });

  group('layout', () {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        for (final width in [1440.0, 1280.0, 1024.0, 700.0, 500.0]) {
          testWidgets(
            'no overflow at $width px, ${scale}x text, ${brightness.name}',
            (tester) async {
              await _pump(
                tester,
                width: width,
                height: width == 1280 ? 800 : 700,
                textScale: scale,
                brightness: brightness,
              );
              expect(tester.takeException(), isNull);
              for (final d in TfDestination.values) {
                expect(_item(d), findsOneWidget);
              }
              if (width >= desktopSidebarBreakpoint) {
                await tester.tap(find.byKey(const ValueKey('sidebar-toggle')));
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
              }
            },
          );
        }
      }
    }

    testWidgets('a short window scrolls the sidebar instead of overflowing', (
      tester,
    ) async {
      await _pump(tester, width: 1280, height: 300);
      expect(tester.takeException(), isNull);
    });

    testWidgets('selected row uses copper only on the active item', (
      tester,
    ) async {
      await _pump(tester);
      final selected = tester.widget<TfNavItem>(_item(TfDestination.today));
      final other = tester.widget<TfNavItem>(_item(TfDestination.inbox));
      expect(selected.selected, isTrue);
      expect(other.selected, isFalse);
    });

    testWidgets('l10n is wired', (tester) async {
      await _pump(tester);
      final context = tester.element(find.byType(DesktopShell));
      expect(context.l10n.navCollapseSidebar, 'Collapse sidebar');
    });
  });
}
