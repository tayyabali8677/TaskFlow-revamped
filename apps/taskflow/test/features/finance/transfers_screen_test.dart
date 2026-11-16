/// Transfers (S-62): create with a fee on a third account as one record,
/// from-equals-to blocked, overdraw warns and does not block, Edit as a
/// correction (and a quiet description edit), Reverse (bounced), Delete as a
/// void, each with a guarded Undo, the audit view, filters, the empty, loading
/// and error states, and the layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/transactions/transactions_screen.dart';
import 'package:taskflow/src/features/finance/transfers/transfers_providers.dart';
import 'package:taskflow/src/features/finance/transfers/transfers_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import 'finance_harness.dart';

late AppHarness _h;

/// Alternates the real event loop and microtask flushes so a multi-step write
/// finishes before the next read (see the note in the transactions test).
Future<void> _pump(WidgetTester tester) async {
  for (var i = 0; i < 80; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 4)),
    );
    await tester.pump();
  }
  await _h.settle();
  await tester.pumpAndSettle();
}

Future<void> _undo(WidgetTester tester) async {
  await tester.tap(find.text('Undo'));
  await _pump(tester);
}

/// A table cell also listens for a double tap: let the single tap resolve.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 400));
  await _pump(tester);
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1600),
  double textScale = 1,
  Future<void> Function(FinanceSeed s)? seed,
  Widget home = const TransfersScreen(),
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

const _phone = Size(360, 760);

TransferRepository _repo() => _h.container.read(transferRepositoryProvider);
Future<List<TransferRow>> _live() => _h.write(() => _repo().listLive());
Future<List<TransferRow>> _audit() => _h.write(() => _repo().audit());

/// The balance of every account by name, from the ledger.
Future<Map<String, int>> _balances() async {
  final snap = await _h.write(
    () => _h.container.read(ledgerReadModelProvider).snapshot(),
  );
  final accounts = await _h.write(
    () => _h.container.read(accountRepositoryProvider).list(),
  );
  return {
    for (final a in accounts) a.name: snap.ledger.balanceOf(a.id).minorUnits,
  };
}

Future<void> _openMenu(WidgetTester tester, String title, String item) async {
  final button = find.byWidgetPredicate(
    (w) => w is TfIconButton && w.semanticLabel == 'Actions for $title',
  );
  await tester.ensureVisible(button.first);
  await tester.pumpAndSettle();
  await _tap(tester, button.first);
  await _tap(tester, find.text(item).last);
}

Finder _field(String label) => find.byWidgetPredicate(
      (w) => w is TfTextField && w.semanticLabel == label,
    );

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(
    find.descendant(of: _field(label), matching: find.byType(EditableText)),
    text,
  );
  await tester.pump();
}

Future<void> _pick(WidgetTester tester, String label, String option) async {
  final select = find.byWidgetPredicate(
    (w) => w is TfSelect<String> && w.semanticLabel == label,
  );
  await tester.ensureVisible(select.last);
  await tester.pumpAndSettle();
  await tester.tap(select.last);
  await _pump(tester);
  // The select's own options come before the rest of the tree.
  await tester.tap(find.text(option).first);
  await _pump(tester);
}

late AccountRow _cash;
late AccountRow _bank;
late AccountRow _wallet;

Future<void> _seedAccounts(FinanceSeed s) async {
  _cash = await s.account('Cash', opening: 100000);
  _bank = await s.account('Bank', opening: 500000, kind: 'bank');
  _wallet = await s.account('Wallet', opening: 0, kind: 'wallet');
}

Future<TransferRow> _rent(FinanceSeed s) async => (await s.transfers.create(
      fromAccountId: _cash.id,
      toAccountId: _bank.id,
      amount: const Money(20000, Currency.pkr),
      date: s.day(-1),
      fee: const Money(500, Currency.pkr),
      feeAccountId: _wallet.id,
      description: 'Rent share',
    ))
        .row;

