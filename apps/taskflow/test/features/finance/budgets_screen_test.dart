/// Budgets (S-63): the states of a limit, a limit carried into later months and
/// said so, setting a limit (typed amounts in any digits, a failed save keeps
/// the text), removing, copying last month forward, suggestions from past
/// spending, each with a guarded Undo; the empty, loading and error states;
/// and the layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/budgets/budgets_screen.dart';
import 'package:taskflow/src/features/finance/finance_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import 'finance_harness.dart';
import 'planning_test_support.dart';

late AppHarness _h;

final _nov = LocalMonth(2026, 11);
final _oct = LocalMonth(2026, 10);

late AccountRow _cash;
late FinanceCategoryRow _food;
late FinanceCategoryRow _fuel;

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1600),
  double textScale = 1,
  Future<void> Function(FinanceSeed s)? seed,
  bool settle = true,
  List<Override> overrides = const [],
}) async {
  _h = await openFinance(
    tester,
    const BudgetsScreen(),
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

BudgetRepository _repo() => _h.container.read(budgetRepositoryProvider);

Future<BudgetLimitRow> _limit(
  FinanceSeed s,
  FinanceCategoryRow category,
  LocalMonth month,
  int minor, {
  int? threshold,
}) =>
    s.container.read(budgetRepositoryProvider).setLimit(
          categoryId: category.id,
          month: month,
          limit: Money(minor, Currency.pkr),
          thresholdPercent: threshold,
        );

Future<BudgetLimitRow?> _find(FinanceCategoryRow c, LocalMonth m) =>
    _h.write(() => _repo().find(c.id, m));

Future<void> _tap(WidgetTester tester, Finder finder) =>
    tapAndPump(tester, _h, finder);

void main() {
  group('states of a limit', () {
    testWidgets('under, near, at and over are written out', (tester) async {
      final transport = <FinanceCategoryRow>[];
      await _open(tester, seed: (s) async {
        await _base(s);
        final bus = await s.category('Transport');
        final rent = await s.category('Rent');
        transport.addAll([bus, rent]);
        for (final c in [_food, _fuel, bus, rent]) {
          await _limit(s, c, _nov, 10000);
        }
        await s.expense(_cash, 2000, category: _food);
        await s.expense(_cash, 8500, category: _fuel);
        await s.expense(_cash, 10000, category: bus);
        await s.expense(_cash, 12500, category: rent);
      });
      expect(find.text('On track'), findsOneWidget);
      expect(find.text('Near the limit'), findsOneWidget);
      expect(find.text('At the limit'), findsOneWidget);
      expect(find.text('Over budget'), findsOneWidget);
      expect(find.text('Spent ₨ 125.00 of ₨ 100.00. Over by ₨ 25.00.'),
          findsOneWidget);
      expect(find.text('Spent ₨ 20.00 of ₨ 100.00. ₨ 80.00 left.'),
          findsOneWidget);
      // Over budget is listed first.
      final overTop = tester.getTopLeft(find.text('Over budget')).dy;
      final underTop = tester.getTopLeft(find.text('On track')).dy;
      expect(overTop, lessThan(underTop));
      expectNoFrameworkError(tester);
      await unmount(tester);
    });

    testWidgets('a voided expense does not count against the limit',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _nov, 10000);
        final gone = await s.expense(_cash, 9000, category: _food);
        await s.transactions.voidRecord(gone.id, reason: 'duplicate');
      });
      expect(find.text('No spending yet'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('the summary adds the limits and the spending of the month',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _nov, 10000);
        await _limit(s, _fuel, _nov, 20000);
        await s.expense(_cash, 4000, category: _food);
        await s.expense(_cash, 6000, category: _fuel);
        await s.expense(_cash, 700);
      });
      final summary = find.byKey(const ValueKey('budget-summary'));
      expect(summary, findsOneWidget);
      expect(
        find.descendant(of: summary, matching: spoken('₨ 300.00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: spoken('₨ 100.00')),
        findsOneWidget,
      );
      expect(find.text('Spending without a limit: ₨ 7.00'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('a limit carried into later months', () {
    testWidgets('says where it comes from and cannot be removed here',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _oct, 10000);
      });
      expect(find.text('Limit carried over from October 2026'), findsOneWidget);
      await tester.tap(find.byWidgetPredicate(
        (w) => w is TfIconButton && w.semanticLabel == 'Actions for Groceries',
      ));
      await pumpAll(tester, _h);
      expect(find.text('Go to October 2026'), findsOneWidget);
      expect(
        find.text('This limit comes from October 2026. Remove it there.'),
        findsNothing,
      );
      await pressKey(tester, LogicalKeyboardKey.escape);
      await unmount(tester);
    });

    testWidgets('Go to the month it was set in', (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _oct, 10000);
      });
      await chooseFromMenu(
        tester,
        _h,
        'Actions for Groceries',
        'Go to October 2026',
      );
      expect(find.text('October 2026'), findsWidgets);
      expect(find.text('Limit carried over from October 2026'), findsNothing);
      await unmount(tester);
    });

    testWidgets('editing an inherited limit writes this month only',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _oct, 10000);
      });
      await chooseFromMenu(
        tester,
        _h,
        'Actions for Groceries',
        'Edit limit',
      );
      expect(
        find.textContaining(
            'November 2026 uses the limit set for October 2026'),
        findsOneWidget,
      );
      await typeInto(tester, 'Monthly limit (PKR)', '250');
      await _tap(tester, find.text('Save').last);
      expect((await _find(_food, _nov))!.limitMinor, 25000);
      expect((await _find(_food, _oct))!.limitMinor, 10000);
      expect(find.text('Limit carried over from October 2026'), findsNothing);
      await unmount(tester);
    });

    testWidgets('the month stepper moves between months', (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _oct, 10000);
      });
      await _tap(
          tester,
          find.byWidgetPredicate(
            (w) => w is TfIconButton && w.semanticLabel == 'Previous month',
          ));
      expect(find.text('October 2026'), findsWidgets);
      expect(find.text('Limit carried over from October 2026'), findsNothing);
      await _tap(
          tester,
          find.byWidgetPredicate(
            (w) => w is TfIconButton && w.semanticLabel == 'Next month',
          ));
      await _tap(
          tester,
          find.byWidgetPredicate(
            (w) => w is TfIconButton && w.semanticLabel == 'Next month',
          ));
      expect(find.text('December 2026'), findsWidgets);
      expect(find.text('Limit carried over from October 2026'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('setting a limit', () {
    testWidgets('a typed amount in Urdu digits is read and saved',
        (tester) async {
      await _open(tester, seed: _base);
      await _tap(tester, find.text('Set a limit').first);
      await pickOption(tester, _h, 'Category', 'Groceries');
      await typeInto(tester, 'Monthly limit (PKR)', '٥٠٠٠');
      await _tap(tester, find.text('Save').last);
      expect((await _find(_food, _nov))!.limitMinor, 500000);
      expect((await _find(_food, _nov))!.alertThresholdPct, 80);
      expectToast('Limit saved.', action: 'Undo');
      expect(find.text('Groceries'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('a bad amount keeps what was typed and says what is wrong',
        (tester) async {
      await _open(tester, seed: _base);
      await _tap(tester, find.text('Set a limit').first);
      await pickOption(tester, _h, 'Category', 'Groceries');
      await typeInto(tester, 'Monthly limit (PKR)', '12.345');
      await _tap(tester, find.text('Save').last);
      expect(find.textContaining('decimal'), findsWidgets);
      expect(
        tester
            .widget<EditableText>(find.descendant(
              of: fieldByLabel('Monthly limit (PKR)'),
              matching: find.byType(EditableText),
            ))
            .controller
            .text,
        '12.345',
      );
      expect(await _find(_food, _nov), isNull);
      await unmount(tester);
    });

    testWidgets('a threshold outside 1 to 100 is refused', (tester) async {
      await _open(tester, seed: _base);
      await _tap(tester, find.text('Set a limit').first);
      await pickOption(tester, _h, 'Category', 'Groceries');
      await typeInto(tester, 'Monthly limit (PKR)', '100');
      await typeInto(tester, 'Warn me at (percent)', '150');
      await _tap(tester, find.text('Save').last);
      expect(find.text('Enter a whole number from 1 to 100.'), findsOneWidget);
      expect(await _find(_food, _nov), isNull);
      await typeInto(tester, 'Warn me at (percent)', '٦٠');
      await _tap(tester, find.text('Save').last);
      expect((await _find(_food, _nov))!.alertThresholdPct, 60);
      await unmount(tester);
    });

    testWidgets('Enter in the last field saves, Escape leaves', (tester) async {
      await _open(tester, seed: _base);
      await _tap(tester, find.text('Set a limit').first);
      await pickOption(tester, _h, 'Category', 'Fuel');
      await typeInto(tester, 'Monthly limit (PKR)', '75');
      await tester.tap(find.descendant(
        of: fieldByLabel('Warn me at (percent)'),
        matching: find.byType(EditableText),
      ));
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await pumpAll(tester, _h);
      expect((await _find(_fuel, _nov))!.limitMinor, 7500);

      await _tap(tester, find.text('Set a limit').first);
      expect(find.text('Monthly limit (PKR)'), findsWidgets);
      await pressKey(tester, LogicalKeyboardKey.escape);
      await pumpAll(tester, _h);
      expect(fieldByLabel('Monthly limit (PKR)'), findsNothing);
      await unmount(tester);
    });

    testWidgets('Undo of a new limit removes it, but not a newer edit',
        (tester) async {
      await _open(tester, seed: _base);
      await _tap(tester, find.text('Set a limit').first);
      await pickOption(tester, _h, 'Category', 'Groceries');
      await typeInto(tester, 'Monthly limit (PKR)', '100');
      await _tap(tester, find.text('Save').last);
      await tapUndo(tester, _h);
      expect(await _find(_food, _nov), isNull);

      // A second save, then someone else changes the limit: Undo declines.
      await _tap(tester, find.text('Set a limit').first);
      await pickOption(tester, _h, 'Category', 'Groceries');
      await typeInto(tester, 'Monthly limit (PKR)', '100');
      await _tap(tester, find.text('Save').last);
      await _h.write(() => _repo().setLimit(
            categoryId: _food.id,
            month: _nov,
            limit: const Money(99900, Currency.pkr),
          ));
      await tapUndo(tester, _h);
      expect((await _find(_food, _nov))!.limitMinor, 99900);
      await unmount(tester);
    });
  });

  group('removing', () {
    testWidgets('removes the limit this month has, with Undo', (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _nov, 10000, threshold: 70);
      });
      await chooseFromMenu(tester, _h, 'Actions for Groceries', 'Remove limit');
      expect(await _find(_food, _nov), isNull);
      expectToast('Limit removed.', action: 'Undo');
      await tapUndo(tester, _h);
      final back = (await _find(_food, _nov))!;
      expect(back.limitMinor, 10000);
      expect(back.alertThresholdPct, 70);
      await unmount(tester);
    });
  });

  group('copy last month forward', () {
    testWidgets('lists what it writes, leaves existing limits, Undo removes',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _oct, 10000);
        await _limit(s, _fuel, _oct, 5000);
        await _limit(s, _fuel, _nov, 7000);
      });
      await _tap(tester, find.text("Copy last month's limits"));
      expect(find.text('Copy limits into November 2026?'), findsOneWidget);
      expect(
          find.textContaining('One limit from October 2026'), findsOneWidget);
      expect(find.text('Groceries: ₨ 100.00'), findsOneWidget);
      expect(find.text('Fuel: ₨ 50.00'), findsNothing);
      await _tap(tester, find.text('Copy limits'));
      expect((await _find(_food, _nov))!.limitMinor, 10000);
      expect((await _find(_fuel, _nov))!.limitMinor, 7000);
      expectToast('One limit copied.', action: 'Undo');
      await tapUndo(tester, _h);
      expect(await _find(_food, _nov), isNull);
      expect((await _find(_fuel, _nov))!.limitMinor, 7000);
      await unmount(tester);
    });

    testWidgets('nothing to copy is said, nothing is written', (tester) async {
      await _open(tester, seed: _base);
      await _tap(tester, find.text("Copy last month's limits"));
      expect(find.textContaining('has no limits of its own to copy'),
          findsOneWidget);
      await _tap(tester, find.text('Close').last);
      expect(await _h.write(() => _repo().forMonth(_nov)), isEmpty);
      await unmount(tester);
    });
  });

  group('history of a category', () {
    testWidgets('lists the last months against the limit that applied',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _oct, 10000);
        await s.transactions.create(
          accountId: _cash.id,
          type: EntryType.expense,
          amount: const Money(12000, Currency.pkr),
          date: LocalDate(2026, 10, 12),
          categoryId: _food.id,
        );
      });
      await chooseFromMenu(tester, _h, 'Actions for Groceries', 'History');
      expect(find.text('Groceries: last months'), findsOneWidget);
      expect(
        find.textContaining('Over budget. Spent ₨ 120.00 of ₨ 100.00'),
        findsOneWidget,
      );
      await unmount(tester);
    });
  });

  group('empty, loading, error', () {
    testWidgets('no limits yet suggests limits from past spending',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        for (final day in [3, 9]) {
          await s.transactions.create(
            accountId: _cash.id,
            type: EntryType.expense,
            amount: const Money(15000, Currency.pkr),
            date: LocalDate(2026, 10, day),
            categoryId: _food.id,
          );
        }
      });
      expect(find.text('No budgets yet'), findsOneWidget);
      expect(
          find.text('Suggested from your last three months'), findsOneWidget);
      expect(find.text('Groceries: ₨ 300.00 a month'), findsOneWidget);
      await _tap(tester, find.text('Use for Groceries'));
      expect((await _find(_food, _nov))!.limitMinor, 30000);
      expect(find.text('No budgets yet'), findsNothing);
      await unmount(tester);
    });

    testWidgets('without history it says suggestions come later',
        (tester) async {
      await _open(tester, seed: _base);
      expect(
        find.textContaining('Once you have a month of spending'),
        findsOneWidget,
      );
      expect(find.text('Suggested from your last three months'), findsNothing);
      await unmount(tester);
    });

    testWidgets('loading is a skeleton, never a figure', (tester) async {
      final never = Completer<LedgerSnapshot>();
      await _open(
        tester,
        settle: false,
        seed: _base,
        overrides: [
          ledgerSnapshotProvider.overrideWith((ref) => never.future),
        ],
      );
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(find.text('No budgets yet'), findsNothing);
      await unmount(tester);
    });

    testWidgets('a ledger that fails is an error, not zero spent',
        (tester) async {
      await _open(
        tester,
        seed: (s) async {
          await _base(s);
          await _limit(s, _food, _nov, 10000);
        },
        overrides: [
          ledgerSnapshotProvider.overrideWith(
            (ref) async => throw StateError('broken'),
          ),
        ],
      );
      expect(find.text('Budgets could not be loaded'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('No spending yet'), findsNothing);
      expect(
        visibleTexts(tester).where((t) => t.contains('₨')),
        isEmpty,
      );
      await unmount(tester);
    });
  });

  group('savings goals on the page', () {
    testWidgets('open goals of the currency show their progress',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final goal =
            await s.container.read(savingsRepositoryProvider).createGoal(
                  name: 'Laptop',
                  target: const Money(100000, Currency.pkr),
                );
        await s.container.read(savingsRepositoryProvider).contribute(
              goal.id,
              amount: const Money(25000, Currency.pkr),
              date: LocalDate(2026, 11, 1),
              accountId: _cash.id,
            );
      });
      expect(find.text('Laptop, 25 percent'), findsOneWidget);
      expect(find.text('₨ 250.00 of ₨ 1,000.00'), findsOneWidget);
      await unmount(tester);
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
            final long = await s.category(
              'A category with a really long name that must wrap',
            );
            await _limit(s, _food, _oct, 123456789);
            await _limit(s, long, _nov, 10000);
            await s.expense(_cash, 15000, category: long);
            await s.expense(_cash, 700);
          },
        );
        expectNoFrameworkError(tester);
        await tester.tap(find.text('Set a limit').first);
        await pumpAll(tester, _h);
        expectNoFrameworkError(tester);
        await unmount(tester);
      });
    }

    testWidgets('wide windows put cards in two columns', (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _limit(s, _food, _nov, 10000);
        await _limit(s, _fuel, _nov, 10000);
      });
      final a = tester.getTopLeft(find.byKey(ValueKey('budget-${_food.id}')));
      final b = tester.getTopLeft(find.byKey(ValueKey('budget-${_fuel.id}')));
      expect(a.dy, b.dy);
      expect(a.dx, isNot(b.dx));
      expectNoFrameworkError(tester);
      await unmount(tester);
    });
  });
}
