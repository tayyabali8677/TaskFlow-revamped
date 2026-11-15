/// The real route tree, mounted with the real shell and screens.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/core/routes/unavailable_route_state.dart';
import 'package:taskflow/src/features/areas/areas_screen.dart';
import 'package:taskflow/src/features/goals/goals_screen.dart';
import 'package:taskflow/src/features/inbox/inbox_screen.dart';
import 'package:taskflow/src/features/milestones/milestones_overview_screen.dart';
import 'package:taskflow/src/features/projects/projects_screen.dart';
import 'package:taskflow/src/features/search/search_screen.dart';
import 'package:taskflow/src/features/tags/tags_screen.dart';
import 'package:taskflow/src/features/wellness/gratitude_screen.dart';
import 'package:taskflow/src/features/wellness/mood_screen.dart';
import 'package:taskflow/src/features/wellness/sleep_screen.dart';
import 'package:taskflow/src/features/wellness/water_steps_screen.dart';
import 'package:taskflow/src/features/wellness/wellbeing_report_screen.dart';
import 'package:taskflow/src/features/wellness/wellness_hub_screen.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:taskflow/src/shell/app_shell.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/pump_app.dart';

/// A widget test that unmounts the app at the end, so Drift's stream-cleanup
/// timers (the real screens watch the database) are not left pending.
void _test(String description, Future<void> Function(WidgetTester) body) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });
}

/// The harness of the test being run, so navigation helpers can let Drift's
/// streams deliver: the Tasks list shows an endlessly animating skeleton
/// until its first rows arrive, which would make `pumpAndSettle` time out.
AppHarness? _harness;

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await _harness?.settle();
  await tester.pumpAndSettle();
}

/// A well-formed id no row has.
const _ghost = '018f3c1e-0000-7000-8000-000000000001';

/// The router plus the ids of one seeded task and one seeded project.
class _Ctx {
  _Ctx(this.router, this.app, this.taskId, this.projectId);

  final GoRouter router;
  final AppHarness app;
  final String taskId;
  final String projectId;

  /// Enters [location] the way a platform deep link does.
  Future<void> link(WidgetTester tester, String location) async {
    router.go(location);
    await _settle(tester);
  }
}

Future<_Ctx> _open(
  WidgetTester tester, {
  String at = '/today',
  TfPlatformKind platform = TfPlatformKind.desktop,
}) async {
  final router = buildAppRouter(initialLocation: at);
  addTearDown(router.dispose);
  late String taskId;
  late String projectId;
  final app = await pumpApp(
    tester,
    router: router,
    platform: platform,
    size: platform == TfPlatformKind.android
        ? const Size(390, 800)
        : const Size(1280, 800),
    seed: (s) async {
      final project = await s.project('Launch');
      projectId = project.id;
      taskId = (await s.task('Ship it', project: project)).id;
    },
  );
  _harness = app;
  return _Ctx(router, app, taskId, projectId);
}

String _location(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.toString();

TfDestination _destination(WidgetTester tester) {
  final shell = tester.widget<AppShell>(find.byType(AppShell));
  return TfDestination.values[shell.navigationShell.currentIndex];
}

Future<void> _push(WidgetTester tester, AppRoute route) async {
  route.push<void>(tester.element(find.byType(AppShell)));
  await _settle(tester);
}

/// The system back button (Android hardware back or gesture).
Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await _settle(tester);
}

Future<void> _go(WidgetTester tester, AppRoute route) async {
  route.go(tester.element(find.byType(AppShell)));
  await _settle(tester);
}

Finder _taskDetail(String id) => find.byKey(ValueKey('task-detail:$id'));
Finder _projectDetail(String id) => find.byKey(ValueKey('project-detail:$id'));
final _unavailable = find.byType(UnavailableRouteState);

