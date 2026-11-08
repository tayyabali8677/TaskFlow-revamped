/// P6 UI audit: a note cleared while the amount is corrected must be cleared on
/// the replacement (the domain `correct` keeps a null note, so the form has to
/// say it explicitly, as the transaction and transfer forms already do).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/features/finance/debts/debt_detail_screen.dart';
import 'package:taskflow/src/features/finance/savings/savings_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/finance/finance_harness.dart';
import '../features/finance/planning_test_support.dart';

const _pkr = Currency.pkr;

void main() {
  testWidgets('correcting a repayment amount and clearing its note clears it',
      (tester) async {
    late DebtRow debt;
    final h = await openFinance(
      tester,
      Builder(builder: (_) => DebtDetailScreen(debtId: debt.id)),
      seed: (s) async {
        final cash = await s.account('Cash', opening: 1000000);
        debt = await s.container.read(debtRepositoryProvider).create(
              direction: DebtDirection.lent,
              original: const Money(100000, _pkr),
              date: s.day(-10),
              person: 'Ali',
            );
        await s.container.read(debtRepositoryProvider).addRepayment(
              debt.id,
              amount: const Money(20000, _pkr),
              date: s.day(-3),
              accountId: cash.id,
              note: 'first part',
            );
      },
    );
    final button = find.byWidgetPredicate((w) =>
        w is TfIconButton &&
        w.semanticLabel.startsWith('Actions for ') &&
        w.semanticLabel.contains('₨ 200.00'));
    await tapAndPump(tester, h, button.first);
    await tapAndPump(tester, h, find.text('Edit').last);
    await typeInto(tester, 'Payment (PKR)', '250');
    await typeInto(tester, 'Note', '');
    await tapAndPump(tester, h, find.text('Save').last);
    final live = await h.write(
      () => h.container.read(debtRepositoryProvider).repayments(debt.id),
    );
    expect(live, hasLength(1));
    expect(live.single.amountMinor, 25000);
    expect(live.single.note, isNull, reason: 'the cleared note came back');
    await unmount(tester);
  });

  testWidgets('Undo of a correction that added a note removes the note',
      (tester) async {
    late DebtRow debt;
    final h = await openFinance(
      tester,
      Builder(builder: (_) => DebtDetailScreen(debtId: debt.id)),
      seed: (s) async {
        final cash = await s.account('Cash', opening: 1000000);
        debt = await s.container.read(debtRepositoryProvider).create(
              direction: DebtDirection.lent,
              original: const Money(100000, _pkr),
              date: s.day(-10),
              person: 'Ali',
            );
        await s.container.read(debtRepositoryProvider).addRepayment(
              debt.id,
              amount: const Money(20000, _pkr),
              date: s.day(-3),
              accountId: cash.id,
            );
      },
    );
    final button = find.byWidgetPredicate((w) =>
        w is TfIconButton &&
        w.semanticLabel.startsWith('Actions for ') &&
        w.semanticLabel.contains('₨ 200.00'));
    await tapAndPump(tester, h, button.first);
    await tapAndPump(tester, h, find.text('Edit').last);
    await typeInto(tester, 'Payment (PKR)', '250');
    await typeInto(tester, 'Note', 'typo fix');
    await tapAndPump(tester, h, find.text('Save').last);
    await tapUndo(tester, h);
    final live = await h.write(
      () => h.container.read(debtRepositoryProvider).repayments(debt.id),
    );
    expect(live.single.amountMinor, 20000);
    expect(live.single.note, isNull, reason: 'Undo kept the added note');
    await unmount(tester);
  });

  testWidgets(
      'correcting a contribution amount and clearing its note clears it',
      (tester) async {
    late SavingsGoalRow goal;
    final h = await openFinance(
      tester,
      const SavingsScreen(),
      seed: (s) async {
        final cash = await s.account('Cash', opening: 1000000);
        goal = await s.container.read(savingsRepositoryProvider).createGoal(
              name: 'Laptop',
              target: const Money(100000, _pkr),
            );
        await s.container.read(savingsRepositoryProvider).contribute(
              goal.id,
              amount: const Money(20000, _pkr),
              date: s.day(-1),
              accountId: cash.id,
              note: 'first part',
            );
      },
    );
    await chooseFromMenu(tester, h, 'Actions for Laptop', 'History');
    final button = find.byWidgetPredicate((w) =>
        w is TfIconButton &&
        w.semanticLabel.startsWith('Actions for ') &&
        w.semanticLabel.contains('Contribution'));
    await tapAndPump(tester, h, button);
    await tapAndPump(tester, h, find.text('Edit').last);
    await typeInto(tester, 'Amount (PKR)', '250');
    await typeInto(tester, 'Note', '');
    await tapAndPump(tester, h, find.text('Save').last);
    final live = await h.write(
      () => h.container.read(savingsRepositoryProvider).contributions(goal.id),
    );
    expect(live.single.amountMinor, 25000);
    expect(live.single.note, isNull, reason: 'the cleared note came back');
    await unmount(tester);
  });
}
