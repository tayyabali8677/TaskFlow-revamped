import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/app.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/analytics/analytics_screen.dart';
import 'package:taskflow/src/features/automations/automations_screen.dart';
import 'package:taskflow/src/features/finance/finance_screen.dart';
import 'package:taskflow/src/features/focus/focus_screen.dart';
import 'package:taskflow/src/features/notes/notes_screen.dart';
import 'package:taskflow/src/features/projects/projects_screen.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:taskflow/src/features/today/today_screen.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/features/inbox/inbox_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/shell/android_shell.dart';
import 'package:taskflow/src/shell/desktop_shell.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

/// Lets Drift's timer-driven streams deliver, then settles. The Tasks list
/// shows an endlessly animating skeleton until its first rows arrive, which
/// would make a bare `pumpAndSettle` time out.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

Future<GoRouter> pumpApp(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  String initialLocation = '/today',
}) async {
  final router = buildAppRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  // Today reads real data, so give it a working in-memory database.
  final db = TaskFlowDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        // A fixed date, so no midnight-rollover timer is left pending.
        todayProvider.overrideWithValue(LocalDate(2026, 11, 1)),
        platformKindProvider.overrideWithValue(platform),
        appRouterProvider.overrideWithValue(router),
        notificationSchedulerProvider
            .overrideWithValue(FakeNotificationScheduler()),
      ],
      child: const TaskFlowApp(),
    ),
  );
  await _settle(tester);
  return router;
}

/// A widget test that unmounts the app at the end, so Drift's stream-cleanup
/// timers (Today watches the database) are not left pending.
void _test(String description, Future<void> Function(WidgetTester) body) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });
}

void main() {
  _test('starts on Today', (tester) async {
    await pumpApp(tester);
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  _test('go(/finance) shows the finance overview', (tester) async {
    final router = await pumpApp(tester);

    router.go('/finance');
    await _settle(tester);

    expect(find.byType(FinanceScreen), findsOneWidget);
    // No accounts yet: the overview leads to creating one.
    expect(find.text('Add your first account'), findsOneWidget);
  });

  _test('all 12 destinations resolve to their own screen', (
    tester,
  ) async {
    final router = await pumpApp(tester);
    expect(TfDestination.values, hasLength(12));

    for (final destination in TfDestination.values) {
      router.go(destinationPath(destination));
      await _settle(tester);

      // Projects and Tasks are real screens now; the rest are still placeholders keyed
      // by their destination.
      final screen = switch (destination) {
        TfDestination.projects => find.byType(ProjectsScreen),
        TfDestination.tasks => find.byType(TasksScreen),
        TfDestination.inbox => find.byType(InboxScreen),
        TfDestination.focus => find.byType(FocusScreen),
        TfDestination.notes => find.byType(NotesScreen),
        TfDestination.finance => find.byType(FinanceScreen),
        TfDestination.analytics => find.byType(AnalyticsScreen),
        TfDestination.automations => find.byType(AutomationsScreen),
        _ => find.byKey(ValueKey(destination)),
      };
      expect(
        screen,
        findsOneWidget,
        reason: '${destination.name} should render its screen',
      );
      expect(
        router.state.uri.path,
        '/${destination.name}',
      );
    }
  });

  _test('branches follow TfDestination order', (tester) async {
    final router = await pumpApp(tester);
    for (final (index, destination) in TfDestination.values.indexed) {
      router.go(destinationPath(destination));
      await _settle(tester);
      final shell = tester.widget<StatefulNavigationShell>(
        find.byType(StatefulNavigationShell),
      );
      expect(shell.currentIndex, index, reason: destination.name);
    }
  });

  _test('an unknown location shows the not-found page', (tester) async {
    final router = await pumpApp(tester);

    router.go('/nowhere');
    await _settle(tester);

    expect(find.byType(RouteNotFoundScreen), findsOneWidget);
    expect(find.text('Page not found'), findsOneWidget);
    expect(find.textContaining('/nowhere'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await _settle(tester);
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  _test('switching branch preserves the other branch state', (
    tester,
  ) async {
    // Start on Today so the bootstrapped providers exist before Tasks reads
    // them (the real app waits on its bootstrap gate).
    final router = await pumpApp(tester);
    router.go('/tasks');
    await _settle(tester);
    // Shrink the window now (Today never lays out small), so the Tasks page is taller than the viewport.
    tester.view.physicalSize = const Size(400, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final scrollable = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(TasksScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    scrollable.position.jumpTo(20);
    await tester.pump();
    expect(scrollable.position.pixels, 20);

    router.go('/habits');
    await _settle(tester);
    expect(find.byKey(const ValueKey(TfDestination.habits)), findsOneWidget);

    router.go('/tasks');
    await _settle(tester);
    expect(find.byType(TasksScreen), findsOneWidget);
    expect(scrollable.mounted, isTrue);
    expect(scrollable.position.pixels, 20);
  });

  group('shell dispatcher', () {
    _test('desktop platform uses DesktopShell', (tester) async {
      await pumpApp(tester);
      expect(find.byType(DesktopShell), findsOneWidget);
      expect(find.byType(AndroidShell), findsNothing);
    });

    _test('android platform uses AndroidShell', (tester) async {
      await pumpApp(tester, platform: TfPlatformKind.android);
      expect(find.byType(AndroidShell), findsOneWidget);
      expect(find.byType(DesktopShell), findsNothing);
    });

    _test('decided by platform, not window width', (tester) async {
      tester.view.physicalSize = const Size(380, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester);
      expect(find.byType(DesktopShell), findsOneWidget);

      tester.view.physicalSize = const Size(1600, 900);
      await pumpApp(tester, platform: TfPlatformKind.android);
      expect(find.byType(AndroidShell), findsOneWidget);
    });
  });

  group('destination helpers', () {
    test('paths are /<name>', () {
      expect(destinationPath(TfDestination.automations), '/automations');
    });

    test('destinationForLocation matches paths and sub-paths only', () {
      expect(destinationForLocation('/tasks'), TfDestination.tasks);
      expect(destinationForLocation('/tasks/42'), TfDestination.tasks);
      expect(destinationForLocation('/tasksx'), isNull);
      expect(destinationForLocation('/'), isNull);
    });
  });
}
