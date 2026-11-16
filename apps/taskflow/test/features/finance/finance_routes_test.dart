/// The finance sections are reachable by their paths, inside the shell with
/// Finance selected, on both platform kinds; an account link filters the
/// transactions.
library;

import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/accounts/accounts_screen.dart';
import 'package:taskflow/src/features/finance/budgets/budgets_screen.dart';
import 'package:taskflow/src/features/finance/debts/debt_detail_screen.dart';
import 'package:taskflow/src/features/finance/debts/debts_screen.dart';
import 'package:taskflow/src/features/finance/finance_screen.dart';
import 'package:taskflow/src/features/finance/receipts/receipt_vault_screen.dart';
import 'package:taskflow/src/features/finance/savings/savings_screen.dart';
import 'package:taskflow/src/features/finance/transactions/transactions_screen.dart';
import 'package:taskflow/src/features/finance/transfers/transfers_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';
import 'finance_harness.dart';

Future<(AppHarness, GoRouter)> _open(
  WidgetTester tester,
  String location, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  Future<void> Function(FinanceSeed s)? seed,
}) async {
  final router = buildAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  final h = await pumpApp(
    tester,
    router: router,
    platform: platform,
    size: size,
    overrides: [
      fileStoreProvider.overrideWith((ref) async => MemoryFileStore()),
    ],
    seed: seed == null ? null : (s) => seed(FinanceSeed(s.container)),
  );
  for (var i = 0; i < 4; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return (h, router);
}

/// Lets the new screen's data arrive (its skeleton animates until then), then
/// settles.
Future<void> _arrive(AppHarness h, WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await h.settle();
  }
  await tester.pumpAndSettle();
}

