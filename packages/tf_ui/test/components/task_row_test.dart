import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';

final String longTitle = List.filled(
  20,
  'Reconcile statements',
).join(' ').substring(0, 200);

final List<TfTaskRowTag> manyTags = [
  for (var i = 1; i <= 12; i++)
    TfTaskRowTag('tag number $i', color: const Color(0xFF2563EB)),
];

Widget row({
  String title = 'Pay rent',
  bool completed = false,
  ValueChanged<bool>? onToggle,
  VoidCallback? onOpen,
  TfPriorityLevel? priority,
  TfDueKind dueKind = TfDueKind.none,
  String? dueText,
  String? projectName,
  List<TfTaskRowTag> tags = const [],
  int? subtaskDone,
  int? subtaskTotal,
  String? estimate,
  bool recurring = false,
  bool reminder = false,
  bool pinned = false,
  bool selected = false,
  bool dragging = false,
  TfTaskRowDrop drop = TfTaskRowDrop.none,
  List<TfTaskRowAction> actions = const [],
  VoidCallback? onMore,
  VoidCallback? onLongPress,
  TfSwipeAction? start,
  TfSwipeAction? end,
  FocusNode? focusNode,
}) =>
    TfTaskRow(
      title: title,
      completed: completed,
      onToggleComplete: onToggle ?? (_) {},
      checkboxLabel: 'Complete $title',
      semanticLabel: '$title, ${priority?.name ?? 'no priority'}',
      onOpen: onOpen,
      priority: priority,
      priorityLabel: priority == null ? null : '${priority.name} priority',
      dueKind: dueKind,
      dueText: dueText,
      dueAbsoluteText: dueText == null ? null : 'Mon 2 Nov 2026',
      projectName: projectName,
      projectColor: const Color(0xFF16A34A),
      tags: tags,
      tagsMoreLabel: (n) => '$n more tags',
      subtaskDone: subtaskDone,
      subtaskTotal: subtaskTotal,
      estimateText: estimate,
      recurrenceLabel: recurring ? 'Repeats weekly' : null,
      reminderLabel: reminder ? 'Reminder at 9:00' : null,
      pinnedLabel: pinned ? 'Pinned' : null,
      selected: selected,
      dragging: dragging,
      drop: drop,
      actions: actions,
      moreLabel: 'More actions',
      onMore: onMore,
      onLongPress: onLongPress,
      startSwipe: start,
      endSwipe: end,
      focusNode: focusNode,
    );

Widget fullRow() => row(
      priority: TfPriorityLevel.high,
      dueKind: TfDueKind.overdue,
      dueText: '2 days overdue',
      projectName: 'Household',
      tags: manyTags.take(5).toList(),
      subtaskDone: 2,
      subtaskTotal: 5,
      estimate: '1h 30m',
      recurring: true,
      reminder: true,
      pinned: true,
      onOpen: () {},
    );

/// The lines a [Text] with [data] occupies, and whether it was cut off.
RenderParagraph titleParagraph(WidgetTester tester, String data) =>
    tester.renderObject<RenderParagraph>(find.text(data));

