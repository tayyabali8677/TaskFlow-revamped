/// Accounts (S-61): cards with derived balances, create and edit with typed
/// amounts, the locks once an account has records, archive and delete with a
/// guarded Undo, reconcile, the empty, loading and error states, no false
/// zero, keyboard operation, and the layout at 360 px and 2x text.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/accounts/accounts_screen.dart';
import 'package:taskflow/src/features/finance/accounts/accounts_model.dart';
import 'package:taskflow/src/features/finance/finance_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import 'finance_harness.dart';

late AppHarness _h;

/// Lets database work finish on the real event loop, then settles animations.
Future<void> _pump(WidgetTester tester) async {
  await _h.settle();
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.byWidgetPredicate(
      (w) => w is TfTextField && w.semanticLabel == label,
      description: 'text field "$label"',
    );

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(
    find.descendant(of: _field(label), matching: find.byType(EditableText)),
    text,
  );
  await tester.pump();
}

Future<void> _openCardMenu(
    WidgetTester tester, String name, String item) async {
  final button = find.byWidgetPredicate(
    (w) => w is TfIconButton && w.semanticLabel == 'Actions for $name',
  );
  await tester.ensureVisible(button.first);
  await _pump(tester);
  await tester.tap(button.first);
  await _pump(tester);
  await tester.tap(find.text(item).last);
  await _pump(tester);
}

AccountRepository _repo(AppHarness h) =>
    h.container.read(accountRepositoryProvider);

Future<List<AccountRow>> _rows(AppHarness h) => h.write(() => _repo(h).list());

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Future<void> Function(FinanceSeed s)? seed,
}) async =>
    _h = await openFinance(
      tester,
      const AccountsScreen(),
      platform: platform,
      size: size,
      textScale: textScale,
      seed: seed,
    );

