import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';

/// Fails when any text under [root] paints outside [visual]: a fixed-height
/// control whose label wraps draws the extra line outside its box without any
/// exception, so layout overflow tests cannot see it.
void expectTextInside(
  WidgetTester tester,
  Finder root,
  Finder visual, {
  bool horizontal = true,
}) {
  final box = tester.getRect(visual.first);
  final paragraphs = <RenderParagraph>[];
  void walk(RenderObject o) {
    if (o is RenderParagraph) paragraphs.add(o);
    o.visitChildren(walk);
  }

  walk(tester.renderObject(root.first));
  expect(paragraphs, isNotEmpty);
  for (final p in paragraphs) {
    // The paragraph's own size is clamped by tight parent constraints, so a
    // wrapped second line would not show in it. Measure the text itself.
    final boxes = p.getBoxesForSelection(
      TextSelection(
        baseOffset: 0,
        extentOffset: p.text.toPlainText().length,
      ),
    );
    var local = boxes.isEmpty ? Offset.zero & p.size : boxes.first.toRect();
    for (final b in boxes) {
      local = local.expandToInclude(b.toRect());
    }
    final r = local.shift(p.localToGlobal(Offset.zero));
    expect(
      r.top >= box.top - 0.5 && r.bottom <= box.bottom + 0.5,
      isTrue,
      reason: 'text "${p.text.toPlainText()}" at $r escapes its control $box',
    );
    if (horizontal) {
      expect(
        r.left >= box.left - 0.5 && r.right <= box.right + 0.5,
        isTrue,
        reason: 'text "${p.text.toPlainText()}" is wider than $box',
      );
    }
  }
}

const _long = 'Delete project permanently';

void main() {
  for (final platform in [TargetPlatform.windows, TargetPlatform.android]) {
    for (final scale in [1.0, 2.0]) {
      group('text stays inside its control (${platform.name}, x$scale)', () {
        Future<void> pump(WidgetTester tester, Widget child) async {
          setView(tester, const Size(360, 640));
          await tester.pumpWidget(
            tfHarness(
              child,
              platform: platform,
              textScale: scale,
              center: false,
            ),
          );
        }

        testWidgets('TfButton, every variant', (tester) async {
          await pump(
            tester,
            Column(
              children: [
                TfButton.primary(label: _long, onPressed: () {}),
                TfButton.secondary(label: _long, onPressed: () {}),
                TfButton.tertiary(label: _long, onPressed: () {}),
                TfButton.destructive(label: _long, onPressed: () {}),
                const TfButton.primary(label: _long, onPressed: null),
              ],
            ),
          );
          for (var i = 0; i < 5; i++) {
            final b = find.byType(TfButton).at(i);
            expectTextInside(
              tester,
              b,
              find.descendant(of: b, matching: find.byType(AnimatedContainer)),
            );
          }
        });

        testWidgets('TfButton keeps 40 visual at 1x and 48 hit on Android', (
          tester,
        ) async {
          await pump(
            tester,
            TfButton.primary(label: 'Save', onPressed: () {}),
          );
          final visual = find.descendant(
            of: find.byType(TfButton),
            matching: find.byType(AnimatedContainer),
          );
          if (scale == 1) {
            expect(tester.getSize(visual).height, 40);
          } else {
            expect(tester.getSize(visual).height, greaterThanOrEqualTo(40));
          }
          if (platform == TargetPlatform.android) {
            expect(
              tester.getSize(find.byType(TfButton)).height,
              greaterThanOrEqualTo(48),
            );
          }
        });

        testWidgets('dialog actions', (tester) async {
          await pump(
            tester,
            TfDialog(
              title: 't',
              actions: [
                TfButton.secondary(label: _long, onPressed: () {}),
                TfButton.destructive(label: _long, onPressed: () {}),
              ],
            ),
          );
          for (var i = 0; i < 2; i++) {
            final b = find.byType(TfButton).at(i);
            expectTextInside(
              tester,
              b,
              find.descendant(of: b, matching: find.byType(AnimatedContainer)),
            );
          }
        });

        testWidgets('TfChip, every kind', (tester) async {
          await pump(
            tester,
            Column(
              children: [
                const TfChip(label: _long),
                TfChip.selectable(
                  label: _long,
                  selected: true,
                  onSelectedChanged: (_) {},
                ),
                TfChip.removable(
                  label: _long,
                  onRemove: () {},
                  removeLabel: 'Remove',
                ),
                TfChip.add(label: _long, onAdd: () {}),
              ],
            ),
          );
          for (var i = 0; i < 4; i++) {
            final c = find.byType(TfChip).at(i);
            expectTextInside(
              tester,
              c,
              find
                  .descendant(of: c, matching: find.byType(AnimatedContainer))
                  .first,
            );
          }
        });

        testWidgets('TfTabs', (tester) async {
          await pump(
            tester,
            TfTabs(
              tabs: const [TfTab(label: _long), TfTab(label: 'Other')],
              selectedIndex: 0,
              onChanged: (_) {},
            ),
          );
          // Tabs scroll sideways by design, so only the vertical fit is checked.
          expectTextInside(
            tester,
            find.byType(TfTabs),
            find.byType(TfTabs),
            horizontal: false,
          );
        });

        testWidgets('TfSegmentedControl', (tester) async {
          await pump(
            tester,
            TfSegmentedControl<int>(
              segments: const [
                TfSegment(value: 1, label: _long),
                TfSegment(value: 2, label: 'Other'),
              ],
              value: 1,
              onChanged: (_) {},
            ),
          );
          expectTextInside(
            tester,
            find.byType(TfSegmentedControl<int>),
            find.byType(TfSegmentedControl<int>),
            // Ellipsised: the text boxes include the clipped tail.
            horizontal: false,
          );
        });

        testWidgets('TfNavItem, top, sidebar and bottom', (tester) async {
          await pump(
            tester,
            Column(
              children: [
                TfNavItem.top(
                  icon: Icons.home,
                  label: _long,
                  selected: true,
                  onPressed: () {},
                ),
                TfNavItem.sidebar(
                  icon: Icons.home,
                  label: _long,
                  selected: false,
                  onPressed: () {},
                ),
                TfNavItem.bottom(
                  icon: Icons.home,
                  label: _long,
                  selected: false,
                  onPressed: () {},
                ),
              ],
            ),
          );
          for (var i = 0; i < 3; i++) {
            final n = find.byType(TfNavItem).at(i);
            expectTextInside(tester, n, n);
          }
        });
      });
    }
  }
}
