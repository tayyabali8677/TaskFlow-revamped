import 'package:flutter/semantics.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind, kSecondaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';

List<TfMenuEntry> _entries(List<String> log) => [
      TfMenuItem(
        label: 'Edit',
        icon: Icons.edit,
        shortcut: 'Ctrl+E',
        onSelected: () => log.add('edit'),
      ),
      TfMenuItem(
        label: 'Duplicate',
        icon: Icons.copy,
        onSelected: () => log.add('duplicate'),
      ),
      TfMenuItem(
        label: 'Move to',
        icon: Icons.folder,
        submenu: [
          TfMenuItem(label: 'Personal', onSelected: () => log.add('personal')),
          TfMenuItem(label: 'Work', onSelected: () => log.add('work')),
        ],
      ),
      const TfMenuItem(
        label: 'Pin',
        icon: Icons.push_pin,
        disabledReason: 'Only open tasks can be pinned',
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: 'Delete',
        icon: Icons.delete,
        destructive: true,
        onSelected: () => log.add('delete'),
      ),
    ];

Future<void> _pumpMenu(
  WidgetTester tester,
  List<String> log, {
  Brightness brightness = Brightness.light,
  TargetPlatform platform = TargetPlatform.windows,
  TfDensity density = TfDensity.comfortable,
  double textScale = 1,
  List<TfMenuEntry>? entries,
}) =>
    tester.pumpWidget(
      tfHarness(
        brightness: brightness,
        platform: platform,
        density: density,
        textScale: textScale,
        TriggerHost(
          onOpen: (context) => showTfMenu(
            context,
            semanticLabel: 'Task actions',
            entries: entries ?? _entries(log),
          ),
        ),
      ),
    );

