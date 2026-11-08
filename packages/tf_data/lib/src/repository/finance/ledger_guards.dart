/// The checks the four ledger repositories share. They need the OTHER rows (is
/// this record already reversed, does it still count), which is why they live
/// in the repository layer and not in the domain.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../database.dart';
import 'ledger_rows.dart';
import 'ledger_rule.dart';

/// Runs a domain operation and turns its `StateError` (the domain's lifecycle
/// rules: a voided or already corrected or reversed record) into a typed
/// [LedgerRuleViolation], chosen from the record's own state.
T guardDomain<T>(LedgerLifecycle state, T Function() body) {
  try {
    return body();
  } on StateError catch (e) {
    final LedgerRule rule;
    if (state.isVoided) {
      rule = LedgerRule.voided;
    } else if (state.isSuperseded) {
      rule = LedgerRule.superseded;
    } else if (state.isReversal) {
      rule = LedgerRule.reversalOfReversal;
    } else {
      rule = LedgerRule.invalid;
    }
    throw LedgerRuleViolation(rule, e.message);
  }
}

/// The ids of the rows of [table] that reverse [originalId] and still count: a
/// reversal that is voided, corrected or lost a fork does not.
Future<Set<String>> liveReversalIds(
  TaskFlowDatabase db,
  String table,
  String originalId,
) async {
  final rows = await db.customSelect(
    'SELECT id FROM $table WHERE reverses_id = ? AND deleted_at IS NULL '
    'AND superseded_by_id IS NULL AND voided_at IS NULL',
    variables: [Variable<String>(originalId)],
  ).get();
  if (rows.isEmpty) return <String>{};
  final dead = await effectiveSuperseders(db, table);
  return {
    for (final r in rows)
      if (!dead.containsKey(r.read<String>('id'))) r.read<String>('id'),
  };
}

/// Throws unless [id] of [table] is not a fork loser.
Future<void> requireNotForkLoser(
  TaskFlowDatabase db,
  String table,
  String id,
) async {
  final dead = await effectiveSuperseders(db, table);
  if (dead.containsKey(id)) {
    throw LedgerRuleViolation(
      LedgerRule.superseded,
      '$id lost a concurrent correction to ${dead[id]}; use that one',
    );
  }
}

/// Throws unless [id] of [table] has no live reversal.
Future<void> requireNoLiveReversal(
  TaskFlowDatabase db,
  String table,
  String id, {
  required LedgerRule rule,
}) async {
  final live = await liveReversalIds(db, table, id);
  if (live.isNotEmpty) {
    final hint = rule == LedgerRule.alreadyReversed
        ? 'a second reversal would count the refund twice'
        : 'void or correct the reversal first';
    throw LedgerRuleViolation(
      rule,
      '$id already has a live reversal (${live.first}); $hint',
    );
  }
}

/// A correction must change something money-bearing, or it is noise in the
/// ledger.
void requireChange(bool changed) {
  if (!changed) {
    throw const LedgerRuleViolation(
      LedgerRule.noChange,
      'a correction changes an amount, a type, an account or a date; '
      'to change a description or a category, edit the annotation',
    );
  }
}

/// The single predicate every "does this row count" SQL filter uses.
const String liveLedgerSql =
    'superseded_by_id IS NULL AND voided_at IS NULL AND deleted_at IS NULL';
