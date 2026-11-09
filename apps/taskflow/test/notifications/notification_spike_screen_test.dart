import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/features/reminders/reminder_service_providers.dart';
import 'package:taskflow/src/features/settings/spikes/notification_spike_screen.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_activation_listener.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/notifications/notification_scheduler.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_ui/tf_ui.dart';

Widget _app(GoRouter router, FakeNotificationScheduler fake) {
  return ProviderScope(
    overrides: [
      notificationSchedulerProvider.overrideWithValue(fake),
      // These tests have no database; the reminder service is tested elsewhere.
      reminderServiceEnabledProvider.overrideWithValue(false),
    ],
    child: MaterialApp.router(
      theme: TfTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => NotificationActivationListener(
        router: router,
        child: child!,
      ),
    ),
  );
}

void main() {
  setUpAll(() {
    PackageInfo.setMockInitialValues(
      appName: 'TaskFlow',
      packageName: 'com.tayyabali.taskflow',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  testWidgets('settings fits a short landscape window and shows the version',
      (tester) async {
    tester.view.physicalSize = const Size(800, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = buildAppRouter(initialLocation: '/settings');
    await tester.pumpWidget(_app(router, FakeNotificationScheduler()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Settings has grown past a 300px window: the version is reached by
    // scrolling, and nothing overflows.
    await tester.scrollUntilVisible(
      find.text('Version 0.1.0'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Version 0.1.0'), findsOneWidget);
  });

  testWidgets('long-pressing the version row opens the notification check',
      (tester) async {
    final fake = FakeNotificationScheduler();
    final router = buildAppRouter(initialLocation: '/settings');
    await tester.pumpWidget(_app(router, fake));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Version 0.1.0'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Version 0.1.0'));
    await tester.pump();
    await tester.longPress(find.text('Version 0.1.0'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationSpikeScreen), findsOneWidget);
    expect(fake.initialized, isTrue);
  });

  testWidgets('buttons schedule and cancel through the scheduler',
      (tester) async {
    final fake = FakeNotificationScheduler();
    final router = buildAppRouter(
      initialLocation: '/settings/$notificationSpikePath',
    );
    await tester.pumpWidget(_app(router, fake));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Remind me in 10 seconds'));
    await tester.pumpAndSettle();
    expect(await fake.pendingIds(), [9001]);
    expect(find.textContaining('Pending: 1'), findsOneWidget);

    await tester.tap(find.text('Remind me in 2 minutes'));
    await tester.pumpAndSettle();
    expect(await fake.pendingIds(), [9001, 9002]);

    await tester.tap(find.text('Cancel scheduled reminders'));
    await tester.pumpAndSettle();
    expect(await fake.pendingIds(), isEmpty);
    expect(find.textContaining('Pending: 0'), findsOneWidget);

    await tester.tap(find.text('Request permission'));
    await tester.pumpAndSettle();
    expect(find.text('Permission: granted'), findsOneWidget);
  });

  testWidgets('a reminder tap navigates to the linked location',
      (tester) async {
    final fake = FakeNotificationScheduler();
    final router = buildAppRouter(initialLocation: '/today');
    await tester.pumpWidget(_app(router, fake));
    await tester.pumpAndSettle();

    fake.tap(payload: 'taskflow://task/abc', actionId: 'open');
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.toString(),
      '/tasks/abc',
    );
  });

  testWidgets('a launch by reminder navigates once the app is up',
      (tester) async {
    final fake = FakeNotificationScheduler()
      ..launchedBy =
          const NotificationActivation(payload: 'taskflow://task/xyz');
    final router = buildAppRouter(initialLocation: '/today');
    await tester.pumpWidget(_app(router, fake));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.toString(),
      '/tasks/xyz',
    );
  });

  testWidgets('a malformed payload does not throw and does not navigate',
      (tester) async {
    final fake = FakeNotificationScheduler();
    final router = buildAppRouter(initialLocation: '/today');
    await tester.pumpWidget(_app(router, fake));
    await tester.pumpAndSettle();
    fake.tap(payload: 'taskflow://task/a?x=%E0%A4%A');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      router.routerDelegate.currentConfiguration.uri.toString(),
      '/today',
    );
  });
}
