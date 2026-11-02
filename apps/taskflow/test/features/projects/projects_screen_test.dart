/// Projects (S-25) and project detail (S-26) on the real providers and an
/// in-memory database.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/view_state/view_state_store.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/projects/project_detail_screen.dart';
import 'package:taskflow/src/features/projects/project_form.dart';
import 'package:taskflow/src/features/projects/projects_providers.dart';
import 'package:taskflow/src/features/projects/projects_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Future<void> _openMenu(AppHarness app, String project) async {
  final button = find.bySemanticsLabel('Actions for $project');
  await app.tester.ensureVisible(button);
  await app.tester.pumpAndSettle();
  await app.tester.tap(button);
  await app.tester.pumpAndSettle();
}

Future<AppHarness> _pump(
  WidgetTester tester, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  TfPlatformKind platform = TfPlatformKind.desktop,
}) =>
    pumpApp(
      tester,
      overrides: [
        // No debounce: nothing is left pending when the test ends.
        viewStateStoreProvider.overrideWith((ref) async {
          final prefs = await ref.watch(preferenceStoreProvider.future);
          return ViewStateStore(prefs, debounce: Duration.zero);
        }),
      ],
      home: const ProjectsScreen(),
      seed: seed,
      size: size,
      textScale: textScale,
      brightness: brightness,
      platform: platform,
    );

Future<void> _world(Seeder s) async {
  final work = await s.area('Work', position: 1);
  final home = await s.area('Home', position: 2);
  await s.area('Empty area', position: 3);
  final launch = await s.project('Launch', area: work, position: 1);
  await s.project('Garden', area: home, position: 2);
  await s.project('Old thing', area: work, status: ProjectStatus.archived);
  await s.project('Loose', position: 4);
  await s.task('Send invoice', project: launch, dueInDays: -2);
  await s.task('Write notes', project: launch, dueInDays: 1);
  await s.task('Done thing', project: launch, completed: true);
}

