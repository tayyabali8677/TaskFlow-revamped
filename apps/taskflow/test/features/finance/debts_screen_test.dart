/// Debts and loans (S-65) and a debt's repayments (S-66): the two groups and
/// the totals, remaining that is derived and never negative, a repayment that
/// moves the account by exactly its amount, a payment above what is left that
/// is blocked unless recorded as an explicit overpayment, correct, reverse and
/// void for repayments with remaining recomputed from the survivors, settling,
/// deleting, guarded Undo, the empty, loading, gone and error states, and the
/// layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/debts/debt_detail_screen.dart';
import 'package:taskflow/src/features/finance/debts/debts_screen.dart';
import 'package:taskflow/src/features/finance/finance_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import 'finance_harness.dart';
import 'planning_test_support.dart';

late AppHarness _h;
late AccountRow _cash;
const _pkr = Currency.pkr;

Future<AppHarness> _open(
  WidgetTester tester, {
  Widget home = const DebtsScreen(),
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1600),
  double textScale = 1,
  Future<void> Function(FinanceSeed s)? seed,
  bool settle = true,
  List<Override> overrides = const [],
}) async {
  _h = await openFinance(
    tester,
    home,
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
}

DebtRepository _repo() => _h.container.read(debtRepositoryProvider);

Future<DebtRow> _debt(
  FinanceSeed s,
  DebtDirection direction,
  int minor, {
  String? person,
  String? description,
  int daysAgo = 10,
}) =>
    s.container.read(debtRepositoryProvider).create(
          direction: direction,
          original: Money(minor, _pkr),
          date: s.day(-daysAgo),
          person: person,
          description: description,
        );

Future<Written<DebtRepaymentRow>> _pay(
  FinanceSeed s,
  DebtRow debt,
  int minor, {
  AccountRow? account,
  int daysAgo = 0,
  bool over = false,
}) =>
    s.container.read(debtRepositoryProvider).addRepayment(
          debt.id,
          amount: Money(minor, _pkr),
          date: s.day(-daysAgo),
          accountId: account?.id,
          allowOverpayment: over,
        );

Future<DebtPosition> _position(DebtRow d) =>
    _h.write(() => _repo().position(d.id));

Future<void> _tap(WidgetTester tester, Finder finder) =>
    tapAndPump(tester, _h, finder);

Finder _inCard(String key, Finder matching) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: matching);