void main() {
  group('every P1 route resolves inside the shell', () {
    final table = <String, (Finder Function(), TfDestination)>{
      '/tasks': (() => find.byType(TasksScreen), TfDestination.tasks),
      '/inbox': (() => find.byType(InboxScreen), TfDestination.inbox),
      '/projects': (() => find.byType(ProjectsScreen), TfDestination.projects),
      '/areas': (() => find.byType(AreasScreen), TfDestination.projects),
      // 'a-1' is not a well-formed id, so the real screen says it is gone.
      '/areas/a-1': (
        () => find.byType(UnavailableRouteState),
        TfDestination.projects
      ),
      '/tags': (() => find.byType(TagsScreen), TfDestination.projects),
      '/recurrence': (
        () => find.byKey(const ValueKey('recurrence')),
        TfDestination.tasks
      ),
      '/logbook': (
        () => find.byKey(const ValueKey('logbook')),
        TfDestination.tasks
      ),
      '/schedule': (
        () => find.byKey(const ValueKey('schedule')),
        TfDestination.tasks
      ),
      '/milestones': (
        () => find.byType(MilestonesOverviewScreen),
        TfDestination.projects
      ),
      '/goals': (() => find.byType(GoalsScreen), TfDestination.habits),
      '/wellness': (() => find.byType(WellnessHubScreen), TfDestination.habits),
      '/wellness/mood': (() => find.byType(MoodScreen), TfDestination.habits),
      '/wellness/sleep': (() => find.byType(SleepScreen), TfDestination.habits),
      '/wellness/gratitude': (
        () => find.byType(GratitudeScreen),
        TfDestination.habits
      ),
      '/wellness/water': (
        () => find.byType(WaterStepsScreen),
        TfDestination.habits
      ),
      '/wellness/report': (
        () => find.byType(WellbeingReportScreen),
        TfDestination.habits
      ),
    };

    for (final entry in table.entries) {
      _test(entry.key, (tester) async {
        final ctx = await _open(tester, at: entry.key);
        final (screen, destination) = entry.value;

        expect(_location(ctx.router), entry.key);
        expect(_destination(tester), destination);
        // The sidebar is still there: a deep link does not lose the chrome.
        expect(find.byType(TfNavItem), findsWidgets);
        expect(screen(), findsOneWidget);
      });
    }

    _test('/tasks/:id for a real task', (tester) async {
      final ctx = await _open(tester);
      await ctx.link(tester, TaskDetailRoute(ctx.taskId).location);
      expect(_destination(tester), TfDestination.tasks);
      expect(_taskDetail(ctx.taskId), findsOneWidget);
      expect(find.byType(TfNavItem), findsWidgets);
    });

    _test('/projects/:id for a real project', (tester) async {
      final ctx = await _open(tester);
      await ctx.link(tester, ProjectDetailRoute(ctx.projectId).location);
      expect(_destination(tester), TfDestination.projects);
      expect(_projectDetail(ctx.projectId), findsOneWidget);
    });

    _test('/ redirects to Today', (tester) async {
      final ctx = await _open(tester, at: '/');
      expect(_location(ctx.router), '/today');
    });

    for (final path in ['/capture', '/palette']) {
      _test(
          '$path is not a route: capture and the command palette are '
          'overlays', (tester) async {
        await _open(tester, at: path);
        expect(find.byType(RouteNotFoundScreen), findsOneWidget);
      });
    }

    _test('/search?q= opens the full results screen with that query',
        (tester) async {
      final ctx = await _open(tester, at: '/search?q=tulips');
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(find.byType(RouteNotFoundScreen), findsNothing);
      expect(
        tester.widget<SearchScreen>(find.byType(SearchScreen)).initialQuery,
        'tulips',
      );
      expect(_location(ctx.router), '/search?q=tulips');
    });

    _test('an unknown path shows the not-found page', (tester) async {
      await _open(tester, at: '/tasks/a/b/c');
      expect(find.byType(RouteNotFoundScreen), findsOneWidget);
    });
  });

  group('detail routes with a bad id show "no longer available"', () {
    for (final bad in [
      'abc',
      'not-a-uuid',
      "' OR 1=1 --",
      '018f3c1e-0000-7000-8000-00000000000g',
      '..%2Fetc',
    ]) {
      _test('task: malformed "$bad"', (tester) async {
        final ctx = await _open(tester);
        await ctx.link(tester, TaskDetailRoute(bad).location);
        expect(_unavailable, findsOneWidget);
        expect(find.byType(RouteNotFoundScreen), findsNothing);
        expect(find.text('This is no longer available'), findsOneWidget);
      });
    }

    _test('task: well-formed but no such row', (tester) async {
      final ctx = await _open(tester);
      await ctx.link(tester, const TaskDetailRoute(_ghost).location);
      expect(_unavailable, findsOneWidget);
      expect(_taskDetail(_ghost), findsNothing);
    });

    _test('task: deleted (tombstoned) after it was open', (tester) async {
      final ctx = await _open(tester);
      await ctx.link(tester, TaskDetailRoute(ctx.taskId).location);
      expect(_taskDetail(ctx.taskId), findsOneWidget);

      await ctx.app.write(() => ctx.app.tasks.delete(ctx.taskId));

      expect(_unavailable, findsOneWidget);
      expect(_taskDetail(ctx.taskId), findsNothing);
    });

    _test('task: an upper-case id still finds its row', (tester) async {
      final ctx = await _open(tester);
      await ctx.link(
        tester,
        TaskDetailRoute(ctx.taskId.toUpperCase()).location,
      );
      expect(_taskDetail(ctx.taskId), findsOneWidget);
    });

    _test('task: the button goes to the Tasks list', (tester) async {
      final ctx = await _open(tester);
      await ctx.link(tester, const TaskDetailRoute('abc').location);
      await tester.tap(find.text('Go to Tasks'));
      await _settle(tester);
      expect(_location(ctx.router), '/tasks');
    });

    _test('project: malformed, unknown and deleted', (tester) async {
      final ctx = await _open(tester);
      await ctx.link(tester, const ProjectDetailRoute('abc').location);
      expect(_unavailable, findsOneWidget);

      await ctx.link(tester, const ProjectDetailRoute(_ghost).location);
      expect(_unavailable, findsOneWidget);

      await ctx.link(tester, ProjectDetailRoute(ctx.projectId).location);
      expect(_projectDetail(ctx.projectId), findsOneWidget);
      await ctx.app.write(() => ctx.app.projects.delete(ctx.projectId));
      expect(_unavailable, findsOneWidget);
    });

    _test('project: the button goes to the Projects list', (tester) async {
      final ctx = await _open(tester);
      await ctx.link(tester, const ProjectDetailRoute('abc').location);
      await tester.tap(find.text('Go to Projects'));
      await tester.pumpAndSettle();
      expect(_location(ctx.router), '/projects');
    });
  });

  group('deep links', () {
    _test(
        '/tasks/:id opens the detail while the shell is on another '
        'tab', (tester) async {
      final ctx = await _open(tester, at: '/inbox');
      expect(_destination(tester), TfDestination.inbox);

      await _go(tester, TaskDetailRoute(ctx.taskId));

      expect(_location(ctx.router), '/tasks/${ctx.taskId}');
      expect(_destination(tester), TfDestination.tasks);
      expect(_taskDetail(ctx.taskId), findsOneWidget);
    });

    _test('a task detail link opens on Android with the bottom bar',
        (tester) async {
      final ctx = await _open(tester, platform: TfPlatformKind.android);
      await ctx.link(tester, TaskDetailRoute(ctx.taskId).location);
      expect(_taskDetail(ctx.taskId), findsOneWidget);
      expect(find.byKey(const ValueKey('bottom-tasks')), findsOneWidget);
    });

    _test('the query of /tasks survives into the state', (tester) async {
      final ctx = await _open(tester, at: '/tasks?view=someday&tag=t1');
      final state = ctx.router.routerDelegate.currentConfiguration;
      expect(state.uri.queryParameters, {'view': 'someday', 'tag': 't1'});
    });
  });

  group('branch state', () {
    _test('a detail page is kept when the user switches tabs and back',
        (tester) async {
      final ctx = await _open(tester);
      await ctx.link(tester, ProjectDetailRoute(ctx.projectId).location);
      final shell = tester.widget<AppShell>(find.byType(AppShell));

      shell.navigationShell.goBranch(TfDestination.today.index);
      await tester.pumpAndSettle();
      expect(_location(ctx.router), '/today');

      shell.navigationShell.goBranch(TfDestination.projects.index);
      await tester.pumpAndSettle();
      expect(_location(ctx.router), '/projects/${ctx.projectId}');
    });

    _test('Areas and Tags share the Projects branch', (tester) async {
      await _open(tester, at: '/projects');
      await _go(tester, const TagsRoute());
      expect(_destination(tester), TfDestination.projects);
      await _go(tester, const AreasRoute('a-1'));
      expect(_destination(tester), TfDestination.projects);
    });
  });

  group('back', () {
    _test('Android: back from a detail returns to its list, then Today',
        (tester) async {
      final ctx = await _open(
        tester,
        at: '/tasks',
        platform: TfPlatformKind.android,
      );
      // Open the detail as a push from the list, the way a row tap does.
      await _push(tester, TaskDetailRoute(ctx.taskId));
      expect(_taskDetail(ctx.taskId), findsOneWidget);

      await _back(tester);
      expect(_taskDetail(ctx.taskId), findsNothing);
      expect(_location(ctx.router), '/tasks');

      await _back(tester);
      expect(_location(ctx.router), '/today');
    });

    _test(
        'Android: back from a deep-linked detail goes to Today, not '
        'out of the app', (tester) async {
      final ctx = await _open(tester, platform: TfPlatformKind.android);
      await ctx.link(tester, TaskDetailRoute(ctx.taskId).location);
      // The list sits under a deep-linked detail, so back reveals it first.
      await _back(tester);
      expect(_location(ctx.router), '/tasks');
      await _back(tester);
      expect(_location(ctx.router), '/today');
    });

    _test('Android: back from Tags returns to the screen that opened it',
        (tester) async {
      final ctx = await _open(
        tester,
        at: '/projects',
        platform: TfPlatformKind.android,
      );
      await _push(tester, const TagsRoute());
      expect(find.byType(TagsScreen), findsOneWidget);

      await _back(tester);
      expect(find.byType(TagsScreen), findsNothing);
      expect(_location(ctx.router), '/projects');
    });

    _test('goBackOr pops what was pushed', (tester) async {
      final ctx = await _open(tester, at: '/tasks');
      await _push(tester, TaskDetailRoute(ctx.taskId));
      goBackOr(tester.element(find.byType(AppShell)), const InboxRoute());
      await tester.pumpAndSettle();
      expect(_taskDetail(ctx.taskId), findsNothing);
      expect(_destination(tester), TfDestination.tasks);
    });

    _test(
        'goBackOr falls back when there is nothing to pop (a deep '
        'link to a top-level route)', (tester) async {
      final ctx = await _open(tester, at: '/tags');
      goBackOr(tester.element(find.byType(AppShell)), const ProjectsRoute());
      await tester.pumpAndSettle();
      expect(_location(ctx.router), '/projects');
    });
  });
}
