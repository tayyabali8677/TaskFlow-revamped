/// Live data of the savings screens.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/finance_providers.dart';
import '../../../di/providers.dart' show syncContextProvider;
import '../finance_providers.dart';
import 'savings_model.dart';

/// Which goals the list shows. In memory: a visit starts on the open ones.
class GoalFilterNotifier extends Notifier<GoalFilter> {
  @override
  GoalFilter build() => GoalFilter.open;

  void set(GoalFilter filter) => state = filter;
}

final goalFilterProvider =
    NotifierProvider.autoDispose<GoalFilterNotifier, GoalFilter>(
  GoalFilterNotifier.new,
);

/// The records of a goal that count, newest first, with their marks.
final goalContributionsProvider = FutureProvider.autoDispose
    .family<List<ContributionItem>, String>((ref, goalId) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  final rows = await ref.watch(savingsRepositoryProvider).contributions(goalId);
  final accounts = await ref.watch(financeAccountsProvider.future);
  return buildContributionItems(
    rows: rows,
    accountNames: {for (final a in accounts) a.id: a.name},
  );
});

/// The records of a goal that do not count (corrected, voided).
final goalAuditProvider = FutureProvider.autoDispose
    .family<List<ContributionItem>, String>((ref, goalId) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  final rows = await ref.watch(savingsRepositoryProvider).audit(goalId);
  final accounts = await ref.watch(financeAccountsProvider.future);
  return buildContributionItems(
    rows: rows,
    accountNames: {for (final a in accounts) a.id: a.name},
  );
});
