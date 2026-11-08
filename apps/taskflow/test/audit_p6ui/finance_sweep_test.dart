/// P6 UI audit: every finance screen, in the real route tree and shell, with
/// rich seeded data (two currencies, a fee transfer, budgets over and under,
/// goals, a lent and a borrowed debt, a receipt), at 360 px wide and 2x text, on
/// both platform kinds, light and dark. A framework error (overflow included)
/// fails; a control that can be tapped or typed into and has no name fails.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../features/finance/finance_harness.dart';
import '../support/pump_app.dart';

bool _hasName(SemanticsData d) =>
    d.label.trim().isNotEmpty ||
    d.value.trim().isNotEmpty ||
    d.hint.trim().isNotEmpty ||
    d.tooltip.trim().isNotEmpty;

bool _namedBelow(SemanticsNode node) {
  var found = _hasName(node.getSemanticsData());
  node.visitChildren((child) {
    if (_namedBelow(child)) found = true;
    return !found;
  });
  return found;
}

List<String> _nameless(SemanticsNode node, String path,
    {bool ancestorNamed = false}) {
  final out = <String>[];
  final data = node.getSemanticsData();
  final interactive = data.hasAction(SemanticsAction.tap) ||
      data.hasAction(SemanticsAction.setText) ||
      data.flagsCollection.isButton ||
      data.flagsCollection.isTextField;
  final named = _hasName(data);
  if (interactive &&
      !data.flagsCollection.isHidden &&
      !named &&
      !ancestorNamed &&
      !_namedBelow(node) &&
      !node.isMergedIntoParent) {
    out.add('$path > #${node.id} ${node.rect} actions=${data.actions}');
  }
  node.visitChildren((child) {
    out.addAll(_nameless(
      child,
      '$path/${data.label.split('\n').first}',
      ancestorNamed: ancestorNamed || named,
    ));
    return true;
  });
  return out;
}

late String _debtId;

Future<void> _seed(FinanceSeed s) async {
  final cash = await s.account('Cash', opening: 5000000);
  final bank =
      await s.account('Bank account with a very long name', opening: 250000);
  final usd =
      await s.account('Dollars', opening: 12000, currency: Currency.usd);
  final food = await s.category('Groceries');
  final fuel = await s.category('Fuel');
  final pay = await s.category('Salary', kind: 'income');
  final tx = await s.expense(cash, 150000,
      description: 'Weekly shopping at the market with a long description',
      category: food);
  await s.expense(bank, 990000, daysAgo: 2, category: fuel);
  await s.income(bank, 12345678, daysAgo: 5, category: pay);
  await s.expense(usd, 1999, daysAgo: 1);
  await s.transfers.create(
    fromAccountId: cash.id,
    toAccountId: bank.id,
    amount: const Money(100000, Currency.pkr),
    date: s.day(-1),
    fee: const Money(2500, Currency.pkr),
    feeAccountId: cash.id,
  );
  final budgets = s.container.read(budgetRepositoryProvider);
  await budgets.setLimit(
      categoryId: food.id,
      month: LocalMonth(2026, 11),
      limit: const Money(100000, Currency.pkr));
  await budgets.setLimit(
      categoryId: fuel.id,
      month: LocalMonth(2026, 11),
      limit: const Money(5000000, Currency.pkr));
  final savings = s.container.read(savingsRepositoryProvider);
  final goal = await savings.createGoal(
    name: 'A laptop with a rather long goal name',
    target: const Money(20000000, Currency.pkr),
    targetDate: s.day(120),
  );
  await savings.contribute(goal.id,
      amount: const Money(3000000, Currency.pkr),
      date: s.day(-3),
      accountId: cash.id);
  final debts = s.container.read(debtRepositoryProvider);
  final lent = await debts.create(
    direction: DebtDirection.lent,
    original: const Money(500000, Currency.pkr),
    date: s.day(-20),
    person: 'Ali Raza Khan Niazi',
  );
  _debtId = lent.id;
  await debts.addRepayment(lent.id,
      amount: const Money(100000, Currency.pkr),
      date: s.day(-4),
      accountId: cash.id);
  await debts.create(
    direction: DebtDirection.borrowed,
    original: const Money(250000, Currency.pkr),
    date: s.day(-9),
    person: 'Sara',
  );
  final receipts = await s.container.read(receiptRepositoryProvider.future);
  await receipts.attach(tx.id,
      bytes: Uint8List.fromList(List.generate(64, (i) => i)),
      mimeType: 'application/pdf');
}

void main() {
  const routes = [
    '/finance',
    '/finance/transactions',
    '/finance/accounts',
    '/finance/transfers',
    '/finance/budgets',
    '/finance/goals',
    '/finance/debts',
    'DEBT',
    '/finance/receipts',
  ];
  for (final platform in TfPlatformKind.values) {
    for (final brightness in Brightness.values) {
      for (final route in routes) {
        testWidgets(
            '$route at 360 px, 2x text (${platform.name}, '
            '${brightness.name})', (tester) async {
          final handle = tester.ensureSemantics();
          final errors = <String>[];
          final previous = FlutterError.onError;
          FlutterError.onError = (d) => errors.add(d.toString());
          addTearDown(() => FlutterError.onError = previous);
          // The router is built after the seed has run, so the debt id exists.
          final router = buildAppRouter(initialLocation: '/finance');
          addTearDown(router.dispose);
          final h = await pumpApp(
            tester,
            router: router,
            platform: platform,
            brightness: brightness,
            size: const Size(360, 800),
            textScale: 2,
            overrides: [
              fileStoreProvider.overrideWith((ref) async => MemoryFileStore()),
            ],
            seed: (s) => _seed(FinanceSeed(s.container)),
          );
          router.go(route == 'DEBT' ? '/finance/debts/$_debtId' : route);
          for (var i = 0; i < 6; i++) {
            await h.settle();
            await tester.pumpAndSettle();
          }
          tester.takeException();
          final root = tester.binding.renderViews.first.owner!.semanticsOwner!
              .rootSemanticsNode!;
          final bad = _nameless(root, '');
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 12));
          handle.dispose();
          FlutterError.onError = previous;
          expect(errors, isEmpty, reason: errors.join('\n---\n'));
          expect(bad, isEmpty,
              reason: '$route has nameless controls:\n${bad.join('\n')}');
        });
      }
    }
  }
}
