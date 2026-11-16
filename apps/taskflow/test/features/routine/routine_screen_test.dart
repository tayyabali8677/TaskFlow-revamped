/// The routine screen (S-39) and the Today widget on real data: checks and
/// counters, edits of today's value, past days, history columns by width, the
/// form, archive and delete with guarded Undo, a failed write that reverts,
/// empty, loading and error states, keyboard operation, and the layout at
/// 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/habits/habit_widgets.dart';
import 'package:taskflow/src/features/routine/routine_mini_widget.dart';
import 'package:taskflow/src/features/routine/routine_model.dart';
import 'package:taskflow/src/features/routine/routine_providers.dart';
import 'package:taskflow/src/features/routine/routine_screen.dart';
import 'package:taskflow/src/features/routine/routine_widgets.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

LocalDate _day(int fromToday) => testToday.addDays(fromToday);

RoutineRepository _repo(AppHarness h) =>
    h.container.read(routineRepositoryProvider);

Future<AppHarness> _open(
  WidgetTester tester, {
  Widget home = const RoutineScreen(),
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(RoutineRepository repo)? seed,
  List<Override> overrides = const [],
}) async {
  final h = await pumpApp(
    tester,
    home: home,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: overrides,
    seed: seed == null
        ? null
        : (s) => seed(s.container.read(routineRepositoryProvider)),
  );
  for (var i = 0; i < 6; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

/// A check item "Vitamins" and a counter "Water" with a target of 8.
Future<void> _seedTwo(RoutineRepository repo) async {
  await repo.createItem(name: 'Vitamins');
  await repo.createItem(name: 'Water', kind: 'counter', target: 8);
}

Future<RoutineItemRow> _item(AppHarness h, String name) async =>
    (await h.write(() => _repo(h).listItems(includeArchived: true)))
        .firstWhere((i) => i.name == name);

Future<int> _value(AppHarness h, String name, [int back = 0]) async {
  final item = await _item(h, name);
  return h.write(() => _repo(h).valueOn(item.id, _day(-back)));
}

Finder _check(String name) => find.bySemanticsLabel('Done: $name');

Finder _button(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
    );

Finder _menuButton(String name) => _button('Actions for $name');

Future<void> _menu(WidgetTester tester, String name, String item) async {
  await tester.ensureVisible(_menuButton(name).first);
  await tester.pumpAndSettle();
  await tester.tap(_menuButton(name).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(
    find.descendant(of: field, matching: find.byType(EditableText)).first,
    text,
  );
  await tester.pump();
}

void main() {
  group('the screen', () {
    testWidgets('shows items, today\'s completion and streaks', (tester) async {
      await _open(tester, seed: (repo) async {
        final v = await repo.createItem(name: 'Vitamins');
        await repo.createItem(name: 'Water', kind: 'counter', target: 8);
        for (final back in [0, 1, 2]) {
          await repo.setValue(v.id, _day(-back), 1);
        }
      });
      expect(find.text('Vitamins'), findsOneWidget);
      expect(find.text('Water'), findsOneWidget);
      expect(find.text('1 of 2 done'), findsOneWidget);
      // P13-T02: a streak is a day number, from Day 1.
      expect(find.text('Day 3'), findsOneWidget);
      expect(find.text('8 a day'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('history columns follow the width: 7, 14 and 30',
        (tester) async {
      Future<int> columns(Size size) async {
        await _open(tester, size: size, seed: _seedTwo);
        final n = tester
            .widget<RoutineStrip>(find.byType(RoutineStrip).first)
            .cells
            .length;
        await _unmount(tester);
        return n;
      }

      expect(await columns(const Size(800, 900)), 7);
      expect(await columns(const Size(1280, 900)), 14);
      expect(await columns(const Size(1600, 900)), 30);
    });

    testWidgets('a phone shows today only until history is asked for',
        (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
        seed: _seedTwo,
      );
      expect(find.byType(RoutineStrip), findsNothing);
      await tester.tap(find.text('Show history'));
      await tester.pumpAndSettle();
      expect(find.byType(RoutineStrip), findsNWidgets(2));
      await _unmount(tester);
    });
  });

  group('checking and counting', () {
    testWidgets('a check item is written as 1 and back to 0', (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      await tester.tap(_check('Vitamins'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _value(h, 'Vitamins'), 1);
      expect(find.text('1 of 2 done'), findsOneWidget);
      await tester.tap(_check('Vitamins'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _value(h, 'Vitamins'), 0);
      await _unmount(tester);
    });

    testWidgets('a counter steps up and down and never below 0',
        (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      expect(_button('Fewer: Water'), findsOneWidget);
      await tester.tap(_button('More: Water'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.tap(_button('More: Water'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _value(h, 'Water'), 2);
      expect(find.text('2 of 8'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(_button('Fewer: Water'), warnIfMissed: false);
        await tester.pumpAndSettle();
        await h.settle();
      }
      expect(await _value(h, 'Water'), 0);
      expect(
        tester.widget<TfIconButton>(_button('Fewer: Water')).onPressed,
        isNull,
      );
      await _unmount(tester);
    });

    testWidgets('quick taps on a counter land in order', (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      for (var i = 0; i < 4; i++) {
        await tester.tap(_button('More: Water'));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await h.settle();
      await h.settle();
      expect(await _value(h, 'Water'), 4);
      expect(find.text('4 of 8'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a counter past its target is marked over target',
        (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      final water = await _item(h, 'Water');
      await h.write(() => _repo(h).setValue(water.id, _day(0), 10));
      expect(find.text('2 over'), findsOneWidget);
      expect(find.text('1 of 2 done'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the value can be typed from the menu', (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      await _menu(tester, 'Water', 'Set value');
      expect(find.text('Set Water'), findsOneWidget);
      await _type(tester, find.byType(TfTextField), '6');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _value(h, 'Water'), 6);
      await _unmount(tester);
    });

    testWidgets('tapping the value opens the same dialog', (tester) async {
      await _open(tester, seed: _seedTwo);
      await tester.tap(find.textContaining('0 of 8'));
      await tester.pumpAndSettle();
      expect(find.text('Set Water'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await _unmount(tester);
    });

    testWidgets('a failed write puts the value back and says so',
        (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      await tester.runAsync(
        () => h.db.customStatement(
          'CREATE TRIGGER boom BEFORE INSERT ON routine_logs '
          "BEGIN SELECT RAISE(ABORT, 'boom'); END",
        ),
      );
      await tester.tap(_check('Vitamins'));
      await tester.pump();
      await tester.pumpAndSettle();
      await h.settle();
      expectToast('That change could not be saved. It was put back.');
      expect(await _value(h, 'Vitamins'), 0);
      expect(find.text('0 of 2 done'), findsOneWidget);
      expect(h.container.read(pendingRoutineProvider), isEmpty);
      await _unmount(tester);
    });

    testWidgets('Tab reaches a check and Space toggles it', (tester) async {
      final h = await _open(tester, seed: (repo) async {
        await repo.createItem(name: 'Vitamins');
      });
      for (var i = 0; i < 12; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx?.findAncestorWidgetOfExactType<RoundCheck>() != null) break;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _value(h, 'Vitamins'), 1);
      await _unmount(tester);
    });
  });

  group('past days', () {
    testWidgets('tapping a history day edits that day', (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      await tester.tap(find.bySemanticsLabel('Oct 31: 0 of 1').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Oct 31, 2026'), findsOneWidget);
      await tester.tap(_check('Vitamins'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _value(h, 'Vitamins', 1), 1);
      expect(await _value(h, 'Vitamins', 0), 0);
      await _unmount(tester);
    });

    testWidgets('the arrows move a day at a time and stop at today',
        (tester) async {
      await _open(tester, seed: _seedTwo);
      expect(
        tester.widget<TfIconButton>(_button('Next day')).onPressed,
        isNull,
      );
      await tester.tap(_button('Previous day'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Oct 31, 2026'), findsOneWidget);
      await tester.tap(find.text('Back to today'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nov 1, 2026'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('the form', () {
    testWidgets('adds a counter with a target', (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      await tester.tap(find.text('Add item').first);
      await tester.pumpAndSettle();
      expect(find.text('New routine item'), findsOneWidget);
      await _type(tester, find.byType(TfTextField).first, 'Steps');
      await tester.tap(find.text('Counter'));
      await tester.pumpAndSettle();
      await _type(
        tester,
        find.byWidgetPredicate(
          (w) => w is TfTextField && w.semanticLabel == 'Target per day',
        ),
        '10',
      );
      await tester.tap(find.text('Add item').last);
      await tester.pumpAndSettle();
      await h.settle();
      final steps = await _item(h, 'Steps');
      expect(steps.kind, 'counter');
      expect(steps.target, 10);
      await _unmount(tester);
    });

    testWidgets('a blank name is refused', (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      await tester.tap(find.text('Add item').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add item').last);
      await tester.pumpAndSettle();
      expect(find.text('Give the item a name.'), findsOneWidget);
      expect(await h.write(() => _repo(h).listItems()), hasLength(2));
      await _unmount(tester);
    });

    testWidgets('editing renames an item', (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      await _menu(tester, 'Vitamins', 'Edit');
      await _type(tester, find.byType(TfTextField).first, 'Multivitamin');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await _item(h, 'Multivitamin')).kind, 'check');
      await _unmount(tester);
    });
  });

  group('archive and delete', () {
    testWidgets('archive hides the item, Undo restores it', (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      final water = await _item(h, 'Water');
      await _menu(tester, 'Water', 'Archive');
      await h.settle();
      expect(find.text('Water'), findsNothing);
      expectToast('Archived Water', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await _item(h, 'Water')).archived, isFalse);
      expect(find.text('Water'), findsOneWidget);
      expect(water.id, isNotEmpty);
      await _unmount(tester);
    });

    testWidgets('Undo of an archive declines when the item changed since',
        (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      final water = await _item(h, 'Water');
      await _menu(tester, 'Water', 'Archive');
      await h.settle();
      await h.write(
        () => _repo(h).updateItem(water.id, name: const Value('Hydration')),
      );
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expectToast('That item was changed since, so the undo was skipped.');
      expect((await _item(h, 'Hydration')).archived, isTrue);
      await _unmount(tester);
    });

    testWidgets('an archived item can be restored from the list',
        (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      await _menu(tester, 'Water', 'Archive');
      await h.settle();
      await letToastsExpire(tester);
      await tester.tap(find.text('Show 1 archived item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore to the list'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await _item(h, 'Water')).archived, isFalse);
      await _unmount(tester);
    });

    testWidgets('delete confirms with counts, deletes softly, Undo restores',
        (tester) async {
      final h = await _open(tester, seed: (repo) async {
        final i = await repo.createItem(name: 'Vitamins');
        await repo.setValue(i.id, _day(0), 1);
        await repo.setValue(i.id, _day(-1), 1);
      });
      final item = await _item(h, 'Vitamins');
      await _menu(tester, 'Vitamins', 'Delete');
      expect(find.text('Delete Vitamins?'), findsOneWidget);
      expect(find.text('Logged days'), findsOneWidget);
      await tester.tap(find.text('Delete item'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await h.write(() => _repo(h).findItem(item.id)), isNull);
      expectToast('Deleted Vitamins', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await h.write(() => _repo(h).findItem(item.id)), isNotNull);
      expect(await _value(h, 'Vitamins', 1), 1);
      await _unmount(tester);
    });

    testWidgets('Cancel keeps the item', (tester) async {
      final h = await _open(tester, seed: _seedTwo);
      await _menu(tester, 'Vitamins', 'Delete');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await h.write(() => _repo(h).listItems()), hasLength(2));
      await _unmount(tester);
    });
  });

  group('empty, loading and error', () {
    testWidgets('empty explains the difference from habits and offers starters',
        (tester) async {
      final h = await _open(tester);
      expect(find.text('A short checklist for every day'), findsOneWidget);
      expect(find.textContaining('no skipped days'), findsOneWidget);
      // P13-T06: the starter shows the bare name with a plus; a screen
      // reader still hears "Add Drink water".
      expect(find.text('Add Drink water'), findsNothing);
      expect(find.bySemanticsLabel('Add Drink water'), findsOneWidget);
      await tester.tap(find.text('Drink water'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await h.write(() => _repo(h).listItems())).single.name,
          'Drink water');
      await _unmount(tester);
    });

    testWidgets('loading shows a skeleton', (tester) async {
      final never = Completer<RoutineBoard>();
      await pumpApp(
        tester,
        home: const RoutineScreen(),
        overrides: [
          routineBoardProvider.overrideWith(
            (ref, date) => Stream<RoutineBoard>.fromFuture(never.future),
          ),
        ],
      );
      expect(find.bySemanticsLabel('Loading'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text',
        (tester) async {
      var attempts = 0;
      await pumpApp(
        tester,
        home: const RoutineScreen(),
        overrides: [
          routineBoardProvider.overrideWith((ref, date) {
            attempts++;
            return Stream<RoutineBoard>.error(StateError('db is gone'));
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Your routine could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });
  });

  group('Today widget', () {
    testWidgets('shows nothing without items', (tester) async {
      await _open(tester, home: const RoutineMiniWidget());
      expect(find.byKey(const ValueKey('routine-mini')), findsNothing);
      await _unmount(tester);
    });

    testWidgets('lists today\'s items and writes through the same path',
        (tester) async {
      final h = await _open(
        tester,
        home: const SingleChildScrollView(child: RoutineMiniWidget()),
        seed: _seedTwo,
      );
      expect(find.text('Routine'), findsOneWidget);
      expect(find.text('0 of 2'), findsOneWidget);
      await tester.tap(_check('Vitamins'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _value(h, 'Vitamins'), 1);
      expect(find.text('1 of 2'), findsOneWidget);
      await tester.tap(_button('More: Water'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _value(h, 'Water'), 1);
      await _unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            '360 px wide at 2x text, ${platform.name}, ${brightness.name}',
            (tester) async {
          await _open(
            tester,
            platform: platform,
            size: const Size(360, 740),
            textScale: 2,
            brightness: brightness,
            seed: (repo) async {
              final a = await repo.createItem(
                name: 'Read twenty pages of a long book before bed',
              );
              await repo.setValue(a.id, _day(-1), 1);
              await repo.createItem(
                name: 'Drink water through the whole day',
                kind: 'counter',
                target: 12,
              );
            },
          );
          await tester.tap(find.text('Show history'));
          await tester.pumpAndSettle();
          for (var i = 0; i < 4; i++) {
            await tester.drag(
              find.byType(ListView).first,
              const Offset(0, -400),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'scroll step $i');
          }
          await _unmount(tester);
        });
      }
    }

    testWidgets('a touch stepper keeps 48 px targets', (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
        seed: _seedTwo,
      );
      final size = tester.getSize(_button('More: Water'));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      await _unmount(tester);
    });
  });
}
