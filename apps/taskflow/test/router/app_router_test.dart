/// The real route tree, mounted with the real shell and screens.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:taskflow/src/shell/app_shell.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/pump_app.dart';

Future<GoRouter> _open(
  WidgetTester tester, {
  String at = '/today',
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size? size,
}) async {
  final router = buildAppRouter(initialLocation: at);
  addTearDown(router.dispose);
  await pumpApp(
    tester,
    router: router,
    platform: platform,
    size: size ??
        (platform == TfPlatformKind.android
            ? const Size(390, 800)
            : const Size(1280, 800)),
  );
  return router;
}

String _location(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.toString();

TfDestination _destination(WidgetTester tester) {
  final shell = tester.widget<AppShell>(find.byType(AppShell));
  return TfDestination.values[shell.navigationShell.currentIndex];
}

Future<void> _push(WidgetTester tester, AppRoute route) async {
  route.push<void>(tester.element(find.byType(AppShell)));
  await tester.pumpAndSettle();
}

/// The system back button (Android hardware back or gesture).
Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _go(WidgetTester tester, GoRouter router, AppRoute route) async {
  route.go(tester.element(find.byType(AppShell)));
  await tester.pumpAndSettle();
}

void main() {
  group('every P1 route resolves inside the shell', () {
    final table = <String, (String, TfDestination)>{
      '/tasks': ('Tasks', TfDestination.tasks),
      '/tasks/t-1': ('task-detail:t-1', TfDestination.tasks),
      '/inbox': ('Inbox', TfDestination.inbox),
      '/projects': ('Projects', TfDestination.projects),
      '/projects/p-1': ('project-detail:p-1', TfDestination.projects),
      '/areas': ('areas:', TfDestination.projects),
      '/areas/a-1': ('areas:a-1', TfDestination.projects),
      '/tags': ('tags', TfDestination.projects),
      '/recurrence': ('recurrence', TfDestination.tasks),
    };

    for (final entry in table.entries) {
      testWidgets(entry.key, (tester) async {
        final router = await _open(tester, at: entry.key);
        final (marker, destination) = entry.value;

        expect(_location(router), entry.key);
        expect(_destination(tester), destination);
        // The sidebar is still there: a deep link does not lose the chrome.
        expect(find.byType(TfNavItem), findsWidgets);
        if (marker.contains(':') ||
            marker == 'tags' ||
            marker == 'recurrence') {
          expect(find.byKey(ValueKey(marker)), findsOneWidget);
        } else {
          expect(find.byKey(ValueKey(destination)), findsOneWidget);
        }
      });
    }

    testWidgets('/ redirects to Today', (tester) async {
      final router = await _open(tester, at: '/');
      expect(_location(router), '/today');
    });

    for (final path in ['/capture', '/search', '/palette']) {
      testWidgets(
          '$path is not a route: capture and the command palette are '
          'overlays', (tester) async {
        await _open(tester, at: path);
        expect(find.byType(RouteNotFoundScreen), findsOneWidget);
      });
    }

    testWidgets('an unknown path shows the not-found page', (tester) async {
      await _open(tester, at: '/tasks/a/b/c');
      expect(find.byType(RouteNotFoundScreen), findsOneWidget);
    });
  });

  group('deep links', () {
    testWidgets(
        '/tasks/:id opens the detail while the shell is on another '
        'tab', (tester) async {
      final router = await _open(tester, at: '/inbox');
      expect(_destination(tester), TfDestination.inbox);

      await _go(tester, router, const TaskDetailRoute('abc'));

      expect(_location(router), '/tasks/abc');
      expect(_destination(tester), TfDestination.tasks);
      expect(find.byKey(const ValueKey('task-detail:abc')), findsOneWidget);
    });

    testWidgets('an encoded id reaches the screen decoded', (tester) async {
      await _open(tester, at: const TaskDetailRoute('a/b c').location);
      expect(find.byKey(const ValueKey('task-detail:a/b c')), findsOneWidget);
    });

    testWidgets('a task detail link opens on Android with the bottom bar',
        (tester) async {
      await _open(
        tester,
        at: const TaskDetailRoute('abc').location,
        platform: TfPlatformKind.android,
      );
      expect(find.byKey(const ValueKey('task-detail:abc')), findsOneWidget);
      expect(find.byKey(const ValueKey('bottom-tasks')), findsOneWidget);
    });

    testWidgets('the query of /tasks survives into the state', (tester) async {
      final router = await _open(tester, at: '/tasks?view=someday&tag=t1');
      final state = router.routerDelegate.currentConfiguration;
      expect(state.uri.queryParameters, {'view': 'someday', 'tag': 't1'});
    });
  });

  group('branch state', () {
    testWidgets('a detail page is kept when the user switches tabs and back',
        (tester) async {
      final router = await _open(tester, at: '/projects/p-1');
      final shell = tester.widget<AppShell>(find.byType(AppShell));

      shell.navigationShell.goBranch(TfDestination.today.index);
      await tester.pumpAndSettle();
      expect(_location(router), '/today');

      shell.navigationShell.goBranch(TfDestination.projects.index);
      await tester.pumpAndSettle();
      expect(_location(router), '/projects/p-1');
    });

    testWidgets('Areas and Tags share the Projects branch', (tester) async {
      final router = await _open(tester, at: '/projects');
      await _go(tester, router, const TagsRoute());
      expect(_destination(tester), TfDestination.projects);
      await _go(tester, router, const AreasRoute('a-1'));
      expect(_destination(tester), TfDestination.projects);
    });
  });

  group('back', () {
    testWidgets('Android: back from a detail returns to its list, then Today',
        (tester) async {
      final router = await _open(
        tester,
        at: '/tasks',
        platform: TfPlatformKind.android,
      );
      // Open the detail as a push from the list, the way a row tap does.
      await _push(tester, const TaskDetailRoute('abc'));
      expect(find.byKey(const ValueKey('task-detail:abc')), findsOneWidget);

      await _back(tester);
      expect(find.byKey(const ValueKey('task-detail:abc')), findsNothing);
      expect(_location(router), '/tasks');

      await _back(tester);
      expect(_location(router), '/today');
    });

    testWidgets(
        'Android: back from a deep-linked detail goes to Today, not '
        'out of the app', (tester) async {
      final router = await _open(
        tester,
        at: '/tasks/abc',
        platform: TfPlatformKind.android,
      );
      // The list sits under a deep-linked detail, so back reveals it first.
      await _back(tester);
      expect(_location(router), '/tasks');
      await _back(tester);
      expect(_location(router), '/today');
    });

    testWidgets('Android: back from Tags returns to the screen that opened it',
        (tester) async {
      final router = await _open(
        tester,
        at: '/projects',
        platform: TfPlatformKind.android,
      );
      await _push(tester, const TagsRoute());
      expect(find.byKey(const ValueKey('tags')), findsOneWidget);

      await _back(tester);
      expect(find.byKey(const ValueKey('tags')), findsNothing);
      expect(_location(router), '/projects');
    });

    testWidgets('goBackOr pops what was pushed', (tester) async {
      await _open(tester, at: '/tasks');
      await _push(tester, const TaskDetailRoute('abc'));
      goBackOr(tester.element(find.byType(AppShell)), const InboxRoute());
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('task-detail:abc')), findsNothing);
      expect(_destination(tester), TfDestination.tasks);
    });

    testWidgets(
        'goBackOr falls back when there is nothing to pop (a deep '
        'link to a top-level route)', (tester) async {
      final router = await _open(tester, at: '/tags');
      goBackOr(tester.element(find.byType(AppShell)), const ProjectsRoute());
      await tester.pumpAndSettle();
      expect(_location(router), '/projects');
    });
  });
}
