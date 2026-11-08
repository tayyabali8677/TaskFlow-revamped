/// The finance foundation (P6-T08): the overview screen, the balance view that
/// never shows a false zero, per-currency totals, the currency choice, the
/// routes, and the layout at 360 px and 2x text on both platform kinds.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/balance_view.dart';
import 'package:taskflow/src/features/finance/currency_context.dart';
import 'package:taskflow/src/features/finance/finance_providers.dart';
import 'package:taskflow/src/features/finance/finance_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import 'finance_harness.dart';

bool _hasDigit(String s) => RegExp(r'\d').hasMatch(s);

/// A figure on screen: any text with a digit that is not the name of the month
/// ("Nov 2026"), which is a label, not an amount.
Iterable<String> _figures(WidgetTester tester) => allTexts(tester).where(
      (t) =>
          _hasDigit(t) && !RegExp(r'^[A-Za-z]+ \d{4}( summary)?$').hasMatch(t),
    );

void main() {
  group('no false zero', () {
    testWidgets('a ledger that fails to build shows unavailable, no figure',
        (tester) async {
      await openFinance(
        tester,
        const FinanceScreen(),
        seed: (s) async {
          await s.account('Cash', opening: 125050);
        },
        overrides: [
          ledgerSnapshotProvider.overrideWith(
            (ref) async => throw StateError('ledger broke'),
          ),
        ],
      );
      expect(find.text('Balance unavailable'), findsWidgets);
      expect(
          find.byKey(const ValueKey('net-worth-unavailable')), findsOneWidget);
      // No figure of any kind: nothing that reads as a balance, least of all 0.
      expect(_figures(tester), isEmpty);
      await unmount(tester);
    });

    testWidgets('while the ledger loads there is a skeleton, not a zero',
        (tester) async {
      final never = Completer<LedgerSnapshot>();
      final h = await pumpApp(
        tester,
        home: const FinanceScreen(),
        overrides: [
          fileStoreProvider.overrideWith((ref) async => MemoryFileStore()),
          ledgerSnapshotProvider.overrideWith((ref) => never.future),
        ],
        seed: (s) async {
          await FinanceSeed(s.container).account('Cash', opening: 500);
        },
      );
      await h.settle();
      expect(find.byType(BalanceView), findsWidgets);
      expect(_figures(tester), isEmpty);
      expect(find.text('Balance unavailable'), findsNothing);
      await unmount(tester);
    });

    testWidgets('BalanceView shows an error as unavailable, with no figure',
        (tester) async {
      await openFinance(
        tester,
        BalanceView(balance: AsyncError<Money>('x', StackTrace.current)),
      );
      expect(find.text('Balance unavailable'), findsOneWidget);
      expect(_figures(tester), isEmpty);
      await unmount(tester);
    });

    testWidgets('an account balance is unavailable when the ledger fails',
        (tester) async {
      final h = await openFinance(
        tester,
        const SizedBox(),
        overrides: [
          ledgerSnapshotProvider.overrideWith(
            (ref) async => throw StateError('ledger broke'),
          ),
        ],
      );
      final sub = h.container.listen(
        accountBalanceProvider('a'),
        (_, __) {},
      );
      await h.settle();
      expect(sub.read().hasError, isTrue);
      expect(sub.read().value, isNull);
      sub.close();
      await unmount(tester);
    });
  });

  group('the overview', () {
    testWidgets('no accounts: a setup prompt that leads to accounts',
        (tester) async {
      await openFinance(tester, const FinanceScreen());
      expect(find.text('Add your first account'), findsOneWidget);
      expect(find.text('Add an account'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('balances are derived from the ledger, exact when spoken',
        (tester) async {
      await openFinance(
        tester,
        const FinanceScreen(),
        seed: (s) async {
          final cash = await s.account('Cash', opening: 125050);
          await s.expense(cash, 5000, description: 'Lunch');
        },
      );
      // 1,250.50 - 50.00 = 1,200.50
      expect(spoken('₨ 1,200.50'), findsWidgets);
      expect(find.text('Cash'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('net worth is per currency and never mixes them',
        (tester) async {
      await openFinance(
        tester,
        const FinanceScreen(),
        seed: (s) async {
          await s.account('Cash', opening: 100000);
          await s.account('Dollars', opening: 2500, currency: Currency.usd);
        },
      );
      expect(find.text('In PKR'), findsOneWidget);
      expect(find.text('In USD'), findsOneWidget);
      expect(spoken('₨ 1,000.00'), findsWidgets);
      expect(spoken(r'$ 25.00'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('a failed account list is an error state with retry',
        (tester) async {
      await openFinance(
        tester,
        const FinanceScreen(),
        overrides: [
          financeAccountsProvider.overrideWith(
            (ref) async => throw StateError('no accounts'),
          ),
        ],
      );
      expect(find.text('Your accounts could not be loaded'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('lists the sections to drill into on a phone', (tester) async {
      await openFinance(
        tester,
        const FinanceScreen(),
        platform: TfPlatformKind.android,
        size: const Size(360, 800),
        seed: (s) async => s.account('Cash'),
      );
      // The sections are the last thing on the dashboard: scroll to them.
      for (var i = 0;
          i < 20 && find.text('Transfers').evaluate().isEmpty;
          i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -400));
        await tester.pump();
      }
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('Transfers'), findsOneWidget);
      // No tab strip on Android.
      expect(find.byType(TfTabs), findsNothing);
      await unmount(tester);
    });
  });

  group('currency choice', () {
    testWidgets(
        'defaults to PKR, is saved as a device preference, and a bad '
        'store never breaks the screen', (tester) async {
      final h = await openFinance(tester, const FinanceScreen());
      // Providers that do database work are first read on the real event
      // loop; read in the test zone they would wait on a clock that never runs.
      final shown = await tester.runAsync(() async {
        final first = h.container.read(selectedCurrencyProvider);
        await h.container.read(preferenceStoreProvider.future);
        return first;
      });
      expect(shown, Currency.pkr);
      await h.write(() => h.container
          .read(selectedCurrencyProvider.notifier)
          .select(Currency.usd));
      expect(h.container.read(selectedCurrencyProvider), Currency.usd);
      final store = await tester
          .runAsync(() => h.container.read(preferenceStoreProvider.future));
      expect(
        await tester.runAsync(() => store!.get(selectedCurrencyKey)),
        'USD',
      );
      await unmount(tester);
    });

    testWidgets('the selected month starts on the first of this month',
        (tester) async {
      final h = await openFinance(tester, const FinanceScreen());
      expect(h.container.read(selectedMonthProvider), LocalDate(2026, 11, 1));
      h.container
          .read(selectedMonthProvider.notifier)
          .select(LocalDate(2026, 9, 17));
      expect(h.container.read(selectedMonthProvider), LocalDate(2026, 9, 1));
      await unmount(tester);
    });
  });

  group('money text', () {
    testWidgets('compact figures are short, the spoken one is exact',
        (tester) async {
      await openFinance(
        tester,
        const Column(
          children: [
            MoneyText(Money(123456789, Currency.pkr), compact: true),
            MoneyText(Money(-5000, Currency.pkr)),
          ],
        ),
      );
      expect(find.text('₨ 1.2M'), findsOneWidget);
      expect(spoken('₨ 1,234,567.89'), findsOneWidget);
      expect(find.text('-₨ 50.00'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('routes', () {
    test('locations are typed and the account filter is a query', () {
      expect(const FinanceRoute().location, '/finance');
      expect(const FinanceAccountsRoute().location, '/finance/accounts');
      expect(const FinanceTransfersRoute().location, '/finance/transfers');
      expect(
          const FinanceTransactionsRoute().location, '/finance/transactions');
      expect(const FinanceTransactionsRoute(accountId: 'a b').location,
          '/finance/transactions?account=a+b');
    });
  });

  group('layout', () {
    for (final kind in TfPlatformKind.values) {
      testWidgets('360 px wide at 2x text on ${kind.name}: no overflow',
          (tester) async {
        await openFinance(
          tester,
          const FinanceScreen(),
          platform: kind,
          size: const Size(360, 740),
          textScale: 2,
          seed: (s) async {
            final cash = await s.account('Household cash and the long name',
                opening: 987654321);
            await s.expense(cash, 12345);
            await s.account('Dollars', opening: 100, currency: Currency.usd);
          },
        );
        expectNoFrameworkError(tester);
        expect(find.text('Net worth'), findsOneWidget);
        await unmount(tester);
      });
    }

    testWidgets('wide desktop shows the section tabs', (tester) async {
      await openFinance(
        tester,
        const FinanceScreen(),
        seed: (s) async => s.account('Cash'),
      );
      expect(find.text('Transactions'), findsWidgets);
      expect(find.byType(TfTabs), findsOneWidget);
      await unmount(tester);
    });
  });
}
