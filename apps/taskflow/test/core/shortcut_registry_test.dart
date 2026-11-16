/// The shortcut registry (P7-T42): the one place that says which keys do what.
///
/// Three kinds of check keep the reference (S-94) from drifting:
///  * the registry is well formed (unique ids, chords, real handler files);
///  * every handler file named by an entry really asks the registry for that
///    entry, so a listed shortcut is one the app reads;
///  * every source file that reads keys is named by some entry, so a shortcut
///    added without registering it fails here.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/shortcuts/shortcut_registry.dart';

import '../support/source_scan.dart';

/// Source files that read keys but are not command shortcuts, with the reason.
const _notCommands = <String, String>{
  'core/shortcuts/shortcut_registry.dart': 'the registry itself',
  'features/settings/shortcuts/shortcuts_reference.dart':
      'names keys for the reference; reads none',
  'shell/desktop_shell.dart':
      'Tab on an empty page moves focus to the sidebar: focus traversal, '
          'not a command',
  'features/calendar/heatmap/heatmap_grid.dart':
      'arrow, Home and End move the selected day inside the focused grid: '
          'cursor movement in a widget, not an app command',
  'features/dashboard/panels/calendar_panel.dart':
      'arrow, Home and End choose a day inside the focused mini calendar, '
          'Enter and Space open it: cursor movement and activation in a '
          'widget, not an app command',
  'features/tour/tour_layer.dart':
      'Escape dismisses the tour overlay, like any dialog: not an app command',
};

final _readsKeys = RegExp(
  r'LogicalKeyboardKey\.|SingleActivator\(|CharacterActivator\(',
);

void main() {
  group('KeyChord', () {
    test('a command chord is Ctrl or Cmd, exactly, and no other modifier', () {
      const chord = KeyChord(LogicalKeyboardKey.keyK, command: true);
      bool hit({bool command = false, bool shift = false, bool alt = false}) =>
          chord.matches(
            LogicalKeyboardKey.keyK,
            command: command,
            shift: shift,
            alt: alt,
          );
      expect(hit(command: true), isTrue);
      expect(hit(), isFalse);
      expect(hit(command: true, shift: true), isFalse);
      expect(hit(command: true, alt: true), isFalse);
      expect(
        chord.matches(
          LogicalKeyboardKey.keyJ,
          command: true,
          shift: false,
          alt: false,
        ),
        isFalse,
      );
    });

    test('anyShift ignores Shift and nothing else', () {
      const chord = KeyChord(LogicalKeyboardKey.arrowDown);
      expect(
        chord.matches(
          LogicalKeyboardKey.arrowDown,
          command: false,
          shift: true,
          alt: false,
          anyShift: true,
        ),
        isTrue,
      );
      expect(
        chord.matches(
          LogicalKeyboardKey.arrowDown,
          command: false,
          shift: true,
          alt: false,
        ),
        isFalse,
      );
      expect(
        chord.matches(
          LogicalKeyboardKey.arrowDown,
          command: true,
          shift: true,
          alt: false,
          anyShift: true,
        ),
        isFalse,
      );
    });
  });

  group('ShortcutSpec', () {
    test('a command chord becomes a Ctrl and a Cmd activator', () {
      final activators = AppShortcutRegistry.formSave.activators;
      expect(activators, hasLength(2));
      expect(activators.map((a) => a.control), containsAll([true, false]));
      expect(activators.map((a) => a.meta), containsAll([true, false]));
      expect(activators.every((a) => a.trigger == LogicalKeyboardKey.enter),
          isTrue);
    });

    test('a plain chord is one activator with its own modifiers', () {
      final a = AppShortcutRegistry.listReorder.activators;
      expect(a, hasLength(2));
      expect(a.every((x) => x.alt && !x.control && !x.meta), isTrue);
    });

    testWidgets('matches reads the modifiers the keyboard holds',
        (tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      const event = KeyDownEvent(
        physicalKey: PhysicalKeyboardKey.keyK,
        logicalKey: LogicalKeyboardKey.keyK,
        timeStamp: Duration.zero,
      );
      expect(AppShortcutRegistry.palette.matches(event), isTrue);
      expect(AppShortcutRegistry.capture.matches(event), isFalse);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(AppShortcutRegistry.palette.matches(event), isFalse);
    });

    test('usesKey ignores modifiers', () {
      expect(
        AppShortcutRegistry.palette.usesKey(LogicalKeyboardKey.keyK),
        isTrue,
      );
      expect(
        AppShortcutRegistry.palette.usesKey(LogicalKeyboardKey.keyL),
        isFalse,
      );
    });
  });

  group('the registry', () {
    test('ids are unique and every entry has chords and handlers', () {
      final ids = [for (final s in AppShortcutRegistry.all) s.id];
      expect(ids.toSet(), hasLength(ids.length));
      for (final s in AppShortcutRegistry.all) {
        expect(s.chords, isNotEmpty, reason: s.id);
        expect(s.handlers, isNotEmpty, reason: s.id);
      }
    });

    test('every static entry is in all, and the other way round', () {
      // The registry's own constants, by reading its source: a spec declared
      // but left out of `all` would be a shortcut the reference never shows.
      final source = File('lib/src/core/shortcuts/shortcut_registry.dart')
          .readAsStringSync();
      final declared = RegExp(r'static const (\w+) = ShortcutSpec\(')
          .allMatches(source)
          .map((m) => m[1]!)
          .toSet();
      final listed = {for (final s in AppShortcutRegistry.all) s.id};
      expect(listed, declared);
    });

    test('the id of an entry is the name of its constant', () {
      // Handlers are checked by `AppShortcutRegistry.<id>`.
      final source = File('lib/src/core/shortcuts/shortcut_registry.dart')
          .readAsStringSync();
      for (final m in RegExp(
        r"static const (\w+) = ShortcutSpec\(\s*id: '(\w+)'",
      ).allMatches(source)) {
        expect(m[2], m[1], reason: 'id differs from its constant');
      }
    });

    test('every handler file exists and asks the registry for its entry', () {
      final problems = <String>[];
      for (final s in AppShortcutRegistry.all) {
        for (final handler in s.handlers) {
          final file = File('lib/src/$handler');
          if (!file.existsSync()) {
            problems.add('${s.id}: $handler does not exist');
            continue;
          }
          if (!stripComments(file.readAsStringSync())
              .contains('AppShortcutRegistry.${s.id}')) {
            problems.add('${s.id}: $handler never reads it');
          }
        }
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });

    test(
        'every source file that reads keys is named by a registered '
        'shortcut', () {
      final named = {
        for (final s in AppShortcutRegistry.all) ...s.handlers,
      };
      final unregistered = <String>[];
      for (final (path, source) in appSourceFiles()) {
        final relative = path.replaceFirst('lib/src/', '');
        if (!_readsKeys.hasMatch(stripComments(source))) continue;
        if (_notCommands.containsKey(relative)) continue;
        if (!named.contains(relative)) unregistered.add(relative);
      }
      expect(
        unregistered,
        isEmpty,
        reason: 'These files read keys but no shortcut in '
            'AppShortcutRegistry names them, so the keyboard reference would '
            'not list what they do: ${unregistered.join(', ')}',
      );
    });

    test('the exceptions are real files that read keys', () {
      for (final path in _notCommands.keys) {
        final file = File('lib/src/$path');
        expect(file.existsSync(), isTrue, reason: path);
      }
    });
  });
}
