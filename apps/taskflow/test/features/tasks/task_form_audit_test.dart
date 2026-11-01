/// Audit of the task form: what leaks, what is lost and what can be done twice.
///
/// Each group names the risk it proves. The helpers mirror `task_form_test.dart`.
library;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:taskflow/src/features/tasks/form/task_form_values.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Widget _page({String Function()? taskId}) => Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () => showTaskForm(context, taskId: taskId?.call()),
          child: const Text('open form'),
        ),
      ),
    );

Future<AppHarness> _open(
  WidgetTester tester, {
  String Function()? taskId,
  Future<void> Function(Seeder)? seed,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
}) async {
  final h = await pumpApp(
    tester,
    home: _page(taskId: taskId),
    seed: seed,
    platform: platform,
    size: size,
  );
  await tester.tap(find.text('open form'));
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
  return h;
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(ValueKey(key)), text);
  await tester.pump();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _settle(AppHarness h, WidgetTester tester) async {
  await h.settle();
  await tester.pumpAndSettle();
}

Future<void> _chord(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}

Future<List<TaskRow>> _tasks(AppHarness h) =>
    h.write(() => h.tasks.listForProject(null));

Future<List<ProjectRow>> _projects(AppHarness h) =>
    h.write(() => h.db.select(h.db.projects).get());

Future<List<TagRow>> _tags(AppHarness h) =>
    h.write(() => h.db.select(h.db.tags).get());

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<TfButton>(find.byKey(ValueKey(key))).onPressed != null;

TextField _field(WidgetTester tester, String key) =>
    tester.widget<TextField>(find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(TextField),
    ));

/// Makes the next insert into [table] fail, as a disk or constraint error would.
Future<void> _failWrites(AppHarness h, String table) => h.write(
      () => h.db.customStatement(
        'CREATE TRIGGER injected_failure BEFORE INSERT ON $table '
        "BEGIN SELECT RAISE(ABORT, 'SqliteException(19) secret detail'); END",
      ),
    );

Future<void> _createProjectInline(WidgetTester tester, String name) async {
  await _tapKey(tester, 'task-project');
  await tester.enterText(find.byType(EditableText).last, name);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Create project “$name”'));
  await tester.pumpAndSettle();
}

Future<void> _createTagInline(WidgetTester tester, String name) async {
  await _tapKey(tester, 'task-tags');
  await tester.enterText(find.byType(EditableText).last, name);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Create tag “$name”'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Done'));
  await tester.pumpAndSettle();
}

const _saveFailed = 'The task could not be saved. Your edits are still here.';
const _conflictTitle = 'This task was changed elsewhere';
const _somedayNote =
    'Someday tasks stay out of Today and Upcoming, even with a date.';

