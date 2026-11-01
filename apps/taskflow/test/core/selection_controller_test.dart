import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/core/selection/selection_controller.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../support/pump_app.dart';

void main() {
  const ids = ['a', 'b', 'c', 'd', 'e'];

  group('SelectionController', () {
    test('starts empty and is not active', () {
      final s = SelectionController();
      expect(s.count, 0);
      expect(s.isActive, isFalse);
      expect(s.anchor, isNull);
    });

    test('toggle adds and removes; mode ends with the last id', () {
      final s = SelectionController();
      s.toggle('a');
      expect(s.isActive, isTrue);
      expect(s.count, 1);
      s.toggle('a');
      expect(s.isActive, isFalse);
    });

    test('selectOnly replaces the selection', () {
      final s = SelectionController()
        ..toggle('a')
        ..toggle('b')
        ..selectOnly('c');
      expect(s.selected, {'c'});
      expect(s.anchor, 'c');
    });

    test('range from the anchor, either direction, keeps the anchor', () {
      final s = SelectionController()..toggle('b');
      s.selectRange('d', ids);
      expect(s.selected, {'b', 'c', 'd'});
      expect(s.anchor, 'b');

      final up = SelectionController()..toggle('d');
      up.selectRange('b', ids);
      expect(up.selected, {'b', 'c', 'd'});
    });

    test('range extends an existing selection', () {
      final s = SelectionController()
        ..toggle('a')
        ..toggle('e')
        ..toggle('b'); // anchor b
      s.selectRange('d', ids);
      expect(s.selected, {'a', 'e', 'b', 'c', 'd'});
    });

    test('range without a usable anchor selects just the target', () {
      final s = SelectionController();
      s.selectRange('c', ids);
      expect(s.selected, {'c'});

      final gone = SelectionController()..toggle('zzz');
      gone.selectRange('c', ids);
      expect(gone.selected, {'c'});
    });

    test('range to an id that is not visible changes nothing', () {
      final s = SelectionController()..toggle('a');
      s.selectRange('nope', ids);
      expect(s.selected, {'a'});
    });

    test('selectAll takes the visible ids; containsAll sees them', () {
      final s = SelectionController();
      s.selectAll(ids);
      expect(s.count, 5);
      expect(s.containsAll(ids), isTrue);
      expect(s.containsAll(const []), isFalse);
      s.selectAll(const []);
      expect(s.count, 5);
    });

    test('invert flips only the visible ids', () {
      final s = SelectionController()
        ..toggle('a')
        ..toggle('b');
      s.invert(['a', 'b', 'c']);
      expect(s.selected, {'c'});
    });

    test('prune drops ids that left the list, and a lost anchor', () {
      final s = SelectionController()
        ..toggle('a')
        ..toggle('b');
      s.prune(['a', 'c']);
      expect(s.selected, {'a'});
      expect(s.anchor, isNull);
    });

    test('clear empties it and notifies once', () {
      final s = SelectionController()..selectAll(ids);
      var notified = 0;
      s.addListener(() => notified++);
      s.clear();
      s.clear();
      expect(s.count, 0);
      expect(notified, 1);
    });

    test('selected is read-only', () {
      final s = SelectionController()..toggle('a');
      expect(() => s.selected.add('b'), throwsUnsupportedError);
    });

    group('handleGesture', () {
      test('a plain tap with nothing selected is not a selection gesture', () {
        final s = SelectionController();
        expect(s.handleGesture('a', SelectionGesture.plain, ids), isFalse);
        expect(s.isActive, isFalse);
      });

      test('a plain tap while selecting toggles', () {
        final s = SelectionController()..toggle('a');
        expect(s.handleGesture('b', SelectionGesture.plain, ids), isTrue);
        expect(s.selected, {'a', 'b'});
      });

      test('toggle and range gestures', () {
        final s = SelectionController();
        expect(s.handleGesture('a', SelectionGesture.toggle, ids), isTrue);
        expect(s.handleGesture('c', SelectionGesture.range, ids), isTrue);
        expect(s.selected, {'a', 'b', 'c'});
      });
    });

    test('a disposed controller ignores late changes', () {
      final s = SelectionController()..dispose();
      expect(() => s.toggle('a'), returnsNormally);
    });
  });

  group('keyboard gestures', () {
    testWidgets('Shift is a range, Ctrl and Cmd a toggle, none plain',
        (tester) async {
      expect(selectionGestureFromKeyboard(), SelectionGesture.plain);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      expect(selectionGestureFromKeyboard(), SelectionGesture.range);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
      expect(selectionGestureFromKeyboard(), SelectionGesture.toggle);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.control);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.meta);
      expect(selectionGestureFromKeyboard(), SelectionGesture.toggle);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.meta);
    });
  });

  group('selectionControllerProvider', () {
    Future<(AppHarness, GoRouter)> mount(WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: '/tasks',
        routes: [
          GoRoute(path: '/tasks', builder: (_, __) => const SizedBox()),
          GoRoute(path: '/inbox', builder: (_, __) => const SizedBox()),
        ],
      );
      addTearDown(router.dispose);
      final app = await pumpApp(
        tester,
        router: router,
        overrides: [appRouterProvider.overrideWithValue(router)],
      );
      return (app, router);
    }

    testWidgets('one controller per scope, cleared when the path changes',
        (tester) async {
      final (app, router) = await mount(tester);
      final c = app.container;
      final a = c.read(selectionControllerProvider('tasks'));
      c.listen(selectionControllerProvider('tasks'), (_, __) {});
      expect(
          identical(a, c.read(selectionControllerProvider('tasks'))), isTrue);
      expect(
          identical(a, c.read(selectionControllerProvider('inbox'))), isFalse);

      a.selectAll(ids);
      router.go('/inbox');
      await tester.pumpAndSettle();
      expect(a.count, 0);
    });

    testWidgets('a query change on the same path keeps the selection',
        (tester) async {
      final (app, router) = await mount(tester);
      final a = app.container.read(selectionControllerProvider('tasks'));
      app.container.listen(selectionControllerProvider('tasks'), (_, __) {});
      a.selectAll(ids);
      router.go('/tasks?view=today');
      await tester.pumpAndSettle();
      expect(a.count, 5);
    });

    testWidgets('the registry clears every active selection (Escape)',
        (tester) async {
      final (app, _) = await mount(tester);
      final a = app.container.read(selectionControllerProvider('tasks'));
      app.container.listen(selectionControllerProvider('tasks'), (_, __) {});
      final registry = app.container.read(selectionRegistryProvider);
      expect(registry.hasSelection, isFalse);
      expect(registry.clearAny(), isFalse);

      a.toggle('x');
      expect(registry.hasSelection, isTrue);
      expect(registry.clearAny(), isTrue);
      expect(a.count, 0);
    });
  });
}
