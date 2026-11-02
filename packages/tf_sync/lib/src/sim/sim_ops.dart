/// The scripts the simulator runs. A scenario is a plain list of [SimOp]s, so
/// a failing one can be replayed, shrunk and printed as Dart.
///
/// Ops name rows by stable ids and name devices by index. An op that cannot
/// apply on its device (the row is unknown there, the parent is deleted, the
/// name is taken) is skipped, the way a user cannot edit what they cannot
/// see. That keeps every sub-list of a scenario valid, which shrinking needs.
library;

sealed class SimOp {
  const SimOp();

  /// The op as Dart source, for the report of a failing scenario.
  String toDart();
}

String _q(Object? v) => v is String ? "'${v.replaceAll("'", r"\'")}'" : '$v';
String _map(Map<String, Object?> m) =>
    '{${m.entries.map((e) => "'${e.key}': ${_q(e.value)}").join(', ')}}';

/// Creates a row. Parent links are given as column values (`project_id`...).
final class CreateOp extends SimOp {
  const CreateOp(this.device, this.table, this.id, this.values);
  final int device;
  final String table;
  final String id;
  final Map<String, Object?> values;

  @override
  String toDart() => "CreateOp($device, '$table', '$id', ${_map(values)})";
}

/// Edits one or more fields of a live row in a single write.
final class EditOp extends SimOp {
  const EditOp(this.device, this.table, this.id, this.values);
  final int device;
  final String table;
  final String id;
  final Map<String, Object?> values;

  @override
  String toDart() => "EditOp($device, '$table', '$id', ${_map(values)})";
}

/// Soft-deletes a row and its live descendants with one stamp.
final class DeleteOp extends SimOp {
  const DeleteOp(this.device, this.table, this.id);
  final int device;
  final String table;
  final String id;

  @override
  String toDart() => "DeleteOp($device, '$table', '$id')";
}

/// Explicitly undeletes a leaf row (subtask or membership).
final class ReviveOp extends SimOp {
  const ReviveOp(this.device, this.table, this.id);
  final int device;
  final String table;
  final String id;

  @override
  String toDart() => "ReviveOp($device, '$table', '$id')";
}

/// Adds a tag to a task: creates the membership or revives a removed one.
final class MemberAddOp extends SimOp {
  const MemberAddOp(this.device, this.taskId, this.tagId);
  final int device;
  final String taskId;
  final String tagId;

  @override
  String toDart() => "MemberAddOp($device, '$taskId', '$tagId')";
}

/// Removes a tag from a task (tombstones the membership).
final class MemberRemoveOp extends SimOp {
  const MemberRemoveOp(this.device, this.taskId, this.tagId);
  final int device;
  final String taskId;
  final String tagId;

  @override
  String toDart() => "MemberRemoveOp($device, '$taskId', '$tagId')";
}

/// Appends a ledger row.
final class LedgerAppendOp extends SimOp {
  const LedgerAppendOp(
    this.device,
    this.id,
    this.amountMinor,
    this.accountId,
    this.category,
  );
  final int device;
  final String id;
  final int amountMinor;
  final String accountId;
  final String category;

  @override
  String toDart() =>
      "LedgerAppendOp($device, '$id', $amountMinor, '$accountId', '$category')";
}

/// An op only some nodes understand (a test package's own: recurrence,
/// reminders, a backup restore). The in-memory device refuses it. [params] must
/// be plain values so the op prints as Dart.
final class ExtOp extends SimOp {
  const ExtOp(this.device, this.kind, [this.params = const {}]);
  final int device;
  final String kind;
  final Map<String, Object?> params;

  @override
  String toDart() => "ExtOp($device, '$kind', ${_map(params)})";
}

/// A device runs one sync.
final class SyncOp extends SimOp {
  const SyncOp(this.device);
  final int device;

  @override
  String toDart() => 'SyncOp($device)';
}

/// True time passes.
final class AdvanceOp extends SimOp {
  const AdvanceOp(this.ms);
  final int ms;

  @override
  String toDart() => 'AdvanceOp($ms)';
}

/// Takes a device off the network, or brings it back.
final class OfflineOp extends SimOp {
  const OfflineOp(this.device, this.offline);
  final int device;
  final bool offline;

  @override
  String toDart() => 'OfflineOp($device, $offline)';
}

/// Cuts the link between two devices, or restores it.
final class PartitionOp extends SimOp {
  const PartitionOp(this.a, this.b, this.cut);
  final int a;
  final int b;
  final bool cut;

  @override
  String toDart() => 'PartitionOp($a, $b, $cut)';
}

/// Sets a device's wall clock back or forward.
final class ClockJumpOp extends SimOp {
  const ClockJumpOp(this.device, this.deltaMs);
  final int device;
  final int deltaMs;

  @override
  String toDart() => 'ClockJumpOp($device, $deltaMs)';
}

/// Freezes or unfreezes a device's wall clock.
final class ClockFreezeOp extends SimOp {
  const ClockFreezeOp(this.device, this.frozen);
  final int device;
  final bool frozen;

  @override
  String toDart() => 'ClockFreezeOp($device, $frozen)';
}

/// A scenario as pasteable Dart.
String scenarioToDart(List<SimOp> ops) =>
    '[\n${ops.map((o) => '  ${o.toDart()},').join('\n')}\n]';
