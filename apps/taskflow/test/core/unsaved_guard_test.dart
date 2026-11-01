import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/core/forms/unsaved_guard.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/overlay_helpers.dart';
import '../support/pump_app.dart';

/// A list route with a button that pushes a guarded editor route.
GoRouter _router(ValueNotifier<bool> dirty,
        {Future<bool> Function()? onSave}) =>
    GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TfButton.primary(
                label: 'Edit',
                onPressed: () => context.push('/edit'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/edit',
          builder: (context, _) => ValueListenableBuilder<bool>(
            valueListenable: dirty,
            builder: (context, isDirty, _) => UnsavedGuard(
              dirty: isDirty,
              onSave: onSave,
              child: Scaffold(
                body: Center(
                  child: TfButton.secondary(
                    label: 'Close editor',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

Future<void> _openEditor(WidgetTester tester) async {
  await tapLabel(tester, 'Edit');
  expect(find.text('Close editor'), findsOneWidget);
}

void main() {
  testWidgets('clean: leaving is immediate', (tester) async {
    final router = _router(ValueNotifier(false));
    addTearDown(router.dispose);
    await pumpApp(tester, router: router);
    await _openEditor(tester);

    await pressBack(tester);

    expect(find.text('Close editor'), findsNothing);
    expect(find.text('Discard your changes?'), findsNothing);
  });

  group('dirty', () {
    for (final exit in <String, Future<void> Function(WidgetTester)>{
      'Android back': pressBack,
      'a close button (route pop)': (t) => tapLabel(t, 'Close editor'),
    }.entries) {
      testWidgets('${exit.key} asks first, and Keep editing stays',
          (tester) async {
        final router = _router(ValueNotifier(true));
        addTearDown(router.dispose);
        await pumpApp(tester, router: router);
        await _openEditor(tester);

        await exit.value(tester);
        expect(find.text('Discard your changes?'), findsOneWidget);

        await tapLabel(tester, 'Keep editing');
        expect(find.text('Close editor'), findsOneWidget);
        expect(find.text('Discard your changes?'), findsNothing);
      });

      testWidgets('${exit.key}: Discard lets go', (tester) async {
        final router = _router(ValueNotifier(true));
        addTearDown(router.dispose);
        await pumpApp(tester, router: router);
        await _openEditor(tester);

        await exit.value(tester);
        await tapLabel(tester, 'Discard');

        expect(find.text('Close editor'), findsNothing);
        expect(find.text('Edit'), findsOneWidget);
      });
    }

    testWidgets('Escape on the dialog means keep editing', (tester) async {
      final router = _router(ValueNotifier(true));
      addTearDown(router.dispose);
      await pumpApp(tester, router: router);
      await _openEditor(tester);

      await pressBack(tester);
      await pressEscape(tester);

      expect(find.text('Close editor'), findsOneWidget);
    });

    testWidgets('becoming clean while open removes the guard', (tester) async {
      final dirty = ValueNotifier(true);
      final router = _router(dirty);
      addTearDown(router.dispose);
      await pumpApp(tester, router: router);
      await _openEditor(tester);

      dirty.value = false;
      await tester.pump();
      await pressBack(tester);

      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.text('Close editor'), findsNothing);
    });
  });

  group('with onSave', () {
    testWidgets('Save that works leaves; Save that fails stays',
        (tester) async {
      var works = false;
      var saved = 0;
      final router = _router(ValueNotifier(true), onSave: () async {
        saved++;
        return works;
      });
      addTearDown(router.dispose);
      await pumpApp(tester, router: router);
      await _openEditor(tester);

      await pressBack(tester);
      await tapLabel(tester, 'Save');
      expect(saved, 1);
      expect(find.text('Close editor'), findsOneWidget, reason: 'save failed');

      works = true;
      await pressBack(tester);
      await tapLabel(tester, 'Save');
      expect(saved, 2);
      expect(find.text('Close editor'), findsNothing);
    });

    testWidgets('no Save button without onSave', (tester) async {
      final router = _router(ValueNotifier(true));
      addTearDown(router.dispose);
      await pumpApp(tester, router: router);
      await _openEditor(tester);
      await pressBack(tester);
      expect(find.text('Save'), findsNothing);
    });
  });
}
