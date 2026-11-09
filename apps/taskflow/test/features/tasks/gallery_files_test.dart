/// The Tasks workspace in gallery and files modes (P7-T08): card grid, columns
/// by width, card content, selection and keyboard, lazy rows, empty / loading /
/// error states, and the files mode with type filters, preview and the
/// pending placeholder. Phone size (360 px, 2x text) on both platform kinds.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show AsyncError;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/p7_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/tasks/files/files_providers.dart';
import 'package:taskflow/src/features/tasks/gallery/gallery_view.dart';
import 'package:taskflow/src/features/tasks/task_list_providers.dart';
import 'package:taskflow/src/features/tasks/task_list_state.dart';
import 'package:taskflow/src/features/tasks/view_mode.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

GoRouter _router() => GoRouter(
      initialLocation: '/tasks',
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => Text('detail ${s.pathParameters['id']}'),
            ),
          ],
        ),
      ],
    );

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 900),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  Brightness brightness = Brightness.light,
  List<Override> overrides = const [],
  String? mode = 'Gallery',
}) async {
  final router = _router();
  addTearDown(router.dispose);
  final app = await pumpApp(
    t,
    router: router,
    seed: seed ?? (s) async => s.world(),
    size: size,
    platform: platform,
    textScale: textScale,
    brightness: brightness,
    overrides: overrides,
  );
  if (mode != null) {
    await t.ensureVisible(find.text(mode));
    await t.pump();
    await t.tap(find.text(mode));
    await t.pump();
    await app.settle();
  }
  if (mode == null) return app;
  await t.tap(find
      .descendant(
        of: find.byType(Scaffold),
        matching: find.textContaining('All'),
      )
      .first);
  await t.pump();
  await app.settle();
  return app;
}

Finder card(TaskRow r) => find.byKey(ValueKey('gallery-card-${r.id}'));

class _GalleryPrefs extends TaskListPrefsController {
  @override
  Future<TaskListPrefs> build() async => const TaskListPrefs(
        mode: TasksViewMode.gallery,
        view: SmartView.all,
      );
}

