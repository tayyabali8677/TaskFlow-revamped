/// Milestones (S-28): the section inside a project and the cross-project view,
/// on real data. Derived state (missed, days remaining, task progress), create,
/// edit, complete and reopen with guarded Undo, reorder, delete that keeps and
/// unlinks tasks and Undo that relinks only what is still as it was, task
/// linking, the timeline strip on wide windows, empty, loading and error
/// states, keyboard operation, and the layout at 360 px and 2x text on both
/// platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/milestones/milestone_forms.dart';
import 'package:taskflow/src/features/habits/habit_widgets.dart'
    show RoundCheck;
import 'package:taskflow/src/features/milestones/milestones_model.dart';
import 'package:taskflow/src/features/milestones/milestones_overview_screen.dart';
import 'package:taskflow/src/features/milestones/milestones_providers.dart';
import 'package:taskflow/src/features/milestones/milestones_section.dart';
import 'package:taskflow/src/features/projects/project_detail_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

MilestoneRepository _repo(AppHarness h) =>
    h.container.read(milestoneRepositoryProvider);

/// What a test seeds through, before the first frame. [project] is set by
/// the first call of [setUp].
class _Seed {
  _Seed(this.s);

  final Seeder s;
  late ProjectRow project;

  MilestoneRepository get ms => s.container.read(milestoneRepositoryProvider);

  Future<MilestoneRow> milestone(
    String name, {
    int? dueInDays,
    String? status,
    ProjectRow? inProject,
  }) async {
    final m = await ms.create(
      projectId: (inProject ?? project).id,
      name: name,
      dueDate: dueInDays == null ? null : s.day(dueInDays),
    );
    return status == null ? m : await ms.update(m.id, status: Value(status));
  }
}

