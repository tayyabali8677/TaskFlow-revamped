/// Deterministic ids for the P7 tables whose rows are identified by what they
/// say rather than by when they were made: a custom field value, a vote, a task
/// relation, a task in a sprint, and the one RPG profile.
///
/// Two devices that set the same field, cast the same vote or link the same two
/// tasks offline derive the same id, so the merge sees one row; and removing
/// then adding again revives that row instead of writing a second one.
///
/// (Awards, badges, cards and program days take their ids from tf_domain:
/// `AwardRecord.id`, `deterministicId(NaturallyKeyedTable.badges, ...)`,
/// `programDayId`; automation log entries from `AutomationLogEntry.id`.)
///
/// **Frozen.** Changing the namespace or a key format changes every id already
/// written on every device, so the same fact would exist twice after the next
/// sync.
library;

import 'package:tf_domain/tf_domain.dart';

final Uuid _p7Namespace = Uuid.parse('3c9e5a17-8d24-4b6f-a0c1-6e2f9b7d4a83');

String _v5(String table, List<String> key) {
  for (final part in key) {
    if (part.isEmpty || part.contains('|')) {
      throw ArgumentError.value(key, 'key', 'a part is empty or contains "|"');
    }
  }
  return Uuid.v5(_p7Namespace, '$table|${key.join('|')}').toString();
}

/// The value of the custom field [fieldId] on the task [taskId].
String customFieldValueId(String taskId, String fieldId) =>
    _v5('custom_field_values', [taskId, fieldId]);

/// The vote of [voterId] on the task [taskId].
String taskVoteId(String taskId, String voterId) =>
    _v5('task_votes', [taskId, voterId]);

/// The relation of [kind] from [fromTaskId] to [toTaskId]. The caller passes
/// the ends in storage orientation (`TaskRelationRepository` orders the ends of
/// a symmetric kind before calling).
String taskRelationId(String fromTaskId, String toTaskId, String kind) =>
    _v5('task_relations', [fromTaskId, toTaskId, kind]);

/// The membership of [taskId] in the sprint [sprintId].
String sprintTaskId(String sprintId, String taskId) =>
    _v5('sprint_tasks', [sprintId, taskId]);

/// The one RPG profile row (a Class 4 singleton: every device derives the same
/// id, so the first writes on two devices are one row).
String rpgProfileId() => _v5('rpg_profiles', ['singleton']);

/// The one dashboard widget of a built-in [kind] (`today_tasks`, ...), so every
/// device that seeds the default layout writes the same rows.
String builtinDashboardWidgetId(String kind) =>
    _v5('dashboard_widgets', ['builtin', kind]);
