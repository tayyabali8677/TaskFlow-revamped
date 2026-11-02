/// The single place a `task_tags` membership row is born.
///
/// Both `TaskTagRepository` (add, setTagsForTask) and `TagRepository.merge`
/// create memberships, so the id rule lives here: deterministic
/// `uuidv5(taskId|tagId)`, so two devices tagging the same pair converge on
/// one row. Not exported from the package barrel.
library;

import 'package:drift/drift.dart' show UpdateKind, Variable;
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';

/// The id of the membership of [tagId] on [taskId]: `taskTagId` (P2 D5), the
/// same id the v3 -> v4 upgrade gave every existing pair, so two devices that
/// tag the same pair offline converge on one row.
String newMembershipId(String taskId, String tagId) =>
    taskTagId(taskId, tagId).toString();

/// Makes the pair live with one stamped write and returns the membership id.
///
/// Because the id is per pair, a pair that was tagged and untagged before has
/// its tombstone under that id: it is revived (a stamped write of
/// `deleted_at`, which is what a peer merges) rather than inserted again. The
/// caller has already checked that the pair has no live row.
Future<String> insertMembership(
  TaskFlowDatabase db,
  Stamp stamp, {
  required String taskId,
  required String tagId,
}) async {
  final id = newMembershipId(taskId, tagId);
  final revived = await db.customUpdate(
    'UPDATE task_tags SET deleted_at = NULL, hlc = ?, updated_at = ?, '
    'last_device_id = ? WHERE id = ? AND deleted_at IS NOT NULL',
    variables: [
      Variable<String>(stamp.hlcSql),
      Variable<int>(stamp.updatedAt),
      Variable<String>(stamp.deviceSql),
      Variable<String>(id),
    ],
    updates: {db.taskTags},
    updateKind: UpdateKind.update,
  );
  if (revived > 0) return id;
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
