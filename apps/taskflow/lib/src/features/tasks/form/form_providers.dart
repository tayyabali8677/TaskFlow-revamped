/// Data the task form reads: picker options and the task's repeat rule.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart' show Priority;

import '../../../di/providers.dart';
import '../../recurrence/recurrence_form.dart';

/// Live projects, for the project pickers. Kept alive (two small tables)
/// so opening and closing the form or capture never tears a query down.
final formProjectsProvider = StreamProvider<List<ProjectRow>>(
  (ref) => ref.watch(projectRepositoryProvider).watchAll(),
);

/// The project and priority of the last task made with the form (P13-T01).
/// In memory for the session, like capture's sticky values. A new task
/// starts from them only where its opener chose nothing (a project page, a
/// capture hand-off and a typed priority always win), and a remembered
/// project that is gone or archived is not used.
final class TaskFormMemory {
  String? projectId;
  Priority? priority;
}

final taskFormMemoryProvider = Provider<TaskFormMemory>(
  (ref) => TaskFormMemory(),
);

/// Live tags, for the tag picker.
final formTagsProvider = StreamProvider<List<TagRow>>(
  (ref) => ref.watch(tagRepositoryProvider).watchAll(),
);

/// The repeat rule of a task, or null.
final formRuleProvider =
    StreamProvider.autoDispose.family<RecurrenceRuleEntry?, String>(
  (ref, taskId) =>
      ref.watch(recurrenceRuleRepositoryProvider).watchForTask(taskId),
);

/// Opens the recurrence rule editor for a task.
///
/// The default is [RecurrenceFormLauncher] (P1-T18). A test or another
/// surface may override [recurrenceEditLauncherProvider]; null disables the
/// form's "Edit repeat" button with a reason.
abstract interface class RecurrenceEditLauncher {
  Future<void> open(BuildContext context, {required String taskId});
}

final recurrenceEditLauncherProvider = Provider<RecurrenceEditLauncher?>(
  (ref) => const RecurrenceFormLauncher(),
);

/// Opens the rule form (P1-T18) for the task.
final class RecurrenceFormLauncher implements RecurrenceEditLauncher {
  const RecurrenceFormLauncher();

  @override
  Future<void> open(BuildContext context, {required String taskId}) async {
    await openRecurrenceForm(context, taskId: taskId);
  }
}