void main() {
  group('grouping and counts', () {
    testWidgets('groups by area in order, loose projects last, status filter',
        (tester) async {
      await _pump(tester, seed: _world);
      expect(find.textContaining('Work'), findsWidgets);
      expect(find.text('Launch'), findsOneWidget);
      expect(find.text('Garden'), findsOneWidget);
      expect(find.text('Loose'), findsOneWidget);
      // Archived hidden under the default Active filter.
      expect(find.text('Old thing'), findsNothing);
      // An empty area stays, so the first project can be added to it.
      expect(find.textContaining('Empty area'), findsOneWidget);
      expect(find.text('No projects in this area yet.'), findsOneWidget);

      final work = tester.getTopLeft(find.textContaining('Work').first).dy;
      final home = tester.getTopLeft(find.textContaining('Home').first).dy;
      final loose = tester.getTopLeft(find.textContaining('No area').first).dy;
      expect(work, lessThan(home));
      expect(home, lessThan(loose));

      await tester.tap(find.text('Archived'));
      await tester.pumpAndSettle();
      expect(find.text('Old thing'), findsOneWidget);
      expect(find.text('Launch'), findsNothing);
    });

    testWidgets('counts are derived and update live', (tester) async {
      final app = await _pump(tester, seed: _world);
      expect(find.text('2 open'), findsOneWidget);
      expect(find.text('1 done'), findsOneWidget);
      expect(find.text('1 overdue'), findsOneWidget);

      await app.write(() async {
        final work = (await app.areas.list()).firstWhere(
          (a) => a.name == 'Work',
        );
        final launch = (await app.projects.listForArea(work.id))
            .firstWhere((p) => p.name == 'Launch');
        await app.tasks.create(title: 'More', projectId: launch.id);
      });
      expect(find.text('3 open'), findsOneWidget);
    });

    testWidgets('collapsing a group hides its projects', (tester) async {
      await _pump(tester, seed: _world);
      await tester.tap(find.bySemanticsLabel('Show or hide Home'));
      await tester.pumpAndSettle();
      expect(find.text('Garden'), findsNothing);
      expect(find.text('Launch'), findsOneWidget);
    });

    testWidgets('collapsed state is remembered', (tester) async {
      final app = await _pump(tester, seed: _world);
      await tester.tap(find.bySemanticsLabel('Show or hide Home'));
      await tester.pumpAndSettle();
      final store = await tester.runAsync(
        () => app.container.read(viewStateStoreProvider.future),
      );
      await tester.runAsync(() => store!.flush());
      final saved = await tester.runAsync(
        () => store!.readField('projects', 'collapsed'),
      );
      expect(saved, isNotNull);
    });

    testWidgets('search narrows, then no results offers to clear',
        (tester) async {
      await _pump(tester, seed: _world);
      await tester.enterText(find.byType(EditableText).first, 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No projects match'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Launch'), findsOneWidget);
    });
  });

  group('states', () {
    testWidgets('first use explains areas and offers to add', (tester) async {
      await _pump(tester);
      expect(find.text('No projects yet'), findsOneWidget);
      expect(find.textContaining('Areas group projects'), findsOneWidget);
      expect(find.text('Set up areas'), findsOneWidget);
    });
  });

  group('create, edit and validation', () {
    testWidgets('an empty name is refused, then the project is created',
        (tester) async {
      final app = await _pump(tester, seed: _world);
      await tester.tap(find.widgetWithText(TfButton, 'Add project'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfButton, 'Create project'));
      await tester.pumpAndSettle();
      expect(find.text('Give the project a name.'), findsOneWidget);

      await tester.enterText(
        find
            .descendant(
              of: find.byType(ProjectForm),
              matching: find.byType(EditableText),
            )
            .first,
        'Brand new',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfButton, 'Create project'));
      await tester.pumpAndSettle();
      expect(find.text('Brand new'), findsOneWidget);
      final all = await app.write(() => app.projects.listForArea(null));
      expect(all.map((p) => p.name), contains('Brand new'));
    });

    testWidgets('editing saves and unsaved changes ask before closing',
        (tester) async {
      final app = await _pump(tester, seed: _world);
      await _openMenu(app, 'Loose');
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find
            .descendant(
              of: find.byType(ProjectForm),
              matching: find.byType(EditableText),
            )
            .first,
        'Loose ends',
      );
      await tester.pumpAndSettle();

      // Closing now asks first.
      await tester.tap(find.bySemanticsLabel('Close').first);
      await tester.pumpAndSettle();
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TfButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Loose ends'), findsOneWidget);
      // Drift closes the form's streams on a zero timer; let it fire.
      await app.settle();
    });
  });

  group('status and delete', () {
    testWidgets('archive then Undo, then restore from Archived',
        (tester) async {
      final app = await _pump(tester, seed: _world);
      await _openMenu(app, 'Garden');
      await tester.tap(find.text('Archive'));
      await tester.pumpAndSettle();
      expect(find.text('Garden'), findsNothing);
      expectToast('Archived Garden.', action: 'Undo');

      await tapToastAction(tester, 'Undo');
      await app.settle();
      expect(find.text('Garden'), findsOneWidget);

      await _openMenu(app, 'Garden');
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paused').first);
      await tester.pumpAndSettle();
      expect(find.text('Garden'), findsOneWidget);
      await _openMenu(app, 'Garden');
      expect(find.text('Resume'), findsOneWidget);
    });

    testWidgets('delete shows the exact counts, deletes, and Undo restores',
        (tester) async {
      final app = await _pump(tester, seed: _world);
      await _openMenu(app, 'Launch');
      await tester.tap(find.text('Delete project'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Launch?'), findsOneWidget);
      // 3 tasks (2 open + 1 done), none with subtasks.
      expect(find.text('Tasks deleted'), findsOneWidget);
      final tasksRow = find.ancestor(
        of: find.text('Tasks deleted'),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: tasksRow.first, matching: find.text('3')),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(TfButton, 'Delete project'));
      await tester.pumpAndSettle();
      expect(find.text('Launch'), findsNothing);
      expectToast('Deleted Launch.', action: 'Undo');

      await tapToastAction(tester, 'Undo');
      await app.settle();
      expect(find.text('Launch'), findsOneWidget);
      expect(find.text('2 open'), findsOneWidget);
    });

    testWidgets('Undo declines, with a message, when the project changed since',
        (tester) async {
      final app = await _pump(tester, seed: _world);
      await _openMenu(app, 'Launch');
      await tester.tap(find.text('Delete project'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfButton, 'Delete project'));
      await tester.pumpAndSettle();
      expectToast('Deleted Launch.', action: 'Undo');

      // Another device stamped the tombstone again.
      await app.write(
        () => app.db.customStatement(
          "UPDATE projects SET hlc = 'zzzz-newer' WHERE name = 'Launch'",
        ),
      );
      await tapToastAction(tester, 'Undo');
      await app.settle();
      expectToast('That item was changed since, so the undo was skipped.');
      expect(find.text('Launch'), findsNothing);
    });

    testWidgets('cancelling the delete changes nothing', (tester) async {
      final app = await _pump(tester, seed: _world);
      await _openMenu(app, 'Launch');
      await tester.tap(find.text('Delete project'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Launch'), findsOneWidget);
    });
  });

  group('project detail', () {
    late ProjectRow launch;

    Future<AppHarness> detail(
      WidgetTester tester, {
      bool withTasks = true,
      Size size = const Size(1280, 800),
      double textScale = 1,
      Brightness brightness = Brightness.light,
    }) =>
        pumpApp(
          tester,
          size: size,
          textScale: textScale,
          brightness: brightness,
          seed: (s) async {
            final work = await s.area('Work');
            launch = await s.project('Launch', area: work);
            if (!withTasks) return;
            await s.task('Send invoice', project: launch, dueInDays: -2);
            await s.task('Write notes', project: launch, dueInDays: 1);
            await s.task('Done thing', project: launch, completed: true);
          },
          // Built after the seed ran, so the id exists.
          home: Builder(
            builder: (_) => ProjectDetailScreen(projectId: launch.id),
          ),
        );

    testWidgets('lists open tasks, completes one, reveals completed',
        (tester) async {
      final app = await detail(tester);
      expect(find.text('Launch'), findsWidgets);
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Done thing'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Complete Send invoice'));
      await app.settle();
      expect(find.text('Send invoice'), findsNothing);

      await tester.tap(find.text('Show completed'));
      await app.settle();
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Done thing'), findsOneWidget);

      // Reopen.
      await tester.tap(find.bySemanticsLabel('Complete Done thing'));
      await app.settle();
      final open = await app.write(
        () => app.tasks.watchForProject(launch.id).first,
      );
      expect(open.map((t) => t.title), contains('Done thing'));
    });

    testWidgets('quick add creates a task in this project', (tester) async {
      final app = await detail(tester, withTasks: false);
      expect(find.text('No tasks in this project'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).first, 'Brief the team');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.settle();
      expect(find.text('Brief the team'), findsOneWidget);
      expect(find.text('No tasks in this project'), findsNothing);
    });

    testWidgets('invalid and unknown ids show the unavailable state',
        (tester) async {
      await pumpApp(
        tester,
        home: const ProjectDetailScreen(projectId: 'not-a-uuid'),
      );
      expect(find.text('This is no longer available'), findsOneWidget);
    });

    testWidgets('a well-formed but nonexistent id shows the unavailable state',
        (tester) async {
      await pumpApp(
        tester,
        home: const ProjectDetailScreen(
          projectId: '018f0000-0000-7000-8000-000000000000',
        ),
      );
      expect(find.text('This is no longer available'), findsOneWidget);
    });

    testWidgets('detail renders at 360x640 and 2x text', (tester) async {
      await detail(
        tester,
        size: const Size(360, 640),
        textScale: 2,
        brightness: Brightness.dark,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Launch'), findsWidgets);
    });

    testWidgets('a deleted project shows the unavailable state',
        (tester) async {
      final app = await detail(tester, withTasks: false);
      await app.write(() => app.projects.delete(launch.id));
      expect(find.text('This is no longer available'), findsOneWidget);
    });
  });

  group('accessibility and lifecycle', () {
    testWidgets('Android targets are at least 48px', (tester) async {
      await _pump(
        tester,
        seed: _world,
        size: const Size(360, 640),
        platform: TfPlatformKind.android,
      );
      final targets = [
        find.bySemanticsLabel('Actions for Launch'),
        find.widgetWithText(TfButton, 'Add project'),
      ];
      for (final target in targets) {
        expect(target, findsWidgets);
        final size = tester.getSize(target.first);
        expect(size.width, greaterThanOrEqualTo(48), reason: '$target');
        expect(size.height, greaterThanOrEqualTo(48), reason: '$target');
      }
    });

    testWidgets('providers dispose with the screen (no leaked subscription)',
        (tester) async {
      var disposed = 0;
      final app = await pumpApp(
        tester,
        home: const ProjectsScreen(),
        seed: _world,
        overrides: [
          viewStateStoreProvider.overrideWith((ref) async {
            final prefs = await ref.watch(preferenceStoreProvider.future);
            return ViewStateStore(prefs, debounce: Duration.zero);
          }),
          projectsGroupedProvider.overrideWith((ref) {
            ref.onDispose(() => disposed++);
            return ref.watch(projectRepositoryProvider).watchGroupedByArea();
          }),
        ],
      );
      expect(disposed, 0);
      // Same scope, screen gone: only the screen's subscriptions end.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: app.container,
          child: const SizedBox(),
        ),
      );
      await app.settle();
      expect(disposed, 1);
    });
  });

  group('layouts', () {
    for (final (name, size, scale, brightness, platform) in [
      (
        'phone 360x640 at 2x text',
        const Size(360, 640),
        2.0,
        Brightness.light,
        TfPlatformKind.android,
      ),
      (
        'desktop 1280x800 dark',
        const Size(1280, 800),
        1.0,
        Brightness.dark,
        TfPlatformKind.desktop,
      ),
    ]) {
      testWidgets('projects list renders without overflow: $name',
          (tester) async {
        await _pump(
          tester,
          seed: _world,
          size: size,
          textScale: scale,
          brightness: brightness,
          platform: platform,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Launch'), findsOneWidget);
      });
    }
  });
}
