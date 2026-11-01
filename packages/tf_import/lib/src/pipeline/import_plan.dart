/// The dry-run: what a run would do, before it writes anything.
library;

import '../mapping/mapping_core.dart';
import 'import_report.dart';
import 'mapped_dataset.dart';

/// What the planner decided for one planned row (plan 2.G).
enum PlanAction {
  /// Not in the ledger: insert.
  create,

  /// In the ledger, source changed, row untouched since: update in place.
  update,

  /// Like [update], but a money-bearing field changed: a superseding row is
  /// written (spec 04 section 6.1) and the original is kept.
  correct,

  /// In the ledger, the source did not change, but the mapper has changed
  /// since the row was written (`mappingVersion` bumped for its collection)
  /// and the row is untouched in TaskFlow: written again with the new
  /// mapping. Never chosen for an edited row (that is a [conflict]).
  reapply,

  /// In the ledger and the source did not change: no write.
  unchanged,

  /// Not written because the row was deleted (or purged) in TaskFlow, or its
  /// parent was. Never revived.
  skip,

  /// Not written because writing would overwrite TaskFlow's data.
  conflict,
}

/// Why a row is [PlanAction.skip] or [PlanAction.conflict].
enum PlanReason {
  /// The target row is tombstoned.
  tombstoned,

  /// The ledger knows the row but it no longer exists (purged).
  targetMissing,

  /// A row this one depends on was skipped for being deleted.
  parentDeleted,

  /// The row was changed in TaskFlow after it was imported (rule 4).
  editedInTaskFlow,

  /// A row with this id exists, but the ledger never recorded importing it.
  existsWithoutLedger,

  /// The mapper improved since this row was imported, but the row was edited
  /// in TaskFlow, so the improvement is not applied to it (rule 4). Reported
  /// on every later run until the row is resolved.
  editedSinceMappingChange,
}

/// One row and what will happen to it.
final class PlannedAction {
  const PlannedAction(
    this.row,
    this.action, {
    required this.targetId,
    this.reason,
  });

  final PlannedRow row;
  final PlanAction action;
  final PlanReason? reason;

  /// The id of the row the ledger already points at (which can differ from
  /// `row.id`: an existing tag, or the latest correction of a transaction), or
  /// `row.id` for a new row.
  final String targetId;
}

/// Outcome counts, used per table, per collection and for the dry run.
///
/// `adopted` only occurs in a real run (a derived row that matched something
/// already in the database); a dry run reports it as `created`.
final class ActionCounts {
  ActionCounts();

  int created = 0;
  int adopted = 0;
  int updated = 0;
  int reapplied = 0;
  int corrected = 0;
  int unchanged = 0;
  int skippedDeleted = 0;
  int conflictSkipped = 0;

  int get total =>
      created +
      adopted +
      updated +
      reapplied +
      corrected +
      unchanged +
      skippedDeleted +
      conflictSkipped;

  /// Rows this run writes.
  int get writes => created + adopted + updated + reapplied + corrected;

  void addPlan(PlanAction action) {
    switch (action) {
      case PlanAction.create:
        created++;
      case PlanAction.update:
        updated++;
      case PlanAction.reapply:
        reapplied++;
      case PlanAction.correct:
        corrected++;
      case PlanAction.unchanged:
        unchanged++;
      case PlanAction.skip:
        skippedDeleted++;
      case PlanAction.conflict:
        conflictSkipped++;
    }
  }

  Map<String, Object?> toJson() => {
        'created': created,
        'adopted': adopted,
        'updated': updated,
        'reapplied': reapplied,
        'corrected': corrected,
        'unchanged': unchanged,
        'skippedDeleted': skippedDeleted,
        'conflictSkipped': conflictSkipped,
      };

  static ActionCounts fromJson(Map<String, Object?> json) => ActionCounts()
    ..created = json['created']! as int
    ..adopted = json['adopted']! as int
    ..updated = json['updated']! as int
    ..reapplied = (json['reapplied'] as int?) ?? 0
    ..corrected = json['corrected']! as int
    ..unchanged = json['unchanged']! as int
    ..skippedDeleted = json['skippedDeleted']! as int
    ..conflictSkipped = json['conflictSkipped']! as int;
}

/// A ledger row whose source record is not in this export's plan.
final class MissingFromSource {
  const MissingFromSource(this.legacyCollection, this.legacyId, this.table);

  final String legacyCollection;
  final String legacyId;
  final String table;
}

/// The dry run.
final class ImportPlan {
  ImportPlan({
    required this.mapped,
    required List<PlannedAction> actions,
    required Map<String, String> idMap,
    required List<MissingFromSource> missingFromSource,
  })  : actions = List.unmodifiable(actions),
        idMap = Map.unmodifiable(idMap),
        missingFromSource = List.unmodifiable(missingFromSource);

  final MappedDataset mapped;

  /// In the order the runner applies them.
  final List<PlannedAction> actions;

  /// `table/plannedId` to the id the database actually uses, for rows whose
  /// target differs from the planned id.
  final Map<String, String> idMap;

  /// Ledger rows with no counterpart in this plan. Reported, never deleted.
  final List<MissingFromSource> missingFromSource;

  /// Finance reconciliation worked out by applying this plan inside a
  /// transaction that is always rolled back. Null when the file has no
  /// accounts, or when the plan came from the planner alone.
  FinanceReport? finance;

  /// Whether a real run of this plan would stop on a blocking reconciliation
  /// (unless the owner overrides). Same rule the run applies.
  bool blocksRun = false;

  /// Counts per destination table.
  Map<String, ActionCounts> get tableCounts {
    final out = <String, ActionCounts>{};
    for (final a in actions) {
      (out[a.row.table] ??= ActionCounts()).addPlan(a.action);
    }
    return out;
  }

  /// Counts per ledger collection (a legacy key or a derived kind).
  Map<String, ActionCounts> get collectionCounts {
    final out = <String, ActionCounts>{};
    for (final a in actions) {
      (out[a.row.legacyCollection] ??= ActionCounts()).addPlan(a.action);
    }
    return out;
  }

  /// Whether applying this plan writes anything at all.
  bool get writesAnything => actions.any(
        (a) =>
            a.action == PlanAction.create ||
            a.action == PlanAction.update ||
            a.action == PlanAction.reapply ||
            a.action == PlanAction.correct,
      );

  Map<String, Object?> toJson() => {
        'tables': {
          for (final e
              in (tableCounts.entries.toList()
                ..sort((a, b) => a.key.compareTo(b.key))))
            e.key: e.value.toJson(),
        },
        'collections': {
          for (final e
              in (collectionCounts.entries.toList()
                ..sort((a, b) => a.key.compareTo(b.key))))
            e.key: e.value.toJson(),
        },
        'missingFromSource': missingFromSource.length,
        'warnings': mapped.warnings.length,
      };
}
