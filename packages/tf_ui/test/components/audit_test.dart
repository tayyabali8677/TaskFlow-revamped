import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';
import '../support/picker_support.dart';

final String _long = List.filled(20, 'Reconcile statements').join(' ');

TfTaskRow _row({
  String title = 'Pay rent',
  bool rich = true,
  bool completed = false,
  TfPriorityLevel? priority = TfPriorityLevel.high,
  List<TfTaskRowAction> actions = const [],
  VoidCallback? onMore,
  TfSwipeAction? start,
  VoidCallback? onLongPress,
  String? dueText = '2 days overdue',
}) =>
    TfTaskRow(
      title: title,
      completed: completed,
      completedLabel: 'Completed',
      onToggleComplete: (_) {},
      checkboxLabel: 'Complete $title',
      onOpen: () {},
      priority: priority,
      priorityLabel: priority == null ? null : 'High priority',
      dueKind: dueText == null ? TfDueKind.none : TfDueKind.overdue,
      dueText: dueText,
      dueAbsoluteText: dueText == null ? null : 'Mon 2 Nov 2026',
      projectName: rich ? 'Household' : null,
      projectColor: const Color(0xFF16A34A),
      tags: rich
          ? [for (var i = 1; i <= 12; i++) TfTaskRowTag('tag $i')]
          : const [],
      subtaskDone: rich ? 2 : null,
      subtaskTotal: rich ? 5 : null,
      subtaskLabel: rich ? '2 of 5 subtasks done' : null,
      estimateText: rich ? '1h 30m' : null,
      recurrenceLabel: rich ? 'Repeats weekly' : null,
      reminderLabel: rich ? 'Reminder at 9:00' : null,
      pinnedLabel: rich ? 'Pinned' : null,
      actions: actions,
      moreLabel: 'More actions',
      onMore: onMore,
      startSwipe: start,
      onLongPress: onLongPress,
    );

bool _has(IconData icon) => find
    .byWidgetPredicate((w) => w is Icon && w.icon == icon)
    .evaluate()
    .isNotEmpty;