void main() {
  layoutTests();

  // ─── Risk 2: no orphan project or tag from an unsaved form ──────────────

  group('inline-created projects and tags', () {
    testWidgets('are not written while the form is open', (tester) async {
      final h = await _open(tester);
      await _createProjectInline(tester, 'Pending project');
      await _createTagInline(tester, 'pending-tag');
      expect(find.text('Pending project'), findsOneWidget);
      expect(await _projects(h), isEmpty);
      expect(await _tags(h), isEmpty);
    });

    testWidgets('cancelling the form leaves no orphan project or tag',
        (tester) async {
      final h = await _open(tester);
      await _type(tester, 'task-title', 'Abandoned');
      await _createProjectInline(tester, 'Orphan project');
      await _createTagInline(tester, 'orphan-tag');
      await _tapKey(tester, 'task-cancel');
      await tapLabel(tester, 'Discard');
      await _settle(h, tester);
      expect(await _projects(h), isEmpty);
      expect(await _tags(h), isEmpty);
      expect(await _tasks(h), isEmpty);
    });

    testWidgets('a failed save leaves no orphan project or tag',
        (tester) async {
      final h = await _open(tester);
      await _type(tester, 'task-title', 'Will fail');
      await _createProjectInline(tester, 'Orphan project');
      await _createTagInline(tester, 'orphan-tag');
      await _failWrites(h, 'tasks');
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
      expect(find.text(_saveFailed), findsOneWidget);
      expect(await _projects(h), isEmpty);
      expect(await _tags(h), isEmpty);
      // The edits and the pending choices are still on screen.
      expect(find.text('Orphan project'), findsOneWidget);
    });

    testWidgets('Save creates them together with the task', (tester) async {
      final h = await _open(tester);
      await _type(tester, 'task-title', 'Uses them');
      await _createProjectInline(tester, 'Brand new');
      await _createTagInline(tester, 'fresh');
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
      final projects = await _projects(h);
      final tags = await _tags(h);
      expect(projects.map((p) => p.name), ['Brand new']);
      expect(tags.map((t) => t.name), ['fresh']);
      final task =
          (await h.write(() => h.tasks.listForProject(projects.single.id)))
              .single;
      expect(task.title, 'Uses them');
      final tagIds = await h.write(() =>
          h.container.read(taskTagRepositoryProvider).tagIdsForTask(task.id));
      expect(tagIds, [tags.single.id]);
    });

    testWidgets('a name that clashes with a pending one is refused',
        (tester) async {
      await _open(tester);
      await _createTagInline(tester, 'Dup');
      await _tapKey(tester, 'task-tags');
      await tester.enterText(find.byType(EditableText).last, 'dup');
      await tester.pumpAndSettle();
      expect(find.text('A tag called “dup” already exists.'), findsOneWidget);
    });

    testWidgets('Save and add another keeps the new project for the next task',
        (tester) async {
      final h = await _open(tester);
      await _type(tester, 'task-title', 'First');
      await _createProjectInline(tester, 'Once');
      await _tapKey(tester, 'task-save-add');
      await _settle(h, tester);
      await _type(tester, 'task-title', 'Second');
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
      final projects = await _projects(h);
      expect(projects.map((p) => p.name), ['Once'], reason: 'created once');
      final inProject =
          await h.write(() => h.tasks.listForProject(projects.single.id));
      expect(inProject.map((t) => t.title).toSet(), {'First', 'Second'});
    });
  });

  // ─── Risk 3: lost update ─────────────────────────────────────────────────

  group('lost update', () {
    Future<(AppHarness, TaskRow Function())> openEdit(
        WidgetTester tester) async {
      late TaskRow task;
      final h = await _open(
        tester,
        taskId: () => task.id,
        seed: (s) async => task = await s.task('Original'),
      );
      return (h, () => task);
    }

    Future<void> editElsewhereThenSave(
        AppHarness h, WidgetTester tester, TaskRow task) async {
      await _type(tester, 'task-title', 'Mine');
      await h
          .write(() => h.tasks.update(task.id, title: const Value('Theirs')));
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
    }

    testWidgets('a task changed elsewhere is not silently overwritten',
        (tester) async {
      final (h, task) = await openEdit(tester);
      await editElsewhereThenSave(h, tester, task());
      expect(find.text(_conflictTitle), findsOneWidget);
      expect((await h.write(() => h.tasks.find(task().id)))!.title, 'Theirs',
          reason: 'nothing was written');
    });

    testWidgets('"Keep editing" returns to the form with the edit intact',
        (tester) async {
      final (h, task) = await openEdit(tester);
      await editElsewhereThenSave(h, tester, task());
      await tapLabel(tester, 'Keep editing');
      expect(find.text(_conflictTitle), findsNothing);
      expect(find.text('Mine'), findsOneWidget);
      expect((await h.write(() => h.tasks.find(task().id)))!.title, 'Theirs');
    });

    testWidgets('"Reload" shows the other change and drops my edit',
        (tester) async {
      final (h, task) = await openEdit(tester);
      await editElsewhereThenSave(h, tester, task());
      await tapLabel(tester, 'Reload');
      await _settle(h, tester);
      expect(find.text('Theirs'), findsOneWidget);
      expect(find.text('Mine'), findsNothing);
      // The reloaded values are the new baseline: nothing to save or lose.
      expect(_enabled(tester, 'task-save'), isFalse);
      await _tapKey(tester, 'task-cancel');
      expect(find.byKey(const ValueKey('task-title')), findsNothing);
      await h.settle();
    });

    testWidgets('"Save mine anyway" overwrites on purpose', (tester) async {
      final (h, task) = await openEdit(tester);
      await editElsewhereThenSave(h, tester, task());
      await tapLabel(tester, 'Save mine anyway');
      await _settle(h, tester);
      expect((await h.write(() => h.tasks.find(task().id)))!.title, 'Mine');
      expect(find.byKey(const ValueKey('task-title')), findsNothing);
    });

    testWidgets('a subtask ticked elsewhere is a conflict too', (tester) async {
      late TaskRow task;
      late SubtaskRow sub;
      final h = await _open(
        tester,
        taskId: () => task.id,
        seed: (s) async {
          task = await s.task('With subtask');
          sub = await s.subtask(task, 'step');
        },
      );
      await _type(tester, 'task-title', 'Renamed');
      await h.write(() => h.container
          .read(subtaskRepositoryProvider)
          .update(sub.id, done: const Value(true)));
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
      expect(find.text(_conflictTitle), findsOneWidget);
    });

    testWidgets('a task deleted elsewhere is reported, not resurrected',
        (tester) async {
      final (h, task) = await openEdit(tester);
      await _type(tester, 'task-title', 'Mine');
      await h.write(() => h.tasks.delete(task().id));
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
      expect(find.textContaining('deleted elsewhere'), findsOneWidget);
      expect(find.text(_saveFailed), findsNothing);
      expect(await h.write(() => h.tasks.find(task().id)), isNull);
    });
  });

  // ─── Risk 5: double submit, raw errors ───────────────────────────────────

  group('double submit', () {
    testWidgets('Ctrl+Enter twice creates one task', (tester) async {
      final h = await _open(tester);
      await _type(tester, 'task-title', 'Once');
      await _chord(tester, LogicalKeyboardKey.enter);
      await _chord(tester, LogicalKeyboardKey.enter);
      await _settle(h, tester);
      expect((await _tasks(h)).map((t) => t.title), ['Once']);
    });

    testWidgets('Save is disabled while the write runs, then one task',
        (tester) async {
      final h = await _open(tester);
      await _type(tester, 'task-title', 'Once');
      await tester.tap(find.byKey(const ValueKey('task-save')));
      await tester.pump();
      expect(_enabled(tester, 'task-save'), isFalse, reason: 'while saving');
      expect(_enabled(tester, 'task-save-add'), isFalse);
      // A second Enter in the title field also does nothing.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(h, tester);
      expect((await _tasks(h)).map((t) => t.title), ['Once']);
    });

    testWidgets('a failed save shows a plain message, never exception text',
        (tester) async {
      final h = await _open(tester);
      await _type(tester, 'task-title', 'Will fail');
      await _failWrites(h, 'tasks');
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
      expect(find.text(_saveFailed), findsOneWidget);
      expect(find.textContaining('Sqlite'), findsNothing);
      expect(find.textContaining('secret detail'), findsNothing);
      expect(find.textContaining('Exception'), findsNothing);
      // The form is usable again.
      expect(_enabled(tester, 'task-save'), isTrue);
    });
  });

  // ─── Risk 6: validation ──────────────────────────────────────────────────

  group('title rules', () {
    testWidgets('a pasted multi-line title keeps its words on one line',
        (tester) async {
      final h = await _open(tester);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData'
            ? <String, Object?>{'text': 'Buy milk\neggs\r\n  and bread'}
            : null,
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await tester.tap(find.byKey(const ValueKey('task-title')));
      await tester.pump();
      await _chord(tester, LogicalKeyboardKey.keyV);
      await tester.pumpAndSettle();
      expect(_field(tester, 'task-title').controller!.text,
          'Buy milk eggs and bread');
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
      expect((await _tasks(h)).single.title, 'Buy milk eggs and bread');
    });

    testWidgets('an Urdu title is laid out right to left and saved as typed',
        (tester) async {
      final h = await _open(tester);
      await _type(tester, 'task-title', '  دودھ خریدیں  ');
      expect(_field(tester, 'task-title').textDirection, TextDirection.rtl);
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
      expect((await _tasks(h)).single.title, 'دودھ خریدیں');
    });

    testWidgets('an English title after an Urdu one reads left to right again',
        (tester) async {
      await _open(tester);
      await _type(tester, 'task-title', 'دودھ');
      await _type(tester, 'task-title', 'Milk');
      expect(_field(tester, 'task-title').textDirection, TextDirection.ltr);
    });

    testWidgets('Arabic notes are laid out right to left too', (tester) async {
      await _open(tester);
      await _type(tester, 'task-notes', 'اشتري الحليب');
      expect(_field(tester, 'task-notes').textDirection, TextDirection.rtl);
    });

    testWidgets('exactly the limit saves, one more is refused', (tester) async {
      final h = await _open(tester);
      await _type(tester, 'task-title', 'x' * (taskTitleMaxLength + 1));
      expect(_enabled(tester, 'task-save'), isFalse);
      await _type(tester, 'task-title', 'x' * taskTitleMaxLength);
      await _tapKey(tester, 'task-save');
      await _settle(h, tester);
      expect((await _tasks(h)).single.title.length, taskTitleMaxLength);
    });

    testWidgets('whitespace only is refused', (tester) async {
      await _open(tester);
      await _type(tester, 'task-title', '   \t  ');
      expect(_enabled(tester, 'task-save'), isFalse);
    });

    testWidgets('someday with a due date explains where the task will show',
        (tester) async {
      await _open(tester);
      // Advanced fields are already showing at this width.
      await _tapKey(tester, 'task-someday');
      expect(find.text(_somedayNote), findsNothing, reason: 'no date yet');
      await tester.tap(find.byKey(const ValueKey('task-due')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomorrow').last);
      await tester.pumpAndSettle();
      expect(find.text(_somedayNote), findsOneWidget);
    });

    test('values: a time of day never outlives its date', () {
      final v = const TaskFormValues(title: 'x')
          .copyWith(dueDate: testToday, dueTimeMinute: 540)
          .copyWith(dueDate: null);
      expect(v.dueTimeMinute, isNull);
      expect(v.toDraft().dueTimeMinute, isNull);
    });

    test('values: zero estimate is none, a huge one is refused', () {
      expect(
        const TaskFormValues(title: 'x', estimateMinutes: 0)
            .toDraft()
            .estimateMinutes,
        isNull,
      );
      expect(
        validate(const TaskFormValues(
          title: 'x',
          estimateMinutes: taskEstimateMaxMinutes + 1,
        )).estimate,
        TaskFormIssue.estimateTooLong,
      );
    });
  });

  // ─── Risk 4: every way out of a dirty form asks first ────────────────────

  group('unsaved changes on every exit', () {
    Future<AppHarness> openApp(
      WidgetTester tester, {
      TfPlatformKind platform = TfPlatformKind.desktop,
    }) async {
      final h = await pumpApp(
        tester,
        useApp: true,
        platform: platform,
        size: platform == TfPlatformKind.android
            ? const Size(390, 800)
            : const Size(1280, 800),
      );
      await tester.pumpAndSettle();
      final nav = h.container.read(appNavigatorKeyProvider).currentState!;
      showTaskForm(nav.overlay!.context);
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      await _type(tester, 'task-title', 'Draft');
      return h;
    }

    Future<void> expectAskedThenKept(WidgetTester tester) async {
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tapLabel(tester, 'Keep editing');
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
    }

    testWidgets('tapping the scrim', (tester) async {
      await openApp(tester);
      await tester.tapAt(const Offset(40, 400));
      await tester.pumpAndSettle();
      await expectAskedThenKept(tester);
    });

    testWidgets('popping the route from code', (tester) async {
      final h = await openApp(tester);
      final nav = h.container.read(appNavigatorKeyProvider).currentState!;
      final popped = nav.maybePop();
      await tester.pumpAndSettle();
      await expectAskedThenKept(tester);
      expect(await popped, isTrue);
    });

    testWidgets('the close button', (tester) async {
      await openApp(tester);
      await tester.tap(find.byWidgetPredicate(
          (w) => w is TfIconButton && w.semanticLabel == 'Close'));
      await tester.pumpAndSettle();
      await expectAskedThenKept(tester);
    });

    testWidgets('Android back', (tester) async {
      await openApp(tester, platform: TfPlatformKind.android);
      await pressBack(tester);
      await expectAskedThenKept(tester);
    });

    testWidgets('Escape, then Escape on the question keeps editing',
        (tester) async {
      await openApp(tester);
      await pressEscape(tester);
      expect(find.text('Discard your changes?'), findsOneWidget);
      await pressEscape(tester);
      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
    });

    testWidgets('navigating the shell while the panel is open loses nothing',
        (tester) async {
      final h = await openApp(tester);
      h.container.read(appRouterProvider).go('/inbox');
      await tester.pumpAndSettle();
      // The panel is not modal: either it is still there with the edit, or it
      // asked first. It is never silently gone.
      final stillOpen =
          find.byKey(const ValueKey('task-title')).evaluate().isNotEmpty;
      final asked = find.text('Discard your changes?').evaluate().isNotEmpty;
      expect(stillOpen || asked, isTrue, reason: 'the edit was dropped');
      if (stillOpen) expect(find.text('Draft'), findsOneWidget);
    });

    testWidgets('the app being paused and resumed keeps the edit',
        (tester) async {
      await openApp(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
      // The guard is still armed after the resume.
      await pressEscape(tester);
      expect(find.text('Discard your changes?'), findsOneWidget);
    });

    testWidgets('Ctrl+N while the form is open does not open a second editor',
        (tester) async {
      await openApp(tester);
      await _chord(tester, LogicalKeyboardKey.keyN);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('capture-title')), findsNothing);
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
    });

    testWidgets('after Discard, Ctrl+N works again', (tester) async {
      await openApp(tester);
      await pressEscape(tester);
      await tapLabel(tester, 'Discard');
      await _chord(tester, LogicalKeyboardKey.keyN);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('capture-title')), findsOneWidget);
    });
  });
}

