import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

TfColorSet _colors(Brightness b) =>
    b == Brightness.dark ? TfColorSet.dark : TfColorSet.light;

BoxDecoration _chipDecoration(WidgetTester tester) => tester
    .widget<AnimatedContainer>(
      find
          .descendant(
            of: find.byType(TfChip),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    )
    .decoration! as BoxDecoration;

void main() {
  group('TfChip', () {
    for (final entry in tfBrightnesses.entries) {
      final c = _colors(entry.value);
      testWidgets('static chip is 28px, full-round (${entry.key})', (
        tester,
      ) async {
        await tester.pumpWidget(
          tfHarness(const TfChip(label: 'Project'), brightness: entry.value),
        );
        expect(tester.getSize(find.byType(TfChip)).height, 28);
        final d = _chipDecoration(tester);
        expect(d.color, c.surfaceSubtle);
        expect(d.borderRadius, BorderRadius.circular(14));
      });

      testWidgets('selectable: default, hover, selected (${entry.key})', (
        tester,
      ) async {
        Future<void> pump(bool selected) => tester.pumpWidget(
              tfHarness(
                TfChip.selectable(
                  label: 'Today',
                  selected: selected,
                  onSelectedChanged: (_) {},
                ),
                brightness: entry.value,
              ),
            );
        await pump(false);
        await tester.pumpAndSettle();
        expect(_chipDecoration(tester).color, c.surfaceSubtle);
        final g = await hover(tester, find.byType(TfChip));
        await tester.pumpAndSettle();
        expect(
          _chipDecoration(tester).color,
          c.surfaceSubtle.withValues(alpha: 0.6),
        );
        await g.removePointer();
        await pump(true);
        await tester.pumpAndSettle();
        expect(
          _chipDecoration(tester).color,
          c.primary.withValues(alpha: 0.12),
        );
      });
    }

    testWidgets('selectable toggles by tap and Space; exposes selected', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var selected = false;
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => TfChip.selectable(
              label: 'Today',
              selected: selected,
              onSelectedChanged: (v) => setState(() => selected = v),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TfChip));
      await tester.pump();
      expect(selected, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(selected, isFalse);
      await tester.tap(find.byType(TfChip));
      await tester.pump();
      expect(
        tester.getSemantics(find.byType(TfChip)),
        matchesSemantics(
          label: 'Today',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          isFocused: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('removable: x tap and Delete key both remove', (tester) async {
      var removed = 0;
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        tfHarness(
          TfChip.removable(
            label: 'Design',
            removeLabel: 'Remove Design',
            onRemove: () => removed++,
            focusNode: node,
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Remove Design'));
      await tester.pump();
      expect(removed, 1);
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();
      expect(removed, 2);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(removed, 3);
    });

    testWidgets('removable exposes the x with its accessible label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(
          TfChip.removable(
            label: 'Design',
            removeLabel: 'Remove Design',
            onRemove: () {},
          ),
        ),
      );
      expect(find.bySemanticsLabel('Remove Design'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('add chip is dashed and activates', (tester) async {
      var added = 0;
      await tester.pumpWidget(
        tfHarness(TfChip.add(label: 'Add tag', onAdd: () => added++)),
      );
      final container = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byType(TfChip),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(container.foregroundDecoration, isNotNull);
      await tester.tap(find.byType(TfChip));
      expect(added, 1);
    });

    testWidgets('coloured chip shows the colour dot and a tinted fill', (
      tester,
    ) async {
      const colour = Color(0xFF7A5AA8);
      await tester.pumpWidget(
        tfHarness(const TfChip(label: 'Design', color: colour)),
      );
      expect(_chipDecoration(tester).color, colour.withValues(alpha: 0.16));
      final dot = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(TfChip),
              matching: find.byType(DecoratedBox),
            ),
          )
          .where(
            (b) => (b.decoration as BoxDecoration).shape == BoxShape.circle,
          );
      expect(dot, isNotEmpty);
    });

    testWidgets('long label ellipsises and the tooltip holds the full value', (
      tester,
    ) async {
      const long = 'A very long tag name that cannot possibly fit in a chip';
      await tester.pumpWidget(
        tfHarness(const TfChip(label: long, maxWidth: 120)),
      );
      expect(tester.getSize(find.byType(TfChip)).width, lessThanOrEqualTo(120));
      final text = tester.widget<Text>(find.text(long));
      expect(text.overflow, TextOverflow.ellipsis);
      await hover(tester, find.byType(TfChip));
      await tester.pump();
      // Once in the chip, once in the tooltip: the full value.
      expect(find.text(long), findsNWidgets(2));
    });

    testWidgets('a short label has no tooltip', (tester) async {
      await tester.pumpWidget(tfHarness(const TfChip(label: 'Short')));
      await hover(tester, find.byType(TfChip));
      await tester.pump();
      expect(find.text('Short'), findsOneWidget);
    });

    testWidgets('disabled selectable is dimmed and not focusable', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        tfHarness(
          TfChip.selectable(
            label: 'Today',
            selected: false,
            onSelectedChanged: null,
            focusNode: node,
          ),
        ),
      );
      node.requestFocus();
      await tester.pump();
      expect(node.hasFocus, isFalse);
      await tester.pumpAndSettle();
      expect(_chipDecoration(tester).color, TfColorSet.light.surfaceSubtle);
      expect(
        tester.widget<Text>(find.text('Today')).style!.color,
        TfColorSet.light.textDisabled,
      );
    });

    testWidgets('focus draws the ring', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        tfHarness(
          TfChip.selectable(
            label: 'Today',
            selected: false,
            onSelectedChanged: (_) {},
            focusNode: node,
          ),
        ),
      );
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(_chipDecoration(tester).boxShadow, isNotNull);
    });
  });

  group('TfBadge and TfCount', () {
    testWidgets('100 renders 99+, 99 renders 99', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [TfBadge.count(count: 100), TfBadge.count(count: 99)],
          ),
        ),
      );
      expect(find.text('99+'), findsOneWidget);
      expect(find.text('99'), findsOneWidget);
    });

    testWidgets('zero is hidden unless showZero', (tester) async {
      await tester.pumpWidget(tfHarness(const TfBadge.count(count: 0)));
      expect(find.text('0'), findsNothing);
      await tester.pumpWidget(
        tfHarness(const TfBadge.count(count: 0, showZero: true)),
      );
      expect(find.text('0'), findsOneWidget);
    });

    for (final entry in tfBrightnesses.entries) {
      testWidgets('variants use family colours (${entry.key})', (tester) async {
        final c = _colors(entry.value);
        await tester.pumpWidget(
          tfHarness(
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TfBadge.label(label: 'New'),
                TfBadge.count(count: 3, variant: TfBadgeVariant.accent),
                TfBadge.label(
                  label: 'Updated',
                  variant: TfBadgeVariant.success,
                ),
              ],
            ),
            brightness: entry.value,
          ),
        );
        Color fillOf(String text) {
          final box = tester.widget<Container>(
            find
                .ancestor(of: find.text(text), matching: find.byType(Container))
                .first,
          );
          return (box.decoration! as BoxDecoration).color!;
        }

        expect(fillOf('New'), c.surfaceSubtle);
        expect(fillOf('3'), c.infoSoft);
        expect(fillOf('Updated'), c.successSoft);
        expect(tester.getSize(find.text('New')).height, lessThanOrEqualTo(20));
      });
    }

    testWidgets('is 20px tall', (tester) async {
      await tester.pumpWidget(tfHarness(const TfBadge.label(label: 'New')));
      expect(tester.getSize(find.byType(TfBadge)).height, 20);
    });

    testWidgets('dot is 8px and labelled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(const TfBadge.dot(semanticLabel: 'Unread items')),
      );
      expect(find.bySemanticsLabel('Unread items'), findsOneWidget);
      expect(tester.getSize(find.byType(TfBadge)), const Size(8, 8));
      handle.dispose();
    });

    testWidgets('TfCount is muted text, hidden at zero, 99+ over', (
      tester,
    ) async {
      await tester.pumpWidget(tfHarness(const TfCount(count: 12)));
      expect(
        tester.widget<Text>(find.text('12')).style!.color,
        TfColorSet.light.textMuted,
      );
      await tester.pumpWidget(tfHarness(const TfCount(count: 150)));
      expect(find.text('99+'), findsOneWidget);
      await tester.pumpWidget(tfHarness(const TfCount(count: 0)));
      expect(find.byType(Text), findsNothing);
    });
  });

  group('TfStatusIndicator', () {
    for (final entry in tfBrightnesses.entries) {
      testWidgets('each tone shows its section 16.1 colour (${entry.key})', (
        tester,
      ) async {
        const hex = {
          TfStatusTone.completed: 0xFF3E9B47,
          TfStatusTone.inProgress: 0xFF2B7BD0,
          TfStatusTone.pending: 0xFFC58100,
          TfStatusTone.notStarted: 0xFF6F8A81,
          TfStatusTone.onHold: 0xFF7A5AA8,
          TfStatusTone.cancelled: 0xFFD23A3A,
        };
        const darkHex = {
          TfStatusTone.completed: 0xFF6FCB7A,
          TfStatusTone.inProgress: 0xFF6DB4EE,
          TfStatusTone.pending: 0xFFE8B04A,
          TfStatusTone.notStarted: 0xFF93ABA3,
          TfStatusTone.onHold: 0xFFB096DA,
          TfStatusTone.cancelled: 0xFFF27A72,
        };
        for (final tone in TfStatusTone.values) {
          // Tidewater's values stay as built (TOKENS 21.2).
          expect(tone.colorIn(tidewaterLight), Color(hex[tone]!));
          expect(tone.colorIn(tidewaterDark), Color(darkHex[tone]!));
          final shown = tone.colorIn(
            entry.value == Brightness.dark ? TfColorSet.dark : TfColorSet.light,
          );
          await tester.pumpWidget(
            tfHarness(
              TfStatusIndicator(tone: tone, label: 'Label'),
              brightness: entry.value,
            ),
          );
          final dot = tester
              .widgetList<DecoratedBox>(
                find.descendant(
                  of: find.byType(TfStatusIndicator),
                  matching: find.byType(DecoratedBox),
                ),
              )
              .first;
          expect((dot.decoration as BoxDecoration).color, shown);
          expect(find.text('Label'), findsOneWidget);
        }
        expect(TfStatusTone.values.length, 6);
      });
    }

    testWidgets('dot is 8px; glyph option shows the status icon', (
      tester,
    ) async {
      await tester.pumpWidget(
        tfHarness(
          const TfStatusIndicator(tone: TfStatusTone.completed, label: 'Done'),
        ),
      );
      expect(
        tester.getSize(
          find
              .descendant(
                of: find.byType(TfStatusIndicator),
                matching: find.byType(DecoratedBox),
              )
              .first,
        ),
        const Size(8, 8),
      );
      await tester.pumpWidget(
        tfHarness(
          const TfStatusIndicator(
            tone: TfStatusTone.completed,
            label: 'Done',
            showGlyph: true,
          ),
        ),
      );
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, TfIcons.status[TfStatusTone.completed]);
    });

    testWidgets('custom status takes the caller colour and label', (
      tester,
    ) async {
      const colour = Color(0xFF123456);
      await tester.pumpWidget(
        tfHarness(
          const TfStatusIndicator.custom(color: colour, label: 'In review'),
        ),
      );
      expect(find.text('In review'), findsOneWidget);
      final dot = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(TfStatusIndicator),
              matching: find.byType(DecoratedBox),
            ),
          )
          .first;
      expect((dot.decoration as BoxDecoration).color, colour);
    });
  });

  group('TfPriorityIndicator', () {
    test('the five levels have five distinct glyphs', () {
      final icons =
          TfPriorityLevel.values.map((l) => TfIcons.priority[l]).toSet();
      expect(icons.length, 5);
    });

    for (final entry in tfBrightnesses.entries) {
      testWidgets('glyph, colour and semantics per level (${entry.key})', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        for (final level in TfPriorityLevel.values) {
          await tester.pumpWidget(
            tfHarness(
              TfPriorityIndicator(
                level: level,
                label: 'Level',
                semanticLabel: 'Priority: ${level.name}',
              ),
              brightness: entry.value,
            ),
          );
          final icon = tester.widget<Icon>(find.byType(Icon));
          expect(icon.icon, TfIcons.priority[level]);
          expect(
            icon.color,
            level.colorIn(
              entry.value == Brightness.dark
                  ? TfColorSet.dark
                  : TfColorSet.light,
            ),
          );
          expect(icon.size, 16);
          expect(
            find.bySemanticsLabel('Priority: ${level.name}'),
            findsOneWidget,
          );
        }
        handle.dispose();
      });
    }

    testWidgets('glyph-only has no visible text', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const TfPriorityIndicator(
            level: TfPriorityLevel.high,
            semanticLabel: 'Priority: High',
          ),
        ),
      );
      expect(find.byType(Text), findsNothing);
    });
  });
}