void main() {
  group('popover menu', () {
    testWidgets('opens below its trigger and choosing runs onSelected', (
      tester,
    ) async {
      final log = <String>[];
      await _pumpMenu(tester, log);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Ctrl+E'), findsOneWidget);
      final trigger = tester.getRect(find.widgetWithText(TfButton, 'Open'));
      expect(
          tester.getTopLeft(find.text('Edit')).dy, greaterThan(trigger.bottom));
      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();
      expect(log, ['duplicate']);
      expect(find.text('Edit'), findsNothing);
    });

    testWidgets('Escape, Tab and a click outside close it without choosing', (
      tester,
    ) async {
      final log = <String>[];
      await _pumpMenu(tester, log);
      for (final close in <Future<void> Function()>[
        () async => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        () async => tester.sendKeyEvent(LogicalKeyboardKey.tab),
        () async => tester.tapAt(const Offset(5, 5)),
        () async => androidBack(tester),
      ]) {
        await openFromKeyboard(tester);
        expect(find.text('Edit'), findsOneWidget);
        await close();
        await tester.pumpAndSettle();
        expect(find.text('Edit'), findsNothing);
        expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
      }
      expect(log, isEmpty);
    });

    testWidgets('keyboard: opens on the first item; arrows wrap; Enter chooses',
        (
      tester,
    ) async {
      final log = <String>[];
      await _pumpMenu(tester, log);
      await openFromKeyboard(tester);
      // The first row has focus (opened from the keyboard).
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      // Rows: Edit, Duplicate, Move to, Pin, Delete. Five downs from Edit
      // wraps back to Edit.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(log, ['edit']);
    });

    testWidgets('Home, End and Space', (tester) async {
      final log = <String>[];
      await _pumpMenu(tester, log);
      await openFromKeyboard(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(log, ['delete']);
      await openFromKeyboard(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(log, ['delete', 'edit']);
    });

    testWidgets(
        'a disabled item stays focusable, explains itself, does nothing', (
      tester,
    ) async {
      final log = <String>[];
      final semantics = tester.ensureSemantics();
      await _pumpMenu(tester, log);
      await openFromKeyboard(tester);
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      }
      await tester.pump();
      // Pin has focus.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Pin'), findsOneWidget, reason: 'menu stays open');
      expect(log, isEmpty);
      expect(
        find.bySemanticsLabel(RegExp('Pin')),
        findsWidgets,
      );
      final pin = tester.getSemantics(find.text('Pin'));
      expect(pin.hint, 'Only open tasks can be pinned');
      // ignore: deprecated_member_use
      expect(pin.hasFlag(SemanticsFlag.hasEnabledState), isTrue);
      // ignore: deprecated_member_use
      expect(pin.hasFlag(SemanticsFlag.isEnabled), isFalse);
      semantics.dispose();
    });

    testWidgets('a disabled item shows its reason on hover', (tester) async {
      await _pumpMenu(tester, []);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await hover(tester, find.text('Pin'));
      await tester.pump();
      expect(find.text('Only open tasks can be pinned'), findsOneWidget);
    });

    testWidgets('checkmarks, destructive tone and shortcuts', (tester) async {
      final entries = [
        TfMenuItem(label: 'Sort by due date', checked: true, onSelected: () {}),
        TfMenuItem(
            label: 'Sort by priority', checked: false, onSelected: () {}),
        TfMenuItem(
          label: 'Delete',
          destructive: true,
          shortcut: 'Del',
          onSelected: () {},
        ),
      ];
      await _pumpMenu(tester, [], entries: entries);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNothing);
      final delete = tester.widget<Text>(find.text('Delete'));
      final colors = TfColorSet.of(tester.element(find.text('Delete')));
      expect(delete.style?.color, colors.dangerText);
      expect(find.text('Del'), findsOneWidget);
    });

    testWidgets('submenu: Right opens, Left goes back, choosing runs it', (
      tester,
    ) async {
      final log = <String>[];
      await _pumpMenu(tester, log);
      await openFromKeyboard(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('Personal'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Personal'), findsNothing);
      // Back on the parent row: Right again, then Down, Enter picks Work.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(log, ['work']);
    });

    testWidgets('submenu by pointer, with a back row', (tester) async {
      final log = <String>[];
      await _pumpMenu(tester, log);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to'));
      await tester.pumpAndSettle();
      expect(find.text('Personal'), findsOneWidget);
      await tester.tap(find.text('Move to')); // the back row
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
    });

    testWidgets('stays on screen: near the bottom it flips above', (
      tester,
    ) async {
      setView(tester, const Size(500, 400));
      await tester.pumpWidget(
        tfHarness(
          center: false,
          Align(
            alignment: Alignment.bottomRight,
            child: TriggerHost(
              onOpen: (c) => showTfMenu(
                c,
                semanticLabel: 'Actions',
                entries: _entries([]),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.text('Duplicate'));
      expect(rect.right, lessThanOrEqualTo(500));
      expect(rect.bottom, lessThanOrEqualTo(400));
      expect(rect.top, greaterThanOrEqualTo(0));
    });

    testWidgets('semantics: a labelled container with button rows', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpMenu(tester, []);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Task actions'), findsWidgets);
      final node = tester.getSemantics(find.text('Edit'));
      // ignore: deprecated_member_use
      expect(node.hasFlag(SemanticsFlag.isButton), isTrue);
      semantics.dispose();
    });
  });

  group('context menu', () {
    testWidgets('right-click opens a popover at the pointer on desktop', (
      tester,
    ) async {
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(
          center: false,
          TfContextMenuRegion(
            entries: _entries(log),
            semanticLabel: 'Task actions',
            sheetDismissLabel: 'Close',
            child: const SizedBox.expand(child: Text('row')),
          ),
        ),
      );
      final g = await tester.startGesture(
        const Offset(200, 120),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await g.up();
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      final rect = tester.getRect(find.text('Edit'));
      expect(rect.left, closeTo(216, 40));
      expect(rect.top, closeTo(120, 40));
      expect(find.byType(TfSheetSurface), findsNothing);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(log, ['edit']);
    });

    testWidgets('long-press opens a sheet with 48px rows on Android', (
      tester,
    ) async {
      final log = <String>[];
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          center: false,
          platform: TargetPlatform.android,
          TfContextMenuRegion(
            entries: _entries(log),
            semanticLabel: 'Task actions',
            sheetDismissLabel: 'Close',
            sheetTitle: 'Prepare launch',
            child: const SizedBox.expand(child: Text('row')),
          ),
        ),
      );
      await tester.longPress(find.text('row'));
      await tester.pumpAndSettle();
      expect(find.byType(TfSheetSurface), findsOneWidget);
      expect(find.text('Prepare launch'), findsOneWidget);
      final rowHeight = tester
          .getSize(
            find
                .ancestor(
                  of: find.text('Duplicate'),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          )
          .height;
      expect(rowHeight, greaterThanOrEqualTo(48));
      // Shortcuts are a desktop idea.
      expect(find.text('Ctrl+E'), findsNothing);
      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();
      expect(log, ['duplicate']);
      expect(find.byType(TfSheetSurface), findsNothing);
    });

    testWidgets('the Menu key opens it at the child', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(
          center: false,
          TfContextMenuRegion(
            entries: _entries(log),
            semanticLabel: 'Task actions',
            sheetDismissLabel: 'Close',
            child: Center(
              child: TfButton.secondary(label: 'Row', onPressed: () {}),
            ),
          ),
        ),
      );
      buttonFocus(tester).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
    });

    testWidgets('a chosen item that opens a dialog still returns focus', (
      tester,
    ) async {
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (context) => showTfMenu(
              context,
              semanticLabel: 'Actions',
              entries: [
                TfMenuItem(
                  label: 'Delete',
                  destructive: true,
                  onSelected: () => showTfDestructiveDialog(
                    context,
                    title: 'Delete this?',
                    message: 'm',
                    confirmLabel: 'Delete it',
                    cancelLabel: 'Cancel',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await openFromKeyboard(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Delete this?'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
    });
  });

  group('menu sheet', () {
    testWidgets('showTfMenuSheet lists the same entries', (tester) async {
      final log = <String>[];
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(
            onOpen: (c) => showTfMenuSheet(
              c,
              entries: _entries(log),
              semanticLabel: 'Sort',
              dismissLabel: 'Close',
              title: 'Sort by',
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Sort by'), findsOneWidget);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(log, ['edit']);
    });
  });

  group('states', () {
    for (final entry in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        testWidgets('renders in ${entry.key}, ${density.name}', (tester) async {
          await _pumpMenu(tester, [],
              brightness: entry.value, density: density);
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Edit'), findsOneWidget);
        });
      }
    }

    testWidgets('desktop rows are 40 comfortable and 32 compact', (
      tester,
    ) async {
      for (final (density, height) in [
        (TfDensity.comfortable, 40.0),
        (TfDensity.compact, 32.0),
      ]) {
        await _pumpMenu(tester, [], density: density);
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final row = find
            .ancestor(
              of: find.text('Duplicate'),
              matching: find.byType(AnimatedContainer),
            )
            .first;
        expect(tester.getSize(row).height, greaterThanOrEqualTo(height));
        expect(tester.getSize(row).height, lessThan(height + 8));
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    });

    for (final view in tfViews.entries) {
      testWidgets('text scale 2.0 does not overflow at ${view.key}', (
        tester,
      ) async {
        setView(tester, view.value);
        await _pumpMenu(tester, [], textScale: 2);
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final rect = tester.getRect(find.text('Duplicate'));
        expect(rect.right, lessThanOrEqualTo(view.value.width));
      });
    }

    testWidgets('Android popover rows are at least 48', (tester) async {
      await _pumpMenu(tester, [], platform: TargetPlatform.android);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final row = find
          .ancestor(
            of: find.text('Duplicate'),
            matching: find.byType(AnimatedContainer),
          )
          .first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
    });
  });
}
