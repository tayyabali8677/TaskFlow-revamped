/// Audit of quick capture: focus, keyboard layering, rapid entry, orphans.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Widget _page() => Consumer(
      builder: (context, ref, _) => Center(
        child: TextButton(
          onPressed: () => launchCapture(
            context,
            ref,
            asSheet: ref.read(platformKindProvider) == TfPlatformKind.android,
          ),
          child: const Text('open capture'),
        ),
      ),
    );

Future<AppHarness> _open(
  WidgetTester tester, {
  Future<void> Function(Seeder)? seed,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
}) async {
  final h = await pumpApp(
    tester,
    home: _page(),
    seed: seed,
    platform: platform,
    size: size,
  );
  await tester.tap(find.text('open capture'));
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
  return h;
}

/// The real app, so the app-wide shortcut layer is in play.
Future<AppHarness> _openApp(
  WidgetTester tester, {
  Future<void> Function(Seeder)? seed,
  TfPlatformKind platform = TfPlatformKind.desktop,
}) async {
  final h = await pumpApp(
    tester,
    useApp: true,
    seed: seed,
    platform: platform,
    size: platform == TfPlatformKind.android
        ? const Size(390, 800)
        : const Size(1280, 800),
  );
  await tester.pumpAndSettle();
  await _chord(tester, LogicalKeyboardKey.keyN);
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
  return h;
}

Future<void> _title(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const ValueKey('capture-title')), text);
  await tester.pump();
}

