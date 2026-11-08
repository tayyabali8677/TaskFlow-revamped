/// The finance dashboard (S-58): net worth per currency, the month's income and
/// spending, where it went (a chart with the same numbers as text), budget
/// health with dismissable alerts, goals and debts at a glance, recent
/// transactions; the month and currency choice; a setup prompt with no account;
/// every card failing on its own, no zero invented anywhere a figure could not
/// be computed; and the layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/finance_providers.dart';
import 'package:taskflow/src/features/finance/finance_screen.dart';
import 'package:taskflow/src/features/finance/planning_providers.dart';
import 'package:taskflow/src/features/finance/transaction_form/transaction_form_providers.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import 'finance_harness.dart';
import 'planning_test_support.dart';

late AppHarness _h;
late AccountRow _cash;
late FinanceCategoryRow _food;
late FinanceCategoryRow _fuel;
const _pkr = Currency.pkr;

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1800),
  double textScale = 1,
  Future<void> Function(FinanceSeed s)? seed,
  bool settle = true,
  List<Override> overrides = const [],
}) async {
  _h = await openFinance(
    tester,
    const FinanceScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    seed: seed,
    settle: settle,
    overrides: overrides,
  );
  return _h;
}

Future<void> _base(FinanceSeed s) async {
  _cash = await s.account('Cash', opening: 1000000);
  _food = await s.category('Groceries');
  _fuel = await s.category('Fuel');
}

/// An expense on a given date (the harness clock is 2026-11-01).
Future<TransactionRow> _spend(
  FinanceSeed s,
  int minor,
  LocalDate date, {
  FinanceCategoryRow? category,
  String? description,
}) =>
    s.transactions.create(
      accountId: _cash.id,
      type: EntryType.expense,
      amount: Money(minor, _pkr),
      date: date,
      categoryId: category?.id,
      description: description,
    );

Future<TransactionRow> _earn(FinanceSeed s, int minor, LocalDate date) =>
    s.transactions.create(
      accountId: _cash.id,
      type: EntryType.income,
      amount: Money(minor, _pkr),
      date: date,
    );

Future<void> _limit(
  FinanceSeed s,
  FinanceCategoryRow c,
  int minor, {
  LocalMonth? month,
}) =>
    s.container.read(budgetRepositoryProvider).setLimit(
          categoryId: c.id,
          month: month ?? LocalMonth(2026, 11),
          limit: Money(minor, _pkr),
        );

Finder _card(String key) => find.byKey(ValueKey(key));

final _nov = LocalDate(2026, 11, 1);
final _oct = LocalDate(2026, 10, 10);

