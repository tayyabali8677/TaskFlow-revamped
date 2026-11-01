/// Handles the buttons on a reminder: Mark done and Snooze (P1-T20).
///
/// Both platforms support buttons (docs/spikes): Android through
/// `AndroidNotificationAction`, Windows through `WindowsAction` whose
/// arguments carry `?action=`. `NotificationScheduler.supportsActions` is the
/// capability flag; when it is false the buttons are simply not offered.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../notifications/notification_link.dart';
import '../../notifications/notification_scheduler.dart';
import 'reminder_reconciler.dart';

final class ReminderActionHandler {
  ReminderActionHandler({
    required this.tasks,
    required this.rules,
    required this.overrides,
    required this.reconciler,
    required this.text,
  });

  final TaskRepository tasks;
  final RecurrenceRuleRepository rules;
  final RecurrenceOverrideRepository overrides;
  final ReminderReconciler reconciler;
  final ReminderTextBuilder text;

  /// Performs the button's action. Returns true when [activation] was a
  /// reminder button (so the caller does not also navigate), false for a
  /// plain tap or anything unrecognised. Never throws.
  Future<bool> handle(NotificationActivation activation) async {
    final link = NotificationLink.tryParse(activation.payload);
    final action = activation.actionId ?? link?.action;
    final taskId = link?.taskId;
    if (taskId == null ||
        (action != reminderActionDone && action != reminderActionSnooze)) {
      return false;
    }
    final occurrence =
        link?.occurrence == null ? null : LocalDate.tryParse(link!.occurrence!);
    try {
      if (action == reminderActionDone) {
        await _markDone(taskId, occurrence);
      } else {
        await _snooze(taskId, occurrence);
      }
    } on Object {
      // Quiet by design: the next reconcile restores a consistent state, and
      // the notification itself already went away.
    }
    return true;
  }

  Future<void> _markDone(String taskId, LocalDate? occurrence) async {
    final rule = occurrence == null ? null : await rules.forTask(taskId);
    if (rule != null) {
      // One occurrence, never the template task.
      await overrides.setStatus(rule.id, occurrence!, TaskStatus.completed);
    } else {
      await tasks.complete(taskId);
    }
    await reconciler.reconcile();
  }

  Future<void> _snooze(String taskId, LocalDate? occurrence) async {
    final task = await tasks.find(taskId);
    if (task == null) return;
    await reconciler.snooze(
      taskId: taskId,
      occurrence: occurrence,
      built: text(task.title),
    );
  }
}
