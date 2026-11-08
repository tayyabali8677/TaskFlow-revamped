/// P6 UI audit: "Copy last month's limits" writes what it lists and Undo takes
/// back all of it, also when the limits are in more than one currency (the
/// repository copies every limit of the month, whatever its currency).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/features/finance/budgets/budgets_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../features/finance/finance_harness.dart';
import '../features/finance/planning_test_support.dart';
import '../support/overlay_helpers.dart';

void main() {
  testWidgets('copy lists every limit it writes, and Undo removes them all',
      (tester) async {
    late FinanceCategoryRow food;
    late FinanceCategoryRow fuel;
    final oct = LocalMonth(2026, 10);
    final nov = LocalMonth(2026, 11);
    final h = await openFinance(
      tester,
      const BudgetsScreen(),
      seed: (s) async {
        await s.account('Cash', opening: 1000000);
        food = await s.category('Groceries');
        fuel = await s.category('Fuel');
        final repo = s.container.read(budgetRepositoryProvider);
        await repo.setLimit(
            categoryId: food.id,
            month: oct,
            limit: const Money(10000, Currency.pkr));
        await repo.setLimit(
            categoryId: fuel.id,
            month: oct,
            limit: const Money(500, Currency.usd));
      },
    );
    await tapAndPump(tester, h, find.text("Copy last month's limits"));
    // Both limits will be written, so both are listed.
    expect(find.text('Groceries: ₨ 100.00'), findsOneWidget);
    expect(find.textContaining('Fuel:'), findsOneWidget);
    await tapAndPump(tester, h, find.text('Copy limits'));
    final repo = h.container.read(budgetRepositoryProvider);
    expect(await h.write(() => repo.find(food.id, nov)), isNotNull);
    expect(await h.write(() => repo.find(fuel.id, nov)), isNotNull);
    expectToast('2 limits copied.', action: 'Undo');
    await tapUndo(tester, h);
    expect(await h.write(() => repo.find(food.id, nov)), isNull);
    expect(await h.write(() => repo.find(fuel.id, nov)), isNull,
        reason: 'Undo left a copied limit behind');
    await unmount(tester);
  });
}