void main() {
  for (final kind in TfPlatformKind.values) {
    group('on ${kind.name}', () {
      final size = kind == TfPlatformKind.android
          ? const Size(360, 800)
          : const Size(1280, 900);

      for (final entry in <String, Type>{
        '/finance': FinanceScreen,
        '/finance/accounts': AccountsScreen,
        '/finance/transactions': TransactionsScreen,
        '/finance/transfers': TransfersScreen,
        '/finance/budgets': BudgetsScreen,
        '/finance/goals': SavingsScreen,
        '/finance/debts': DebtsScreen,
        '/finance/debts/some-id': DebtDetailScreen,
        '/finance/receipts': ReceiptVaultScreen,
      }.entries) {
        testWidgets('${entry.key} opens its screen inside the shell',
            (tester) async {
          final (h, router) = await _open(
            tester,
            entry.key,
            platform: kind,
            size: size,
          );
          expect(
            find.byType(entry.value),
            findsOneWidget,
            reason: entry.key,
          );
          expect(router.state.uri.path, entry.key);
          expectNoFrameworkError(tester);
          await h.dispose();
        });
      }
    });
  }

  testWidgets('the section tabs move between the finance screens',
      (tester) async {
    final (h, router) = await _open(tester, '/finance');
    await tester.tap(find.text('Transactions').first);
    await _arrive(h, tester);
    expect(router.state.uri.path, '/finance/transactions');
    await tester.tap(find.text('Transfers').first);
    await _arrive(h, tester);
    expect(router.state.uri.path, '/finance/transfers');
    await h.dispose();
  });

  testWidgets('an account link limits the transactions to that account',
      (tester) async {
    late String bankId;
    final (h, _) = await _open(
      tester,
      '/finance',
      seed: (s) async {
        final cash = await s.account('Cash', opening: 1000);
        final bank = await s.account('Bank', opening: 1000);
        bankId = bank.id;
        await s.expense(cash, 100, description: 'Cash lunch');
        await s.expense(bank, 200, description: 'Bank fee');
      },
    );
    FinanceTransactionsRoute(accountId: bankId).go(
      tester.element(find.byType(FinanceScreen)),
    );
    await _arrive(h, tester);
    expect(find.text('Bank fee'), findsOneWidget);
    expect(find.text('Cash lunch'), findsNothing);
    await h.dispose();
  });

  testWidgets(
      'a category on Trends opens its transactions for the period (P16)',
      (tester) async {
    late String foodId;
    final (h, router) = await _open(
      tester,
      '/finance/analytics',
      size: const Size(1280, 2400),
      seed: (s) async {
        final bank = await s.account('Bank', opening: 100000);
        final food = await s.category('Food');
        final rent = await s.category('Rent');
        foodId = food.id;
        await s.expense(bank, 300,
            category: food, description: 'Lunch', daysAgo: 3);
        await s.expense(bank, 500, category: rent, description: 'Room');
        // Outside the six-month window: not in the drill-down.
        await s.expense(bank, 700,
            category: food, description: 'Old dinner', daysAgo: 400);
      },
    );
    await _arrive(h, tester);
    final button = find.byKey(ValueKey('drill-$foodId'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await _arrive(h, tester);
    final uri = router.routerDelegate.currentConfiguration.uri;
    expect(uri.path, '/finance/transactions');
    expect(uri.queryParameters['category'], foodId);
    expect(uri.queryParameters['from'], '2026-06-01');
    expect(uri.queryParameters['to'], '2026-11-30');
    expect(uri.queryParameters['currency'], 'PKR');
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(find.text('Lunch'), findsWidgets);
    expect(find.text('Room'), findsNothing);
    expect(find.text('Old dinner'), findsNothing);
    await h.dispose();
  });

  testWidgets('uncategorised spending on Trends opens its transactions (P17)',
      (tester) async {
    final (h, router) = await _open(
      tester,
      '/finance/analytics',
      size: const Size(1280, 2400),
      seed: (s) async {
        final bank = await s.account('Bank', opening: 100000);
        final food = await s.category('Food');
        await s.expense(bank, 300,
            category: food, description: 'Lunch', daysAgo: 3);
        await s.expense(bank, 900, description: 'Mystery shop', daysAgo: 4);
        await s.income(bank, 5000, description: 'Loose pay', daysAgo: 5);
        // Outside the six-month window.
        await s.expense(bank, 700, description: 'Old mystery', daysAgo: 400);
      },
    );
    await _arrive(h, tester);
    final button = find.byKey(const ValueKey('drill-uncategorised'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await _arrive(h, tester);
    final uri = router.routerDelegate.currentConfiguration.uri;
    expect(uri.path, '/finance/transactions');
    expect(uri.queryParameters['uncategorised'], '1');
    expect(uri.queryParameters.containsKey('category'), isFalse);
    expect(uri.queryParameters['from'], '2026-06-01');
    expect(uri.queryParameters['currency'], 'PKR');
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(find.text('Mystery shop'), findsWidgets);
    expect(find.text('Lunch'), findsNothing, reason: 'it has a category');
    expect(find.text('Loose pay'), findsNothing, reason: 'income is not spend');
    expect(find.text('Old mystery'), findsNothing);
    await h.dispose();
  });

  testWidgets('the uncategorised link reads its location back', (tester) async {
    final link = FinanceTransactionsRoute(
      uncategorised: true,
      from: LocalDate(2026, 6, 1),
      currency: Currency.usd,
    );
    expect(link.location,
        '/finance/transactions?uncategorised=1&from=2026-06-01&currency=USD');
    expect(link.isDrillDown, isTrue);
    // A category wins over the flag, so the two never travel together.
    expect(
      const FinanceTransactionsRoute(categoryId: 'c1', uncategorised: true)
          .location,
      '/finance/transactions?category=c1',
    );
  });

  testWidgets('a drill-down link reads its location back', (tester) async {
    final link = FinanceTransactionsRoute(
      categoryId: 'c1',
      from: LocalDate(2026, 6, 1),
      to: LocalDate(2026, 11, 30),
      currency: Currency.usd,
    );
    expect(link.location,
        '/finance/transactions?category=c1&from=2026-06-01&to=2026-11-30&currency=USD');
    expect(link.isDrillDown, isTrue);
    expect(const FinanceTransactionsRoute(accountId: 'a').isDrillDown, isFalse);
  });

  testWidgets('the typed routes read their location back', (tester) async {
    expect(const FinanceTransfersRoute().location, '/finance/transfers');
    expect(const FinanceAccountsRoute().location, '/finance/accounts');
    expect(const FinanceDebtsRoute().location, '/finance/debts');
    expect(const FinanceReceiptsRoute().location, '/finance/receipts');
    expect(const FinanceDebtRoute('a b').location, '/finance/debts/a%20b');
  });
}
