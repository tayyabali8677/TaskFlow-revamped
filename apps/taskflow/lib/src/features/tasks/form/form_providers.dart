/// Data the task form reads: picker options and the task's repeat rule.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../../di/providers.dart';

/// Live projects, for the project pickers. Kept alive (two small tables)
/// so opening and closing the form or capture never tears a query down.
final formProjectsProvider = StreamProvider<List<ProjectRow>>(
  (ref) => ref.watch(projectRepositoryProvider).watchAll(),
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
/// SEAM for P1-T18 (recurrence UI): override [recurrenceEditLauncherProvider]
/// with an implementation and the form's "Edit repeat" button becomes
/// enabled. Until then it is disabled with a reason.
abstract interface class RecurrenceEditLauncher {
  Future<void> open(BuildContext context, {required String taskId});
}

final recurrenceEditLauncherProvider = Provider<RecurrenceEditLauncher?>(
  (ref) => null,
);
