/// S-94 Keyboard shortcuts (P7-T42): the reference is generated from the
/// registry, so every registered shortcut is listed, grouped by context, with
/// a search; it opens from its own shortcut and from Help; and it holds up at
/// phone width and 2x text on both platform kinds.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/shortcuts/shortcut_registry.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/settings/shortcuts/shortcuts_reference.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:tf_data/tf_data.dart';
import 'package:taskflow/src/di/data_providers.dart';

import '../../../support/pump_app.dart';

Future<AppHarness> _pumpBody(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1000, 6000),
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) =>
    pumpApp(
      tester,
      home: const SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: ShortcutsReferenceBody(),
        ),
      ),
      platform: platform,
      size: size,
      textScale: textScale,
      brightness: brightness,
    );

/// Runs [body] with the theme platform set (the real app reads it) and puts it
/// back before the test ends, as the framework requires.
Future<void> _as(TargetPlatform platform, Future<void> Function() body) async {
  debugDefaultTargetPlatformOverride = platform;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(ShortcutsReferenceBody)));

void main() {
  group('generated from the registry', () {
    testWidgets('every registered shortcut is listed, with its description',
        (tester) async {
      await _pumpBody(tester);
      final l10n = _l10n(tester);
      final missing = <String>[];
      for (final spec in AppShortcutRegistry.all) {
        final description = shortcutDescription(l10n, spec.id);
        if (description == null) {
          missing.add('${spec.id}: no description');
        } else if (find.text(description).evaluate().isEmpty) {
          missing.add('${spec.id}: "$description" is not on the screen');
        }
      }
      expect(missing, isEmpty, reason: missing.join('\n'));
    });

    testWidgets('every entry shows its keys', (tester) async {
      await _pumpBody(tester);
      final l10n = _l10n(tester);
      final entries = shortcutEntries(l10n, mac: false);
      expect(
        entries.values.expand((e) => e).length,
        AppShortcutRegistry.all.length,
        reason: 'an entry with no description would be dropped',
      );
      for (final e in entries.values.expand((e) => e)) {
        expect(e.keys, isNotEmpty, reason: e.spec.id);
        for (final k in e.keys) {
          expect(find.text(k), findsWidgets, reason: '${e.spec.id}: $k');
        }
      }
    });

    testWidgets('a shortcut added to a registry appears with no screen change',
        (tester) async {
      await _pumpBody(tester);
      final l10n = _l10n(tester);
      const extra = ShortcutSpec(
        id: 'palette',
        context: ShortcutContext.timer,
        chords: [KeyChord(LogicalKeyboardKey.keyT, command: true, alt: true)],
        handlers: ['x'],
      );
      final entries = shortcutEntries(l10n, mac: false, specs: [extra]);
      expect(entries.keys, [ShortcutContext.timer]);
      expect(entries[ShortcutContext.timer]!.single.keysText, 'Ctrl+Alt+T');
    });

    testWidgets('groups follow the contexts and an empty context is not shown',
        (tester) async {
      await _pumpBody(tester);
      expect(find.text('Everywhere'), findsOneWidget);
      expect(find.text('Lists and details'), findsOneWidget);
      expect(find.text('Forms and editors'), findsOneWidget);
      // The timer has no shortcuts yet.
      expect(find.text('Timer'), findsNothing);
    });

    testWidgets('every description has text in the ARB', (tester) async {
      await _pumpBody(tester);
      final l10n = _l10n(tester);
      for (final spec in AppShortcutRegistry.all) {
        expect(shortcutDescription(l10n, spec.id), isNotEmpty, reason: spec.id);
      }
      expect(shortcutDescription(l10n, 'no-such-shortcut'), isNull);
    });
  });

  group('key names', () {
    testWidgets('Ctrl on Windows and Linux, Cmd on a Mac', (tester) async {
      await _pumpBody(tester);
      final l10n = _l10n(tester);
      const chord = KeyChord(LogicalKeyboardKey.keyK, command: true);
      expect(chordText(l10n, chord, mac: false), 'Ctrl+K');
      expect(chordText(l10n, chord, mac: true), 'Cmd+K');
    });

    testWidgets('modifiers come in a fixed order and special keys have names',
        (tester) async {
      await _pumpBody(tester);
      final l10n = _l10n(tester);
      String t(LogicalKeyboardKey k,
              {bool command = false, bool shift = false, bool alt = false}) =>
          chordText(l10n, KeyChord(k, command: command, shift: shift, alt: alt),
              mac: false);
      expect(t(LogicalKeyboardKey.enter, command: true), 'Ctrl+Enter');
      expect(t(LogicalKeyboardKey.arrowUp, alt: true), 'Alt+↑');
      expect(t(LogicalKeyboardKey.arrowDown, shift: true), 'Shift+↓');
      expect(t(LogicalKeyboardKey.escape), 'Esc');
      expect(t(LogicalKeyboardKey.delete), 'Delete');
      expect(t(LogicalKeyboardKey.slash, command: true), 'Ctrl+/');
      expect(t(LogicalKeyboardKey.keyJ), 'J');
      expect(t(LogicalKeyboardKey.space), 'Space');
    });
  });

  group('search', () {
    testWidgets('finds by what it does', (tester) async {
      await _pumpBody(tester);
      await tester.enterText(find.byType(EditableText), 'undo');
      await tester.pump();
      expect(find.text('Undo the last action'), findsOneWidget);
      expect(find.text('Quick capture a task'), findsNothing);
    });

    testWidgets('finds by key', (tester) async {
      await _pumpBody(tester);
      await tester.enterText(find.byType(EditableText), 'delete');
      await tester.pump();
      expect(find.text('Delete the row or the selection'), findsOneWidget);
      expect(find.text('Clear the amount'), findsOneWidget);
      expect(find.text('Undo the last action'), findsNothing);
    });

    testWidgets('hides a group with nothing left in it', (tester) async {
      await _pumpBody(tester);
      await tester.enterText(find.byType(EditableText), 'undo');
      await tester.pump();
      expect(find.text('Everywhere'), findsOneWidget);
      expect(find.text('Lists and details'), findsNothing);
    });

    testWidgets('no match says so and clearing brings everything back',
        (tester) async {
      await _pumpBody(tester);
      await tester.enterText(find.byType(EditableText), 'zebra');
      await tester.pump();
      expect(find.text('No shortcut matches "zebra"'), findsOneWidget);
      await tester.tap(find.text('Clear search').first);
      await tester.pump();
      expect(find.text('No shortcut matches "zebra"'), findsNothing);
      expect(find.text('Undo the last action'), findsOneWidget);
    });
  });

  group('opening it', () {
    testWidgets('Ctrl+/ opens the reference and Escape closes it',
        (tester) async {
      await _as(TargetPlatform.windows, () async {
        final app = await pumpApp(tester, useApp: true, overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ]);
        expect(find.byType(ShortcutsReferenceBody), findsNothing);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.slash);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await app.settle();
        expect(find.byType(ShortcutsReferenceBody), findsOneWidget);
        expect(find.text('Keyboard shortcuts'), findsWidgets);
        expect(find.text('Show this list'), findsOneWidget);

        // The search box has focus: typing filters at once.
        await tester.enterText(find.byType(EditableText).last, 'capture');
        await tester.pump();
        expect(find.text('Quick capture a task'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(ShortcutsReferenceBody), findsNothing);
        await app.dispose();
      });
    });

    testWidgets(
        'pressing Ctrl+/ again while it is open does not stack a '
        'second one', (tester) async {
      await _as(TargetPlatform.windows, () async {
        final app = await pumpApp(tester, useApp: true, overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ]);
        Future<void> press() async {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
          await tester.sendKeyEvent(LogicalKeyboardKey.slash);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          await app.settle();
        }

        await press();
        await press();
        expect(find.byType(ShortcutsReferenceBody), findsOneWidget);
        await app.dispose();
      });
    });

    testWidgets('on a phone it is a sheet, and asking twice opens one',
        (tester) async {
      final app = await pumpApp(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(400, 800),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              showShortcutsReference(context);
              showShortcutsReference(context);
            },
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ShortcutsReferenceBody), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Shortcuts need a keyboard connected to this device.'),
          findsOneWidget);
      await app.dispose();
    });

    testWidgets('the Close button closes it', (tester) async {
      await _as(TargetPlatform.windows, () async {
        final app = await pumpApp(tester, useApp: true, overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
        ]);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.slash);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await app.settle();
        await tester.tap(find.text('Close'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(ShortcutsReferenceBody), findsNothing);
        await app.dispose();
      });
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final dark in [false, true]) {
        testWidgets(
            '360 wide, 2x text, ${platform.name}, ${dark ? 'dark' : 'light'}',
            (tester) async {
          await _pumpBody(
            tester,
            platform: platform,
            size: const Size(360, 700),
            textScale: 2,
            brightness: dark ? Brightness.dark : Brightness.light,
          );
          for (var i = 0; i < 40; i++) {
            await tester.drag(
              find.byType(SingleChildScrollView).first,
              const Offset(0, -400),
            );
            await tester.pump();
          }
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('a phone says it needs a keyboard; a computer does not',
        (tester) async {
      await _pumpBody(tester, platform: TfPlatformKind.android);
      expect(
        find.text('Shortcuts need a keyboard connected to this device.'),
        findsOneWidget,
      );
    });

    testWidgets('a computer does not say it', (tester) async {
      await _pumpBody(tester);
      expect(
        find.text('Shortcuts need a keyboard connected to this device.'),
        findsNothing,
      );
    });
  });
}