void main() {
  group('the cards', () {
    testWidgets('show the derived balance, opening, records and last activity',
        (tester) async {
      await _open(tester, seed: (s) async {
        final cash = await s.account('Cash', opening: 100000);
        await s.expense(cash, 2550, daysAgo: 3);
        await s.income(cash, 10000, daysAgo: 1);
        // A voided row does not count.
        final bad = await s.expense(cash, 99900, daysAgo: 2);
        await s.transactions.voidRecord(bad.id);
      });
      expect(find.text('Cash'), findsOneWidget);
      // 1,000.00 - 25.50 + 100.00 = 1,074.50
      expect(spoken('₨ 1,074.50'), findsWidgets);
      expect(find.text('Opening ₨ 1,000.00'), findsOneWidget);
      expect(find.text('Cash · PKR'), findsOneWidget);
      expect(find.textContaining('2 records'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a total per currency, never one mixed total', (tester) async {
      await _open(tester, seed: (s) async {
        await s.account('Cash', opening: 50000);
        await s.account('Bank', opening: 25000, kind: 'bank');
        await s.account('Dollars', opening: 1000, currency: Currency.usd);
      });
      expect(find.text('Total in PKR'), findsOneWidget);
      expect(find.text('Total in USD'), findsOneWidget);
      expect(spoken('₨ 750.00'), findsWidgets);
      expect(spoken(r'$ 10.00'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('a ledger that cannot be built shows unavailable, no zero',
        (tester) async {
      _h = await openFinance(
        tester,
        const AccountsScreen(),
        seed: (s) async => s.account('Cash', opening: 100),
        overrides: [
          ledgerSnapshotProvider.overrideWith(
            (ref) async => throw StateError('broken'),
          ),
        ],
      );
      expect(find.text('Cash'), findsOneWidget);
      expect(find.text('Balance unavailable'), findsWidgets);
      expect(
        allTexts(tester).where((t) => t.contains('0.00')),
        isEmpty,
        reason: 'a failed balance must not read as zero',
      );
      await unmount(tester);
    });

    testWidgets('loading is a skeleton with no figure', (tester) async {
      final never = Completer<LedgerSnapshot>();
      _h = await openFinance(
        tester,
        const AccountsScreen(),
        seed: (s) async => s.account('Cash', opening: 100),
        settle: false,
        overrides: [
          ledgerSnapshotProvider.overrideWith((ref) => never.future),
        ],
      );
      expect(find.text('Cash'), findsOneWidget);
      expect(
        allTexts(tester).where(
          (t) => !t.startsWith('Opening') && RegExp(r'\d\.\d\d').hasMatch(t),
        ),
        isEmpty,
      );
      await unmount(tester);
    });

    testWidgets('a failed account list is an error state with retry',
        (tester) async {
      _h = await openFinance(
        tester,
        const AccountsScreen(),
        overrides: [
          financeAccountsProvider.overrideWith(
            (ref) async => throw StateError('nope'),
          ),
        ],
      );
      expect(find.text('Accounts could not be loaded'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('empty', () {
    testWidgets('no accounts: a strong call to add one that opens the form',
        (tester) async {
      await _open(tester);
      expect(find.text('No accounts yet'), findsOneWidget);
      await tester.tap(find.text('Add an account'));
      await _pump(tester);
      expect(find.text('New account'), findsWidgets);
      await unmount(tester);
    });
  });

  group('create and edit', () {
    testWidgets('creates an account from typed text, Urdu digits included',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Add an account'));
      await _pump(tester);
      await _type(tester, 'Name', 'Wallet');
      await _type(tester, 'Opening balance', '١٢٣٫٥٠');
      await tester.tap(find.text('Add account').last);
      await _pump(tester);
      final rows = await _rows(h);
      expect(rows, hasLength(1));
      expect(rows.single.name, 'Wallet');
      expect(rows.single.openingBalanceMinor, 12350);
      expect(rows.single.currency, Currency.pkr);
      await unmount(tester);
    });

    testWidgets('a blank opening balance is zero; a name is required',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Add an account'));
      await _pump(tester);
      await tester.tap(find.text('Add account').last);
      await _pump(tester);
      expect(find.text('Give the account a name.'), findsOneWidget);
      expect(await _rows(h), isEmpty);
      await _type(tester, 'Name', 'Jar');
      await tester.tap(find.text('Add account').last);
      await _pump(tester);
      final rows = await _rows(h);
      expect(rows.single.openingBalanceMinor, 0);
      await unmount(tester);
    });

    testWidgets('a bad amount says why and keeps what was typed',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Add an account'));
      await _pump(tester);
      await _type(tester, 'Name', 'Wallet');
      await _type(tester, 'Opening balance', '12.345');
      await tester.tap(find.text('Add account').last);
      await _pump(tester);
      expect(find.text('PKR has at most 2 decimal places.'), findsOneWidget);
      expect(find.text('12.345'), findsOneWidget);
      expect(await _rows(h), isEmpty);
      await unmount(tester);
    });

    testWidgets(
        'editing writes only what changed and locks the opening '
        'balance once there are records', (tester) async {
      final h = await _open(tester, seed: (s) async {
        final cash = await s.account('Cash', opening: 100000);
        await s.expense(cash, 500);
      });
      await _openCardMenu(tester, 'Cash', 'Edit');
      expect(
        find.text(
            'Locked: this account has records. To change what it holds, reconcile it.'),
        findsOneWidget,
      );
      await _type(tester, 'Name', 'Purse');
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      final row = (await _rows(h)).single;
      expect(row.name, 'Purse');
      expect(row.openingBalanceMinor, 100000);
      await unmount(tester);
    });

    testWidgets(
        'an account with no records can still change its opening '
        'balance', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.account('Cash', opening: 100000);
      });
      await _openCardMenu(tester, 'Cash', 'Edit');
      await _type(tester, 'Opening balance', '2500');
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expect((await _rows(h)).single.openingBalanceMinor, 250000);
      await unmount(tester);
    });

    testWidgets(
        'a save the repository refuses keeps the typed text and says '
        'why', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.account('Cash');
      });
      await _openCardMenu(tester, 'Cash', 'Edit');
      await _type(tester, 'Name', 'Purse');
      // The account is deleted elsewhere while the form is open.
      final id = (await _rows(h)).single.id;
      await h.write(() => _repo(h).delete(id));
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expect(find.text('That account no longer exists.'), findsOneWidget);
      expect(find.text('Purse'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('archive and delete', () {
    testWidgets('archive moves the card to Archived and Undo brings it back',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.account('Cash');
      });
      await _openCardMenu(tester, 'Cash', 'Archive');
      expect(find.text('Archived'), findsOneWidget);
      expectToast('Cash archived.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      expect((await _rows(h)).single.archived, isFalse);
      expect(find.text('Archived'), findsNothing);
      await unmount(tester);
    });

    testWidgets('Undo declines when the account changed since', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.account('Cash');
      });
      await _openCardMenu(tester, 'Cash', 'Archive');
      final id = (await _rows(h)).single.id;
      await h.write(
        () => _repo(h).update(id, name: const Value('Renamed')),
      );
      await tapToastAction(tester, 'Undo');
      expect((await _rows(h)).single.archived, isTrue);
      expect(
        find.text('That item was changed since, so the undo was skipped.'),
        findsOneWidget,
      );
      await unmount(tester);
    });

    testWidgets(
        'an account with records cannot be deleted: the dialog states '
        'the count and offers to archive', (tester) async {
      final h = await _open(tester, seed: (s) async {
        final cash = await s.account('Cash', opening: 1000);
        await s.expense(cash, 100);
        await s.expense(cash, 200);
      });
      await _openCardMenu(tester, 'Cash', 'Delete');
      expect(find.text('Cash has records'), findsOneWidget);
      expect(find.textContaining('2 records use this account'), findsOneWidget);
      expect(find.text('Delete account'), findsNothing);
      await tester.tap(find.text('Archive instead'));
      await _pump(tester);
      final row = (await _rows(h)).single;
      expect(row.archived, isTrue);
      expect(row.deletedAt, isNull);
      await unmount(tester);
    });

    testWidgets('an account with no records is deleted and Undo restores it',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.account('Cash');
      });
      await _openCardMenu(tester, 'Cash', 'Delete');
      expect(find.text('Delete Cash?'), findsOneWidget);
      await tester.tap(find.text('Delete account'));
      await _pump(tester);
      expect(await _rows(h), isEmpty);
      expect(find.text('No accounts yet'), findsOneWidget);
      await tapToastAction(tester, 'Undo');
      expect(await _rows(h), hasLength(1));
      await unmount(tester);
    });
  });

  group('reorder', () {
    testWidgets('Move down swaps positions with the next account',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.account('A');
        await s.account('B');
      });
      await _openCardMenu(tester, 'A', 'Move down');
      final rows = await _rows(h);
      expect([for (final r in rows) r.name], ['B', 'A']);
      await unmount(tester);
    });

    test('reorderSwap renumbers equal positions and ignores the ends', () {
      final accounts = [
        (id: 'a', position: 0),
        (id: 'b', position: 0),
        (id: 'c', position: 2),
      ];
      expect(reorderSwap(accounts, 0, 1), [
        (id: 'a', position: 1),
        (id: 'b', position: 0),
      ]);
      expect(reorderSwap(accounts, 0, -1), isEmpty);
      expect(reorderSwap(accounts, 2, 1), isEmpty);
      expect(reorderSwap(accounts, 1, 1), [
        (id: 'b', position: 2),
        (id: 'c', position: 0),
      ]);
    });
  });

  group('reconcile', () {
    testWidgets(
        'a difference is reported and recorded as an adjustment, the '
        'opening balance is untouched', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.account('Cash', opening: 100000);
      });
      await _openCardMenu(tester, 'Cash', 'Reconcile');
      await _type(tester, 'Balance shown by the bank or wallet', '1,020.00');
      await _pump(tester);
      expect(
        find.text('Your records are ₨ 20.00 lower than you stated.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Record adjustment'));
      await _pump(tester);
      final tx = await h.write(
        () => h.container.read(transactionRepositoryProvider).listLive(),
      );
      expect(tx, hasLength(1));
      expect(tx.single.amountMinor, 2000);
      expect(tx.single.entryType, 'income');
      expect(tx.single.description, contains('Reconciled with the stated'));
      expect((await _rows(h)).single.openingBalanceMinor, 100000);
      expect(spoken('₨ 1,020.00'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('matching balances record nothing', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.account('Cash', opening: 5000);
      });
      await _openCardMenu(tester, 'Cash', 'Reconcile');
      await _type(tester, 'Balance shown by the bank or wallet', '50');
      await _pump(tester);
      expect(find.text('It matches. Nothing to record.'), findsOneWidget);
      expect(find.text('Record adjustment'), findsNothing);
      final tx = await h.write(
        () => h.container.read(transactionRepositoryProvider).listLive(),
      );
      expect(tx, isEmpty);
      await unmount(tester);
    });
  });

  group('keyboard', () {
    testWidgets('Enter in the opening balance field saves the form',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Add an account'));
      await _pump(tester);
      await _type(tester, 'Name', 'Wallet');
      await _type(tester, 'Opening balance', '10');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _pump(tester);
      expect((await _rows(h)).single.openingBalanceMinor, 1000);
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
          size: const Size(360, 740),
          textScale: 2,
          seed: (s) async {
            final cash = await s.account('Household cash and a long name',
                opening: 987654321);
            await s.expense(cash, 12345);
            await s.account('Dollars', opening: 100, currency: Currency.usd);
          },
        );
        expectNoFrameworkError(tester);
        expect(find.textContaining('Household cash'), findsOneWidget);
        await tester.tap(find.text('Add account').first);
        await _pump(tester);
        expectNoFrameworkError(tester);
        await unmount(tester);
      });
    }
  });
}