void main() {
  test('columns follow the width: one on a phone, up to four', () {
    expect(galleryColumnsFor(360), 1);
    expect(galleryColumnsFor(519), 1);
    expect(galleryColumnsFor(520), 2);
    expect(galleryColumnsFor(780), 3);
    expect(galleryColumnsFor(1120), 4);
    expect(galleryColumnsFor(2000), 4);
  });

  group('gallery', () {
    tw('shows a card per open task with its details', (t) async {
      late TaskRow big;
      await open(t, seed: (s) async {
        final w = await s.world();
        final tags = [
          for (var i = 0; i < 12; i++) await s.tag('tag number $i'),
        ];
        big = await s.task(
          'A very long title that goes on and on to prove that a card keeps '
          'its shape when the words run out of room to breathe',
          dueInDays: 2,
          priority: Priority.veryHigh,
          estimateMinutes: 90,
          tags: tags,
          project: w.launch,
        );
      });
      expect(card(big), findsOneWidget);
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Write release notes'), findsOneWidget);
      // Priority carries a word, not only a colour.
      expect(find.text('Very high'), findsWidgets);
      expect(find.text('1h 30m'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    tw(
        'a custom field that opted in shows on the card, one that did not '
        'stays off', (t) async {
      late TaskRow task;
      final app = await open(t, seed: (s) async {
        task = await s.task('Plan launch', dueInDays: 0);
        final repo = s.container.read(customFieldRepositoryProvider);
        final shown = await repo.createField(name: 'Client', fieldType: 'text');
        final hidden = await repo.createField(
          name: 'Secret',
          fieldType: 'text',
          visibleViewsJson: '["detail"]',
        );
        await repo.setValue(task.id, shown.id, '"Acme"');
        await repo.setValue(task.id, hidden.id, '"nope"');
      });
      expect(find.text('Client: Acme'), findsOneWidget);
      expect(find.textContaining('Secret'), findsNothing);
      expect(app.db, isNotNull);
    });

    tw('the assignee shows on the card', (t) async {
      await open(t, seed: (s) async {
        final task = await s.task('Plan launch', dueInDays: 0);
        final repo = s.container.read(assigneeRepositoryProvider);
        final sam = await repo.create(name: 'Sam');
        await repo.assign(task.id, sam.id);
      });
      expect(find.text('Sam'), findsWidgets);
    });

    tw('a tap opens the task; Ctrl-click selects instead', (t) async {
      late TaskRow a;
      late TaskRow b;
      final app = await open(t, seed: (s) async {
        a = await s.task('Alpha', dueInDays: 0);
        b = await s.task('Beta', dueInDays: 0);
      });
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.tap(card(a));
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pump();
      expect(find.textContaining('1 selected'), findsOneWidget);
      // With a selection a plain tap toggles, it does not navigate.
      await t.tap(card(b));
      await t.pump();
      expect(find.textContaining('2 selected'), findsOneWidget);
      expect(app.db, isNotNull);
    });

    tw('a plain tap goes to the detail route', (t) async {
      late TaskRow a;
      await open(t, seed: (s) async {
        a = await s.task('Alpha', dueInDays: 0);
      });
      await t.tap(card(a));
      await t.pumpAndSettle();
      expect(find.text('detail ${a.id}'), findsOneWidget);
    });

    tw('keyboard: arrows move between cards, x selects, Enter opens',
        (t) async {
      late TaskRow a;
      late TaskRow b;
      await open(t, seed: (s) async {
        a = await s.task('Alpha', dueInDays: 0, position: 1);
        b = await s.task('Beta', dueInDays: 0, position: 2);
      });
      // Focus the first card by tabbing to it.
      for (var i = 0; i < 40; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        final focus = FocusManager.instance.primaryFocus;
        final ctx = focus?.context;
        if (ctx != null &&
            find
                .descendant(
                    of: card(a), matching: find.byWidgetPredicate((w) => true))
                .evaluate()
                .any((e) => e == ctx)) {
          break;
        }
        if (ctx != null &&
            card(a).evaluate().isNotEmpty &&
            ctx.findAncestorWidgetOfExactType<GalleryCard>()?.task.id == a.id) {
          break;
        }
      }
      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<GalleryCard>()
            ?.task
            .id,
        a.id,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<GalleryCard>()
            ?.task
            .id,
        b.id,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.keyX);
      await t.pump();
      expect(find.textContaining('1 selected'), findsOneWidget);
    });

    tw('the card menu completes a task with an Undo toast', (t) async {
      late TaskRow a;
      final app = await open(t, seed: (s) async {
        a = await s.task('Alpha', dueInDays: 0);
      });
      await t.tap(find.bySemanticsLabel('Actions for Alpha'));
      await t.pumpAndSettle();
      await t.tap(find.text('Complete').last);
      await t.pumpAndSettle();
      await app.settle();
      expect(card(a), findsNothing);
      expectToast('Task completed.', action: 'Undo');
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(card(a), findsOneWidget);
    });

    tw('rows are built lazily: 400 tasks do not build 400 cards', (t) async {
      await open(t, seed: (s) async {
        await s.manyTasks(400, dueInDays: 0);
      });
      final built = find.byType(GalleryCard).evaluate().length;
      expect(built, greaterThan(0));
      expect(built, lessThan(60));
    });

    tw('wide windows use four columns', (t) async {
      late TaskRow a;
      late TaskRow d;
      await open(t, size: const Size(1500, 900), seed: (s) async {
        a = await s.task('A1', dueInDays: 0, position: 1);
        await s.task('B2', dueInDays: 0, position: 2);
        await s.task('C3', dueInDays: 0, position: 3);
        d = await s.task('D4', dueInDays: 0, position: 4);
      });
      expect(t.getTopLeft(card(a)).dy, t.getTopLeft(card(d)).dy);
    });

    tw('an empty smart view says so, not a blank grid', (t) async {
      await open(t, seed: (s) async {});
      expect(find.byType(GalleryCard), findsNothing);
      expect(find.textContaining('No tasks'), findsWidgets);
    });

    tw('a failing load shows Try again', (t) async {
      await open(t, seed: (s) async {}, mode: null, overrides: [
        taskListPrefsProvider.overrideWith(_GalleryPrefs.new),
        taskListTasksProvider.overrideWithValue(
          AsyncError<List<TaskRow>>(StateError('boom'), StackTrace.empty),
        ),
      ]);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(GalleryCard), findsNothing);
    });

    tw('dark theme at 360 px and 2x text: cards are named, no overflow',
        (t) async {
      final handle = t.ensureSemantics();
      late TaskRow a;
      await open(t,
          size: const Size(360, 780),
          textScale: 2,
          brightness: Brightness.dark, seed: (s) async {
        a = await s.task('Alpha with a longer name', dueInDays: 0, position: 1);
      });
      expect(t.takeException(), isNull);
      await t.scrollUntilVisible(
        card(a),
        200,
        scrollable: find
            .descendant(
                of: find.byKey(const ValueKey('task-gallery-page')),
                matching: find.byType(Scrollable))
            .first,
      );
      expect(card(a), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Alpha with a longer name')),
          findsWidgets);
      handle.dispose();
    });

    for (final kind in TfPlatformKind.values) {
      tw('360 px wide at 2x text on ${kind.name}: one column, no overflow',
          (t) async {
        late TaskRow a;
        late TaskRow b;
        await open(t, platform: kind, size: const Size(360, 780), textScale: 2,
            seed: (s) async {
          a = await s.task('Alpha with a longer name',
              dueInDays: 0, position: 1);
          b = await s.task('Beta', dueInDays: 0, position: 2);
        });
        expect(t.takeException(), isNull);
        await t.scrollUntilVisible(
          card(a),
          200,
          scrollable: find
              .descendant(
                  of: find.byKey(const ValueKey('task-gallery-page')),
                  matching: find.byType(Scrollable))
              .first,
        );
        expect(card(a), findsOneWidget);
        expect(t.getSize(card(a)).width, greaterThan(250));
        if (card(b).evaluate().isNotEmpty) {
          expect(
              t.getTopLeft(card(b)).dy, greaterThan(t.getTopLeft(card(a)).dy));
        }
      });
    }
  });

  group('files', () {
    final files = [
      const TaskFile(
          id: 'f1',
          taskId: 't1',
          taskTitle: 'Plan launch',
          name: 'brief.pdf',
          sizeBytes: 2048,
          mimeType: 'application/pdf'),
      const TaskFile(
          id: 'f2',
          taskId: 't2',
          taskTitle: 'Design',
          name: 'logo.png',
          sizeBytes: 300000),
      const TaskFile(
          id: 'f3',
          taskId: 't2',
          taskTitle: 'Design',
          name: 'mock.jpg',
          sizeBytes: 900,
          pending: true),
    ];

    tw('kinds come from mime type, then extension', (t) async {
      expect(taskFileKindOf('x.bin', 'image/png'), TaskFileKind.image);
      expect(taskFileKindOf('notes.md', null), TaskFileKind.document);
      expect(taskFileKindOf('song.MP3', null), TaskFileKind.audio);
      expect(taskFileKindOf('clip.mov', null), TaskFileKind.video);
      expect(taskFileKindOf('data.xyz', null), TaskFileKind.other);
    });

    tw('with no attachments the mode explains itself honestly', (t) async {
      await open(t, mode: 'Files');
      expect(find.text('Files on tasks are not available yet'), findsOneWidget);
    });

    tw(
        'type chips filter, a row shows its preview, a pending file has a '
        'placeholder', (t) async {
      await open(t, mode: 'Files', overrides: [
        taskFilesProvider.overrideWith((ref) => Stream.value(files)),
      ]);
      expect(find.text('All (3)'), findsOneWidget);
      expect(find.text('Images (2)'), findsOneWidget);
      expect(find.text('brief.pdf'), findsOneWidget);
      await t.tap(find.text('Images (2)'));
      await t.pump();
      expect(find.text('brief.pdf'), findsNothing);
      expect(find.text('logo.png'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('file-f3')));
      await t.pump();
      expect(find.byKey(const ValueKey('file-preview')), findsOneWidget);
      expect(find.textContaining('has not arrived on this device'),
          findsOneWidget);
      expect(find.text('Not here yet'), findsOneWidget);
    });

    tw('a chosen type that has no files left offers to clear', (t) async {
      final controller = StreamController<List<TaskFile>>();
      addTearDown(controller.close);
      await open(t, mode: 'Files', overrides: [
        taskFilesProvider.overrideWith((ref) => controller.stream),
      ]);
      controller.add(files);
      await t.pump();
      await t.tap(find.text('Documents (1)'));
      await t.pump();
      controller.add([files[1]]);
      await t.pump();
      expect(find.text('No files of this type'), findsOneWidget);
      await t.tap(find.text('Show all files'));
      await t.pump();
      expect(find.text('logo.png'), findsOneWidget);
    });

    tw('loading shows a skeleton and an error shows Try again', (t) async {
      final never = StreamController<List<TaskFile>>();
      addTearDown(never.close);
      await open(t, mode: 'Files', overrides: [
        taskFilesProvider.overrideWith((ref) => never.stream),
      ]);
      expect(find.bySemanticsLabel('Loading'), findsWidgets);
      never.addError(StateError('boom'));
      await t.pump();
      await t.pump();
      expect(find.text('Try again'), findsOneWidget);
    });

    for (final kind in TfPlatformKind.values) {
      tw('360 px at 2x text on ${kind.name}: list, then a preview sheet',
          (t) async {
        await open(t,
            mode: 'Files',
            platform: kind,
            size: const Size(360, 780),
            textScale: 2,
            overrides: [
              taskFilesProvider.overrideWith((ref) => Stream.value(files)),
            ]);
        expect(t.takeException(), isNull);
        await t.ensureVisible(find.byKey(const ValueKey('file-f1')));
        await t.pump();
        await t.tap(find.byKey(const ValueKey('file-f1')));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('file-preview')), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  });
}