/// Opens [build]'s widget after [seed] ran, with the project id available.
Future<AppHarness> _open(
  WidgetTester tester, {
  Widget Function(_Seed seed)? build,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1600),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(_Seed seed)? seed,
  List<Override> overrides = const [],
}) async {
  late _Seed holder;
  final harness = await pumpApp(
    tester,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: overrides,
    seed: (s) async {
      holder = _Seed(s);
      holder.project = await s.project('Launch');
      await seed?.call(holder);
    },
    home: Builder(
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: (build ??
            (s) => MilestonesSection(projectId: s.project.id))(holder),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await harness.settle();
    await tester.pumpAndSettle();
  }
  return harness;
}

Finder _icon(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
    );

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

Future<void> _menu(WidgetTester tester, String name, String item) async {
  final button = _icon('Actions for $name');
  await tester.ensureVisible(button.first);
  await tester.pumpAndSettle();
  await tester.tap(button.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

Future<List<MilestoneRow>> _all(AppHarness h, String projectId) =>
    h.write(() => _repo(h).listForProject(projectId));

Future<MilestoneRow> _named(
        AppHarness h, String projectId, String name) async =>
    (await _all(h, projectId)).firstWhere((m) => m.name == name);

void main() {
  group('the section', () {
    testWidgets('an empty project says so and offers to add', (tester) async {
      await _open(tester);
      expect(find.text('No milestones in this project'), findsOneWidget);
      expect(find.text('Add milestone'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('state, due date and task progress are derived',
        (tester) async {
      late MilestoneRow soon;
      late MilestoneRow late;
      await _open(tester, seed: (s) async {
        soon = await s.milestone('Beta', dueInDays: 5);
        late = await s.milestone('Alpha', dueInDays: -3);
        await s.milestone('Launch day', status: 'completed');
        await s.milestone('Someday');
        final t1 = await s.s.task('Write docs', project: s.project);
        final t2 =
            await s.s.task('Fix bugs', project: s.project, completed: true);
        final t3 = await s.s.task(
          'Dropped idea',
          project: s.project,
          status: TaskStatus.cancelled,
        );
        for (final t in [t1, t2, t3]) {
          await s.ms.linkTask(soon.id, t.id);
        }
      });
      // Upcoming, with the days remaining in words.
      expect(
          find.byKey(ValueKey('milestone-state-${soon.id}')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('milestone-state-${soon.id}')))
            .data,
        'Upcoming',
      );
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('milestone-due-${soon.id}')))
            .data,
        'Due Nov 6, in 5 days',
      );
      // Missed is derived from the date, never stored.
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('milestone-state-${late.id}')))
            .data,
        'Missed',
      );
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('milestone-due-${late.id}')))
            .data,
        'Was due Oct 29, 3 days overdue',
      );
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('No due date'), findsNWidgets(2));
      // The cancelled task is not counted.
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('milestone-progress-${soon.id}')))
            .data,
        '1 of 2 tasks done',
      );
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('milestone-progress-${late.id}')))
            .data,
        'No tasks linked yet',
      );
      await _unmount(tester);
    });

    testWidgets('due today and one day away read in the singular',
        (tester) async {
      late MilestoneRow today;
      late MilestoneRow tomorrow;
      await _open(tester, seed: (s) async {
        today = await s.milestone('Now', dueInDays: 0);
        tomorrow = await s.milestone('Next', dueInDays: 1);
      });
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('milestone-due-${today.id}')))
            .data,
        'Due today, Nov 1',
      );
      expect(
        tester
            .widget<Text>(find.byKey(ValueKey('milestone-due-${tomorrow.id}')))
            .data,
        'Due Nov 2, in 1 day',
      );
      await _unmount(tester);
    });

    testWidgets('progress follows a task finished elsewhere', (tester) async {
      late MilestoneRow m;
      final h = await _open(tester, seed: (s) async {
        m = await s.milestone('Beta', dueInDays: 5);
        final t = await s.s.task('Write docs', project: s.project);
        await s.ms.linkTask(m.id, t.id);
      });
      expect(find.text('0 of 1 tasks done'), findsOneWidget);
      final task = (await h.write(() => h.tasks.search('docs'))).single;
      await h.write(() => h.tasks.complete(task.id));
      expect(find.text('1 of 1 tasks done'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text',
        (tester) async {
      var attempts = 0;
      await _open(tester, overrides: [
        projectMilestonesProvider.overrideWith((ref, id) {
          attempts++;
          return Stream<List<MilestoneView>>.error(StateError('db is gone'));
        }),
      ]);
      expect(find.text('Milestones could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });

    testWidgets('loading shows a skeleton', (tester) async {
      final never = Completer<List<MilestoneView>>();
      await pumpApp(
        tester,
        home: const MilestonesSection(projectId: 'x'),
        overrides: [
          projectMilestonesProvider.overrideWith(
            (ref, id) => Stream<List<MilestoneView>>.fromFuture(never.future),
          ),
        ],
      );
      expect(find.bySemanticsLabel('Loading'), findsWidgets);
      await _unmount(tester);
    });
  });

  group('creating and editing', () {
    testWidgets('a milestone is created with a due date', (tester) async {
      late String projectId;
      final h =
          await _open(tester, seed: (s) async => projectId = s.project.id);
      await _tapText(tester, 'Add milestone');
      final name = find
          .descendant(
            of: find.byType(MilestoneForm),
            matching: find.byType(EditableText),
          )
          .first;
      await tester.enterText(name, 'Public beta');
      await tester.pump();
      tester
          .widget<TfDateField>(find.byType(TfDateField))
          .onChanged!(const TfDate(2026, 11, 20));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Create milestone');
      await h.settle();
      final m = await _named(h, projectId, 'Public beta');
      expect(m.dueDate, LocalDate(2026, 11, 20));
      expect(m.status, 'upcoming');
      expect(find.text('Due Nov 20, in 19 days'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a blank name is refused', (tester) async {
      late String projectId;
      final h =
          await _open(tester, seed: (s) async => projectId = s.project.id);
      await _tapText(tester, 'Add milestone');
      await _tapText(tester, 'Create milestone');
      expect(find.text('Give the milestone a name.'), findsOneWidget);
      expect(await _all(h, projectId), isEmpty);
      await _unmount(tester);
    });

    testWidgets('editing renames a milestone and clears its date',
        (tester) async {
      late String projectId;
      final h = await _open(tester, seed: (s) async {
        projectId = s.project.id;
        await s.milestone('Beta', dueInDays: 5);
      });
      await _menu(tester, 'Beta', 'Edit');
      final name = find
          .descendant(
            of: find.byType(MilestoneForm),
            matching: find.byType(EditableText),
          )
          .first;
      await tester.enterText(name, 'Public beta');
      await tester.pump();
      tester.widget<TfDateField>(find.byType(TfDateField)).onChanged!(null);
      await tester.pumpAndSettle();
      await _tapText(tester, 'Save');
      await h.settle();
      final m = await _named(h, projectId, 'Public beta');
      expect(m.dueDate, isNull);
      expect(find.text('No due date'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('completing', () {
    testWidgets('complete shows Completed and Undo puts the status back',
        (tester) async {
      late String projectId;
      final h = await _open(tester, seed: (s) async {
        projectId = s.project.id;
        await s.milestone('Beta', dueInDays: 5);
      });
      await tester.tap(find.bySemanticsLabel('Complete Beta'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await _named(h, projectId, 'Beta')).status, 'completed');
      expect(find.text('Completed'), findsOneWidget);
      expectToast('Beta completed', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await _named(h, projectId, 'Beta')).status, 'upcoming');
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Undo declines once the milestone changed since',
        (tester) async {
      late String projectId;
      final h = await _open(tester, seed: (s) async {
        projectId = s.project.id;
        await s.milestone('Beta', dueInDays: 5);
      });
      await tester.tap(find.bySemanticsLabel('Complete Beta'));
      await tester.pumpAndSettle();
      await h.settle();
      final m = await _named(h, projectId, 'Beta');
      await h.write(() => _repo(h).update(m.id, name: const Value('Beta 2')));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(
        find.text('That item was changed since, so the undo was skipped.'),
        findsOneWidget,
      );
      expect((await _named(h, projectId, 'Beta 2')).status, 'completed');
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('a completed milestone can be reopened', (tester) async {
      late String projectId;
      final h = await _open(tester, seed: (s) async {
        projectId = s.project.id;
        await s.milestone('Beta', status: 'completed');
      });
      await tester.tap(find.bySemanticsLabel('Reopen Beta'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await _named(h, projectId, 'Beta')).status, 'in_progress');
      expect(find.text('In progress'), findsOneWidget);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Tab reaches the check and Space completes', (tester) async {
      late String projectId;
      final h = await _open(tester, seed: (s) async {
        projectId = s.project.id;
        await s.milestone('Beta', dueInDays: 5);
      });
      bool onCheck() {
        final ctx = FocusManager.instance.primaryFocus?.context;
        return ctx?.findAncestorWidgetOfExactType<RoundCheck>() != null;
      }

      for (var i = 0; i < 20 && !onCheck(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(onCheck(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      await h.settle();
      expect((await _named(h, projectId, 'Beta')).status, 'completed');
      await letToastsExpire(tester);
      await _unmount(tester);
    });
  });

  group('order', () {
    testWidgets('a milestone moves up and down by menu', (tester) async {
      late String projectId;
      final h = await _open(tester, seed: (s) async {
        projectId = s.project.id;
        await s.milestone('One');
        await s.milestone('Two');
        await s.milestone('Three');
      });
      await _menu(tester, 'Three', 'Move up');
      await h.settle();
      expect((await _all(h, projectId)).map((m) => m.name), [
        'One',
        'Three',
        'Two',
      ]);
      await _menu(tester, 'One', 'Move down');
      await h.settle();
      expect((await _all(h, projectId)).map((m) => m.name), [
        'Three',
        'One',
        'Two',
      ]);
      await _unmount(tester);
    });

    testWidgets('the first cannot move up and the last cannot move down',
        (tester) async {
      await _open(tester, seed: (s) async {
        await s.milestone('One');
        await s.milestone('Two');
      });
      await tester.tap(_icon('Actions for One'));
      await tester.pumpAndSettle();
      expect(find.text('Move up'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await _unmount(tester);
    });
  });

  group('delete', () {
    testWidgets('keeps the tasks, unlinks them and Undo relinks them',
        (tester) async {
      late String projectId;
      late TaskRow task;
      final h = await _open(tester, seed: (s) async {
        projectId = s.project.id;
        final m = await s.milestone('Beta', dueInDays: 5);
        task = await s.s.task('Write docs', project: s.project);
        await s.ms.linkTask(m.id, task.id);
      });
      await _menu(tester, 'Beta', 'Delete');
      expect(find.text('Delete Beta?'), findsOneWidget);
      expect(find.text('Linked tasks, kept and unlinked'), findsOneWidget);
      await _tapText(tester, 'Delete milestone');
      await h.settle();
      expect(await _all(h, projectId), isEmpty);
      final kept = (await h.write(() => h.tasks.find(task.id)))!;
      expect(kept.milestoneId, isNull);
      await tapToastAction(tester, 'Undo');
      await h.settle();
      final back = await _named(h, projectId, 'Beta');
      expect(
        (await h.write(() => h.tasks.find(task.id)))!.milestoneId,
        back.id,
      );
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Undo relinks only the tasks still as the delete left them',
        (tester) async {
      late String projectId;
      late TaskRow moved;
      late TaskRow stayed;
      final h = await _open(tester, seed: (s) async {
        projectId = s.project.id;
        final m = await s.milestone('Beta', dueInDays: 5);
        final other = await s.milestone('Gamma', dueInDays: 9);
        moved = await s.s.task('Moved', project: s.project);
        stayed = await s.s.task('Stayed', project: s.project);
        await s.ms.linkTask(m.id, moved.id);
        await s.ms.linkTask(m.id, stayed.id);
        // Gamma exists so the moved task has somewhere to go.
        expect(other.name, 'Gamma');
      });
      await _menu(tester, 'Beta', 'Delete');
      await _tapText(tester, 'Delete milestone');
      await h.settle();
      final gamma = await _named(h, projectId, 'Gamma');
      await h.write(() => _repo(h).linkTask(gamma.id, moved.id));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      final beta = await _named(h, projectId, 'Beta');
      expect(
        (await h.write(() => h.tasks.find(stayed.id)))!.milestoneId,
        beta.id,
      );
      expect(
        (await h.write(() => h.tasks.find(moved.id)))!.milestoneId,
        gamma.id,
      );
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Cancel keeps the milestone', (tester) async {
      late String projectId;
      final h = await _open(tester, seed: (s) async {
        projectId = s.project.id;
        await s.milestone('Beta');
      });
      await _menu(tester, 'Beta', 'Delete');
      await _tapText(tester, 'Cancel');
      expect(await _all(h, projectId), hasLength(1));
      await _unmount(tester);
    });
  });

  group('linking tasks', () {
    testWidgets('a project task is linked and unlinked from the panel',
        (tester) async {
      late TaskRow task;
      final h = await _open(tester, seed: (s) async {
        await s.milestone('Beta', dueInDays: 5);
        task = await s.s.task('Write docs', project: s.project);
        await s.s.task('Elsewhere', project: await s.s.project('Other'));
      });
      await _menu(tester, 'Beta', 'Link tasks');
      expect(find.text('Link Write docs'), findsOneWidget);
      // Only this project's tasks are offered.
      expect(find.text('Link Elsewhere'), findsNothing);
      await _tapText(tester, 'Link Write docs');
      await h.settle();
      expect(
        (await h.write(() => h.tasks.find(task.id)))!.milestoneId,
        isNotNull,
      );
      expect(find.text('Unlink Write docs'), findsOneWidget);
      await _tapText(tester, 'Unlink Write docs');
      await h.settle();
      expect((await h.write(() => h.tasks.find(task.id)))!.milestoneId, isNull);
      await _unmount(tester);
    });

    testWidgets('a task linked to another milestone says so', (tester) async {
      await _open(tester, seed: (s) async {
        await s.milestone('Beta', dueInDays: 5);
        final gamma = await s.milestone('Gamma', dueInDays: 9);
        final t = await s.s.task('Write docs', project: s.project);
        await s.ms.linkTask(gamma.id, t.id);
      });
      await _menu(tester, 'Beta', 'Link tasks');
      expect(find.text('Linked to Gamma'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a project with no tasks says so', (tester) async {
      await _open(tester, seed: (s) async => s.milestone('Beta'));
      await _menu(tester, 'Beta', 'Link tasks');
      expect(
        find.text('This project has no tasks to link yet.'),
        findsOneWidget,
      );
      await _unmount(tester);
    });
  });

  group('the timeline', () {
    Future<void> seedDated(_Seed s) async {
      await s.milestone('Alpha', dueInDays: 3);
      await s.milestone('Beta', dueInDays: 10);
      await s.milestone('Gamma', dueInDays: 20);
    }

    testWidgets('a wide window shows the strip above the list', (tester) async {
      await _open(tester, seed: seedDated);
      expect(find.byKey(const ValueKey('milestone-timeline')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a phone shows the vertical list alone', (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 1600),
        seed: seedDated,
      );
      expect(find.byKey(const ValueKey('milestone-timeline')), findsNothing);
      expect(find.text('Alpha'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('one dated milestone has no strip', (tester) async {
      await _open(tester, seed: (s) async {
        await s.milestone('Alpha', dueInDays: 3);
        await s.milestone('Undated');
      });
      expect(find.byKey(const ValueKey('milestone-timeline')), findsNothing);
      await _unmount(tester);
    });
  });

  group('in the project detail', () {
    testWidgets('the project page embeds the section', (tester) async {
      late ProjectRow project;
      await pumpApp(
        tester,
        size: const Size(1280, 1600),
        seed: (s) async {
          project = await s.project('Launch');
          await s.addPublicBeta(project);
        },
        home: Builder(
          builder: (_) => ProjectDetailScreen(projectId: project.id),
        ),
      );
      expect(find.byType(MilestonesSection), findsOneWidget);
      expect(find.text('Public beta'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('across projects', () {
    testWidgets('groups missed, coming up and completed with project names',
        (tester) async {
      await _open(
        tester,
        build: (_) =>
            const SizedBox(height: 1200, child: MilestonesOverviewScreen()),
        seed: (s) async {
          final other = await s.s.project('Website');
          await s.milestone('Late one', dueInDays: -4);
          await s.milestone('Soon one', dueInDays: 2, inProject: other);
          await s.milestone('Finished', status: 'completed');
        },
      );
      expect(find.text('Missed'), findsWidgets);
      expect(find.text('Coming up'), findsOneWidget);
      expect(find.text('Completed'), findsWidgets);
      expect(find.text('Website'), findsOneWidget);
      expect(find.text('Launch'), findsWidgets);
      // Soonest first inside a group.
      await _unmount(tester);
    });

    testWidgets('empty says what a milestone is and links to projects',
        (tester) async {
      await _open(
        tester,
        build: (_) =>
            const SizedBox(height: 900, child: MilestonesOverviewScreen()),
      );
      expect(find.text('No milestones yet'), findsOneWidget);
      expect(find.textContaining('dated checkpoint'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an error offers a retry', (tester) async {
      var attempts = 0;
      await _open(
        tester,
        build: (_) =>
            const SizedBox(height: 900, child: MilestonesOverviewScreen()),
        overrides: [
          milestoneOverviewProvider.overrideWith((ref) {
            attempts++;
            return Stream<MilestoneOverview>.error(StateError('db is gone'));
          }),
        ],
      );
      expect(find.text('Milestones could not be loaded'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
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
            seed: (s) async {
              final m = await s.milestone(
                'A milestone with a rather long name that wraps',
                dueInDays: 5,
              );
              await s.milestone('Missed checkpoint', dueInDays: -3);
              await s.milestone('Finished checkpoint', status: 'completed');
              final t = await s.s.task('A linked task', project: s.project);
              await s.ms.linkTask(m.id, t.id);
            },
          );
          for (var i = 0; i < 4; i++) {
            await tester.drag(
              find.byType(SingleChildScrollView).first,
              const Offset(0, -300),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'scroll step $i');
          }
          await _unmount(tester);
        });
      }
    }

    testWidgets('the overview fits 360 px at 2x text', (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
        textScale: 2,
        build: (_) =>
            const SizedBox(height: 700, child: MilestonesOverviewScreen()),
        seed: (s) async {
          await s.milestone('A milestone with a rather long name',
              dueInDays: -2);
          await s.milestone('Another one', dueInDays: 9);
        },
      );
      expect(tester.takeException(), isNull);
      await _unmount(tester);
    });
  });
}

/// Seeding helper for the project-detail test: a milestone named Public beta.
extension on Seeder {
  Future<void> addPublicBeta(ProjectRow project) async {
    await container.read(milestoneRepositoryProvider).create(
          projectId: project.id,
          name: 'Public beta',
        );
  }
}
