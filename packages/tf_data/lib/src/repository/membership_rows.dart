/// The single place a `task_tags` membership row is born.
///
/// Both `TaskTagRepository` (add, setTagsForTask) and `TagRepository.merge`
/// create memberships, and the id rule must not live in two places: P2 may
/// replace the random id with a deterministic `uuidv5(taskId|tagId)` so two
/// devices tagging the same pair converge on one row. Changing
/// [newMembershipId] is then the whole change. Not exported from the package
/// barrel.
library;

import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';

/// The id for a new membership of [tagId] on [taskId].
///
/// Today a random v7, consistent with the pre-existing repository. The
/// arguments are unused now and exist so the P2 change is local.
String newMembershipId(String taskId, String tagId) => Uuid.v7().toString();

/// Inserts one live membership stamped with [stamp].
Future<String> insertMembership(
  TaskFlowDatabase db,
  Stamp stamp, {
  required String taskId,
  required String tagId,
}) async {
  final id = newMembershipId(taskId, tagId);
  await db.into(db.taskTags).insert(
        TaskTagsCompanion.insert(
          id: id,
          hlc: stamp.hlcSql,
          updatedAt: stamp.updatedAt,
          lastDeviceId: stamp.deviceSql,
          taskId: taskId,
          tagId: tagId,
        ),
      );
  return id;
}
