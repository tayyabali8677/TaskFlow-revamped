/// P1-T21: the notification settings model, its storage, and what a change does
/// to the reminders the OS holds (quiet hours move them, switching task
/// reminders off cancels them, the default offset reaches new reminders).
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/reminders/reminder_service_providers.dart';
import 'package:taskflow/src/features/settings/notifications/notification_settings.dart';
import 'package:taskflow/src/features/tasks/form/task_form_controller.dart';
import 'package:taskflow/src/features/tasks/form/task_form_values.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/notifications/notification_scheduler.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('model and storage', () {
    test('defaults: task reminders on, quiet hours off, at due time', () {
      const s = NotificationSettings();
      expect(s.taskReminders, isTrue);
      expect(s.quietEnabled, isFalse);
      expect(s.quietHours, isNull);
      expect(s.defaultOffsetMinutes, 0);
      expect(s.isValid, isTrue);
    });

    test('quiet hours reach the planner only when on and non-empty', () {
      const on = NotificationSettings(
        quietEnabled: true,
        quietStartMinute: 22 * 60,
        quietEndMinute: 7 * 60,
      );
      expect(on.quietHours!.startMinute, 22 * 60);
      expect(on.quietHours!.endMinute, 7 * 60);
      expect(on.quietHours!.wrapsMidnight, isTrue);
      expect(on.copyWith(quietEnabled: false).quietHours, isNull);
    });

    test('start equal to end is invalid while quiet hours are on', () {
      const same = NotificationSettings(
        quietEnabled: true,
        quietStartMinute: 600,
        quietEndMinute: 600,
      );
      expect(same.isValid, isFalse);
      expect(same.quietHours, isNull);
      // Off, the stored values do not matter.
      expect(same.copyWith(quietEnabled: false).isValid, isTrue);
    });

    test('save then load returns the same settings', () async {
      final store = MemoryPreferenceStore();
      const s = NotificationSettings(
        taskReminders: false,
        quietEnabled: true,
        quietStartMinute: 23 * 60 + 30,
        quietEndMinute: 6 * 60 + 15,
        defaultOffsetMinutes: 60,
      );
      await saveNotificationSettings(store, s);
      expect(await loadNotificationSettings(store), s);
    });

    test('damaged or unknown stored values fall back to the defaults',
        () async {
      final store = MemoryPreferenceStore()
        ..values[NotificationSettingsKeys.quietStart] = 'soon'
        ..values[NotificationSettingsKeys.quietEnd] = '99999'
        ..values[NotificationSettingsKeys.defaultOffset] = '7';
      final s = await loadNotificationSettings(store);
      expect(s, const NotificationSettings());
    });
  });

  group('with the reminder service', () {
    late TaskFlowDatabase db;
    late FakeNotificationScheduler fake;
    late MemoryPreferenceStore prefs;
    late ProviderContainer container;
    final now = DateTime(2026, 11, 1, 9);

    setUp(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      db = TaskFlowDatabase(NativeDatabase.memory());
      fake = FakeNotificationScheduler(now: now);
      await fake.initialize(
        strings: const NotificationStrings(
            channelName: 'r', channelDescription: 'r'),
      );
      prefs = MemoryPreferenceStore();
      container = ProviderContainer(overrides: [
        databaseProvider.overrideWith((ref) async => db),
        clockProvider.overrideWithValue(() => now),
        notificationSchedulerProvider.overrideWithValue(fake),
        preferenceStoreProvider.overrideWith((ref) async => prefs),
      ]);
      await container.read(syncContextProvider.future);
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    Future<void> remindAt(int minute) async {
      final task = await container.read(taskRepositoryProvider).create(
            title: 'Call the bank',
            dueDate: LocalDate(2026, 11, 2),
          );
      await container.read(reminderRepositoryProvider).setForTask(task.id, [
        ReminderSpec(
          id: 'r1',
          taskId: task.id,
          mode: ReminderMode.absolute,
          remindDate: LocalDate(2026, 11, 1),
          remindMinute: minute,
        ),
      ]);
    }

    Future<void> reconcile() =>
        container.read(reminderReconcilerProvider).reconcile();

    NotificationSettingsController settings() =>
        container.read(notificationSettingsProvider.notifier);

    test('stored settings are loaded and ready completes', () async {
      await saveNotificationSettings(
        prefs,
        const NotificationSettings(defaultOffsetMinutes: 30),
      );
      await settings().ready;
      expect(container.read(notificationSettingsProvider).defaultOffsetMinutes,
          30);
    });

    test('a quiet window moves a reminder inside it to the window end',
        () async {
      await remindAt(9 * 60 + 30);
      await settings().ready;
      await reconcile();
      expect(fake.pendingReminders.values.single.when.toLocal(),
          DateTime(2026, 11, 1, 9, 30));

      final ok = await settings().update(const NotificationSettings(
        quietEnabled: true,
        quietStartMinute: 9 * 60,
        quietEndMinute: 10 * 60,
      ));
      expect(ok, isTrue);
      await reconcile();

      expect(fake.pendingReminders.values.single.when.toLocal(),
          DateTime(2026, 11, 1, 10));
      // And it was persisted for the next launch.
      expect((await loadNotificationSettings(prefs)).quietEnabled, isTrue);
    });

    test(
        'switching task reminders off cancels what was registered; on '
        'registers it again', () async {
      await remindAt(9 * 60 + 30);
      await settings().ready;
      await reconcile();
      expect(fake.pendingReminders, hasLength(1));

      await settings().update(const NotificationSettings(taskReminders: false));
      await reconcile();
      expect(fake.pendingReminders, isEmpty);

      await settings().update(const NotificationSettings());
      await reconcile();
      expect(fake.pendingReminders, hasLength(1));
    });

    test('an invalid quiet window is refused and nothing changes', () async {
      await settings().ready;
      final ok = await settings().update(const NotificationSettings(
        quietEnabled: true,
        quietStartMinute: 600,
        quietEndMinute: 600,
      ));
      expect(ok, isFalse);
      expect(
          container.read(notificationSettingsProvider).quietEnabled, isFalse);
      expect(prefs.values, isEmpty);
    });

    test('a failed write puts the previous settings back and throws', () async {
      await settings().ready;
      container.dispose();
      container = ProviderContainer(overrides: [
        databaseProvider.overrideWith((ref) async => db),
        clockProvider.overrideWithValue(() => now),
        notificationSchedulerProvider.overrideWithValue(fake),
        preferenceStoreProvider.overrideWith((ref) async => _FailingStore()),
      ]);
      await container.read(syncContextProvider.future);
      final controller = container.read(notificationSettingsProvider.notifier);
      await controller.ready;
      await expectLater(
        controller.update(const NotificationSettings(taskReminders: false)),
        throwsA(isA<StateError>()),
      );
      expect(
          container.read(notificationSettingsProvider).taskReminders, isTrue);
    });
  });

  group('default reminder offset in the task form', () {
    TaskFormValues withDue() => TaskFormValues(dueDate: LocalDate(2026, 11, 2));

    test('0 adds an at-due reminder', () {
      final c = TaskFormController(withDue())..addReminder();
      expect(c.values.reminders.single.mode, ReminderMode.atDue);
    });

    test('a chosen offset adds a before-due reminder with that offset', () {
      final c = TaskFormController(withDue(), defaultReminderOffset: 60)
        ..addReminder();
      final r = c.values.reminders.single;
      expect(r.mode, ReminderMode.beforeDue);
      expect(r.offsetMinutes, 60);
    });

    test('without a due date the reminder is still a set time', () {
      final c =
          TaskFormController(const TaskFormValues(), defaultReminderOffset: 60)
            ..addReminder();
      final r = c.values.reminders.single;
      expect(r.mode, ReminderMode.absolute);
      expect(r.offsetMinutes, isNull);
    });
  });
}

class _FailingStore implements PreferenceStore {
  @override
  Future<String?> get(String key) async => null;

  @override
  Future<void> set(String key, String value) async =>
      throw StateError('disk full');

  @override
  Future<void> remove(String key) async {}
}
