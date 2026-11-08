/// Words and tones for a budget state. The state is always written out; the
/// tone only reinforces it.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../../l10n/l10n.dart';
import '../common/finance_widgets.dart';

String budgetStateLabel(AppLocalizations l10n, BudgetState state) =>
    switch (state) {
      BudgetState.noLimitSet => l10n.fbudStateNoLimit,
      BudgetState.noSpendYet => l10n.fbudStateNoSpend,
      BudgetState.under => l10n.fbudStateUnder,
      BudgetState.nearLimit => l10n.fbudStateNear,
      BudgetState.atLimit => l10n.fbudStateAt,
      BudgetState.over => l10n.fbudStateOver,
    };

StatusTone budgetTone(BudgetState state) => switch (state) {
      BudgetState.over => StatusTone.danger,
      BudgetState.atLimit || BudgetState.nearLimit => StatusTone.warning,
      BudgetState.under => StatusTone.good,
      BudgetState.noSpendYet || BudgetState.noLimitSet => StatusTone.neutral,
    };

/// The sentence under a status: spent of the limit, then what is left or the
/// overage.
String budgetAmountsLine(AppLocalizations l10n, BudgetStatus s) {
  final limit = s.limit;
  if (limit == null) return l10n.fbudSpentOnly(s.spent.format());
  if (s.isOver) {
    return l10n.fbudSpentOver(
      s.spent.format(),
      limit.format(),
      s.overage.format(),
    );
  }
  return l10n.fbudSpentLeft(
    s.spent.format(),
    limit.format(),
    s.remaining!.format(),
  );
}
