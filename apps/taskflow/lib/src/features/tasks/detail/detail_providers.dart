/// Streams only the task detail needs. Everything else it shows comes from
/// `tasks_providers.dart` (task, subtasks, tags) and the form's providers
/// (the repeat rule).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/providers.dart';

/// The live reminders of a task, read-only here: they are edited in the task
/// form's reminders editor.
final taskRemindersProvider =
    StreamProvider.autoDispose.family<List<ReminderSpec>, String>(
  (ref, taskId) => ref.watch(reminderRepositoryProvider).watchForTask(taskId),
);

/// Width of the detail drawer on wide windows. Session only: it resets when
/// the app restarts, like the panel's own resize handle in the task form.
class DetailWidth extends Notifier<double> {
  @override
  double build() => detailDefaultWidth;

  void set(double value) =>
      state = value.clamp(detailMinWidth, detailMaxWidth).toDouble();
}

const double detailMinWidth = 380;
const double detailMaxWidth = 720;
const double detailDefaultWidth = 480;

final detailWidthProvider =
    NotifierProvider<DetailWidth, double>(DetailWidth.new);
