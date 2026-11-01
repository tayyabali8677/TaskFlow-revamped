import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_activation_listener.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets(
      'the OS-visible channel text comes from the localisations, '
      'once, when the app starts the scheduler', (tester) async {
    final fake = FakeNotificationScheduler(now: testNow);
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, __) => const SizedBox())],
    );
    addTearDown(router.dispose);

    await pumpApp(
      tester,
      overrides: [notificationSchedulerProvider.overrideWithValue(fake)],
      home: NotificationActivationListener(
        router: router,
        child: const SizedBox(),
      ),
    );

    expect(fake.initialized, isTrue);
    expect(fake.lastStrings!.channelName, 'Reminders');
    expect(fake.lastStrings!.channelDescription, 'Task and habit reminders');
  });
}