void main() {
  group('with no account', () {
    testWidgets('a setup prompt leads to creating one, no cards',
        (tester) async {
      await _open(tester);
      expect(find.text('Add your first account'), findsOneWidget);
      expect(_card('dash-month'), findsNothing);
      expect(find.text('Add transaction'), findsNothing);
      await unmount(tester);
    });
  });

  group('net worth', () {
    testWidgets('per currency, never mixed, with the accounts', (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await s.account('Dollars', opening: 2500, currency: Currency.usd);
      });
      final card = _card('dash-net-worth');
      expect(find.descendant(of: card, matching: find.text('In PKR')),
          findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('In USD')),
          findsOneWidget);
      expect(find.descendant(of: card, matching: spoken('₨ 10,000.00')),
          findsWidgets);
      expect(find.descendant(of: card, matching: spoken(r'$ 25.00')),
          findsWidgets);
      expect(find.descendant(of: card, matching: find.text('Dollars')),
          findsOneWidget);
      await unmount(tester);
    });

    testWidgets('it follows a new record', (tester) async {
      await _open(tester, seed: _base);
      expect(
        find.descendant(
            of: _card('dash-net-worth'), matching: spoken('₨ 10,000.00')),
        findsWidgets,
      );
      await _h.write(() => _spend(FinanceSeed(_h.container), 250000, _nov));
      expect(
        find.descendant(
            of: _card('dash-net-worth'), matching: spoken('₨ 7,500.00')),
        findsWidgets,
      );
      await unmount(tester);
    });
  });

  group('the month', () {
    testWidgets('income, spending and net come from the live records',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _earn(s, 500000, _nov);
        await _spend(s, 120000, _nov, category: _food);
        await _spend(s, 80000, _nov, category: _fuel);
        // Voided: counts nowhere.
        final gone = await _spend(s, 999900, _nov);
        await s.transactions.voidRecord(gone.id, reason: 'duplicate');
        // October is the month before: 400.00 spent.
        await _spend(s, 40000, _oct, category: _food);
      });
      final card = _card('dash-month');
      expect(find.descendant(of: card, matching: spoken('₨ 5,000.00')),
          findsOneWidget);
      expect(find.descendant(of: card, matching: spoken('₨ 2,000.00')),
          findsOneWidget);
      expect(find.descendant(of: card, matching: spoken('₨ 3,000.00')),
          findsOneWidget);
      // Spending 2,000 against 400 last month: 400 percent more.
      expect(find.text('Spending is 400 percent more than last month.'),
          findsOneWidget);
      expect(find.text('Savings rate: 60 percent of income.'), findsOneWidget);
      expect(spoken('Income ₨ 5,000.00, spending ₨ 2,000.00'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a month with no records says so, and no savings rate',
        (tester) async {
      await _open(tester, seed: _base);
      expect(find.text('No records in November 2026.'), findsOneWidget);
      expect(find.byKey(const ValueKey('dash-rate')), findsNothing);
      await unmount(tester);
    });

    testWidgets('no income means no savings rate, said plainly',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _spend(s, 1000, _nov);
      });
      expect(find.text('No income this month, so there is no savings rate.'),
          findsOneWidget);
      await unmount(tester);
    });

    testWidgets('the month stepper changes every card', (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _spend(s, 40000, _oct, category: _food, description: 'Oct food');
        await _spend(s, 10000, _nov, category: _fuel);
      });
      await tapAndPump(
        tester,
        _h,
        find.byWidgetPredicate(
          (w) => w is TfIconButton && w.semanticLabel == 'Previous month',
        ),
      );
      expect(find.text('October 2026'), findsWidgets);
      expect(
        find.descendant(of: _card('dash-month'), matching: spoken('₨ 400.00')),
        findsWidgets,
      );
      expect(find.text('Groceries'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('the currency choice switches the figures', (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final usd =
            await s.account('Dollars', opening: 0, currency: Currency.usd);
        await s.transactions.create(
          accountId: usd.id,
          type: EntryType.income,
          amount: const Money(7500, Currency.usd),
          date: _nov,
        );
        await _spend(s, 1000, _nov);
      });
      expect(
          find.descendant(of: _card('dash-month'), matching: spoken('₨ 10.00')),
          findsWidgets);
      await tapAndPump(tester, _h, find.text('USD').last);
      expect(
        find.descendant(of: _card('dash-month'), matching: spoken(r'$ 75.00')),
        findsWidgets,
      );
      await unmount(tester);
    });
  });

  group('spending by category', () {
    testWidgets('the chart has one spoken summary and the numbers as text',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _spend(s, 60000, _nov, category: _food);
        await _spend(s, 40000, _nov, category: _fuel);
      });
      final card = _card('dash-spending');
      expect(find.descendant(of: card, matching: find.text('Groceries')),
          findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('60%')),
          findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('40%')),
          findsOneWidget);
      expect(
        spoken('Spending by category: Groceries 60 percent, Fuel 40 percent.'),
        findsOneWidget,
      );
      await unmount(tester);
    });

    testWidgets('more than five categories are grouped as Other',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        for (var i = 0; i < 7; i++) {
          final c = await s.category('Cat $i');
          await _spend(s, 10000 - i * 100, _nov, category: c);
        }
      });
      expect(
          find.descendant(
              of: _card('dash-spending'), matching: find.text('Other')),
          findsOneWidget);
      await unmount(tester);
    });

    testWidgets('no spending says so instead of drawing an empty chart',
        (tester) async {
      await _open(tester, seed: _base);
      expect(find.text('No spending this month.'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('budget health', () {
    testWidgets('an over-limit category is alerted, and can be dismissed',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, 10000);
        await _limit(s, _fuel, 50000);
        await _spend(s, 12500, _nov, category: _food);
        await _spend(s, 1000, _nov, category: _fuel);
      });
      final card = _card('dash-budgets');
      expect(find.descendant(of: card, matching: find.text('Over budget')),
          findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.text('Spent ₨ 125.00 of ₨ 100.00. Over by ₨ 25.00.'),
        ),
        findsOneWidget,
      );
      // Fuel is on track: not an alert.
      expect(
          find.descendant(of: card, matching: find.text('Fuel')), findsNothing);
      await tapAndPump(
        tester,
        _h,
        find.byWidgetPredicate(
          (w) =>
              w is TfIconButton &&
              w.semanticLabel == 'Dismiss the alert for Groceries',
        ),
      );
      expect(find.descendant(of: card, matching: find.text('Over budget')),
          findsNothing);
      expect(find.text('No budget needs attention.'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('no budgets says how to start', (tester) async {
      await _open(tester, seed: _base);
      expect(
        find.text(
            'No budgets for this month. Set limits to see how you are doing.'),
        findsOneWidget,
      );
      await unmount(tester);
    });
  });

  group('goals and debts', () {
    testWidgets('open goals show their progress, debts the totals',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final savings = s.container.read(savingsRepositoryProvider);
        final goal = await savings.createGoal(
          name: 'Laptop',
          target: const Money(100000, _pkr),
        );
        await savings.contribute(
          goal.id,
          amount: const Money(25000, _pkr),
          date: _nov,
          accountId: _cash.id,
        );
        final debts = s.container.read(debtRepositoryProvider);
        final lent = await debts.create(
          direction: DebtDirection.lent,
          original: const Money(300000, _pkr),
          date: _nov,
          person: 'Ali',
        );
        await debts.addRepayment(
          lent.id,
          amount: const Money(100000, _pkr),
          date: _nov,
        );
        await debts.create(
          direction: DebtDirection.borrowed,
          original: const Money(50000, _pkr),
          date: _nov,
          person: 'Sara',
        );
      });
      expect(find.text('Laptop, 25 percent'), findsOneWidget);
      expect(find.text('₨ 250.00 of ₨ 1,000.00'), findsOneWidget);
      final debts = _card('dash-debts');
      expect(find.descendant(of: debts, matching: spoken('₨ 2,000.00')),
          findsOneWidget);
      expect(find.descendant(of: debts, matching: spoken('₨ 500.00')),
          findsOneWidget);
      expect(find.text('2 open debts'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('none yet says so on each card', (tester) async {
      await _open(tester, seed: _base);
      expect(find.text('No open savings goals.'), findsOneWidget);
      expect(find.text('No open debts in this currency.'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('recent transactions', () {
    testWidgets('the latest, newest first, a voided one left out',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _spend(s, 100, _nov.addDays(-5), description: 'Older');
        await _spend(s, 200, _nov, description: 'Newest');
        final gone = await _spend(s, 300, _nov, description: 'Voided one');
        await s.transactions.voidRecord(gone.id);
      });
      final card = _card('dash-recent');
      expect(find.descendant(of: card, matching: find.text('Voided one')),
          findsNothing);
      final newest = tester.getTopLeft(find.descendant(
        of: card,
        matching: find.text('Newest'),
      ));
      final older = tester.getTopLeft(find.descendant(
        of: card,
        matching: find.text('Older'),
      ));
      expect(newest.dy, lessThan(older.dy));
      expect(find.descendant(of: card, matching: spoken('-₨ 2.00')),
          findsOneWidget);
      await unmount(tester);
    });

    testWidgets('Add transaction opens the form', (tester) async {
      await _open(tester, seed: _base);
      await tapAndPump(tester, _h, find.text('Add transaction'));
      expect(find.text('New transaction'), findsWidgets);
      await unmount(tester);
    });
  });

  group('each card fails on its own', () {
    testWidgets('budgets down: the rest still shows figures', (tester) async {
      await _open(
        tester,
        seed: (s) async {
          await _base(s);
          await _earn(s, 500000, _nov);
        },
        overrides: [
          budgetRowsProvider.overrideWith(
            (ref) async => throw StateError('budgets broke'),
          ),
        ],
      );
      expect(find.text('Budget status is unavailable.'), findsOneWidget);
      expect(
        find.descendant(
            of: _card('dash-month'), matching: spoken('₨ 5,000.00')),
        findsWidgets,
      );
      expect(find.text('Try again'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('goals down: budgets and the month are unaffected',
        (tester) async {
      await _open(
        tester,
        seed: (s) async {
          await _base(s);
          await _earn(s, 500000, _nov);
        },
        overrides: [
          savingsGoalRowsProvider.overrideWith(
            (ref) async => throw StateError('goals broke'),
          ),
        ],
      );
      expect(find.text('Savings goals are unavailable.'), findsOneWidget);
      expect(find.text('Budget status is unavailable.'), findsNothing);
      expect(
        find.descendant(
            of: _card('dash-month'), matching: spoken('₨ 5,000.00')),
        findsWidgets,
      );
      await unmount(tester);
    });

    testWidgets('recent transactions down: net worth still reads',
        (tester) async {
      await _open(
        tester,
        seed: _base,
        overrides: [
          recentTransactionsProvider.overrideWith(
            (ref) async => throw StateError('recent broke'),
          ),
        ],
      );
      expect(find.text('Recent transactions are unavailable.'), findsOneWidget);
      expect(
        find.descendant(
            of: _card('dash-net-worth'), matching: spoken('₨ 10,000.00')),
        findsWidgets,
      );
      await unmount(tester);
    });

    testWidgets('a ledger that fails reads unavailable everywhere, no zero',
        (tester) async {
      await _open(
        tester,
        seed: (s) async {
          await _base(s);
          await _limit(s, _food, 10000);
        },
        overrides: [
          ledgerSnapshotProvider.overrideWith(
            (ref) async => throw StateError('ledger broke'),
          ),
        ],
      );
      expect(find.text('The totals for this month are unavailable.'),
          findsOneWidget);
      expect(find.text('Spending by category is unavailable.'), findsOneWidget);
      expect(find.text('Budget status is unavailable.'), findsOneWidget);
      expect(find.text('Savings goals are unavailable.'), findsOneWidget);
      expect(find.text('Debts are unavailable.'), findsOneWidget);
      expect(find.text('Balance unavailable'), findsWidgets);
      final figures = visibleTexts(tester).where(
        (t) =>
            RegExp(r'\d').hasMatch(t) &&
            !RegExp(r'^[A-Za-z]+ \d{4}( summary)?$').hasMatch(t),
      );
      expect(figures, isEmpty);
      await unmount(tester);
    });

    testWidgets('while the ledger loads: skeletons, not zeros', (tester) async {
      final never = Completer<LedgerSnapshot>();
      await _open(
        tester,
        settle: false,
        seed: _base,
        overrides: [ledgerSnapshotProvider.overrideWith((ref) => never.future)],
      );
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(find.text('No spending this month.'), findsNothing);
      expect(find.text('No open debts in this currency.'), findsNothing);
      await unmount(tester);
    });
  });

  group('going into a section', () {
    testWidgets('the card links open budgets, goals and debts', (tester) async {
      final router = buildAppRouter(initialLocation: '/finance');
      addTearDown(router.dispose);
      final h = await pumpApp(
        tester,
        router: router,
        size: const Size(1280, 1800),
        overrides: [
          fileStoreProvider.overrideWith((ref) async => MemoryFileStore()),
        ],
        seed: (s) async => _base(FinanceSeed(s.container)),
      );
      _h = h;
      for (var i = 0; i < 4; i++) {
        await h.settle();
        await tester.pumpAndSettle();
      }
      for (final entry in {
        'View budgets': '/finance/budgets',
        'View goals': '/finance/goals',
        'View debts': '/finance/debts',
      }.entries) {
        router.go('/finance');
        await pumpAll(tester, h);
        await tapAndPump(tester, h, find.text(entry.key));
        expect(router.state.uri.path, entry.value, reason: entry.key);
      }
      await h.dispose();
    });
  });

  group('layout', () {
    for (final kind in TfPlatformKind.values) {
      testWidgets('360 px wide at 2x text on ${kind.name}: no overflow',
          (tester) async {
        await _open(
          tester,
          platform: kind,
          size: const Size(360, 760),
          textScale: 2,
          seed: (s) async {
            await _base(s);
            await _earn(s, 987654321, _nov);
            for (var i = 0; i < 7; i++) {
              final c = await s.category('A category with a long name $i');
              await _spend(s, 10000 + i, _nov, category: c);
              await _limit(s, c, 5000);
            }
            final savings = s.container.read(savingsRepositoryProvider);
            await savings.createGoal(
              name: 'A goal whose name is long enough to wrap',
              target: const Money(99999999, _pkr),
            );
            await s.account('Dollars', opening: 100, currency: Currency.usd);
          },
        );
        expectNoFrameworkError(tester);
        await unmount(tester);
      });
    }

    testWidgets('wide windows use two columns, phones one', (tester) async {
      await _open(tester, seed: _base);
      final month = tester.getTopLeft(_card('dash-month'));
      final budgets = tester.getTopLeft(_card('dash-budgets'));
      expect(month.dx, lessThan(budgets.dx));
      expect(budgets.dy, lessThan(month.dy + 200));
      expectNoFrameworkError(tester);
      await unmount(tester);

      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 3000),
        seed: _base,
      );
      final m2 = tester.getTopLeft(_card('dash-month'));
      final b2 = tester.getTopLeft(_card('dash-budgets'));
      expect(m2.dx, b2.dx);
      expect(m2.dy, lessThan(b2.dy));
      await unmount(tester);
    });
  });
}
