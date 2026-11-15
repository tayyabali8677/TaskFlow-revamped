/// The routes under `/finance`, registered as children of the Finance
/// destination so every section opens inside the shell with Finance selected.
library;

import 'package:go_router/go_router.dart';

import '../../router/app_routes.dart';
import 'accounts/accounts_screen.dart';
import 'analytics/finance_analytics_screen.dart';
import 'budgets/budgets_screen.dart';
import 'debts/debt_detail_screen.dart';
import 'debts/debts_screen.dart';
import 'receipts/receipt_vault_screen.dart';
import 'savings/savings_screen.dart';
import 'statements/statements_screen.dart';
import 'transactions/transactions_screen.dart';
import 'transfers/transfers_screen.dart';

/// Children of `/finance`. Each finance screen adds its route here.
List<RouteBase> financeChildren() => <RouteBase>[
      GoRoute(
        path: financeTransactionsSegment,
        name: 'finance-transactions',
        builder: (context, state) => TransactionsScreen(
          link: FinanceTransactionsRoute.fromState(state),
        ),
      ),
      GoRoute(
        path: financeTransfersSegment,
        name: 'finance-transfers',
        builder: (context, state) => const TransfersScreen(),
      ),
      GoRoute(
        path: financeBudgetsSegment,
        name: 'finance-budgets',
        builder: (context, state) => const BudgetsScreen(),
      ),
      GoRoute(
        path: financeSavingsSegment,
        name: 'finance-goals',
        builder: (context, state) => const SavingsScreen(),
      ),
      GoRoute(
        path: financeDebtsSegment,
        name: 'finance-debts',
        builder: (context, state) => const DebtsScreen(),
        routes: [
          GoRoute(
            path: ':$idParam',
            name: 'finance-debt',
            builder: (context, state) => DebtDetailScreen(
              debtId: FinanceDebtRoute.fromState(state).id,
            ),
          ),
        ],
      ),
      GoRoute(
        path: financeReceiptsSegment,
        name: 'finance-receipts',
        builder: (context, state) => const ReceiptVaultScreen(),
      ),
      GoRoute(
        path: financeStatementsSegment,
        name: 'finance-statements',
        builder: (context, state) => StatementsScreen(
          link: FinanceStatementsRoute.fromState(state),
        ),
      ),
      GoRoute(
        path: financeAnalyticsSegment,
        name: 'finance-analytics',
        builder: (context, state) => const FinanceAnalyticsScreen(),
      ),
      GoRoute(
        path: financeAccountsSegment,
        name: 'finance-accounts',
        builder: (context, state) => const AccountsScreen(),
      ),
    ];
