// Audit fixes: touch targets, roving focus, disabled reasons, token-only
// disabled colours, contrast. Written before the fixes.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

TfColorSet _colors(Brightness b) =>
    b == Brightness.dark ? TfColorSet.dark : TfColorSet.light;

Future<void> _tabTo(WidgetTester tester, int times) async {
  for (var i = 0; i < times; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
  }
}

void main() {
  group('Android touch targets are at least 48x48', () {
    const android = TargetPlatform.android;

    testWidgets('TfButton: visual 40, hit area 48', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        tfHarness(
          TfButton.primary(label: 'Go', onPressed: () => taps++),
          platform: android,
        ),
      );
      final size = tester.getSize(find.byType(TfButton));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
      final visual = tester.getSize(
        find
            .descendant(
              of: find.byType(TfButton),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(visual.height, 40);
      // 22px above centre is outside the 40px visual but inside 48.
      await tester.tapAt(
        tester.getCenter(find.byType(TfButton)) - const Offset(0, 22),
      );
      expect(taps, 1);
    });

    testWidgets('selectable and add chips: hit 48, visual 28', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        tfHarness(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TfChip.selectable(
                label: 'Today',
                selected: false,
                onSelectedChanged: (_) => taps++,
              ),
              TfChip.add(label: 'Add tag', onAdd: () => taps++),
            ],
          ),
          platform: android,
        ),
      );
      for (final chip in find.byType(TfChip).evaluate()) {
        final f = find.byWidget(chip.widget);
        expect(tester.getSize(f).height, greaterThanOrEqualTo(48));
        await tester.tapAt(tester.getCenter(f) - const Offset(0, 22));
      }
      expect(taps, 2);
    });

    testWidgets('removable chip x has a 48x48 hit area', (tester) async {
      final handle = tester.ensureSemantics();
      var removed = 0;
      await tester.pumpWidget(
        tfHarness(
          TfChip.removable(
            label: 'Design',
            removeLabel: 'Remove Design',
            onRemove: () => removed++,
          ),
          platform: android,
        ),
      );
      final node = tester.getSemantics(find.bySemanticsLabel('Remove Design'));
      expect(node.rect.width, greaterThanOrEqualTo(48));
      expect(node.rect.height, greaterThanOrEqualTo(48));
      final center = MatrixUtils.transformRect(
        node.transform ?? Matrix4.identity(),
        node.rect,
      ).center;
      await tester.tapAt(center + const Offset(0, 22));
      expect(removed, 1);
      handle.dispose();
    });

    testWidgets('TfTabs are 48 tall on touch, 40 on desktop', (tester) async {
      Future<double> h(TargetPlatform p) async {
        await tester.pumpWidget(
          tfHarness(
            SizedBox(
              width: 300,
              child: TfTabs(
                tabs: const [
                  TfTab(label: 'A'),
                  TfTab(label: 'B'),
                ],
                selectedIndex: 0,
                onChanged: (_) {},
              ),
            ),
            platform: p,
          ),
        );
        await tester.pumpAndSettle();
        return tester.getSize(find.byType(TfTabs)).height;
      }

      expect(await h(android), 48);
      expect(await h(TargetPlatform.windows), 40);
    });

    testWidgets('segmented segment hit area is the full 48', (tester) async {
      var picked = '';
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 300,
            child: TfSegmentedControl<String>(
              segments: const [
                TfSegment(value: 'a', label: 'A'),
                TfSegment(value: 'b', label: 'B'),
              ],
              value: 'a',
              onChanged: (v) => picked = v,
            ),
          ),
          platform: android,
        ),
      );
      expect(
        tester.getSize(find.byType(TfSegmentedControl<String>)).height,
        48,
      );
      // Near the top edge of the control (previously padding, not hit area).
      final box = tester.getRect(find.byType(TfSegmentedControl<String>));
      await tester.tapAt(Offset(box.right - 20, box.top + 2));
      expect(picked, 'b');
    });
  });

  group('roving focus', () {
    testWidgets('radio group: one tab stop, arrows move focus and select', (
      tester,
    ) async {
      String value = 'a';
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TfRadioGroup<String>(
                  groupValue: value,
                  onChanged: (v) => setState(() => value = v),
                  children: const [
                    TfRadio<String>(value: 'a', label: 'A'),
                    TfRadio<String>(value: 'b', label: 'B'),
                    TfRadio<String>(value: 'c', label: 'C'),
                  ],
                ),
                TfButton.primary(label: 'After', onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      await _tabTo(tester, 1);
      expect(FocusManager.instance.primaryFocus?.debugLabel, isNot('TfButton'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(value, 'b');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(value, 'c');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown); // wraps
      await tester.pump();
      expect(value, 'a');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp); // wraps back
      await tester.pump();
      expect(value, 'c');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(value, 'b');
      // One tab stop: the next Tab leaves the group.
      await _tabTo(tester, 1);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'TfButton');
    });

    testWidgets('radio arrows skip disabled radios', (tester) async {
      String value = 'a';
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => TfRadioGroup<String>(
              groupValue: value,
              onChanged: (v) => setState(() => value = v),
              children: const [
                TfRadio<String>(value: 'a', label: 'A'),
                TfRadio<String>(value: 'b', label: 'B', enabled: false),
                TfRadio<String>(value: 'c', label: 'C'),
              ],
            ),
          ),
        ),
      );
      await _tabTo(tester, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(value, 'c');
    });

    Widget tabs(ValueChanged<int> onChanged, {int selected = 0}) => tfHarness(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 400,
                child: TfTabs(
                  tabs: const [
                    TfTab(label: 'A'),
                    TfTab(label: 'B'),
                    TfTab(label: 'C', enabled: false),
                    TfTab(label: 'D'),
                  ],
                  selectedIndex: selected,
                  onChanged: onChanged,
                ),
              ),
              TfButton.primary(label: 'After', onPressed: () {}),
            ],
          ),
        );

    testWidgets(
        'tabs: arrows/Home/End move focus (skipping disabled), '
        'Enter activates, one tab stop', (tester) async {
      final picked = <int>[];
      await tester.pumpWidget(tabs(picked.add));
      await _tabTo(tester, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(picked, isEmpty); // focus moves, selection does not
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(picked, [1]);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight); // skips C
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(picked, [1, 3]);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(picked, [1, 3, 0]);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(picked.last, 3);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight); // wraps
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(picked.last, 0);
      await _tabTo(tester, 1);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'TfButton');
    });

    testWidgets('segmented: arrows move focus, Space activates, one tab stop', (
      tester,
    ) async {
      final picked = <String>[];
      await tester.pumpWidget(
        tfHarness(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 300,
                child: TfSegmentedControl<String>(
                  segments: const [
                    TfSegment(value: 'a', label: 'A'),
                    TfSegment(value: 'b', label: 'B'),
                    TfSegment(value: 'c', label: 'C'),
                  ],
                  value: 'a',
                  onChanged: picked.add,
                ),
              ),
              TfButton.primary(label: 'After', onPressed: () {}),
            ],
          ),
        ),
      );
      await _tabTo(tester, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(picked, ['b']);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(picked, ['b', 'c']);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(picked.last, 'a');
      await _tabTo(tester, 1);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'TfButton');
    });
  });

  group('tooltip', () {
    testWidgets('Escape dismisses it', (tester) async {
      await tester.pumpWidget(
        tfHarness(const TfTooltip(message: 'Tip', child: Text('target'))),
      );
      await hover(tester, find.text('target'));
      await tester.pump();
      expect(find.text('Tip'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('Tip'), findsNothing);
    });
  });

  group('disabled reason is in semantics', () {
    final cases = <String, Widget Function()>{
      'button': () => const TfButton.primary(
            label: 'Go',
            onPressed: null,
            disabledReason: 'why',
          ),
      'icon button': () => const TfIconButton(
            icon: Icons.add,
            semanticLabel: 'Add',
            onPressed: null,
            disabledReason: 'why',
          ),
      'text field': () => const SizedBox(
            width: 200,
            child: TfTextField(enabled: false, disabledReason: 'why'),
          ),
      'search field': () => const SizedBox(
            width: 200,
            child: TfSearchField(
              clearLabel: 'c',
              enabled: false,
              disabledReason: 'why',
            ),
          ),
      'checkbox': () => const TfCheckbox(
            value: false,
            onChanged: null,
            label: 'L',
            disabledReason: 'why',
          ),
      'radio': () =>
          const TfRadio<int>(value: 1, label: 'L', disabledReason: 'why'),
      'toggle': () => const TfToggle(
            value: false,
            onChanged: null,
            label: 'L',
            disabledReason: 'why',
          ),
      'select': () => const SizedBox(
            width: 200,
            child: TfSelect<int>(
              options: [],
              value: null,
              onChanged: null,
              emptyMessage: 'e',
              disabledReason: 'why',
            ),
          ),
      'selectable chip': () => const TfChip.selectable(
            label: 'L',
            selected: false,
            onSelectedChanged: null,
            disabledReason: 'why',
          ),
      'add chip': () =>
          const TfChip.add(label: 'L', onAdd: null, disabledReason: 'why'),
      'removable chip': () => const TfChip.removable(
            label: 'L',
            onRemove: null,
            removeLabel: 'r',
            disabledReason: 'why',
          ),
      'nav item': () => const TfNavItem.sidebar(
            icon: Icons.add,
            label: 'L',
            selected: false,
            onPressed: null,
            disabledReason: 'why',
          ),
    };
    for (final e in cases.entries) {
      testWidgets(e.key, (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(tfHarness(e.value()));
        final hints = <String>[];
        void walk(SemanticsNode n) {
          hints.add(n.hint);
          n.visitChildren((c) {
            walk(c);
            return true;
          });
        }

        walk(tester.getSemantics(find.byType(Scaffold)));
        expect(
          hints.any((h) => h.contains('why')),
          isTrue,
          reason: '${e.key} must expose its disabled reason',
        );
        handle.dispose();
      });
    }
  });

  group('disabled uses token colours, not opacity', () {
    Finder dimmed(Finder of) => find.descendant(
          of: of,
          matching: find.byWidgetPredicate(
            (w) =>
                (w is Opacity && w.opacity < 1) ||
                (w is AnimatedOpacity && w.opacity < 1),
          ),
        );

    for (final entry in tfBrightnesses.entries) {
      testWidgets('disabled controls (${entry.key})', (tester) async {
        final c = _colors(entry.value);
        final widgets = <Widget>[
          const TfButton.primary(label: 'Go', onPressed: null),
          const TfCheckbox(value: true, onChanged: null, label: 'L'),
          const TfRadio<int>(value: 1, label: 'L'),
          const TfToggle(value: true, onChanged: null, label: 'L'),
          const TfChip.selectable(
            label: 'L',
            selected: false,
            onSelectedChanged: null,
          ),
        ];
        for (final w in widgets) {
          await tester.pumpWidget(tfHarness(w, brightness: entry.value));
          await tester.pumpAndSettle();
          expect(
            dimmed(find.byWidget(w)),
            findsNothing,
            reason: '${w.runtimeType} must not dim with opacity',
          );
          final label = tester.widgetList<Text>(find.byType(Text)).first;
          expect(
            label.style!.color,
            c.textDisabled,
            reason: '${w.runtimeType} label uses textDisabled',
          );
        }
      });
    }
  });

  group('destructive button contrast', () {
    for (final entry in tfBrightnesses.entries) {
      testWidgets('label vs fill at rest, hover, pressed (${entry.key})', (
        tester,
      ) async {
        final c = _colors(entry.value);
        expect(c.onDanger, isNotNull);
        await tester.pumpWidget(
          tfHarness(
            TfButton.destructive(label: 'Delete', onPressed: () {}),
            brightness: entry.value,
          ),
        );
        Color fill() => ((tester
                .widget<AnimatedContainer>(
                  find
                      .descendant(
                        of: find.byType(TfButton),
                        matching: find.byType(AnimatedContainer),
                      )
                      .first,
                )
                .decoration!) as BoxDecoration)
            .color!;
        Color label() => tester.widget<Text>(find.text('Delete')).style!.color!;
        expect(label(), c.onDanger);
        expect(_contrast(label(), fill()), greaterThanOrEqualTo(4.5));
        final g = await hover(tester, find.byType(TfButton));
        await tester.pumpAndSettle();
        expect(fill().a, 1.0, reason: 'opaque so contrast is exact');
        expect(_contrast(label(), fill()), greaterThanOrEqualTo(4.5));
        await g.down(tester.getCenter(find.byType(TfButton)));
        await tester.pumpAndSettle();
        expect(_contrast(label(), fill()), greaterThanOrEqualTo(4.5));
        await g.up();
      });
    }
  });

  group('status and priority colours in dark mode', () {
    const dark = TfColorSet.dark;
    test('every fill has at least 3:1 on dark surface and background', () {
      for (final t in TfStatusTone.values) {
        final col = t.colorFor(Brightness.dark);
        expect(
          _contrast(col, dark.surface),
          greaterThanOrEqualTo(3),
          reason: '$t',
        );
        expect(
          _contrast(col, dark.background),
          greaterThanOrEqualTo(3),
          reason: '$t',
        );
      }
      for (final l in TfPriorityLevel.values) {
        final col = l.colorFor(Brightness.dark);
        expect(
          _contrast(col, dark.surface),
          greaterThanOrEqualTo(3),
          reason: '$l',
        );
        expect(
          _contrast(col, dark.background),
          greaterThanOrEqualTo(3),
          reason: '$l',
        );
      }
    });

    test('light values are unchanged (TOKENS 16.1, 16.2)', () {
      expect(
        TfStatusTone.completed.colorFor(Brightness.light),
        TfStatusTone.completed.color,
      );
      expect(
        TfPriorityLevel.veryHigh.colorFor(Brightness.light),
        const Color(0xFFB3261E),
      );
    });
  });

  group('tabs at large text', () {
    testWidgets('2x text does not clip the tab labels', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 400,
            child: TfTabs(
              tabs: const [
                TfTab(label: 'Tasks', count: '12'),
                TfTab(label: 'Calendar'),
              ],
              selectedIndex: 0,
              onChanged: (_) {},
            ),
          ),
          textScale: 2,
          platform: TargetPlatform.windows,
        ),
      );
      await tester.pumpAndSettle();
      final bar = tester.getSize(find.byType(TfTabs)).height;
      final text = tester.getSize(find.byType(RichText).first).height;
      expect(bar, greaterThanOrEqualTo(text));
      expect(bar, greaterThan(40));
      expect(tester.takeException(), isNull);
    });
  });
}
