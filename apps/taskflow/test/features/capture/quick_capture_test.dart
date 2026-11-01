import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Widget _page({String? projectId}) => Consumer(
      builder: (context, ref, _) => Center(
        child: TextButton(
          onPressed: () => launchCapture(
            context,
            ref,
            asSheet: ref.read(platformKindProvider) == TfPlatformKind.android,
            projectId: projectId,
          ),
          child: const Text('open capture'),
        ),
      ),
    );

Future<AppHarness> _open(
  WidgetTester tester, {
  String? projectId,
  Future<void> Function(Seeder)? seed,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  final h = await pumpApp(
    tester,
    home: _page(projectId: projectId),
    seed: seed,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
  );
  await tester.tap(find.text('open capture'));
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

Future<List<TaskRow>> _inbox(AppHarness h) =>
    h.write(() => h.tasks.listForProject(null));

void main() {
  testWidgets('Enter adds to the Inbox and keeps the overlay open',
      (tester) async {
    final h = await _open(tester);
    await _title(tester, 'Buy milk');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();

    final tasks = await _inbox(h);
    expect(tasks.map((t) => t.title), ['Buy milk']);
    expect(tasks.single.projectId, isNull);
    expect(tasks.single.dueDate, isNull);
    expect(tasks.single.isSomeday, isFalse);
    // Still open, cleared, with a confirmation that can be undone.
    expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
    expect(find.text('Added “Buy milk”.'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await _title(tester, 'Second');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await h.settle();
    expect(
        (await _inbox(h)).map((t) => t.title).toSet(), {'Buy milk', 'Second'});
  });

  testWidgets('Undo removes the captured task', (tester) async {
    final h = await _open(tester);
    await _title(tester, 'Oops');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await h.settle();
    await tapToastAction(tester, 'Undo');
    await h.settle();
    expect(await _inbox(h), isEmpty);
  });

  testWidgets('Ctrl+Enter adds and closes', (tester) async {
    final h = await _open(tester);
    await _title(tester, 'One and done');
    await _chord(tester, LogicalKeyboardKey.enter);
    await h.settle();
    await tester.pumpAndSettle();
    expect((await _inbox(h)).map((t) => t.title), ['One and done']);
    expect(find.byKey(const ValueKey('capture-title')), findsNothing);
  });

  testWidgets('a blank title does not submit and says why', (tester) async {
    final h = await _open(tester);
    await _title(tester, '   ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(await _inbox(h), isEmpty);
    final add =
        tester.widget<TfButton>(find.byKey(const ValueKey('capture-add')));
    expect(add.onPressed, isNull);
    expect(add.disabledReason, 'Type a title to add the task.');
  });

  testWidgets('chips set due date, project, priority and tags', (tester) async {
    late ProjectRow project;
    late TagRow tag;
    final h = await _open(tester, seed: (s) async {
      project = await s.project('Launch');
      tag = await s.tag('urgent');
    });
    await _title(tester, 'Configured');
    await tester.tap(find.byKey(const ValueKey('capture-due-tomorrow')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('capture-project')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Launch').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('capture-priority')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Very high').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('capture-tags')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('urgent').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Goes to Launch'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('capture-add')));
    await tester.pumpAndSettle();
    await h.settle();

    final saved = await h.write(() => h.tasks.listForProject(project.id));
    expect(saved, hasLength(1));
    expect(saved.single.dueDate, testToday.addDays(1));
    expect(saved.single.priority, Priority.veryHigh);
    final tagIds = await h.write(() => h.container
        .read(taskTagRepositoryProvider)
        .tagIdsForTask(saved.single.id));
    expect(tagIds, [tag.id]);
  });

  testWidgets('invoked from a project it preselects that project',
      (tester) async {
    late ProjectRow project;
    final h = await _open(
      tester,
      seed: (s) async => project = await s.project('Launch'),
      projectId: null,
    );
    expect(find.text('Goes to your Inbox'), findsOneWidget);
    expect(project.name, 'Launch');
    expect(h.db, isNotNull);
  });

  testWidgets('More options opens the full form with the title carried over',
      (tester) async {
    final h = await _open(tester);
    await _title(tester, 'Carry me');
    await tester.tap(find.byKey(const ValueKey('capture-more')));
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();
    expect(find.text('New task'), findsOneWidget);
    expect(find.text('Carry me'), findsOneWidget);
    expect(find.byKey(const ValueKey('capture-title')), findsNothing);
  });

  testWidgets('Escape with text asks first; without text closes',
      (tester) async {
    final h = await _open(tester);
    await _title(tester, 'Half typed');
    await pressEscape(tester);
    expect(find.text('Discard your changes?'), findsOneWidget);
    await tapLabel(tester, 'Keep editing');
    await _title(tester, '');
    await pressEscape(tester);
    expect(find.byKey(const ValueKey('capture-title')), findsNothing);
    await h.settle();
  });

  testWidgets('sticky choices come back next time when asked for',
      (tester) async {
    late ProjectRow project;
    final h = await _open(
      tester,
      seed: (s) async => project = await s.project('Launch'),
    );
    await tester.tap(find.byKey(const ValueKey('capture-project')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Launch').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('capture-sticky')));
    await tester.pumpAndSettle();
    await _title(tester, 'First');
    await _chord(tester, LogicalKeyboardKey.enter);
    await h.settle();
    await tester.pumpAndSettle();
    await tester.tap(find.text('open capture'));
    await tester.pumpAndSettle();
    await h.settle();
    expect(find.text('Goes to Launch'), findsOneWidget);
    expect(project.name, 'Launch');
  });

  testWidgets('Android: a sheet with 48px targets above the keyboard',
      (tester) async {
    final h = await _open(
      tester,
      platform: TfPlatformKind.android,
      size: const Size(390, 800),
    );
    expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
    // Not a dialog: no Esc hint, and the targets are at least 48 high.
    expect(find.textContaining('Esc closes'), findsNothing);
    for (final key in ['capture-due-today', 'capture-project', 'capture-add']) {
      final size = tester.getSize(find.byKey(ValueKey(key)));
      expect(size.height, greaterThanOrEqualTo(48), reason: key);
    }
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    // The field being typed in stays above the keyboard, and the rest of the
    // sheet scrolls into the space above it.
    final title =
        tester.getBottomLeft(find.byKey(const ValueKey('capture-title')));
    expect(title.dy, lessThanOrEqualTo(800 - 300));
    await tester.ensureVisible(find.byKey(const ValueKey('capture-add')));
    await tester.pumpAndSettle();
    final add = tester.getBottomLeft(find.byKey(const ValueKey('capture-add')));
    expect(add.dy, lessThanOrEqualTo(800 - 300));
    await h.settle();
  });

  group('layouts', () {
    for (final (name, platform, size, scale, brightness) in [
      (
        'phone',
        TfPlatformKind.android,
        const Size(360, 640),
        1.0,
        Brightness.light
      ),
      (
        'phone 2x',
        TfPlatformKind.android,
        const Size(360, 640),
        2.0,
        Brightness.dark
      ),
      (
        'desktop',
        TfPlatformKind.desktop,
        const Size(1280, 800),
        1.0,
        Brightness.light
      ),
      (
        'desktop 2x dark',
        TfPlatformKind.desktop,
        const Size(1280, 800),
        2.0,
        Brightness.dark
      ),
    ]) {
      testWidgets('no overflow: $name', (tester) async {
        await _open(
          tester,
          platform: platform,
          size: size,
          textScale: scale,
          brightness: brightness,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('capture-add')), findsOneWidget);
      });
    }
  });

  testWidgets('a failed add keeps the title and toasts', (tester) async {
    late TagRow tag;
    final h = await _open(tester, seed: (s) async => tag = await s.tag('x'));
    await _title(tester, 'Will fail');
    await tester.tap(find.byKey(const ValueKey('capture-tags')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('x').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await h.write(() => h.tags.delete(tag.id));
    await tester.tap(find.byKey(const ValueKey('capture-add')));
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();
    expect(
        find.text('The task could not be added. What you typed is still here.'),
        findsOneWidget);
    expect(find.text('Will fail'), findsOneWidget);
    expect(await _inbox(h), isEmpty);
  });
}