// ─── Risk 8: layouts at large text, dark theme, the Android save bar ──────

void layoutTests() {
  group('layouts', () {
    for (final (name, platform, size, scale, brightness) in [
      (
        'phone 2x dark',
        TfPlatformKind.android,
        const Size(360, 640),
        2.0,
        Brightness.dark
      ),
      (
        'desktop 2x',
        TfPlatformKind.desktop,
        const Size(1280, 800),
        2.0,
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
      testWidgets('edit form with children, no overflow: $name',
          (tester) async {
        late TaskRow task;
        final h = await pumpApp(
          tester,
          home: _page(taskId: () => task.id),
          seed: (s) async {
            task = await s.task(
                'A task with a fairly long title '
                'that needs room to wrap at large text sizes',
                dueInDays: 2,
                estimateMinutes: 90,
                pinned: true);
            await s.subtask(task, 'First subtask');
            await s.subtask(task, 'Second subtask', position: 1);
          },
          platform: platform,
          size: size,
          textScale: scale,
          brightness: brightness,
        );
        await tester.tap(find.text('open form'));
        await tester.pumpAndSettle();
        await _settle(h, tester);
        expect(tester.takeException(), isNull);
        // Scroll through the whole form: nothing may overflow on the way.
        final scrollable = find.byType(SingleChildScrollView).first;
        for (var i = 0; i < 6; i++) {
          await tester.drag(scrollable, const Offset(0, -400));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        expect(find.byKey(const ValueKey('task-save')), findsOneWidget);
      });
    }

    testWidgets('Android: the new-task save bar is two buttons tall, not three',
        (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      final cancel =
          tester.getTopLeft(find.byKey(const ValueKey('task-cancel')));
      final save = tester.getTopLeft(find.byKey(const ValueKey('task-save')));
      final add =
          tester.getTopLeft(find.byKey(const ValueKey('task-save-add')));
      expect(save.dy, cancel.dy, reason: 'Cancel and Save share a row');
      expect(add.dy, lessThan(save.dy), reason: 'Save and add another above');
      for (final key in ['task-cancel', 'task-save', 'task-save-add']) {
        expect(tester.getSize(find.byKey(ValueKey(key))).height,
            greaterThanOrEqualTo(48),
            reason: key);
      }
    });

    testWidgets('Android edit: Cancel and Save share a row', (tester) async {
      late TaskRow task;
      final h = await pumpApp(
        tester,
        home: _page(taskId: () => task.id),
        seed: (s) async => task = await s.task('T'),
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await _settle(h, tester);
      final cancel =
          tester.getTopLeft(find.byKey(const ValueKey('task-cancel')));
      final save = tester.getTopLeft(find.byKey(const ValueKey('task-save')));
      expect(save.dy, cancel.dy);
    });
  });
}