void main() {
  group('compact task row is one line', () {
    for (final width in [360.0, 600.0, 900.0, 1280.0]) {
      for (final scale in [1.0, 2.0]) {
        for (final platform in [
          TargetPlatform.windows,
          TargetPlatform.android
        ]) {
          testWidgets(
            '${width.toInt()}px x$scale ${platform.name}: one line, equal heights, nothing clipped',
            (tester) async {
              setView(tester, Size(width, 900));
              await tester.pumpWidget(
                tfHarness(
                  SizedBox(
                    width: width,
                    child: Column(
                      children: [
                        _row(),
                        _row(rich: false, dueText: null, priority: null),
                        _row(title: _long),
                        _row(rich: false, completed: true),
                        _row(
                          actions: [
                            TfTaskRowAction(
                              icon: TfIcons.delete,
                              label: 'Delete',
                              onPressed: () {},
                            ),
                            TfTaskRowAction(
                              icon: TfIcons.pin,
                              label: 'Pin',
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  density: TfDensity.compact,
                  textScale: scale,
                  platform: platform,
                  center: false,
                ),
              );
              expect(tester.takeException(), isNull);
              final heights = [
                for (final e in find.byType(TfTaskRow).evaluate())
                  tester.getSize(find.byWidget(e.widget)).height,
              ];
              expect(heights.toSet(), hasLength(1), reason: '$heights');
              final minimum = platform == TargetPlatform.android ? 48 : 32;
              expect(heights.first, greaterThanOrEqualTo(minimum));
              for (final element in find.byType(TfTaskRow).evaluate()) {
                final rowFinder = find.byWidget(element.widget);
                final rect = tester.getRect(rowFinder);
                for (final element in find
                    .descendant(of: rowFinder, matching: find.byType(RichText))
                    .evaluate()) {
                  final p = element.renderObject! as RenderParagraph;
                  final r = p.localToGlobal(Offset.zero) & p.size;
                  expect(r.left, greaterThanOrEqualTo(rect.left - 0.5));
                  expect(r.right, lessThanOrEqualTo(rect.right + 0.5));
                  expect(r.top, greaterThanOrEqualTo(rect.top - 0.5));
                  expect(r.bottom, lessThanOrEqualTo(rect.bottom + 0.5));
                  // One line: no paragraph is taller than a single line.
                  final plain = p.text.toPlainText();
                  final boxes = p.getBoxesForSelection(
                    TextSelection(baseOffset: 0, extentOffset: plain.length),
                  );
                  final tops = {for (final b in boxes) b.top.round()};
                  expect(tops.length, lessThanOrEqualTo(1), reason: plain);
                }
              }
              // Tags only from 900.
              if (width < 900) {
                expect(find.textContaining('tag '), findsNothing);
              }
            },
          );
        }
      }
    }

    testWidgets('metadata drops in the specified order as width shrinks',
        (tester) async {
      // present(bell) implies present(recurrence) implies present(estimate)
      // implies present(subtasks) implies present(first tag) implies project.
      var seenAny = false;
      for (final width in [
        1280.0,
        1100.0,
        950.0,
        900.0,
        800.0,
        700.0,
        640.0,
        560.0,
        480.0,
        420.0,
        360.0
      ]) {
        setView(tester, Size(width, 400));
        await tester.pumpWidget(
          tfHarness(
            SizedBox(width: width, child: _row()),
            density: TfDensity.compact,
            center: false,
          ),
        );
        expect(tester.takeException(), isNull, reason: '$width');
        final bell = _has(TfIcons.reminder);
        final rec = _has(TfIcons.recurring);
        final est = _has(TfIcons.estimate);
        final sub = _has(TfIcons.subtask);
        final tag = find.text('tag 1').evaluate().isNotEmpty;
        final project = find.text('Household').evaluate().isNotEmpty;
        // `!a || b` is "a implies b".
        expect(!bell || rec, isTrue, reason: 'bell without recurrence: $width');
        expect(!rec || est, isTrue,
            reason: 'recurrence without estimate: $width');
        expect(!est || sub, isTrue,
            reason: 'estimate without subtasks: $width');
        expect(!(sub && width >= 900) || tag, isTrue, reason: 'no tag: $width');
        expect(!tag || project, isTrue, reason: 'tag without project: $width');
        // The due label and the priority glyph survive every width.
        expect(find.text('2 days overdue'), findsOneWidget, reason: '$width');
        expect(_has(TfIcons.priority[TfPriorityLevel.high]!), isTrue);
        seenAny = seenAny || bell;
      }
      expect(seenAny, isTrue, reason: 'the widest row shows everything');
    });

    testWidgets('the title ellipsises last', (tester) async {
      setView(tester, const Size(1280, 400));
      await tester.pumpWidget(
        tfHarness(
          SizedBox(width: 1280, child: _row(title: 'Pay rent')),
          density: TfDensity.compact,
          center: false,
        ),
      );
      // Plenty of room: the short title is whole, everything is shown.
      final p = tester.renderObject<RenderParagraph>(find.text('Pay rent'));
      expect(p.didExceedMaxLines, isFalse);
      expect(_has(TfIcons.reminder), isTrue);
    });

    testWidgets('hover actions have their own space and cover nothing',
        (tester) async {
      setView(tester, const Size(1280, 400));
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 1280,
            child: _row(
              actions: [
                TfTaskRowAction(
                  icon: TfIcons.delete,
                  label: 'Delete',
                  onPressed: () {},
                ),
                TfTaskRowAction(
                  icon: TfIcons.pin,
                  label: 'Pin',
                  onPressed: () {},
                ),
              ],
            ),
          ),
          density: TfDensity.compact,
          center: false,
        ),
      );
      await hover(tester, find.byType(TfTaskRow));
      final actions = tester
          .getRect(find.byType(TfIconButton).first)
          .expandToInclude(tester.getRect(find.byType(TfIconButton).last));
      final row = find.byType(TfTaskRow);
      for (final finder in [
        find.descendant(of: row, matching: find.byType(RichText)),
        find.descendant(of: row, matching: find.byType(TfChip)),
        find.descendant(of: row, matching: find.byType(Icon)),
      ]) {
        for (final e in finder.evaluate()) {
          final box = e.renderObject! as RenderBox;
          final r = box.localToGlobal(Offset.zero) & box.size;
          // The action buttons' own icons are inside `actions`.
          if (actions.contains(r.center)) continue;
          expect(
            r.overlaps(actions),
            isFalse,
            reason: '${e.widget.runtimeType} at $r overlaps actions $actions',
          );
        }
      }
    });
  });

  group('priority colour', () {
    testWidgets('only high and very high are coloured; others are muted',
        (tester) async {
      setView(tester, const Size(600, 300));
      for (final level in TfPriorityLevel.values) {
        await tester.pumpWidget(
          tfHarness(_row(priority: level), center: false),
        );
        const c = TfColorSet.light;
        final icon = tester.widget<Icon>(
          find
              .byWidgetPredicate(
                  (w) => w is Icon && w.icon == TfIcons.priority[level])
              .first,
        );
        final urgent =
            level == TfPriorityLevel.high || level == TfPriorityLevel.veryHigh;
        expect(icon.color, urgent ? level.colorIn(c) : c.textMuted,
            reason: level.name);
        expect(icon.color, isNot(c.accentFill));
        expect(icon.color, isNot(c.accentText));
      }
    });

    testWidgets('no pin unless pinned', (tester) async {
      setView(tester, const Size(600, 300));
      await tester.pumpWidget(
        tfHarness(_row(rich: false), center: false),
      );
      expect(_has(TfIcons.pin), isFalse);
      await tester.pumpWidget(tfHarness(_row(), center: false));
      expect(_has(TfIcons.pin), isTrue);
    });
  });

  group('task row semantics and Android alternatives', () {
    testWidgets('the spoken label has title, status, due, priority',
        (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(600, 300));
      await tester.pumpWidget(
        tfHarness(_row(completed: true, rich: false), center: false),
      );
      expect(
        find.bySemanticsLabel(
          'Pay rent, Completed, High priority, 2 days overdue, Mon 2 Nov 2026',
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(tfHarness(_row(), center: false));
      final label = tester
          .getSemantics(find.bySemanticsLabel(RegExp('^Pay rent, High')))
          .label;
      for (final part in [
        'Pay rent',
        'High priority',
        '2 days overdue',
        'Household',
        'tag 12',
        '2 of 5 subtasks done',
        '1h 30m',
        'Pinned'
      ]) {
        expect(label, contains(part));
      }
      expect(label, isNot(contains('Completed')));
      handle.dispose();
    });

    testWidgets('the checkbox accepts a tap 20px from its centre on Android',
        (tester) async {
      setView(tester, const Size(390, 600));
      bool? toggled;
      await tester.pumpWidget(
        tfHarness(
          TfTaskRow(
            title: 'Pay rent',
            completed: false,
            onToggleComplete: (v) => toggled = v,
            checkboxLabel: 'Complete',
            onOpen: () {},
          ),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      final box = tester.getRect(find.byType(TfCheckboxBare));
      expect(box.width, greaterThanOrEqualTo(48));
      expect(box.height, greaterThanOrEqualTo(48));
      await tester.tapAt(box.center + const Offset(20, 0));
      expect(toggled, isTrue);
    });

    testWidgets('a swipe action is also reachable by overflow and long press',
        (tester) async {
      setView(tester, const Size(390, 600));
      var more = 0;
      var longPress = 0;
      var swiped = 0;
      await tester.pumpWidget(
        tfHarness(
          _row(
            onMore: () => more++,
            onLongPress: () => longPress++,
            start: TfSwipeAction(
              label: 'Complete',
              icon: TfIcons.check,
              onTriggered: () => swiped++,
            ),
          ),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      // Not by gesture: the overflow button and the long press.
      await tester.tap(find.byIcon(TfIcons.more));
      await tester.longPress(find.text('Pay rent'));
      expect(more, 1);
      expect(longPress, 1);
      expect(swiped, 0);
    });
  });

  group('date picker additions', () {
    Widget cal({
      String? Function(TfDate)? reason,
      bool Function(TfDate)? content,
      TfDate? selected,
    }) =>
        SizedBox(
          width: 340,
          child: TfCalendar(
            labels: dateLabels,
            today: today,
            selected: selected,
            disabledReason: reason,
            hasContent: content,
            onSelected: (_) {},
          ),
        );

    testWidgets('a disabled day says why, in semantics and a tooltip',
        (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(400, 700));
      TfDate? picked;
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 340,
            child: TfCalendar(
              labels: dateLabels,
              today: today,
              onSelected: (d) => picked = d,
              disabledReason: (d) =>
                  d.weekday == DateTime.sunday ? 'Closed on Sundays' : null,
            ),
          ),
        ),
      );
      expect(
        find.bySemanticsLabel(
          'Sunday 8 November 2026, Closed on Sundays',
        ),
        findsOneWidget,
      );
      await tester.tap(dayCell(const TfDate(2026, 11, 8)));
      await tester.pump();
      expect(picked, isNull);
      // Hover shows the tooltip.
      final gesture = await hover(tester, dayCell(const TfDate(2026, 11, 8)));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Closed on Sundays'), findsWidgets);
      await gesture.removePointer();
      // A day without a reason is pickable.
      await tester.tap(dayCell(const TfDate(2026, 11, 9)));
      expect(picked, const TfDate(2026, 11, 9));
      handle.dispose();
    });

    testWidgets('the has-content dot sits below the numeral', (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(
        tfHarness(cal(content: (d) => d == const TfDate(2026, 11, 12))),
      );
      final cell = dayCell(const TfDate(2026, 11, 12));
      final numeral = tester.getRect(
        find.descendant(of: cell, matching: find.text('12')),
      );
      final dot = find.descendant(
        of: cell,
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).shape == BoxShape.circle,
        ),
      );
      expect(dot, findsOneWidget);
      expect(
          tester.getRect(dot).top, greaterThanOrEqualTo(numeral.bottom - 0.5));
    });

    testWidgets('Shift+PageDown and Shift+PageUp move a year', (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(
        tfHarness(cal(selected: const TfDate(2026, 11, 18))),
      );
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      await tester.pump();
      expect(find.text('November 2027'), findsOneWidget);
      expect(dayHasFocus(tester, const TfDate(2027, 11, 18)), isTrue);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      await tester.pump();
      expect(find.text('November 2025'), findsOneWidget);
      expect(dayHasFocus(tester, const TfDate(2025, 11, 18)), isTrue);
    });

    testWidgets('Shift+PageDown from 29 Feb 2024 lands on 28 Feb 2025',
        (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 340,
            child: TfCalendar(
              labels: dateLabels,
              today: const TfDate(2024, 2, 10),
              selected: const TfDate(2024, 2, 29),
              onSelected: (_) {},
            ),
          ),
        ),
      );
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      await tester.pump();
      expect(find.text('February 2025'), findsOneWidget);
      expect(dayHasFocus(tester, const TfDate(2025, 2, 28)), isTrue);
    });
  });

  group('focus returns to the trigger on Escape', () {
    testWidgets('date field', (tester) async {
      setView(tester, const Size(800, 800));
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 300,
            child: TfDateField(
              value: null,
              onChanged: (_) {},
              labels: dateLabels,
              today: today,
              semanticLabel: 'Due date',
              hintText: 'Add a date',
              focusNode: node,
            ),
          ),
          center: false,
        ),
      );
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(node.hasPrimaryFocus, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, same(node));
    });

    testWidgets('time field', (tester) async {
      setView(tester, const Size(800, 800));
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 300,
            child: TfTimeField(
              value: null,
              onChanged: (_) {},
              labels: timeLabels,
              semanticLabel: 'Time',
              hintText: 'Add a time',
              focusNode: node,
            ),
          ),
          center: false,
        ),
      );
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, same(node));
    });

    testWidgets('entity picker', (tester) async {
      setView(tester, const Size(800, 800));
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 300,
            child: TfEntityPicker<int>.single(
              options: const [TfEntityOption<int>(value: 1, label: 'One')],
              value: null,
              onChanged: (_) {},
              labels: entityLabels,
              semanticLabel: 'Project',
              hintText: 'None',
              focusNode: node,
            ),
          ),
          center: false,
        ),
      );
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, same(node));
    });
  });
}
