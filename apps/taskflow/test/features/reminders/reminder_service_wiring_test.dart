/// P1-T20: the providers wired for real: a write to the database reaches the
/// fake OS through the change stream, the debounce and the reconciler.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/reminders/reminder_service_providers.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/notifications/notification_scheduler.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('creating a reminded task registers it; completing cancels it',
      () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = TaskFlowDatabase(NativeDatabase.memory());
    final now = DateTime(2026, 11, 1, 9);
    final fake = FakeNotificationScheduler(now: now);
    await fake.initialize(
      strings:
          const NotificationStrings(channelName: 'r', channelDescription: 'r'),
    );
    final container = ProviderContainer(overrides: [
      databaseProvider.overrideWith((ref) async => db),
      clockProvider.overrideWithValue(() => now),
      notificationSchedulerProvider.overrideWithValue(fake),
    ]);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await container.read(syncContextProvider.future);

    container.read(reminderTriggersProvider).start();
    final tasks = container.read(taskRepositoryProvider);
    final task = await tasks.create(
      title: 'Wired',
      dueDate: LocalDate(2026, 11, 2),
      dueTimeMinute: 600,
    );
    await container.read(reminderRepositoryProvider).setForTask(task.id, [
      ReminderSpec(id: 'w1', taskId: task.id, mode: ReminderMode.atDue),
    ]);

    Future<void> until(bool Function() ok) async {
      for (var i = 0; i < 100 && !ok(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(ok(), isTrue);
    }

    await until(() => fake.pendingReminders.length == 1);
    expect(container.read(reminderStatusProvider).registered, 1);

    await tasks.complete(task.id);
    await until(() => fake.pendingReminders.isEmpty);
  });
}
