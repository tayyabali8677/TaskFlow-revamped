/// The finance sections are reachable by their paths, inside the shell with
/// Finance selected, on both platform kinds; an account link filters the
/// transactions.
library;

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

  testWidgets('the typed routes read their location back', (tester) async {
    expect(const FinanceTransfersRoute().location, '/finance/transfers');
    expect(const FinanceAccountsRoute().location, '/finance/accounts');
    expect(const FinanceDebtsRoute().location, '/finance/debts');
    expect(const FinanceReceiptsRoute().location, '/finance/receipts');
    expect(const FinanceDebtRoute('a b').location, '/finance/debts/a%20b');
  });
}