void main() {
  group('the list', () {
    testWidgets('both groups are shown as structure when there are no debts',
        (tester) async {
      await _open(tester, seed: _base);
      expect(find.text('Money you lent'), findsOneWidget);
      expect(find.text('Money you borrowed'), findsOneWidget);
      expect(find.text('Nothing lent out. Add a debt when you lend money.'),
          findsOneWidget);
      expect(find.text('Nothing borrowed. Add a debt when you borrow money.'),
          findsOneWidget);
      expect(find.byKey(const ValueKey('debt-totals')), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('debts are grouped and the totals are derived', (tester) async {
      late DebtRow lent;
      late DebtRow borrowed;
      await _open(tester, seed: (s) async {
        await _base(s);
        lent = await _debt(s, DebtDirection.lent, 500000, person: 'Ali');
        borrowed =
            await _debt(s, DebtDirection.borrowed, 200000, person: 'Sara');
        await _pay(s, lent, 150000);
      });
      expect(_inCard('debt-${lent.id}', find.text('Ali')), findsOneWidget);
      expect(_inCard('debt-${borrowed.id}', find.text('Sara')), findsOneWidget);
      final totals = find.byKey(const ValueKey('debt-totals'));
      // Owed to you: 5,000 - 1,500 = 3,500; you owe 2,000; net 1,500.
      expect(find.descendant(of: totals, matching: spoken('₨ 3,500.00')),
          findsOneWidget);
      expect(find.descendant(of: totals, matching: spoken('₨ 2,000.00')),
          findsOneWidget);
      expect(find.descendant(of: totals, matching: spoken('₨ 1,500.00')),
          findsOneWidget);
      expect(
          _inCard('debt-${lent.id}', find.text('30 percent paid, 1 payment')),
          findsOneWidget);
      await unmount(tester);
    });

    testWidgets('open, settled and sort', (tester) async {
      late DebtRow done;
      await _open(tester, seed: (s) async {
        await _base(s);
        await _debt(s, DebtDirection.lent, 100000, person: 'Small', daysAgo: 5);
        await _debt(s, DebtDirection.lent, 900000, person: 'Big', daysAgo: 20);
        done = await _debt(s, DebtDirection.lent, 50000, person: 'Done');
        await _pay(s, done, 50000);
      });
      expect(find.text('Done'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Small')).dy,
        lessThan(tester.getTopLeft(find.text('Big')).dy),
      );
      await _tap(tester, find.text('Most left'));
      expect(
        tester.getTopLeft(find.text('Big')).dy,
        lessThan(tester.getTopLeft(find.text('Small')).dy),
      );
      await _tap(tester, find.text('Settled'));
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Big'), findsNothing);
      await unmount(tester);
    });

    testWidgets('loading is a skeleton, never a zero owed', (tester) async {
      final never = Completer<LedgerSnapshot>();
      await _open(
        tester,
        settle: false,
        seed: _base,
        overrides: [ledgerSnapshotProvider.overrideWith((ref) => never.future)],
      );
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(find.byKey(const ValueKey('debt-totals')), findsNothing);
      await unmount(tester);
    });

    testWidgets('a ledger that fails is an error, not nothing owed',
        (tester) async {
      await _open(
        tester,
        seed: (s) async {
          await _base(s);
          await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
        },
        overrides: [
          ledgerSnapshotProvider.overrideWith(
            (ref) async => throw StateError('broken'),
          ),
        ],
      );
      expect(find.text('Debts could not be loaded'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(visibleTexts(tester).where((t) => t.contains('₨')), isEmpty);
      await unmount(tester);
    });
  });

  group('adding and editing a debt', () {
    testWidgets('a debt lent to someone, typed in Arabic-Indic digits',
        (tester) async {
      await _open(tester, seed: _base);
      await _tap(tester, find.text('New debt').first);
      expect(
        find.text(
            'Adding a debt does not move any account. Only a payment can.'),
        findsOneWidget,
      );
      await typeInto(tester, 'Lent to', 'Ali');
      await typeInto(tester, 'Amount (PKR)', '٥٠٠٠');
      await _tap(tester, find.text('Save').last);
      final debts = await _h.write(() => _repo().list());
      expect(debts.single.originalMinor, 500000);
      expect(debts.single.direction, 'lent');
      // No account moved.
      expect((await balancesByName(_h))['Cash'], 1000000);
      expectToast('Debt added.', action: 'Undo');
      await tapUndo(tester, _h);
      expect(await _h.write(() => _repo().list()), isEmpty);
      await unmount(tester);
    });

    testWidgets('a borrowed debt, and a bad amount keeps what was typed',
        (tester) async {
      await _open(tester, seed: _base);
      await _tap(tester, find.text('New debt').first);
      await _tap(tester, find.text('I borrowed'));
      await typeInto(tester, 'Borrowed from', 'Bank');
      await typeInto(tester, 'Amount (PKR)', '1.234');
      await _tap(tester, find.text('Save').last);
      expect(find.textContaining('decimal'), findsWidgets);
      await typeInto(tester, 'Amount (PKR)', '300');
      await _tap(tester, find.text('Save').last);
      final d = (await _h.write(() => _repo().list())).single;
      expect((d.direction, d.originalMinor), ('borrowed', 30000));
      await unmount(tester);
    });

    testWidgets('the original cannot drop below what was paid', (tester) async {
      late DebtRow debt;
      await _open(tester, seed: (s) async {
        await _base(s);
        debt = await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
        await _pay(s, debt, 60000);
      });
      await chooseFromMenu(tester, _h, 'Actions for Ali', 'Edit');
      await typeInto(tester, 'Amount (PKR)', '500');
      await _tap(tester, find.text('Save').last);
      expect(
        find.text(
            'The amount cannot be lower than what has already been paid.'),
        findsOneWidget,
      );
      expect((await _position(debt)).paid, const Money(60000, _pkr));
      await typeInto(tester, 'Amount (PKR)', '800');
      await _tap(tester, find.text('Save').last);
      expect((await _position(debt)).remaining, const Money(20000, _pkr));
      await unmount(tester);
    });
  });

  group('recording a payment', () {
    testWidgets('money lent comes in to the account by exactly the amount',
        (tester) async {
      late DebtRow debt;
      await _open(tester, seed: (s) async {
        await _base(s);
        debt = await _debt(s, DebtDirection.lent, 500000, person: 'Ali');
      });
      await _tap(tester, find.text('Record payment').first);
      await pickOption(tester, _h, 'Paid into account', 'Cash, ₨ 10,000.00');
      await typeInto(tester, 'Payment (PKR)', '2,000');
      final preview = find.byKey(const ValueKey('repayment-preview'));
      expect(
        find.descendant(
          of: preview,
          matching: find.text(
            'Ali: ₨ 5,000.00 left now, ₨ 3,000.00 left after this payment',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: preview,
          matching: find.text('Cash: +₨ 2,000.00, balance after ₨ 12,000.00'),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text('Record payment').last);
      expectToast('Payment of ₨ 2,000.00 saved. Cash +₨ 2,000.00.',
          action: 'Undo');
      expect((await balancesByName(_h))['Cash'], 1200000);
      expect((await _position(debt)).remaining, const Money(300000, _pkr));
      await tapUndo(tester, _h);
      expect((await balancesByName(_h))['Cash'], 1000000);
      expect((await _position(debt)).remaining, const Money(500000, _pkr));
      await unmount(tester);
    });

    testWidgets('money borrowed goes out; below zero warns and still saves',
        (tester) async {
      late DebtRow debt;
      await _open(tester, seed: (s) async {
        await _base(s);
        debt = await _debt(s, DebtDirection.borrowed, 5000000, person: 'Sara');
      });
      await _tap(tester, find.text('Record payment').first);
      await pickOption(tester, _h, 'Paid from account', 'Cash, ₨ 10,000.00');
      await typeInto(tester, 'Payment (PKR)', '12000');
      expect(
        find.text('Cash will be below zero: -₨ 2,000.00. You can still save.'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Record payment').last);
      expect((await balancesByName(_h))['Cash'], -200000);
      expectToast('Cash is now below zero: -₨ 2,000.00.');
      expect((await _position(debt)).paid, const Money(1200000, _pkr));
      await unmount(tester);
    });

    testWidgets('without an account only the debt changes', (tester) async {
      late DebtRow debt;
      await _open(tester, seed: (s) async {
        await _base(s);
        debt = await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
      });
      await _tap(tester, find.text('Record payment').first);
      await typeInto(tester, 'Payment (PKR)', '100');
      await _tap(tester, find.text('Record payment').last);
      expectToast('Payment of ₨ 100.00 saved. No account was changed.');
      expect((await balancesByName(_h))['Cash'], 1000000);
      expect((await _position(debt)).remaining, const Money(90000, _pkr));
      await unmount(tester);
    });

    testWidgets('a payment above what is left is blocked, with the choice',
        (tester) async {
      late DebtRow debt;
      await _open(tester, seed: (s) async {
        await _base(s);
        debt = await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
        await _pay(s, debt, 90000);
      });
      await _tap(tester, find.text('Record payment').first);
      await typeInto(tester, 'Payment (PKR)', '250');
      expect(
        find.textContaining(
            'This is ₨ 150.00 more than the ₨ 100.00 that is left'),
        findsWidgets,
      );
      await _tap(tester, find.text('Record payment').last);
      // Blocked: nothing written, the text is still there.
      expect((await _position(debt)).paid, const Money(90000, _pkr));
      expect(find.text('Record it anyway as an overpayment'), findsOneWidget);

      await _tap(tester, find.text('Record it anyway as an overpayment'));
      await _tap(tester, find.text('Record payment').last);
      final pos = await _position(debt);
      expect(pos.remaining, const Money(0, _pkr));
      expect(pos.overpayment, const Money(15000, _pkr));
      // Nothing is left, so it counts as settled; the note is on its card.
      await _tap(tester, find.text('Settled'));
      expect(find.text('Overpaid by ₨ 150.00.'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a vanished account is told, the amount is kept',
        (tester) async {
      late AccountRow temp;
      late DebtRow debt;
      await _open(tester, seed: (s) async {
        await _base(s);
        temp = await s.account('Temp', opening: 1000);
        debt = await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
      });
      await _tap(tester, find.text('Record payment').first);
      await pickOption(tester, _h, 'Paid into account', 'Temp, ₨ 10.00');
      await typeInto(tester, 'Payment (PKR)', '٥٠');
      await _h.write(
          () => _h.container.read(accountRepositoryProvider).delete(temp.id));
      await _tap(tester, find.text('Record payment').last);
      expect(find.text('That account no longer exists.'), findsOneWidget);
      expect(
        tester
            .widget<EditableText>(find.descendant(
              of: fieldByLabel('Payment (PKR)'),
              matching: find.byType(EditableText),
            ))
            .controller
            .text,
        '٥٠',
      );
      expect((await _position(debt)).paid, const Money(0, _pkr));
      await unmount(tester);
    });
  });

  group('settling and deleting', () {
    testWidgets('settling with money owed asks first, Undo reopens',
        (tester) async {
      late DebtRow debt;
      await _open(tester, seed: (s) async {
        await _base(s);
        debt = await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
        await _pay(s, debt, 40000);
      });
      await chooseFromMenu(tester, _h, 'Actions for Ali', 'Mark settled');
      expect(find.text('Mark this debt settled?'), findsOneWidget);
      expect(find.textContaining('₨ 600.00 is still owed'), findsOneWidget);
      await _tap(tester, find.text('Mark settled').last);
      expectToast('Marked settled.', action: 'Undo');
      // Settled leaves the open list; the unpaid rest is not owed.
      expect(find.text('Ali'), findsNothing);
      await tapUndo(tester, _h);
      expect(find.text('Ali'), findsOneWidget);
      expect((await _position(debt)).remaining, const Money(60000, _pkr));
      await unmount(tester);
    });

    testWidgets('a debt with no payments is deleted, Undo brings it back',
        (tester) async {
      late DebtRow debt;
      await _open(tester, seed: (s) async {
        await _base(s);
        debt = await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
      });
      await chooseFromMenu(tester, _h, 'Actions for Ali', 'Delete debt');
      await _tap(tester, find.text('Delete debt').last);
      expect(await _h.write(() => _repo().find(debt.id)), isNull);
      await tapUndo(tester, _h);
      expect(await _h.write(() => _repo().find(debt.id)), isNotNull);
      await unmount(tester);
    });

    testWidgets('a debt with payments cannot be deleted, and says why',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        final d = await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
        await _pay(s, d, 100);
      });
      final menu = find.byWidgetPredicate(
        (w) => w is TfIconButton && w.semanticLabel == 'Actions for Ali',
      );
      await _tap(tester, menu);
      expect(find.text('Delete debt'), findsOneWidget);
      await pressKey(tester, LogicalKeyboardKey.escape);
      await unmount(tester);
    });

    testWidgets('a reminder note for a debt you lent is copied, not sent',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _base(s);
        await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
      });
      await chooseFromMenu(tester, _h, 'Actions for Ali', 'Copy reminder note');
      expectToast('Reminder note copied.');
      await unmount(tester);
    });
  });

  group('the debt and its payments', () {
    late DebtRow debt;
    late List<DebtRepaymentRow> paid;

    Future<void> seedPaid(FinanceSeed s) async {
      await _base(s);
      debt = await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
      paid = [
        (await _pay(s, debt, 30000, account: _cash, daysAgo: 6)).row,
        (await _pay(s, debt, 20000, account: _cash, daysAgo: 3)).row,
      ];
    }

    Future<void> openDetail(WidgetTester tester) => _open(
          tester,
          seed: seedPaid,
          home: Builder(
            builder: (_) => DebtDetailScreen(debtId: debt.id),
          ),
        );

    Future<void> rowMenu(
        WidgetTester tester, String amount, String item) async {
      final button = find.byWidgetPredicate(
        (w) =>
            w is TfIconButton &&
            w.semanticLabel.startsWith('Actions for ') &&
            w.semanticLabel.contains(amount),
      );
      await tapAndPump(tester, _h, button.first);
      await tapAndPump(tester, _h, find.text(item).last);
    }

    testWidgets('shows the details and what was left after each payment',
        (tester) async {
      await openDetail(tester);
      final header = find.byKey(const ValueKey('debt-header'));
      expect(find.descendant(of: header, matching: spoken('₨ 1,000.00')),
          findsOneWidget);
      // Paid 500.00 and left 500.00.
      expect(find.descendant(of: header, matching: spoken('₨ 500.00')),
          findsNWidgets(2));
      // Newest first: 200 paid leaves 500, 300 paid leaves 700.
      expect(
        find.descendant(
          of: find.byKey(ValueKey('repayment-${paid[1].id}')),
          matching: spoken('₨ 500.00'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(ValueKey('repayment-${paid[0].id}')),
          matching: spoken('₨ 700.00'),
        ),
        findsOneWidget,
      );
      expectNoFrameworkError(tester);
      await unmount(tester);
    });

    testWidgets('Delete voids a payment: remaining is recomputed from the rest',
        (tester) async {
      await openDetail(tester);
      await rowMenu(tester, '₨ 200.00', 'Delete');
      expect(find.text('Delete this payment?'), findsOneWidget);
      expect(find.textContaining('worked out again from the other payments'),
          findsOneWidget);
      await typeInto(tester, 'Reason', 'entered twice');
      await _tap(tester, find.text('Delete').last);
      expectToast('Payment deleted. It is kept in history.', action: 'Undo');
      expect((await _position(debt)).remaining, const Money(70000, _pkr));
      // The account gave the 200 back out again.
      expect((await balancesByName(_h))['Cash'], 1000000 + 30000 + 0);
      await tapUndo(tester, _h);
      expect((await _position(debt)).remaining, const Money(50000, _pkr));
      await unmount(tester);
    });

    testWidgets('Reverse records a bounced payment: the debt grows back',
        (tester) async {
      await openDetail(tester);
      await rowMenu(tester, '₨ 300.00', 'Reverse (bounced)');
      expect(find.text('Reverse this payment?'), findsOneWidget);
      await _tap(tester, find.text('Reverse').last);
      expectToast('Reversal recorded.', action: 'Undo');
      expect((await _position(debt)).remaining, const Money(80000, _pkr));
      expect((await balancesByName(_h))['Cash'], 1000000 + 20000);
      expect(find.textContaining('Reversal'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('Edit is a correction: the new amount counts, the old is kept',
        (tester) async {
      await openDetail(tester);
      await rowMenu(tester, '₨ 200.00', 'Edit');
      expect(find.textContaining('saves a correction'), findsOneWidget);
      await typeInto(tester, 'Payment (PKR)', '250');
      await _tap(tester, find.text('Save').last);
      expectToast('Saved as a correction. The original is kept in history.',
          action: 'Undo');
      expect((await _position(debt)).remaining, const Money(45000, _pkr));
      expect(await _h.write(() => _repo().audit(debt.id)), hasLength(1));
      await tapUndo(tester, _h);
      expect((await _position(debt)).remaining, const Money(50000, _pkr));
      await unmount(tester);
    });

    testWidgets('the audit list shows a voided payment and restores it',
        (tester) async {
      await openDetail(tester);
      await rowMenu(tester, '₨ 200.00', 'Delete');
      await _tap(tester, find.text('Delete').last);
      await letToastsExpire(tester);
      await _tap(tester, find.textContaining('Show 1 corrected or voided'));
      expect(find.text('Deleted (voided)'), findsOneWidget);
      await _tap(tester, find.text('Restore'));
      expectToast('Payment restored.', action: 'Undo');
      expect((await _position(debt)).remaining, const Money(50000, _pkr));
      await unmount(tester);
    });

    testWidgets('a debt that is gone says so', (tester) async {
      await _open(
        tester,
        seed: _base,
        home: const DebtDetailScreen(debtId: 'missing'),
      );
      expect(find.text('This debt no longer exists'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('360 px at 2x text on both platforms has no overflow',
        (tester) async {
      for (final kind in TfPlatformKind.values) {
        await _open(
          tester,
          platform: kind,
          size: const Size(360, 760),
          textScale: 2,
          seed: seedPaid,
          home: Builder(
            builder: (_) => DebtDetailScreen(debtId: debt.id),
          ),
        );
        expectNoFrameworkError(tester);
        await unmount(tester);
      }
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
            final a = await _debt(
              s,
              DebtDirection.lent,
              123456789,
              person: 'A person whose name is long enough to wrap around',
              description: 'A long description of what the money was lent for',
            );
            await _pay(s, a, 5000000, account: _cash);
            await _debt(s, DebtDirection.borrowed, 99999999, person: 'Sara');
          },
        );
        expectNoFrameworkError(tester);
        await tapAndPump(tester, _h, find.text('Record payment'));
        expectNoFrameworkError(tester);
        await unmount(tester);
      });
    }

    testWidgets('wide windows put the two groups side by side', (tester) async {
      await _open(tester, seed: _base);
      final a = tester.getTopLeft(find.text('Money you lent'));
      final b = tester.getTopLeft(find.text('Money you borrowed'));
      expect(a.dy, b.dy);
      expect(a.dx, lessThan(b.dx));
      await unmount(tester);
    });

    testWidgets('Enter in the last field saves, Escape leaves the form',
        (tester) async {
      late DebtRow debt;
      await _open(tester, seed: (s) async {
        await _base(s);
        debt = await _debt(s, DebtDirection.lent, 100000, person: 'Ali');
      });
      await _tap(tester, find.text('Record payment').first);
      await typeInto(tester, 'Payment (PKR)', '10');
      await tester.tap(find.descendant(
        of: fieldByLabel('Note'),
        matching: find.byType(EditableText),
      ));
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await pumpAll(tester, _h);
      expect((await _position(debt)).paid, const Money(1000, _pkr));

      await _tap(tester, find.text('Record payment').first);
      expect(fieldByLabel('Payment (PKR)'), findsOneWidget);
      await pressKey(tester, LogicalKeyboardKey.escape);
      await pumpAll(tester, _h);
      expect(fieldByLabel('Payment (PKR)'), findsNothing);
      await unmount(tester);
    });
  });
}
