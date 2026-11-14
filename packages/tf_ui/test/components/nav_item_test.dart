import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

TfColorSet _colors(Brightness b) =>
    b == Brightness.dark ? TfColorSet.dark : TfColorSet.light;

IconData _icon(TfDestination d) => TfIcons.destination[d]!;

BoxDecoration _pill(WidgetTester tester) => tester
    .widget<AnimatedContainer>(
      find
          .descendant(
            of: find.byType(TfNavItem),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    )
    .decoration! as BoxDecoration;

Widget _sidebar({
  bool selected = false,
  bool collapsed = false,
  VoidCallback? onPressed,
  int? count,
  FocusNode? node,
  String? reason,
}) {
  final item = TfNavItem.sidebar(
    icon: _icon(TfDestination.tasks),
    label: 'Tasks',
    selected: selected,
    collapsed: collapsed,
    onPressed: onPressed,
    count: count,
    focusNode: node,
    disabledReason: reason,
  );
  return collapsed ? item : SizedBox(width: 240, child: item);
}

void main() {
  group('TfNavItem.sidebar', () {
    for (final entry in tfBrightnesses.entries) {
      final c = _colors(entry.value);
      testWidgets('default, hover, active (${entry.key})', (tester) async {
        await tester.pumpWidget(
          tfHarness(_sidebar(onPressed: () {}), brightness: entry.value),
        );
        await tester.pumpAndSettle();
        expect(_pill(tester).color, Colors.transparent);
        expect(tester.widget<Icon>(find.byType(Icon)).color, c.textSecondary);
        expect(
          tester.widget<Icon>(find.byType(Icon)).fill,
          TfIcons.defaultFill,
        );

        final g = await hover(tester, find.byType(TfNavItem));
        await tester.pumpAndSettle();
        expect(_pill(tester).color, c.surfaceSubtle.withValues(alpha: 0.6));
        await g.removePointer();

        await tester.pumpWidget(
          tfHarness(
            _sidebar(selected: true, onPressed: () {}),
            brightness: entry.value,
          ),
        );
        await tester.pumpAndSettle();
        expect(_pill(tester).color, c.surfaceSubtle);
        final icon = tester.widget<Icon>(find.byType(Icon));
        expect(icon.color, c.copperFill);
        expect(icon.fill, TfIcons.activeFill);
        expect(
          tester.widget<Text>(find.text('Tasks')).style!.color,
          c.copperText,
        );
      });
    }

    testWidgets('row is 40px, 12px padding, radius.md', (tester) async {
      await tester.pumpWidget(tfHarness(_sidebar(onPressed: () {})));
      expect(tester.getSize(find.byType(TfNavItem)).height, 40);
      expect(_pill(tester).borderRadius, BorderRadius.circular(TfRadius.md));
      final left = tester.getTopLeft(find.byType(Icon)).dx -
          tester.getTopLeft(find.byType(TfNavItem)).dx;
      expect(left, TfSpacing.s4);
    });

    testWidgets('focus draws the ring; Enter activates', (tester) async {
      var presses = 0;
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        tfHarness(_sidebar(onPressed: () => presses++, node: node)),
      );
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(_pill(tester).boxShadow, isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(presses, 1);
    });

    testWidgets('disabled: not focusable, shows reason', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        tfHarness(
          _sidebar(onPressed: null, node: node, reason: 'Not available yet'),
        ),
      );
      node.requestFocus();
      await tester.pump();
      expect(node.hasFocus, isFalse);
      await hover(tester, find.byType(TfNavItem));
      await tester.pump();
      expect(find.text('Not available yet'), findsOneWidget);
    });

    testWidgets('on the navy rail the count uses the navy muted colour', (
      tester,
    ) async {
      for (final brightness in tfBrightnesses.values) {
        await tester.pumpWidget(
          tfHarness(
            SizedBox(
              width: 240,
              child: TfNavItem.sidebar(
                icon: _icon(TfDestination.inbox),
                label: 'Inbox',
                tone: TfNavTone.onNavy,
                selected: false,
                onPressed: () {},
                count: 6,
              ),
            ),
            brightness: brightness,
          ),
        );
        await tester.pumpAndSettle();
        final style = tester.widget<Text>(find.text('6')).style!;
        final set = brightness == Brightness.dark
            ? TfColorSet.dark.sidebar
            : TfColorSet.light.sidebar;
        expect(style.color, set.textMuted);
      }
    });

    testWidgets('count is muted text, not a badge', (tester) async {
      await tester.pumpWidget(tfHarness(_sidebar(onPressed: () {}, count: 12)));
      expect(find.byType(TfBadge), findsNothing);
      expect(find.byType(TfCount), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('12')).style!.color,
        TfColorSet.light.textMuted,
      );
    });

    testWidgets('collapsed shows the icon only, with tooltip and label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(_sidebar(collapsed: true, onPressed: () {}, count: 3)),
      );
      expect(find.text('Tasks'), findsNothing);
      expect(find.byType(TfCount), findsNothing);
      expect(tester.getSize(find.byType(TfNavItem)), const Size(40, 40));
      expect(find.bySemanticsLabel('Tasks'), findsWidgets);
      await hover(tester, find.byType(TfNavItem));
      await tester.pump();
      expect(find.text('Tasks'), findsOneWidget); // the tooltip
      handle.dispose();
    });

    testWidgets('semantics: button, selected, enabled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(_sidebar(selected: true, onPressed: () {})),
      );
      expect(
        tester.getSemantics(find.byType(TfNavItem)),
        matchesSemantics(
          label: 'Tasks',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('TfNavItem.top', () {
    testWidgets('renders icon and label, active is copper', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 240,
            child: TfNavItem.top(
              icon: _icon(TfDestination.today),
              label: 'Home',
              selected: true,
              onPressed: () {},
            ),
          ),
        ),
      );
      expect(find.text('Home'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Home')).style!.color,
        TfColorSet.light.copperText,
      );
    });
  });

  group('TfNavItem.bottom', () {
    Widget bottom({
      bool selected = false,
      bool dot = false,
      VoidCallback? onPressed,
      Brightness brightness = Brightness.light,
    }) =>
        tfHarness(
          SizedBox(
            width: 72,
            child: TfNavItem.bottom(
              icon: _icon(TfDestination.today),
              label: 'Home',
              selected: selected,
              onPressed: onPressed,
              showBadgeDot: dot,
              badgeSemanticLabel: dot ? 'Has updates' : null,
            ),
          ),
          brightness: brightness,
          platform: TargetPlatform.android,
        );

    testWidgets('is 56px high and at least 48 wide', (tester) async {
      await tester.pumpWidget(bottom(onPressed: () {}));
      final size = tester.getSize(find.byType(TfNavItem));
      expect(size.height, 56);
      expect(size.width, greaterThanOrEqualTo(48));
    });

    for (final entry in tfBrightnesses.entries) {
      testWidgets(
          'active shows indicator, copper label, filled icon '
          '(${entry.key})', (tester) async {
        final c = _colors(entry.value);
        await tester.pumpWidget(
          bottom(selected: true, onPressed: () {}, brightness: entry.value),
        );
        await tester.pumpAndSettle();
        final icon = tester.widget<Icon>(find.byType(Icon));
        expect(icon.fill, 1);
        expect(icon.color, c.copperFill);
        expect(
          tester.widget<Text>(find.text('Home')).style!.color,
          c.copperText,
        );
        expect(
          tester.getSize(find.byKey(const ValueKey('tf-nav-indicator'))).width,
          24,
        );
      });
    }

    testWidgets('inactive has an outline icon and no indicator width', (
      tester,
    ) async {
      await tester.pumpWidget(bottom(onPressed: () {}));
      await tester.pumpAndSettle();
      expect(tester.widget<Icon>(find.byType(Icon)).fill, 0);
      expect(
        tester.getSize(find.byKey(const ValueKey('tf-nav-indicator'))).width,
        0,
      );
    });

    testWidgets('with a badge dot shows it, labelled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(bottom(dot: true, onPressed: () {}));
      expect(find.byType(TfBadge), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Has updates')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('tap activates; disabled does not', (tester) async {
      var presses = 0;
      await tester.pumpWidget(bottom(onPressed: () => presses++));
      await tester.tap(find.byType(TfNavItem));
      expect(presses, 1);
      await tester.pumpWidget(bottom(onPressed: null));
      await tester.tap(find.byType(TfNavItem));
      expect(presses, 1);
    });
  });

  group('TfNavDestinationIcon', () {
    testWidgets('maps every destination and switches fill when active', (
      tester,
    ) async {
      for (final d in TfDestination.values) {
        await tester.pumpWidget(
          tfHarness(TfNavDestinationIcon(destination: d, active: true)),
        );
        final icon = tester.widget<Icon>(find.byType(Icon));
        expect(icon.icon, TfIcons.destination[d]);
        expect(icon.fill, TfIcons.activeFill);
      }
      await tester.pumpWidget(
        tfHarness(const TfNavDestinationIcon(destination: TfDestination.today)),
      );
      expect(tester.widget<Icon>(find.byType(Icon)).fill, TfIcons.defaultFill);
    });
  });
}
