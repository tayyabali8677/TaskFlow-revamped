import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/app.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/finance_screen.dart';
import 'package:taskflow/src/features/today/today_screen.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/shell/android_shell.dart';
import 'package:taskflow/src/shell/desktop_shell.dart';
import 'package:tf_ui/tf_ui.dart';

Future<GoRouter> pumpApp(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  String initialLocation = '/today',
}) async {
  final router = buildAppRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        platformKindProvider.overrideWithValue(platform),
        appRouterProvider.overrideWithValue(router),
        notificationSchedulerProvider
            .overrideWithValue(FakeNotificationScheduler()),
      ],
      child: const TaskFlowApp(),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('starts on Today', (tester) async {
    await pumpApp(tester);
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  testWidgets('go(/finance) shows the finance placeholder', (tester) async {
    final router = await pumpApp(tester);

    router.go('/finance');
    await tester.pumpAndSettle();

    expect(find.byType(FinanceScreen), findsOneWidget);
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('This area arrives in a later phase.'), findsOneWidget);
  });

  testWidgets('all 12 destinations resolve to their own screen', (
    tester,
  ) async {
    final router = await pumpApp(tester);
    expect(TfDestination.values, hasLength(12));

    for (final destination in TfDestination.values) {
      router.go(destinationPath(destination));
      await tester.pumpAndSettle();

      expect(
        find.byKey(ValueKey(destination)),
        findsOneWidget,
        reason: '${destination.name} should render its screen',
      );
      expect(
        router.state.uri.path,
        '/${destination.name}',
      );
    }
  });

  testWidgets('branches follow TfDestination order', (tester) async {
    final router = await pumpApp(tester);
    for (final (index, destination) in TfDestination.values.indexed) {
      router.go(destinationPath(destination));
      await tester.pumpAndSettle();
      final shell = tester.widget<StatefulNavigationShell>(
        find.byType(StatefulNavigationShell),
      );
      expect(shell.currentIndex, index, reason: destination.name);
    }
  });

  testWidgets('an unknown location shows the not-found page', (tester) async {
    final router = await pumpApp(tester);

    router.go('/nowhere');
    await tester.pumpAndSettle();

    expect(find.byType(RouteNotFoundScreen), findsOneWidget);
    expect(find.text('Page not found'), findsOneWidget);
    expect(find.textContaining('/nowhere'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  testWidgets('switching branch preserves the other branch state', (
    tester,
  ) async {
    // Short window so the placeholder list is taller than the viewport.
    tester.view.physicalSize = const Size(400, 120);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = await pumpApp(tester, initialLocation: '/tasks');

    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(const ValueKey(TfDestination.tasks)),
        matching: find.byType(Scrollable),
      ),
    );
    scrollable.position.jumpTo(20);
    await tester.pump();
    expect(scrollable.position.pixels, 20);

    router.go('/habits');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey(TfDestination.habits)), findsOneWidget);

    router.go('/tasks');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey(TfDestination.tasks)), findsOneWidget);
    expect(scrollable.mounted, isTrue);
    expect(scrollable.position.pixels, 20);
  });

  group('shell dispatcher', () {
    testWidgets('desktop platform uses DesktopShell', (tester) async {
      await pumpApp(tester);
      expect(find.byType(DesktopShell), findsOneWidget);
      expect(find.byType(AndroidShell), findsNothing);
    });

    testWidgets('android platform uses AndroidShell', (tester) async {
      await pumpApp(tester, platform: TfPlatformKind.android);
      expect(find.byType(AndroidShell), findsOneWidget);
      expect(find.byType(DesktopShell), findsNothing);
    });

    testWidgets('decided by platform, not window width', (tester) async {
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