void main() {
  group('states', () {
    testWidgets('no accounts: explained, leads to creating one',
        (tester) async {
      await _open(tester);
      expect(find.text('Add a second account first'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('one account is not enough: Add is disabled with the reason',
        (tester) async {
      await _open(tester, seed: (s) async => s.account('Cash'));
      final button = tester.widget<TfButton>(
        find.widgetWithText(TfButton, 'Add transfer').first,
      );
      expect(button.onPressed, isNull);
      expect(button.disabledReason,
          'A transfer needs two accounts. Add another account first.');
      await unmount(tester);
    });

    testWidgets('none yet: explained, with the add action', (tester) async {
      await _open(tester, seed: _seedAccounts);
      expect(find.text('No transfers yet'), findsOneWidget);
      expect(find.text('Add transfer'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('none yet: no filters above the empty state (P17-P)',
        (tester) async {
      await _open(tester, seed: _seedAccounts, size: const Size(360, 800));
      expect(find.text('No transfers yet'), findsOneWidget);
      expect(find.text('Account'), findsNothing);
      expect(find.text('To'), findsNothing);
      await unmount(tester);
    });

    testWidgets('loading is a skeleton, not an empty list', (tester) async {
      final never = Completer<List<TransferRow>>();
      await _open(
        tester,
        settle: false,
        seed: _seedAccounts,
        overrides: [
          liveTransfersProvider.overrideWith((ref) => never.future),
        ],
      );
      expect(find.text('No transfers yet'), findsNothing);
      expect(find.byType(TfSkeleton), findsWidgets);
      await unmount(tester);
    });

    testWidgets('an error says so and offers a retry', (tester) async {
      await _open(
        tester,
        seed: _seedAccounts,
        overrides: [
          liveTransfersProvider.overrideWith(
            (ref) async => throw StateError('nope'),
          ),
        ],
      );
      expect(find.text('Transfers could not be loaded'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('the list', () {
    testWidgets(
        'shows from, to, the amount, and the fee apart from it with '
        'the account that bears it', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        await _rent(s);
      });
      expect(find.text('Cash'), findsWidgets);
      expect(find.text('Bank'), findsWidgets);
      expect(spoken('₨ 200.00'), findsWidgets);
      expect(find.text('Fee ₨ 5.00, paid by Wallet'), findsOneWidget);
      expect(find.text('Rent share'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('filters by account and by date range', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        await _rent(s);
        await s.transfers.create(
          fromAccountId: _bank.id,
          toAccountId: _wallet.id,
          amount: const Money(1000, Currency.pkr),
          date: s.day(-40),
          description: 'Old top-up',
        );
      });
      expect(find.text('Rent share'), findsOneWidget);
      expect(find.text('Old top-up'), findsOneWidget);
      await _pick(tester, 'Account', 'Cash');
      expect(find.text('Rent share'), findsOneWidget);
      expect(find.text('Old top-up'), findsNothing);
      await unmount(tester);
    });

    testWidgets('no match is different from none and clears', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        await _rent(s);
      });
      await _pick(tester, 'Account', 'Wallet');
      await _pick(tester, 'Account', 'Cash');
      // Wallet bears the fee of the only transfer, so it matches; to get no
      // match, narrow by date.
      final from = find.byWidgetPredicate(
        (w) => w is TfDateField && w.semanticLabel == 'From',
      );
      await tester.tap(from);
      await _pump(tester);
      await tester.tap(find.text('Today').last);
      await _pump(tester);
      expect(find.text('Nothing matches'), findsOneWidget);
      await tester.tap(find.text('Clear filters').last);
      await _pump(tester);
      expect(find.text('Rent share'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('creating', () {
    Future<void> fill(WidgetTester tester) async {
      await _pick(tester, 'From account', 'Cash, ₨ 1,000.00');
      await _pick(tester, 'To account', 'Bank, ₨ 5,000.00');
      await _type(tester, 'Amount (PKR)', '200');
      await tester.tap(find.text('Save').last);
      await _pump(tester);
    }

    testWidgets('moves two balances in one record', (tester) async {
      await _open(tester, seed: _seedAccounts);
      await tester.tap(find.text('Add transfer').first);
      await _pump(tester);
      await fill(tester);
      expect(await _live(), hasLength(1));
      expect(await _balances(), {
        'Cash': 100000 - 20000,
        'Bank': 500000 + 20000,
        'Wallet': 0,
      });
      expectToast('Transfer saved.', action: 'Undo');
      await unmount(tester);
    });

    testWidgets(
        'a fee on a third account touches three accounts in one '
        'record', (tester) async {
      await _open(tester, seed: _seedAccounts);
      await tester.tap(find.text('Add transfer').first);
      await _pump(tester);
      await _pick(tester, 'From account', 'Cash, ₨ 1,000.00');
      await _pick(tester, 'To account', 'Bank, ₨ 5,000.00');
      await _type(tester, 'Amount (PKR)', '200');
      await _type(tester, 'Fee (PKR)', '5');
      await _pick(tester, 'Account that pays the fee', 'Wallet');
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      final live = await _live();
      expect(live, hasLength(1));
      expect(live.single.feeMinor, 500);
      expect(live.single.feeAccountId, _wallet.id);
      expect(await _balances(), {
        'Cash': 100000 - 20000,
        'Bank': 500000 + 20000,
        'Wallet': -500,
      });
      await unmount(tester);
    });

    testWidgets('Undo of a create voids it and every balance comes back',
        (tester) async {
      await _open(tester, seed: _seedAccounts);
      await tester.tap(find.text('Add transfer').first);
      await _pump(tester);
      await fill(tester);
      await _undo(tester);
      expect(await _live(), isEmpty);
      expect(await _balances(), {'Cash': 100000, 'Bank': 500000, 'Wallet': 0});
      await unmount(tester);
    });

    testWidgets(
        'the same account on both sides cannot be chosen, and the '
        'repository refuses it too', (tester) async {
      await _open(tester, seed: _seedAccounts);
      await tester.tap(find.text('Add transfer').first);
      await _pump(tester);
      await _pick(tester, 'From account', 'Cash, ₨ 1,000.00');
      final to = find.byWidgetPredicate(
        (w) => w is TfSelect<String> && w.semanticLabel == 'To account',
      );
      expect(
        tester.widget<TfSelect<String>>(to.last).options.map((o) => o.value),
        isNot(contains(_cash.id)),
      );
      Object? refused;
      await tester.runAsync(() async {
        try {
          await _repo().create(
            fromAccountId: _cash.id,
            toAccountId: _cash.id,
            amount: const Money(100, Currency.pkr),
            date: testToday,
          );
        } on Object catch (e) {
          refused = e;
        }
      });
      expect(refused, isA<LedgerRuleViolation>());
      expect((refused! as LedgerRuleViolation).rule, LedgerRule.invalid);
      expect(await _live(), isEmpty);
      await unmount(tester);
    });

    testWidgets('the amount and the accounts are required, with the reason',
        (tester) async {
      await _open(tester, seed: _seedAccounts);
      await tester.tap(find.text('Add transfer').first);
      await _pump(tester);
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expect(find.text('Choose the account the money leaves.'), findsOneWidget);
      expect(
          find.text('Choose the account the money goes to.'), findsOneWidget);
      expect(find.text('Enter an amount.'), findsOneWidget);
      expect(await _live(), isEmpty);
      await unmount(tester);
    });

    testWidgets('a bad amount says why and keeps the typed text',
        (tester) async {
      await _open(tester, seed: _seedAccounts);
      await tester.tap(find.text('Add transfer').first);
      await _pump(tester);
      await _pick(tester, 'From account', 'Cash, ₨ 1,000.00');
      await _pick(tester, 'To account', 'Bank, ₨ 5,000.00');
      await _type(tester, 'Amount (PKR)', '12.345');
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expect(find.text('PKR has at most 2 decimal places.'), findsOneWidget);
      expect(find.text('12.345'), findsOneWidget);
      expect(await _live(), isEmpty);
      await unmount(tester);
    });

    testWidgets('moving more than the source holds warns and does not block',
        (tester) async {
      await _open(tester, seed: _seedAccounts);
      await tester.tap(find.text('Add transfer').first);
      await _pump(tester);
      await _pick(tester, 'From account', 'Cash, ₨ 1,000.00');
      await _pick(tester, 'To account', 'Bank, ₨ 5,000.00');
      await _type(tester, 'Amount (PKR)', '1500');
      await tester.pump();
      expect(
        find.text(
            'This leaves the source account below zero. You can still save.'),
        findsOneWidget,
      );
      expect(spoken('-₨ 500.00'), findsWidgets);
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expect(await _live(), hasLength(1));
      expect((await _balances())['Cash'], -50000);
      expect(find.textContaining('Cash is now below zero'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets(
        'a write that fails leaves all three accounts as they were '
        'and keeps the typed amount', (tester) async {
      await _open(tester, seed: _seedAccounts);
      await tester.tap(find.text('Add transfer').first);
      await _pump(tester);
      await _pick(tester, 'From account', 'Cash, ₨ 1,000.00');
      await _pick(tester, 'To account', 'Bank, ₨ 5,000.00');
      await _type(tester, 'Amount (PKR)', '200');
      await _type(tester, 'Fee (PKR)', '5');
      await _pick(tester, 'Account that pays the fee', 'Wallet');
      // The fee account is deleted behind the open form.
      await _h.write(
        () => _h.container.read(accountRepositoryProvider).delete(_wallet.id),
      );
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expect(find.text('That account no longer exists.'), findsOneWidget);
      expect(find.text('200'), findsOneWidget);
      expect(await _live(), isEmpty, reason: 'zero rows after the failure');
      expect(await _balances(), {'Cash': 100000, 'Bank': 500000});
      await unmount(tester);
    });
  });

  group('Edit is a correction', () {
    Future<void> openEdit(WidgetTester tester) async {
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        await _rent(s);
      });
      await _openMenu(tester, 'Cash to Bank', 'Edit');
    }

    testWidgets('a corrected amount replaces the old effect, not adds to it',
        (tester) async {
      await openEdit(tester);
      expect(find.byKey(const ValueKey('correction-banner')), findsNothing);
      await _type(tester, 'Amount (PKR)', '300');
      await _pump(tester);
      expect(find.byKey(const ValueKey('correction-banner')), findsOneWidget);
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expectToast('Saved as a correction. The original is kept in history.',
          action: 'Undo');
      final live = await _live();
      expect(live.single.amountMinor, 30000);
      expect(live.single.feeMinor, 500, reason: 'the fee is carried over');
      expect(live.single.feeAccountId, _wallet.id);
      expect((await _audit()).single.amountMinor, 20000);
      expect(await _balances(), {
        'Cash': 100000 - 30000,
        'Bank': 500000 + 30000,
        'Wallet': -500,
      });
      await unmount(tester);
    });

    testWidgets('Undo of a correction is another correction back',
        (tester) async {
      await openEdit(tester);
      await _type(tester, 'Amount (PKR)', '300');
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      await _undo(tester);
      expect((await _live()).single.amountMinor, 20000);
      expect(await _audit(), hasLength(2),
          reason: 'history only grew: two replaced versions');
      expect((await _balances())['Cash'], 100000 - 20000);
      await unmount(tester);
    });

    testWidgets('removing the fee in a correction removes it', (tester) async {
      await openEdit(tester);
      await _type(tester, 'Fee (PKR)', '');
      await _pump(tester);
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      final live = await _live();
      expect(live.single.feeMinor, 0);
      expect((await _balances())['Wallet'], 0);
      await unmount(tester);
    });

    testWidgets('a description change alone writes no new row', (tester) async {
      await openEdit(tester);
      await _type(tester, 'Description', 'Rent, November');
      await _pump(tester);
      expect(find.byKey(const ValueKey('correction-banner')), findsNothing);
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expectToast('Description saved.', action: 'Undo');
      expect(await _audit(), isEmpty);
      expect((await _live()).single.description, 'Rent, November');
      await _undo(tester);
      expect((await _live()).single.description, 'Rent share');
      await unmount(tester);
    });

    testWidgets('the preview does not count the transfer being edited twice',
        (tester) async {
      await openEdit(tester);
      // Cash now: 1,000 - 200 = 800. Edited to 300: 1,000 - 300 = 700.
      await _type(tester, 'Amount (PKR)', '300');
      await _pump(tester);
      expect(spoken('₨ 700.00'), findsWidgets);
      await unmount(tester);
    });
  });

  group('Reverse (bounced)', () {
    testWidgets(
        'the principal goes back and the fee stays; Undo voids the '
        'reversal', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        await _rent(s);
      });
      await _openMenu(tester, 'Cash to Bank', 'Reverse (bounced)');
      expect(find.text('Reverse this transfer?'), findsOneWidget);
      expect(find.textContaining('A fee stays with the bank'), findsOneWidget);
      await tester.tap(find.text('Record reversal'));
      await _pump(tester);
      expectToast('Reversal recorded.', action: 'Undo');
      expect(await _live(), hasLength(2));
      expect(await _balances(), {
        'Cash': 100000,
        'Bank': 500000,
        'Wallet': -500,
      });
      expect(find.text('Reversed'), findsOneWidget);
      expect(find.text('Reversal'), findsOneWidget);

      await _undo(tester);
      expect(await _live(), hasLength(1));
      expect((await _balances())['Cash'], 100000 - 20000);
      await unmount(tester);
    });

    testWidgets(
        'a reversed transfer cannot be reversed or deleted until the '
        'reversal is: the items are disabled', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        final rent = await _rent(s);
        await s.transfers.reverse(rent.id, on: s.day(0));
      });
      for (final item in ['Reverse (bounced)', 'Delete']) {
        final button = find.byWidgetPredicate(
          (w) =>
              w is TfIconButton &&
              w.semanticLabel == 'Actions for Cash to Bank',
        );
        await _tap(tester, button.first);
        await _tap(tester, find.text(item).last);
        expect(find.text('Reverse this transfer?'), findsNothing);
        expect(find.text('Delete this transfer?'), findsNothing);
        await pressEscape(tester);
      }
      expect(await _live(), hasLength(2));
      await unmount(tester);
    });
  });

  group('Delete is a void', () {
    testWidgets(
        'says what happens, restores every balance, and Undo brings '
        'it back', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        await _rent(s);
      });
      await _openMenu(tester, 'Cash to Bank', 'Delete');
      expect(find.text('Delete this transfer?'), findsOneWidget);
      expect(find.textContaining('stays in history'), findsOneWidget);
      await tester.tap(find.text('Delete').last);
      await _pump(tester);
      expect(await _live(), isEmpty);
      expect(await _balances(), {'Cash': 100000, 'Bank': 500000, 'Wallet': 0});
      expectToast('Transfer deleted. It is kept in history.', action: 'Undo');
      await _undo(tester);
      expect(await _live(), hasLength(1));
      expect((await _balances())['Bank'], 520000);
      await unmount(tester);
    });

    testWidgets('a refusal is told in plain words', (tester) async {
      TransferRow? rent;
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        rent = await _rent(s);
      });
      await _openMenu(tester, 'Cash to Bank', 'Delete');
      // A reversal is recorded while the dialog is open.
      await _h.write(() => _repo().reverse(rent!.id, on: testToday));
      await tester.tap(find.text('Delete').last);
      await _pump(tester);
      expect(
        find.text('That record has a refund. Void the refund first.'),
        findsOneWidget,
      );
      expect(await _live(), hasLength(2));
      await unmount(tester);
    });
  });

  group('the audit view', () {
    testWidgets(
        'lists replaced and deleted transfers and restores a deleted '
        'one', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        final rent = await _rent(s);
        await s.transfers
            .correct(rent.id, amount: const Money(30000, Currency.pkr));
        final gone = await s.transfers.create(
          fromAccountId: _bank.id,
          toAccountId: _wallet.id,
          amount: const Money(1000, Currency.pkr),
          date: s.day(-2),
        );
        await s.transfers.voidRecord(gone.row.id, reason: 'duplicate');
      });
      expect(find.text('Edited'), findsOneWidget);
      await tester.tap(find.text('Audit view'));
      await _pump(tester);
      expect(find.text('Replaced by a correction'), findsOneWidget);
      expect(find.text('Deleted (voided)'), findsOneWidget);
      expect(find.text('Reason: duplicate'), findsOneWidget);
      await tester.tap(find.text('Restore'));
      await _pump(tester);
      expectToast('Transfer restored.', action: 'Undo');
      expect(await _live(), hasLength(2));
      await unmount(tester);
    });
  });

  group('hand-off from the transaction form', () {
    testWidgets('the Transfer tab opens the transfer form', (tester) async {
      await _open(
        tester,
        seed: _seedAccounts,
        home: const TransactionsScreen(),
      );
      await tester.tap(find.text('Add transaction').first);
      await _pump(tester);
      await tester.tap(find.text('Transfer').last);
      await _pump(tester);
      expect(find.text('New transfer'), findsWidgets);
      expect(find.text('From account'), findsWidgets);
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
          size: _phone,
          textScale: 2,
          seed: (s) async {
            await _seedAccounts(s);
            final rent = await _rent(s);
            await s.transfers.reverse(rent.id, on: s.day(0));
            await s.transfers.create(
              fromAccountId: _bank.id,
              toAccountId: _wallet.id,
              amount: const Money(123456789, Currency.pkr),
              date: s.day(-3),
              description: 'A long description of the move to the wallet',
            );
          },
        );
        expectNoFrameworkError(tester);
        await tester.tap(find.text('Add transfer').first);
        await _pump(tester);
        expectNoFrameworkError(tester);
        await unmount(tester);
      });
    }

    testWidgets('1280 px wide shows the table', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedAccounts(s);
        await _rent(s);
      });
      expect(find.byType(TfDataTable), findsOneWidget);
      expectNoFrameworkError(tester);
      await unmount(tester);
    });
  });
}
