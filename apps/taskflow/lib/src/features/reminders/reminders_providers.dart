/// Reminder providers: the reminders of a task, the planner's inputs and its
/// output, and the OS registrations.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';

part 'reminders_providers.g.dart';

/// Reminders of one task, live.
@riverpod
Stream<List<ReminderSpec>> remindersOfTask(Ref ref, String taskId) =>
    ref.watch(reminderRepositoryProvider).watchForTask(taskId);

/// The planner's inputs, read once. It is a snapshot, not a stream: the
/// reconciler (P1-T20) calls `ref.invalidate` after the writes it cares about
/// and on resume. Auto-disposed, so nothing holds the rows between runs.
@riverpod
Future<ReminderPlanInput> reminderPlanInput(Ref ref) =>
    ref.watch(reminderRepositoryProvider).loadPlanInput();

/// What the planner would register right now (14 days, 100 notifications).
/// Reads the injected clock, never the wall clock.
@riverpod
Future<List<PlannedNotification>> plannedNotifications(Ref ref) async {
  final input = await ref.watch(reminderPlanInputProvider.future);
  return input.plan(now: ref.watch(clockProvider)());
}

/// Every OS registration, live (the S-24 list and the reconciler's diff).
@riverpod
Stream<List<ReminderRegistration>> reminderRegistrations(Ref ref) =>
    ref.watch(reminderRegistrationStoreProvider).watchAll();
