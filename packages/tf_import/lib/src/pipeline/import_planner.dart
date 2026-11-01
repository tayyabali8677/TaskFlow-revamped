/// Classifies every planned row against the ledger and the database (plan
/// 2.G, the re-run policy). Reads only; the same code serves the dry run and
/// the transaction-internal planning of a real run.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../mapping/mapping_core.dart';
import 'import_plan.dart';
import 'mapped_dataset.dart';

/// Tables whose rows the writer matches by content (name, pair) rather than by
/// id, so an existing row without a ledger entry is adopted, not a conflict.
const _ensureTables = {'tags', 'task_tags'};

String ledgerKey(String collection, String legacyId) =>
    '$collection\u0000$legacyId';

String idMapKey(String table, String id) => '$table/$id';

/// The id a correction of [targetId] gets. Deterministic, so two devices that
/// import the same change write the same correction row. The source hash is
/// part of the name, so a value that flips back and forth never reuses an id.
String correctionId(String table, String targetId, String contentHash) =>
    derivedLegacyId('correction', [table, targetId, contentHash]).toString();

final class ImportPlanner {
  ImportPlanner(this._ledger, this._writer);

  final ImportLedger _ledger;
  final ImportWriter _writer;

  Future<ImportPlan> plan(MappedDataset mapped) async {
    final records = await _ledger.list();
    final byKey = {
      for (final r in records) ledgerKey(r.legacyCollection, r.legacyId): r,
    };

    final tables = {for (final r in mapped.rows) r.table};
    final states = <String, Map<String, TargetState>>{};
    for (final t in tables) {
      states[t] = await _ledger.targetStates(t);
    }

    // Where the database already keeps each planned row, when that is not the
    // planned id. Children reference parents by planned id, so this has to be
    // known before any child is classified.
    final idMap = <String, String>{};
    for (final row in mapped.rows) {
      final rec = byKey[ledgerKey(row.legacyCollection, row.legacyId)];
      if (rec != null && rec.targetId != row.id) {
        idMap[idMapKey(row.table, row.id)] = rec.targetId;
      }
    }

    final skippedRefs = <RowRef>{};
    final actions = <PlannedAction>[];
    final planned = <String>{};

    for (final row in mapped.rows) {
      final key = ledgerKey(row.legacyCollection, row.legacyId);
      planned.add(key);
      final rec = byKey[key];
      final tableStates = states[row.table]!;
      final parentDeleted = row.dependsOn.any(skippedRefs.contains);

      PlannedAction decide(
        PlanAction action, {
        String? target,
        PlanReason? reason,
      }) =>
          PlannedAction(
            row,
            action,
            targetId: target ?? rec?.targetId ?? row.id,
            reason: reason,
          );

      if (rec == null) {
        final state = tableStates[row.id];
        if (state != null &&
            !_ensureTables.contains(row.table) &&
            !state.deleted) {
          actions.add(decide(PlanAction.conflict,
              reason: PlanReason.existsWithoutLedger));
        } else if (state != null && state.deleted) {
          skippedRefs.add(row.ref);
          actions.add(decide(PlanAction.skip, reason: PlanReason.tombstoned));
        } else if (parentDeleted) {
          skippedRefs.add(row.ref);
          actions
              .add(decide(PlanAction.skip, reason: PlanReason.parentDeleted));
        } else {
          actions.add(decide(PlanAction.create));
        }
        continue;
      }

      final state = tableStates[rec.targetId];
      if (state == null) {
        skippedRefs.add(row.ref);
        actions.add(decide(PlanAction.skip, reason: PlanReason.targetMissing));
      } else if (state.deleted) {
        skippedRefs.add(row.ref);
        actions.add(decide(PlanAction.skip, reason: PlanReason.tombstoned));
      } else if (rec.contentHash == row.contentHash) {
        // Same source. A mapper fix since the row was written is applied only
        // to rows nobody touched in TaskFlow: the ledger's `target_hlc` is
        // the stamp of our own write, so a different `hlc` means an edit.
        if (_ensureTables.contains(row.table) ||
            !mappingChangedSince(rec.mappingVersion, row.legacyCollection)) {
          actions.add(decide(PlanAction.unchanged));
        } else if (parentDeleted) {
          actions
              .add(decide(PlanAction.skip, reason: PlanReason.parentDeleted));
        } else if (state.hlc != rec.targetHlc) {
          actions.add(decide(PlanAction.conflict,
              reason: PlanReason.editedSinceMappingChange));
        } else {
          actions.add(decide(PlanAction.reapply));
        }
      } else if (parentDeleted) {
        actions.add(decide(PlanAction.skip, reason: PlanReason.parentDeleted));
      } else if (state.hlc != rec.targetHlc) {
        actions.add(
            decide(PlanAction.conflict, reason: PlanReason.editedInTaskFlow));
      } else if (await _moneyChanged(row, rec.targetId, idMap)) {
        actions.add(decide(PlanAction.correct));
      } else {
        actions.add(decide(PlanAction.update));
      }
    }

    final missing = <MissingFromSource>[
      for (final r in records)
        if (!planned.contains(ledgerKey(r.legacyCollection, r.legacyId)))
          MissingFromSource(r.legacyCollection, r.legacyId, r.targetTable),
    ];

    return ImportPlan(
      mapped: mapped,
      actions: actions,
      idMap: idMap,
      missingFromSource: missing,
    );
  }

  Future<bool> _moneyChanged(
    PlannedRow row,
    String targetId,
    Map<String, String> idMap,
  ) async {
    String ref(String key) {
      final id = row.values[key]! as String;
      return idMap[idMapKey('accounts', id)] ?? id;
    }

    switch (row.table) {
      case 'transactions':
        return _writer.transactionMoneyChanged(
          id: targetId,
          accountId: ref('accountId'),
          entryType: row.values['entryType']! as String,
          amountMinor: row.values['amountMinor']! as int,
          currency: row.values['currency']! as Currency,
          date: row.values['date']! as LocalDate,
        );
      case 'transfers':
        final fee = row.values['feeAccountId'] as String?;
        return _writer.transferMoneyChanged(
          id: targetId,
          fromAccountId: ref('fromAccountId'),
          toAccountId: ref('toAccountId'),
          amountMinor: row.values['amountMinor']! as int,
          currency: row.values['currency']! as Currency,
          feeMinor: row.values['feeMinor']! as int,
          feeAccountId:
              fee == null ? null : idMap[idMapKey('accounts', fee)] ?? fee,
          date: row.values['date']! as LocalDate,
        );
      default:
        return false;
    }
  }
}