Future<void> _chord(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

Future<void> _settle(AppHarness h, WidgetTester tester) async {
  await h.settle();
  await tester.pumpAndSettle();
}

Future<List<TaskRow>> _inbox(AppHarness h) =>
    h.write(() => h.tasks.listForProject(null));

Future<List<TagRow>> _tags(AppHarness h) =>
    h.write(() => h.db.select(h.db.tags).get());

TextField _titleField(WidgetTester tester) =>
    tester.widget<TextField>(find.descendant(
      of: find.byKey(const ValueKey('capture-title')),
      matching: find.byType(TextField),
    ));

bool _inside(Finder ancestor) {
  final node = FocusManager.instance.primaryFocus;
  final context = node?.context;
  if (context == null) return false;
  var found = false;
  context.visitAncestorElements((e) {
    if (ancestor.evaluate().contains(e)) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

Future<void> _addTagInline(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(const ValueKey('capture-tags')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(EditableText).last, name);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Create tag “$name”'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Done'));
  await tester.pumpAndSettle();
}

void main() {
  group('focus and announcements', () {
    testWidgets('focus moves into the title on open and back to the trigger',
        (tester) async {
      final h = await pumpApp(tester, home: _page());
      final trigger = Focus.of(tester.element(find.text('open capture')));
      trigger.requestFocus();
      await tester.pump();
      await tester.tap(find.text('open capture'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();

      expect(_inside(find.byKey(const ValueKey('capture-title'))), isTrue,
          reason: 'focus is in the title field');
      await pressEscape(tester);
      expect(find.byKey(const ValueKey('capture-title')), findsNothing);
      expect(FocusManager.instance.primaryFocus, trigger);
    });

    testWidgets('the added confirmation is a polite live region',
        (tester) async {
      final h = await _open(tester);
      await _title(tester, 'Buy milk');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      final live = find.ancestor(
        of: find.text('Added “Buy milk”.'),
        matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.liveRegion == true),
      );
      expect(live, findsWidgets);
    });

    testWidgets('Tab never leaves the capture dialog', (tester) async {
      await _open(tester);
      for (var i = 0; i < 25; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_inside(find.byType(TfDialog)), isTrue, reason: 'Tab #$i');
      }
      for (var i = 0; i < 25; i++) {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();
        expect(_inside(find.byType(TfDialog)), isTrue, reason: 'Shift+Tab #$i');
      }
    });
  });

  group('keyboard layering (the real app)', () {
    testWidgets('Escape on an empty capture closes only the capture',
        (tester) async {
      final h = await _openApp(tester);
      expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
      await pressEscape(tester);
      expect(find.byKey(const ValueKey('capture-title')), findsNothing);
      // The app underneath is where it was (not navigated away).
      expect(h.container.read(appRouterProvider).state.uri.path, '/today');
    });

    testWidgets('Escape with text asks once, Escape again keeps editing',
        (tester) async {
      await _openApp(tester);
      await _title(tester, 'Half typed');
      await pressEscape(tester);
      expect(find.text('Discard your changes?'), findsOneWidget);
      await pressEscape(tester);
      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
      expect(find.text('Half typed'), findsOneWidget);
    });

    testWidgets('Ctrl+N inside capture does not open a second capture',
        (tester) async {
      await _openApp(tester);
      await _title(tester, 'Typing');
      await _chord(tester, LogicalKeyboardKey.keyN);
      expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
      expect(find.text('Typing'), findsOneWidget);
      // One Escape plus one Discard is enough to be back on the page.
      await pressEscape(tester);
      await tapLabel(tester, 'Discard');
      expect(find.byKey(const ValueKey('capture-title')), findsNothing);
    });

    testWidgets(
        'Ctrl+K inside capture opens the palette above it; Escape '
        'closes the palette and keeps the capture', (tester) async {
      await _openApp(tester);
      await _title(tester, 'Typing');
      await _chord(tester, LogicalKeyboardKey.keyK);
      expect(find.byKey(const ValueKey('palette-input')), findsOneWidget);
      await pressEscape(tester);
      expect(find.byKey(const ValueKey('palette-input')), findsNothing);
      expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
      expect(find.text('Typing'), findsOneWidget);
    });

    testWidgets('Ctrl+N while another dialog is open does nothing',
        (tester) async {
      final h = await pumpApp(tester, useApp: true);
      await tester.pumpAndSettle();
      final nav = h.container.read(appNavigatorKeyProvider).currentState!;
      showTfDialog<void>(
        nav.overlay!.context,
        builder: (ctx) => TfDialog(
          title: 'Blocking',
          message: 'm',
          actions: [
            TfButton.primary(
              label: 'OK',
              autofocus: true,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await _chord(tester, LogicalKeyboardKey.keyN);
      expect(find.byKey(const ValueKey('capture-title')), findsNothing);
      expect(find.text('Blocking'), findsOneWidget);
    });

    testWidgets('capture opens while a toast is showing and leaves it alone',
        (tester) async {
      final h = await _openApp(tester);
      await _title(tester, 'First');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      expect(find.text('Added “First”.'), findsOneWidget);
      // Close, then open again while the toast is still up.
      await pressEscape(tester);
      await _chord(tester, LogicalKeyboardKey.keyN);
      expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
      expect(find.text('Added “First”.'), findsOneWidget);
      await h.settle();
    });
  });

  group('rapid entry', () {
    testWidgets('typing the next title while the last is saving loses nothing',
        (tester) async {
      final h = await _open(tester);
      // Hold the database so the first write is still in flight.
      final gate = Completer<void>();
      unawaited(h.db.transaction(() => gate.future));
      await tester.pump();
      await _title(tester, 'One');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await _title(tester, 'Two');
      gate.complete();
      await _settle(h, tester);
      expect(_titleField(tester).controller!.text, 'Two');
      expect((await _inbox(h)).map((t) => t.title), ['One']);
      // And Two is still addable.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      expect((await _inbox(h)).map((t) => t.title).toSet(), {'One', 'Two'});
    });

    testWidgets('a failed add while the user typed on keeps both titles',
        (tester) async {
      final h = await _open(tester);
      await h.write(() => h.db.customStatement(
            'CREATE TRIGGER injected_failure BEFORE INSERT ON tasks '
            "BEGIN SELECT RAISE(ABORT, 'boom'); END",
          ));
      final gate = Completer<void>();
      unawaited(h.db.transaction(() => gate.future));
      await tester.pump();
      await _title(tester, 'One');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await _title(tester, 'Two');
      gate.complete();
      await _settle(h, tester);
      final text = _titleField(tester).controller!.text;
      expect(text, contains('Two'));
      expect(text, contains('One'));
      expect(await _inbox(h), isEmpty);
    });

    testWidgets('Ctrl+Enter twice creates one task', (tester) async {
      final h = await _open(tester);
      await _title(tester, 'Once');
      await _chord(tester, LogicalKeyboardKey.enter);
      await _chord(tester, LogicalKeyboardKey.enter);
      await _settle(h, tester);
      expect((await _inbox(h)).map((t) => t.title), ['Once']);
    });

    testWidgets('Enter twice creates one task', (tester) async {
      final h = await _open(tester);
      await _title(tester, 'Once');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      expect((await _inbox(h)).map((t) => t.title), ['Once']);
    });

    testWidgets('a failed add shows a plain message and gives the title back',
        (tester) async {
      final h = await _open(tester);
      await _title(tester, 'Will fail');
      await h.write(() => h.db.customStatement(
            'CREATE TRIGGER injected_failure BEFORE INSERT ON tasks '
            "BEGIN SELECT RAISE(ABORT, 'SqliteException(19) secret'); END",
          ));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      expect(
          find.text(
              'The task could not be added. What you typed is still here.'),
          findsOneWidget);
      expect(find.textContaining('Sqlite'), findsNothing);
      expect(find.textContaining('secret'), findsNothing);
      expect(_titleField(tester).controller!.text, 'Will fail');
      expect(await _inbox(h), isEmpty);
    });

    testWidgets('a pasted multi-line title keeps its words', (tester) async {
      final h = await _open(tester);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData'
            ? <String, Object?>{'text': 'Buy milk\neggs'}
            : null,
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await tester.tap(find.byKey(const ValueKey('capture-title')));
      await tester.pump();
      await _chord(tester, LogicalKeyboardKey.keyV);
      expect(_titleField(tester).controller!.text, 'Buy milk eggs');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      expect((await _inbox(h)).single.title, 'Buy milk eggs');
    });

    testWidgets('an Urdu title reads right to left and is stored as typed',
        (tester) async {
      final h = await _open(tester);
      await _title(tester, 'دودھ خریدیں');
      expect(_titleField(tester).textDirection, TextDirection.rtl);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      expect((await _inbox(h)).single.title, 'دودھ خریدیں');
    });
  });

  group('inline tags and More', () {
    testWidgets('a tag made in capture is not written if capture is closed',
        (tester) async {
      final h = await _open(tester);
      await _title(tester, 'Never added');
      await _addTagInline(tester, 'orphan');
      await pressEscape(tester);
      await tapLabel(tester, 'Discard');
      await _settle(h, tester);
      expect(await _tags(h), isEmpty);
    });

    testWidgets('a tag made in capture is created with the task',
        (tester) async {
      final h = await _open(tester);
      await _title(tester, 'Tagged');
      await _addTagInline(tester, 'fresh');
      expect(await _tags(h), isEmpty, reason: 'nothing written before Add');
      await tester.tap(find.byKey(const ValueKey('capture-add')));
      await _settle(h, tester);
      final tags = await _tags(h);
      expect(tags.map((t) => t.name), ['fresh']);
      final task = (await _inbox(h)).single;
      expect(
        await h.write(() =>
            h.container.read(taskTagRepositoryProvider).tagIdsForTask(task.id)),
        [tags.single.id],
      );
    });

    testWidgets('More carries the title and every chip into the form',
        (tester) async {
      late ProjectRow project;
      final h = await _open(
        tester,
        seed: (s) async => project = await s.project('Launch'),
      );
      await _title(tester, 'Carry me');
      await tester.tap(find.byKey(const ValueKey('capture-due-tomorrow')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('capture-project')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Launch').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('capture-priority')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('High').last);
      await tester.pumpAndSettle();
      await _addTagInline(tester, 'carried');
      await tester.tap(find.byKey(const ValueKey('capture-more')));
      await _settle(h, tester);

      expect(find.text('New task'), findsOneWidget);
      expect(find.text('Carry me'), findsOneWidget);
      expect(find.text('Launch'), findsWidgets);
      expect(find.text('carried'), findsWidgets);
      expect(find.text('High'), findsWidgets);
      expect(find.textContaining('Nov'), findsWidgets, reason: 'the due date');
      // Saving from the form creates the task, project link and the tag.
      await tester.ensureVisible(find.byKey(const ValueKey('task-save')));
      await tester.tap(find.byKey(const ValueKey('task-save')));
      await _settle(h, tester);
      final saved =
          (await h.write(() => h.tasks.listForProject(project.id))).single;
      expect(saved.title, 'Carry me');
      expect(saved.priority, Priority.high);
      expect(saved.dueDate, testToday.addDays(1));
      expect((await _tags(h)).map((t) => t.name), ['carried']);
    });

    testWidgets('the form More opened asks before dropping what was carried',
        (tester) async {
      final h = await _open(tester);
      await _title(tester, 'Carry me');
      await tester.tap(find.byKey(const ValueKey('capture-more')));
      await _settle(h, tester);
      expect(find.text('New task'), findsOneWidget);
      await pressEscape(tester);
      expect(find.text('Discard your changes?'), findsOneWidget);
    });

    testWidgets('closing the form that More opened leaves no orphan tag',
        (tester) async {
      final h = await _open(tester);
      await _title(tester, 'Carry me');
      await _addTagInline(tester, 'carried');
      await tester.tap(find.byKey(const ValueKey('capture-more')));
      await _settle(h, tester);
      await pressEscape(tester);
      await tapLabel(tester, 'Discard');
      await _settle(h, tester);
      expect(await _tags(h), isEmpty);
    });

    testWidgets('sticky project and priority both come back', (tester) async {
      late ProjectRow project;
      final h = await _open(
        tester,
        seed: (s) async => project = await s.project('Launch'),
      );
      await tester.tap(find.byKey(const ValueKey('capture-project')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Launch').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('capture-priority')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Very high').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('capture-sticky')));
      await tester.pumpAndSettle();
      await _title(tester, 'First');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      await pressEscape(tester);
      await tester.tap(find.text('open capture'));
      await _settle(h, tester);
      expect(find.text('Goes to Launch'), findsOneWidget);
      await _title(tester, 'Second');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      final second = (await h.write(() => h.tasks.listForProject(project.id)))
          .firstWhere((t) => t.title == 'Second');
      expect(second.priority, Priority.veryHigh);
    });
  });

  group('Android sheet', () {
    testWidgets('every control is at least 48 high and sits above the keyboard',
        (tester) async {
      final h = await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      for (final key in [
        'capture-title',
        'capture-due-today',
        'capture-due-tomorrow',
        'capture-due-pick',
        'capture-project',
        'capture-priority',
        'capture-tags',
        'capture-sticky',
        'capture-more',
        'capture-close',
        'capture-add',
      ]) {
        final finder = find.byKey(ValueKey(key));
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        final size = tester.getSize(finder);
        expect(size.height, greaterThanOrEqualTo(48), reason: key);
        expect(tester.getBottomLeft(finder).dy, lessThanOrEqualTo(800 - 300),
            reason: '$key above the keyboard');
      }
      await h.settle();
    });
  });
}