void main() {
  group('states in every theme, density and platform', () {
    for (final entry in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        for (final platform in [
          TargetPlatform.windows,
          TargetPlatform.android
        ]) {
          testWidgets('${entry.key} ${density.name} ${platform.name}',
              (tester) async {
            setView(tester, const Size(480, 900));
            await tester.pumpWidget(
              tfHarness(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    fullRow(),
                    row(onOpen: () {}),
                    row(completed: true, onOpen: () {}),
                    row(selected: true, onOpen: () {}),
                    row(dragging: true, onOpen: () {}),
                    row(drop: TfTaskRowDrop.above, onOpen: () {}),
                    row(drop: TfTaskRowDrop.below, onOpen: () {}),
                    row(
                      onToggle: null,
                      title: 'Locked',
                    ),
                  ],
                ),
                brightness: entry.value,
                density: density,
                platform: platform,
                center: false,
              ),
            );
            expect(tester.takeException(), isNull);
            expect(find.text('Pay rent'), findsWidgets);
          });
        }
      }
    }
  });

  group('long content never overflows', () {
    for (final width in [360.0, 1280.0]) {
      for (final scale in [1.0, 2.0]) {
        for (final density in TfDensity.values) {
          for (final platform in [
            TargetPlatform.windows,
            TargetPlatform.android
          ]) {
            testWidgets(
              '200 characters and 12 tags at ${width.toInt()}px, x$scale, '
              '${density.name}, ${platform.name}',
              (tester) async {
                setView(tester, Size(width, 900));
                await tester.pumpWidget(
                  tfHarness(
                    SizedBox(
                      width: width,
                      child: row(
                        title: longTitle,
                        priority: TfPriorityLevel.veryHigh,
                        dueKind: TfDueKind.overdue,
                        dueText: '120 days overdue and counting',
                        projectName: 'A very long project name ' * 4,
                        tags: manyTags,
                        subtaskDone: 10,
                        subtaskTotal: 12,
                        estimate: '12h 30m',
                        recurring: true,
                        reminder: true,
                        pinned: true,
                        onOpen: () {},
                        actions: [
                          TfTaskRowAction(
                            icon: TfIcons.dueDate,
                            label: 'Schedule',
                            onPressed: () {},
                          ),
                          TfTaskRowAction(
                            icon: TfIcons.delete,
                            label: 'Delete',
                            onPressed: () {},
                          ),
                        ],
                        onMore: () {},
                      ),
                    ),
                    textScale: scale,
                    density: density,
                    platform: platform,
                    center: false,
                  ),
                );
                // No RenderFlex overflow or layout exception.
                expect(tester.takeException(), isNull);
                // The title is cut at two lines with an ellipsis.
                final p = titleParagraph(tester, longTitle);
                expect(p.didExceedMaxLines, isTrue);
                expect(
                  p.size.height,
                  lessThanOrEqualTo(
                    2 *
                            MediaQuery.textScalerOf(
                              tester.element(find.text(longTitle)),
                            ).scale(16) *
                            1.6 +
                        2,
                  ),
                );
                // Everything stays inside the row's width.
                final rowRect = tester.getRect(find.byType(TfTaskRow));
                expect(rowRect.width, width);
                for (final box in tester.renderObjectList<RenderBox>(
                  find.descendant(
                    of: find.byType(TfTaskRow),
                    matching: find.byType(TfChip),
                  ),
                )) {
                  final r = box.localToGlobal(Offset.zero) & box.size;
                  expect(r.right, lessThanOrEqualTo(rowRect.right + 0.5));
                  expect(r.left, greaterThanOrEqualTo(rowRect.left - 0.5));
                }
                // Three tags and "+9", never twelve.
                if (density == TfDensity.comfortable) {
                  expect(find.text('tag number 3'), findsOneWidget);
                  expect(find.text('tag number 4'), findsNothing);
                  expect(find.text('+9'), findsOneWidget);
                } else {
                  // Compact never shows more than three, and none under 900.
                  expect(find.text('tag number 4'), findsNothing);
                  if (width < 900) {
                    expect(find.textContaining('tag number'), findsNothing);
                  }
                }
              },
            );
          }
        }
      }
    }
  });

  group('priority is distinguishable without colour', () {
    testWidgets('each level draws a different glyph', (tester) async {
      setView(tester, const Size(480, 900));
      final glyphs = <int>{};
      for (final level in TfPriorityLevel.values) {
        await tester.pumpWidget(
          tfHarness(row(priority: level, onOpen: () {})),
        );
        final icons = tester
            .widgetList<Icon>(
              find.descendant(
                of: find.byType(TfTaskRow),
                matching: find.byType(Icon),
              ),
            )
            .where((i) => i.icon == TfIcons.priority[level])
            .toList();
        expect(icons, hasLength(1), reason: '${level.name} glyph');
        glyphs.add(icons.single.icon!.codePoint);
      }
      expect(glyphs, hasLength(TfPriorityLevel.values.length));
    });

    testWidgets('no priority, no glyph', (tester) async {
      setView(tester, const Size(480, 900));
      await tester.pumpWidget(tfHarness(row(onOpen: () {})));
      for (final level in TfPriorityLevel.values) {
        expect(
          find.byWidgetPredicate(
            (w) => w is Icon && w.icon == TfIcons.priority[level],
          ),
          findsNothing,
        );
      }
    });

    test('a priority glyph requires its spoken name', () {
      expect(
        () => TfTaskRow(
          title: 't',
          completed: false,
          onToggleComplete: (_) {},
          checkboxLabel: 'c',
          semanticLabel: 's',
          priority: TfPriorityLevel.low,
        ),
        throwsAssertionError,
      );
    });
  });

  group('metadata', () {
    testWidgets('subtasks n/m, estimate, recurrence, reminder, pin',
        (tester) async {
      setView(tester, const Size(480, 900));
      await tester.pumpWidget(tfHarness(fullRow()));
      expect(find.text('2/5'), findsOneWidget);
      expect(find.text('1h 30m'), findsOneWidget);
      expect(find.text('2 days overdue'), findsOneWidget);
      expect(find.text('Household'), findsOneWidget);
      for (final icon in [
        TfIcons.recurring,
        TfIcons.reminder,
        TfIcons.pin,
        TfIcons.subtask,
        TfIcons.estimate,
        TfIcons.overdue,
      ]) {
        expect(
          find.byWidgetPredicate((w) => w is Icon && w.icon == icon),
          findsOneWidget,
          reason: '$icon',
        );
      }
    });

    testWidgets('up to three tags then +n', (tester) async {
      setView(tester, const Size(480, 900));
      await tester.pumpWidget(tfHarness(row(tags: manyTags.take(3).toList())));
      expect(find.textContaining('tag number'), findsNWidgets(3));
      expect(find.textContaining('+'), findsNothing);
      await tester.pumpWidget(tfHarness(row(tags: manyTags.take(4).toList())));
      expect(find.textContaining('tag number'), findsNWidgets(3));
      expect(find.text('+1'), findsOneWidget);
    });

    testWidgets('a row with no metadata has no metadata line', (tester) async {
      setView(tester, const Size(480, 900));
      await tester.pumpWidget(tfHarness(row(onOpen: () {})));
      expect(find.byType(Wrap), findsNothing);
      expect(find.byType(TfChip), findsNothing);
    });

    testWidgets('zero subtasks draws nothing', (tester) async {
      setView(tester, const Size(480, 900));
      await tester.pumpWidget(
        tfHarness(row(subtaskDone: 0, subtaskTotal: 0)),
      );
      expect(find.text('0/0'), findsNothing);
    });

    testWidgets('completed: struck through and muted; toggling reports',
        (tester) async {
      setView(tester, const Size(480, 900));
      bool? toggled;
      await tester.pumpWidget(
        tfHarness(row(completed: true, onToggle: (v) => toggled = v)),
      );
      final text = tester.widget<Text>(find.text('Pay rent'));
      final style = DefaultTextStyle.of(tester.element(find.text('Pay rent')));
      expect(
        (text.style ?? style.style).decoration ?? style.style.decoration,
        TextDecoration.lineThrough,
      );
      await tester.tap(find.byType(TfCheckboxBare));
      expect(toggled, isFalse);
    });

    testWidgets('compact density is shorter than comfortable on desktop',
        (tester) async {
      setView(tester, const Size(480, 900));
      await tester.pumpWidget(tfHarness(row(onOpen: () {})));
      final comfortable = tester.getSize(find.byType(TfTaskRow)).height;
      await tester.pumpWidget(
        tfHarness(row(onOpen: () {}), density: TfDensity.compact),
      );
      final compact = tester.getSize(find.byType(TfTaskRow)).height;
      expect(compact, lessThan(comfortable));
      expect(comfortable, greaterThanOrEqualTo(40));
      expect(compact, greaterThanOrEqualTo(32));
    });

    testWidgets('Android rows are at least 48px tall in both densities',
        (tester) async {
      setView(tester, const Size(390, 900));
      for (final density in TfDensity.values) {
        await tester.pumpWidget(
          tfHarness(
            row(onOpen: () {}),
            platform: TargetPlatform.android,
            density: density,
            center: false,
          ),
        );
        expect(
          tester.getSize(find.byType(TfTaskRow)).height,
          greaterThanOrEqualTo(48),
          reason: density.name,
        );
      }
    });

    testWidgets('rows grow with large text rather than clipping',
        (tester) async {
      setView(tester, const Size(480, 900));
      await tester.pumpWidget(tfHarness(row(onOpen: () {})));
      final normal = tester.getSize(find.byType(TfTaskRow)).height;
      await tester.pumpWidget(tfHarness(row(onOpen: () {}), textScale: 2));
      expect(
        tester.getSize(find.byType(TfTaskRow)).height,
        greaterThan(normal),
      );
    });
  });

  group('desktop interaction', () {
    List<TfTaskRowAction> actions(List<String> log) => [
          TfTaskRowAction(
            icon: TfIcons.dueDate,
            label: 'Schedule',
            onPressed: () => log.add('schedule'),
          ),
          TfTaskRowAction(
            icon: TfIcons.delete,
            label: 'Delete',
            onPressed: () => log.add('delete'),
          ),
        ];

    testWidgets('hover reveals the actions and leaving hides them',
        (tester) async {
      setView(tester, const Size(600, 600));
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(row(actions: actions(log), onOpen: () {}), center: false),
      );
      final state = tester.state<TfTaskRowState>(find.byType(TfTaskRow));
      expect(state.actionsRevealed, isFalse);
      final opacityOf = find.ancestor(
        of: find.byIcon(TfIcons.delete),
        matching: find.byType(Opacity),
      );
      expect(tester.widget<Opacity>(opacityOf.first).opacity, 0);
      final gesture = await hover(tester, find.byType(TfTaskRow));
      expect(state.actionsRevealed, isTrue);
      expect(tester.widget<Opacity>(opacityOf.first).opacity, 1);
      await tester.tap(find.byIcon(TfIcons.delete));
      expect(log, ['delete']);
      // The clicked button keeps focus, which keeps the row revealed; let go.
      FocusManager.instance.primaryFocus?.unfocus();
      await gesture.moveTo(const Offset(5, 590));
      await tester.pump();
      expect(state.actionsRevealed, isFalse);
    });

    testWidgets('hidden actions cannot be clicked', (tester) async {
      setView(tester, const Size(600, 600));
      final log = <String>[];
      var opened = 0;
      await tester.pumpWidget(
        tfHarness(
          row(actions: actions(log), onOpen: () => opened++),
          center: false,
        ),
      );
      // A click where the (hidden) buttons are opens the row, not an action.
      await tester.tapAt(
        tester.getTopRight(find.byType(TfTaskRow)) + const Offset(-30, 20),
      );
      expect(log, isEmpty);
      expect(opened, 1);
    });

    testWidgets('keyboard: Tab focuses the row, Enter opens, Space completes',
        (tester) async {
      setView(tester, const Size(600, 600));
      var opened = 0;
      bool? toggled;
      await tester.pumpWidget(
        tfHarness(
          row(onOpen: () => opened++, onToggle: (v) => toggled = v),
          center: false,
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final state = tester.state<TfTaskRowState>(find.byType(TfTaskRow));
      expect(state.actionsRevealed, isTrue); // focus-within
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(opened, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(toggled, isTrue);
    });

    testWidgets('the row is one Tab stop; actions join it once focused',
        (tester) async {
      setView(tester, const Size(600, 600));
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(
          Column(
            children: [
              row(actions: actions(log), onOpen: () {}),
              row(title: 'Second', onOpen: () {}),
            ],
          ),
          center: false,
        ),
      );
      // Row 1, its two actions (now visible), then row 2: the checkboxes are
      // never stops.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(log, ['schedule']);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(log, ['schedule', 'delete']);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final second = tester.state<TfTaskRowState>(find.byType(TfTaskRow).last);
      expect(second.actionsRevealed, isTrue);
    });

    testWidgets('Enter on an action does not also open the row',
        (tester) async {
      setView(tester, const Size(600, 600));
      final log = <String>[];
      var opened = 0;
      await tester.pumpWidget(
        tfHarness(
          row(actions: actions(log), onOpen: () => opened++),
          center: false,
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(log, ['schedule']);
      expect(opened, 0);
    });

    testWidgets('clicking the row opens; clicking the checkbox only completes',
        (tester) async {
      setView(tester, const Size(600, 600));
      var opened = 0;
      bool? toggled;
      await tester.pumpWidget(
        tfHarness(
          row(onOpen: () => opened++, onToggle: (v) => toggled = v),
          center: false,
        ),
      );
      await tester.tap(find.byType(TfCheckboxBare));
      expect(toggled, isTrue);
      expect(opened, 0);
      await tester.tap(find.text('Pay rent'));
      expect(opened, 1);
    });

    testWidgets('an inert row (no onOpen) ignores clicks and Enter',
        (tester) async {
      setView(tester, const Size(600, 600));
      await tester.pumpWidget(tfHarness(row(), center: false));
      await tester.tap(find.text('Pay rent'));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the drag handle appears on hover and stays when dragging',
        (tester) async {
      setView(tester, const Size(600, 600));
      Widget withHandle({bool dragging = false}) => TfTaskRow(
            title: 'Pay rent',
            completed: false,
            onToggleComplete: (_) {},
            checkboxLabel: 'Complete',
            semanticLabel: 'Pay rent',
            onOpen: () {},
            dragging: dragging,
            dragHandle: const Icon(Icons.drag_indicator, key: Key('handle')),
          );
      await tester.pumpWidget(tfHarness(withHandle(), center: false));
      Finder handleOpacity() => find.ancestor(
          of: find.byKey(const Key('handle')), matching: find.byType(Opacity));
      expect(tester.widget<Opacity>(handleOpacity().first).opacity, 0);
      await hover(tester, find.byType(TfTaskRow));
      expect(tester.widget<Opacity>(handleOpacity().first).opacity, 1);
      await tester.pumpWidget(
        tfHarness(withHandle(dragging: true), center: false),
      );
      expect(tester.widget<Opacity>(handleOpacity().first).opacity, 1);
    });
  });

  group('Android interaction', () {
    TfSwipeAction swipe(String label, List<String> log, {TfSwipeTone? tone}) =>
        TfSwipeAction(
          label: label,
          icon: TfIcons.check,
          tone: tone ?? TfSwipeTone.success,
          onTriggered: () => log.add(label),
        );

    testWidgets('no hover actions; the overflow button is always visible',
        (tester) async {
      setView(tester, const Size(390, 600));
      var more = 0;
      await tester.pumpWidget(
        tfHarness(
          row(
            actions: [
              TfTaskRowAction(
                icon: TfIcons.delete,
                label: 'Delete',
                onPressed: () {},
              ),
            ],
            onMore: () => more++,
            onOpen: () {},
          ),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      expect(find.byIcon(TfIcons.delete), findsNothing);
      expect(find.byIcon(TfIcons.more), findsOneWidget);
      await tester.tap(find.byIcon(TfIcons.more));
      expect(more, 1);
    });

    testWidgets('swiping right runs the start action and the row stays',
        (tester) async {
      setView(tester, const Size(390, 600));
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(
          row(
            start: swipe('Complete', log),
            end: swipe('Delete', log, tone: TfSwipeTone.danger),
            onOpen: () {},
          ),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      await tester.drag(find.byType(TfTaskRow), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(log, ['Complete']);
      // The row is still there: the data stream, not the gesture, removes it.
      expect(find.text('Pay rent'), findsOneWidget);
      await tester.drag(find.byType(TfTaskRow), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(log, ['Complete', 'Delete']);
      expect(find.text('Pay rent'), findsOneWidget);
    });

    testWidgets('a short swipe does nothing', (tester) async {
      setView(tester, const Size(390, 600));
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(
          row(start: swipe('Complete', log), onOpen: () {}),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      await tester.drag(find.byType(TfTaskRow), const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
    });

    testWidgets('a single swipe direction ignores the other', (tester) async {
      setView(tester, const Size(390, 600));
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(
          row(start: swipe('Complete', log), onOpen: () {}),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      await tester.drag(find.byType(TfTaskRow), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
    });

    testWidgets('swipe backgrounds name their action', (tester) async {
      setView(tester, const Size(390, 600));
      await tester.pumpWidget(
        tfHarness(
          row(start: swipe('Complete', []), onOpen: () {}),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(TfTaskRow)),
      );
      await gesture.moveBy(const Offset(60, 0));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(60, 0));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Complete'), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('swipes are not offered on desktop', (tester) async {
      setView(tester, const Size(600, 600));
      await tester.pumpWidget(
        tfHarness(
          row(start: swipe('Complete', []), onOpen: () {}),
          center: false,
        ),
      );
      expect(find.byType(Dismissible), findsNothing);
    });

    testWidgets('long press reports', (tester) async {
      setView(tester, const Size(390, 600));
      var pressed = 0;
      await tester.pumpWidget(
        tfHarness(
          row(onLongPress: () => pressed++, onOpen: () {}),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      await tester.longPress(find.text('Pay rent'));
      expect(pressed, 1);
    });

    testWidgets('the checkbox target is 48px', (tester) async {
      setView(tester, const Size(390, 600));
      await tester.pumpWidget(
        tfHarness(
          row(onOpen: () {}),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      final size = tester.getSize(find.byType(TfCheckboxBare));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });
  });

  group('semantics', () {
    testWidgets('one row label, a checkbox and actions; no duplicate reading',
        (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(600, 600));
      await tester.pumpWidget(
        tfHarness(
          row(
            priority: TfPriorityLevel.high,
            tags: manyTags,
            projectName: 'Household',
            actions: [
              TfTaskRowAction(
                icon: TfIcons.delete,
                label: 'Delete',
                onPressed: () {},
              ),
            ],
            onOpen: () {},
          ),
          center: false,
        ),
      );
      // The row's own label.
      expect(find.bySemanticsLabel('Pay rent, high'), findsOneWidget);
      // The checkbox keeps its own node with checked state.
      expect(
        tester.getSemantics(find.bySemanticsLabel('Complete Pay rent')),
        matchesSemantics(
          label: 'Complete Pay rent',
          hasCheckedState: true,
          isChecked: false,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      // The visual pieces are not read separately.
      expect(find.bySemanticsLabel('Household'), findsNothing);
      expect(find.bySemanticsLabel('tag number 1'), findsNothing);
      handle.dispose();
    });

    testWidgets('actions are exposed as custom semantics actions',
        (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(390, 600));
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(
          row(
            start: TfSwipeAction(
              label: 'Complete',
              icon: TfIcons.check,
              onTriggered: () => log.add('Complete'),
            ),
            end: TfSwipeAction(
              label: 'Delete',
              icon: TfIcons.delete,
              tone: TfSwipeTone.danger,
              onTriggered: () => log.add('Delete'),
            ),
            onOpen: () {},
          ),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      final node =
          tester.getSemantics(find.bySemanticsLabel('Pay rent, no priority'));
      final data = node.getSemanticsData();
      expect(data.customSemanticsActionIds, isNotNull);
      expect(data.customSemanticsActionIds, hasLength(2));
      handle.dispose();
    });

    testWidgets('the overflow button is named', (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(390, 600));
      await tester.pumpWidget(
        tfHarness(
          row(onMore: () {}, onOpen: () {}),
          platform: TargetPlatform.android,
          center: false,
        ),
      );
      expect(find.bySemanticsLabel('More actions'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('selected is announced', (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(600, 600));
      await tester.pumpWidget(
        tfHarness(row(selected: true, onOpen: () {}), center: false),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Pay rent, no priority')),
        matchesSemantics(
          label: 'Pay rent, no priority',
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('skeleton', () {
    testWidgets('draws in both themes without a spinner', (tester) async {
      for (final b in Brightness.values) {
        setView(tester, const Size(480, 400));
        await tester.pumpWidget(
          tfHarness(
            const TfTaskRowSkeleton(semanticLabel: 'Loading task'),
            brightness: b,
            disableAnimations: true,
            center: false,
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      }
    });
  });

  group('due label', () {
    for (final kind in TfDueKind.values) {
      for (final entry in tfBrightnesses.entries) {
        testWidgets('${kind.name} in ${entry.key}', (tester) async {
          setView(tester, const Size(400, 200));
          await tester.pumpWidget(
            tfHarness(
              TfDueLabel(
                kind: kind,
                text: kind.name,
                absoluteText: 'Mon 2 Nov 2026',
              ),
              brightness: entry.value,
            ),
          );
          expect(tester.takeException(), isNull);
          expect(find.text(kind.name), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (w) => w is Icon && w.icon == TfDueLabel.iconFor(kind),
            ),
            findsOneWidget,
          );
        });
      }
    }

    test('overdue and completed-late share a glyph that differs from normal',
        () {
      expect(TfDueLabel.iconFor(TfDueKind.overdue), TfIcons.overdue);
      expect(TfDueLabel.iconFor(TfDueKind.completedLate), TfIcons.overdue);
      expect(TfDueLabel.iconFor(TfDueKind.completedOnTime), TfIcons.dueDone);
      expect(TfDueLabel.iconFor(TfDueKind.future), TfIcons.dueDate);
      expect(TfDueLabel.iconFor(TfDueKind.today), TfIcons.dueDate);
    });

    testWidgets('no date draws nothing, unless it has text', (tester) async {
      setView(tester, const Size(400, 200));
      await tester
          .pumpWidget(tfHarness(const TfDueLabel(kind: TfDueKind.none)));
      expect(find.byType(Icon), findsNothing);
      await tester.pumpWidget(
        tfHarness(const TfDueLabel(kind: TfDueKind.none, text: 'No date')),
      );
      expect(find.text('No date'), findsOneWidget);
    });

    testWidgets('semantics: relative and absolute text; overflow ellipsis',
        (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(100, 200));
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(
            width: 90,
            child: TfDueLabel(
              kind: TfDueKind.overdue,
              text: '2 days overdue and then some more words',
              absoluteText: 'Mon 2 Nov 2026',
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.bySemanticsLabel(
          '2 days overdue and then some more words, Mon 2 Nov 2026',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('recurrence summary', () {
    for (final state in TfRecurrenceState.values) {
      for (final entry in tfBrightnesses.entries) {
        for (final compact in [false, true]) {
          testWidgets('${state.name} ${entry.key} compact=$compact',
              (tester) async {
            setView(tester, const Size(300, 300));
            await tester.pumpWidget(
              tfHarness(
                SizedBox(
                  width: 240,
                  child: TfRecurrenceSummary(
                    summary: 'Every weekday',
                    state: state,
                    stateLabel: switch (state) {
                      TfRecurrenceState.active => null,
                      TfRecurrenceState.paused => 'Paused',
                      TfRecurrenceState.ended => 'Ended',
                    },
                    nextText: 'Next: Mon 2 Nov',
                    overrideText: 'Moved to Wed 4 Nov',
                    compact: compact,
                  ),
                ),
                brightness: entry.value,
                textScale: 2,
              ),
            );
            expect(tester.takeException(), isNull);
            expect(find.text('Every weekday'), findsOneWidget);
            expect(
              find.text('Next: Mon 2 Nov'),
              compact || state != TfRecurrenceState.active
                  ? findsNothing
                  : findsOneWidget,
            );
            expect(
              find.text('Paused'),
              state == TfRecurrenceState.paused ? findsOneWidget : findsNothing,
            );
            expect(
              find.text('Ended'),
              state == TfRecurrenceState.ended ? findsOneWidget : findsNothing,
            );
          });
        }
      }
    }

    testWidgets('active with an override shows both lines', (tester) async {
      setView(tester, const Size(300, 300));
      await tester.pumpWidget(
        tfHarness(
          const TfRecurrenceSummary(
            summary: 'Every 3 days',
            nextText: 'Next: Mon 2 Nov',
            overrideText: 'Moved to Wed 4 Nov',
          ),
        ),
      );
      expect(find.text('Next: Mon 2 Nov'), findsOneWidget);
      expect(find.text('Moved to Wed 4 Nov'), findsOneWidget);
    });

    testWidgets('state is readable without colour: glyph and word differ',
        (tester) async {
      setView(tester, const Size(300, 300));
      final glyphs = <IconData>{};
      for (final state in TfRecurrenceState.values) {
        await tester.pumpWidget(
          tfHarness(
            TfRecurrenceSummary(
              summary: 'Every weekday',
              state: state,
              stateLabel: state.name,
            ),
          ),
        );
        glyphs.add(tester.widget<Icon>(find.byType(Icon)).icon!);
      }
      expect(glyphs, hasLength(3));
    });

    testWidgets('semantics reads summary, state and next', (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(300, 300));
      await tester.pumpWidget(
        tfHarness(
          const TfRecurrenceSummary(
            summary: 'Every weekday',
            state: TfRecurrenceState.paused,
            stateLabel: 'Paused',
            nextText: 'Next: Mon 2 Nov',
          ),
        ),
      );
      expect(
        find.bySemanticsLabel('Every weekday, Paused, Next: Mon 2 Nov'),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
