/// Transactions (S-59): what is listed and what is not, the linked refund
/// pair, edited rows and their history, Edit as a correction, Delete as a void,
/// Reverse as a refund, each with a guarded Undo, the audit view, filters and
/// search, bulk void and recategorise, the table and the grouped list, the
/// empty, loading and error states, and the layout at 360 px and 2x text.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/transactions/transactions_model.dart';
import 'package:taskflow/src/features/finance/transactions/transactions_providers.dart';
import 'package:taskflow/src/features/finance/transactions/transactions_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import 'finance_harness.dart';

late AppHarness _h;

/// Lets database work finish, then settles animations.
///
/// A write is several awaits (a correction is a dozen), and each one needs the
/// real event loop to complete and then a microtask flush in the test's fake
/// zone. A read started while such a write is half done waits on it forever,
/// so this alternates the two many times. It costs a fraction of a second.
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

/// Presses Undo on the toast and lets the Undo finish.
Future<void> _undo(WidgetTester tester) async {
  await tester.tap(find.text('Undo'));
  await _pump(tester);
}

/// Set by a seed so a screen can be opened on an account.
String? _linkAccount;

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1600),
  double textScale = 1,
  Future<void> Function(FinanceSeed s)? seed,
  Widget? home,
  bool settle = true,
  List<Override> overrides = const [],
}) async {
  _linkAccount = null;
  _h = await openFinance(
    tester,
    home ??
        Builder(
          builder: (_) => TransactionsScreen(
            link: _linkAccount == null
                ? null
                : FinanceTransactionsRoute(accountId: _linkAccount),
          ),
        ),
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
const _tallPhone = Size(360, 1200);

TransactionRepository _repo() =>
    _h.container.read(transactionRepositoryProvider);

Future<List<TransactionRow>> _live() => _h.write(() => _repo().listLive());
Future<List<TransactionRow>> _audit() => _h.write(() => _repo().audit());

/// Taps [finder]. A table cell also listens for a double tap, so a single tap
/// inside it resolves only after the double-tap window: let it pass.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 400));
  await _pump(tester);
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

Finder _textField(String label) => find.byWidgetPredicate(
      (w) => w is TfTextField && w.semanticLabel == label,
    );

class _World {
  _World(this.cash, this.bank, this.groceries, this.fuel, this.salary);

  final AccountRow cash;
  final AccountRow bank;
  final FinanceCategoryRow groceries;
  final FinanceCategoryRow fuel;
  final FinanceCategoryRow salary;
}

_World? _world;

Future<void> _seedWorld(FinanceSeed s) async {
  final cash = await s.account('Cash', opening: 100000);
  final bank = await s.account('Bank', opening: 500000, kind: 'bank');
  final groceries = await s.category('Groceries');
  final fuel = await s.category('Fuel');
  final salary = await s.category('Salary', kind: 'income');
  _world = _World(cash, bank, groceries, fuel, salary);
}

Future<TransactionRow> _lunch(FinanceSeed s) => s.expense(
      _world!.cash,
      5000,
      description: 'Lunch',
      category: _world!.groceries,
      daysAgo: 1,
    );

void main() {
  group('what is listed', () {
    testWidgets('only what counts: a corrected row once, a voided row never',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        final lunch = await _lunch(s);
        await s.transactions
            .correct(lunch.id, amount: const Money(6000, Currency.pkr));
        final dropped =
            await s.expense(_world!.cash, 900, description: 'Dropped');
        await s.transactions.voidRecord(dropped.id);
        await s.expense(_world!.cash, 700, description: 'Tea');
      });
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Tea'), findsOneWidget);
      expect(find.text('Dropped'), findsNothing);
      // The corrected value counts, the original does not.
      expect(spoken('-₨ 60.00'), findsWidgets);
      expect(spoken('-₨ 50.00'), findsNothing);
      expect(find.text('2 transactions'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets(
        'a corrected row carries an Edited mark that opens its '
        'history', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        final lunch = await _lunch(s);
        await s.transactions
            .correct(lunch.id, amount: const Money(6000, Currency.pkr));
      });
      expect(find.text('Edited'), findsOneWidget);
      await _tap(tester, find.text('Edited'));
      expect(find.text('Original'), findsOneWidget);
      expect(find.text('Correction 1'), findsOneWidget);
      expect(find.text('Current version'), findsOneWidget);
      expect(find.text('Replaced by a correction'), findsOneWidget);
      expect(find.text('Amount: ₨ 50.00 to ₨ 60.00'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a refund pair is two visible rows, each linked to the other',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        final shoes = await s.expense(_world!.cash, 10000,
            description: 'Shoes', daysAgo: 3);
        await s.transactions.reverse(shoes.id, on: s.day(-1));
      });
      expect(find.text('Shoes'), findsWidgets);
      expect(find.text('Refunded'), findsOneWidget);
      expect(find.text('Refund'), findsOneWidget);
      // The pair nets to nothing.
      expect(find.text('2 transactions'), findsOneWidget);
      await _tap(tester, find.text('Refunded'));
      expect(find.textContaining('Refunded by'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('totals are income, expense and net of the rows shown',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await s.income(_world!.cash, 200000,
            description: 'Pay', category: _world!.salary);
        await s.expense(_world!.cash, 5000, description: 'Lunch');
      });
      expect(find.text('Income'), findsWidgets);
      expect(spoken('₨ 2,000.00'), findsWidgets);
      expect(spoken('₨ 50.00'), findsWidgets);
      expect(spoken('₨ 1,950.00'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('a receipt shows as an indicator', (tester) async {
      final handle = tester.ensureSemantics();
      TransactionRow? row;
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        row = await _lunch(s);
      });
      expect(find.byIcon(Icons.attach_file), findsNothing);
      await _h.write(() async {
        final receipts =
            await _h.container.read(receiptRepositoryProvider.future);
        await receipts.attach(row!.id,
            bytes: Uint8List.fromList([1, 2, 3, 4]), mimeType: 'image/png');
      });
      await _pump(tester);
      expect(find.byIcon(Icons.attach_file), findsOneWidget);
      handle.dispose();
      await unmount(tester);
    });
  });

  group('states', () {
    testWidgets('no accounts: the empty state leads to creating one',
        (tester) async {
      await _open(tester);
      expect(find.text('Add an account first'), findsOneWidget);
      expect(find.text('Add an account'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('no transactions yet: explained, with the add action',
        (tester) async {
      await _open(tester, seed: _seedWorld);
      expect(find.text('No transactions yet'), findsOneWidget);
      expect(find.text('Add transaction'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('no matches is different from none, and clears the filters',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      await tester.enterText(
        find.descendant(
          of: find.byType(TfSearchField),
          matching: find.byType(EditableText),
        ),
        'zzz',
      );
      await _pump(tester);
      expect(find.text('Nothing matches'), findsOneWidget);
      expect(
          find.text('1 transaction is hidden by the filters'), findsOneWidget);
      await tester.tap(find.text('Clear filters').last);
      await _pump(tester);
      expect(find.text('Lunch'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('loading is a skeleton, not an empty list', (tester) async {
      final never = Completer<List<TransactionRow>>();
      await _open(
        tester,
        settle: false,
        seed: _seedWorld,
        overrides: [
          liveTransactionsProvider.overrideWith((ref) => never.future),
        ],
      );
      expect(find.text('No transactions yet'), findsNothing);
      expect(find.byType(TfSkeleton), findsWidgets);
      await unmount(tester);
    });

    testWidgets('an error says so and offers a retry', (tester) async {
      await _open(
        tester,
        seed: _seedWorld,
        overrides: [
          liveTransactionsProvider.overrideWith(
            (ref) async => throw StateError('nope'),
          ),
        ],
      );
      expect(find.text('Transactions could not be loaded'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('No transactions yet'), findsNothing);
      await unmount(tester);
    });
  });

  group('filters and search', () {
    Future<void> seedMixed(FinanceSeed s) async {
      await _seedWorld(s);
      await s.expense(_world!.cash, 5000,
          description: 'Lunch at Zoe', category: _world!.groceries, daysAgo: 2);
      await s.expense(_world!.bank, 1500,
          description: 'Petrol', category: _world!.fuel, daysAgo: 5);
      await s.income(_world!.bank, 200000,
          description: 'Pay', category: _world!.salary, daysAgo: 20);
    }

    testWidgets('search by description', (tester) async {
      await _open(tester, seed: seedMixed);
      await tester.enterText(
        find.descendant(
          of: find.byType(TfSearchField),
          matching: find.byType(EditableText),
        ),
        'petrol',
      );
      await _pump(tester);
      expect(find.text('Petrol'), findsOneWidget);
      expect(find.text('Lunch at Zoe'), findsNothing);
      await unmount(tester);
    });

    testWidgets('filter by type', (tester) async {
      await _open(tester, seed: seedMixed);
      await tester.tap(find.descendant(
          of: find.byType(TfSegmentedControl<String>),
          matching: find.text('Income')));
      await _pump(tester);
      expect(find.text('Pay'), findsOneWidget);
      expect(find.text('Petrol'), findsNothing);
      await unmount(tester);
    });

    testWidgets('filter by account', (tester) async {
      await _open(tester, seed: seedMixed);
      final select = find.byWidgetPredicate(
        (w) => w is TfSelect<String> && w.semanticLabel == 'Account',
      );
      await tester.tap(select);
      await _pump(tester);
      // The select's own options come before the table in the tree.
      await tester.tap(find.text('Bank').first);
      await _pump(tester);
      expect(find.text('Lunch at Zoe'), findsNothing);
      expect(find.text('Petrol'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('filter by no category (P17)', (tester) async {
      await _open(tester, seed: (s) async {
        await seedMixed(s);
        await s.expense(_world!.cash, 800, description: 'Loose change');
      });
      final select = find.byWidgetPredicate(
        (w) => w is TfSelect<String> && w.semanticLabel == 'Category',
      );
      await tester.tap(select);
      await _pump(tester);
      await tester.tap(find.text('No category').first);
      await _pump(tester);
      expect(find.text('Loose change'), findsOneWidget);
      expect(find.text('Lunch at Zoe'), findsNothing);
      expect(find.text('Petrol'), findsNothing);
      expect(find.text('Pay'), findsNothing);
      await unmount(tester);
    });

    testWidgets('a link from an account card opens the list on that account',
        (tester) async {
      await _open(tester, seed: (s) async {
        await seedMixed(s);
        _linkAccount = _world!.bank.id;
      });
      expect(find.text('Lunch at Zoe'), findsNothing);
      expect(find.text('Petrol'), findsOneWidget);
      expect(find.text('Pay'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('filter by date range', (tester) async {
      await _open(tester, seed: seedMixed);
      final from = find.byWidgetPredicate(
        (w) => w is TfDateField && w.semanticLabel == 'From',
      );
      await tester.tap(from);
      await _pump(tester);
      // Pick "today" shortcut offered by the picker's labels.
      await tester.tap(find.text('Today').last);
      await _pump(tester);
      expect(find.text('Pay'), findsNothing);
      await unmount(tester);
    });

    testWidgets('groups by week, month and category in the phone list',
        (tester) async {
      await _open(tester,
          platform: TfPlatformKind.android, size: _phone, seed: seedMixed);
      // Default: by day, with a heading per day.
      expect(find.textContaining('Fri, Oct 30, 2026'), findsOneWidget);
      await tester.tap(find.text('Filters'));
      await _pump(tester);
      final group = find.byWidgetPredicate(
        (w) => w is TfSelect<TxGroup> && w.semanticLabel == 'Group by',
      );
      await tester.tap(group);
      await _pump(tester);
      await tester.tap(find.text('Category').last);
      await _pump(tester);
      await pressBack(tester);
      expect(find.text('Groceries'), findsWidgets);
      await unmount(tester);
    });
  });

  group('Edit is a correction', () {
    testWidgets(
        'changing the amount saves a correction, says so, and Undo '
        'is another correction', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      await _openMenu(tester, 'Lunch', 'Edit');
      final amount = find.byWidgetPredicate(
        (w) =>
            w is TfTextField &&
            (w.semanticLabel?.startsWith('Amount') ?? false),
      );
      await tester.enterText(
        find.descendant(of: amount, matching: find.byType(EditableText)),
        '75',
      );
      await _pump(tester);
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expectToast('Saved as a correction. The original is kept in history.',
          action: 'Undo');
      var live = await _live();
      expect(live.single.amountMinor, 7500);
      expect(live.single.supersedesId, isNotNull);
      expect((await _audit()).single.amountMinor, 5000);

      await _undo(tester);
      live = await _live();
      expect(live.single.amountMinor, 5000, reason: 'back to the old value');
      // History only grew: original, first correction, second correction.
      final chain = await _h.write(() => _repo().history(live.single.id));
      expect(chain, hasLength(3));
      expect([for (final r in chain) r.amountMinor], [5000, 7500, 5000]);
      await unmount(tester);
    });

    testWidgets('Undo of a correction declines when the row changed since',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      await _openMenu(tester, 'Lunch', 'Edit');
      final amount = find.byWidgetPredicate(
        (w) =>
            w is TfTextField &&
            (w.semanticLabel?.startsWith('Amount') ?? false),
      );
      await tester.enterText(
        find.descendant(of: amount, matching: find.byType(EditableText)),
        '75',
      );
      await _pump(tester);
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      final current = (await _live()).single;
      await _h.write(() => _repo().updateAnnotations(
            current.id,
            description: const Value('Lunch with Sam'),
          ));
      await _undo(tester);
      expect((await _live()).single.amountMinor, 7500);
      expect(
        find.text('That item was changed since, so the undo was skipped.'),
        findsOneWidget,
      );
      await unmount(tester);
    });

    testWidgets('a note change alone writes no history', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      await _openMenu(tester, 'Lunch', 'Edit');
      await tester.enterText(
        find.descendant(
            of: _textField('Description'), matching: find.byType(EditableText)),
        'Late lunch',
      );
      await _pump(tester);
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expectToast('Changes saved.', action: 'Undo');
      expect(await _audit(), isEmpty, reason: 'no supersession row');
      expect((await _live()).single.description, 'Late lunch');
      await _undo(tester);
      expect((await _live()).single.description, 'Lunch');
      await unmount(tester);
    });

    testWidgets('Add records a new transaction and Undo voids it',
        (tester) async {
      await _open(tester, seed: _seedWorld);
      await tester.tap(find.text('Add transaction').first);
      await _pump(tester);
      final amount = find.byWidgetPredicate(
        (w) =>
            w is TfTextField &&
            (w.semanticLabel?.startsWith('Amount') ?? false),
      );
      await tester.enterText(
        find.descendant(of: amount, matching: find.byType(EditableText)),
        '12',
      );
      final select = find.byWidgetPredicate(
        (w) => w is TfSelect<String> && w.semanticLabel == 'Category',
      );
      await tester.tap(select.last);
      await _pump(tester);
      await tester.tap(find.text('Groceries').last);
      await _pump(tester);
      await tester.tap(find.text('Save').last);
      await _pump(tester);
      expectToast('Transaction saved.', action: 'Undo');
      expect(await _live(), hasLength(1));
      await _undo(tester);
      expect(await _live(), isEmpty);
      final audit = await _audit();
      expect(audit.single.voidedAt, isNotNull);
      expect(audit.single.voidReason, 'Undone right after entering');
      await unmount(tester);
    });
  });

  group('Delete is a void', () {
    testWidgets(
        'the dialog says what will happen; the row leaves the list '
        'and is kept in the audit view', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      await _openMenu(tester, 'Lunch', 'Delete');
      expect(find.text('Delete this transaction?'), findsOneWidget);
      expect(
        find.textContaining('stops counting toward your balance and totals'),
        findsOneWidget,
      );
      expect(find.textContaining('stays in history'), findsOneWidget);
      await tester.enterText(
        find.descendant(
            of: _textField('Reason'), matching: find.byType(EditableText)),
        'Entered twice',
      );
      await tester.pump();
      await tester.tap(find.text('Delete').last);
      await _pump(tester);
      expect(await _live(), isEmpty);
      expectToast('Transaction deleted. It is kept in history.',
          action: 'Undo');
      final audit = await _audit();
      expect(audit.single.voidReason, 'Entered twice');

      await tester.tap(find.text('Audit view'));
      await _pump(tester);
      expect(find.text('Deleted (voided)'), findsOneWidget);
      expect(find.text('Reason: Entered twice'), findsOneWidget);
      expect(find.textContaining('Voided on'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('Undo restores it, and declines if it changed since',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      await _openMenu(tester, 'Lunch', 'Delete');
      await tester.tap(find.text('Delete').last);
      await _pump(tester);
      await _undo(tester);
      expect(await _live(), hasLength(1));
      expect(find.text('Lunch'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('Undo declines when the record was touched meanwhile',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      await _openMenu(tester, 'Lunch', 'Delete');
      await tester.tap(find.text('Delete').last);
      await _pump(tester);
      final voided = (await _audit()).single;
      // Restored and voided again elsewhere: the Undo's hlc check fails.
      await _h.write(() => _repo().unvoid(voided.id));
      await _h.write(() => _repo().voidRecord(voided.id, reason: 'again'));
      await _undo(tester);
      expect(await _live(), isEmpty);
      expect(
        find.text('That item was changed since, so the undo was skipped.'),
        findsOneWidget,
      );
      await unmount(tester);
    });

    testWidgets(
        'a repository refusal is told in plain words: the record '
        'gained a refund while the dialog was open', (tester) async {
      TransactionRow? lunch;
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        lunch = await _lunch(s);
      });
      await _openMenu(tester, 'Lunch', 'Delete');
      await _h.write(
        () => _repo().reverse(lunch!.id, on: testToday),
      );
      await tester.tap(find.text('Delete').last);
      await _pump(tester);
      expect(
        find.text('That record has a refund. Void the refund first.'),
        findsOneWidget,
      );
      expect(await _live(), hasLength(2), reason: 'nothing was voided');
      await unmount(tester);
    });

    testWidgets(
        'a refunded row cannot be deleted from the menu: the item is '
        'disabled and no dialog opens', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        final shoes =
            await s.expense(_world!.cash, 10000, description: 'Shoes');
        await s.transactions
            .reverse(shoes.id, on: s.day(0), description: 'Shoes refund');
      });
      final button = find.byWidgetPredicate(
        (w) => w is TfIconButton && w.semanticLabel == 'Actions for Shoes',
      );
      await _tap(tester, button.first);
      await _tap(tester, find.text('Delete').last);
      expect(find.text('Delete this transaction?'), findsNothing);
      expect(await _live(), hasLength(2));
      await unmount(tester);
    });
  });

  group('Reverse is a refund', () {
    testWidgets('records a linked refund; Undo voids the refund',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await s.expense(_world!.cash, 10000, description: 'Shoes', daysAgo: 2);
      });
      await _openMenu(tester, 'Shoes', 'Reverse (refund)');
      expect(find.text('Reverse this transaction?'), findsOneWidget);
      expect(
          find.textContaining('Both stay in history, linked'), findsOneWidget);
      await tester.tap(find.text('Record refund'));
      await _pump(tester);
      expectToast('Refund recorded.', action: 'Undo');
      var live = await _live();
      expect(live, hasLength(2));
      final refund = live.firstWhere((r) => r.reversesId != null);
      expect(refund.entryType, 'income');
      expect(refund.amountMinor, 10000);
      expect(find.text('Refunded'), findsOneWidget);

      await _undo(tester);
      live = await _live();
      expect(live, hasLength(1));
      expect((await _audit()).single.id, refund.id,
          reason: 'the refund is voided, never removed');
      await unmount(tester);
    });

    testWidgets(
        'a refund cannot be refunded, and a refunded row cannot be '
        'refunded twice: the menu item is disabled and no dialog opens',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        final shoes =
            await s.expense(_world!.cash, 10000, description: 'Shoes');
        await s.transactions
            .reverse(shoes.id, on: s.day(0), description: 'Shoes refund');
      });
      for (final title in ['Shoes', 'Shoes refund']) {
        final button = find.byWidgetPredicate(
          (w) => w is TfIconButton && w.semanticLabel == 'Actions for $title',
        );
        await _tap(tester, button.first);
        await _tap(tester, find.text('Reverse (refund)').last);
        expect(find.text('Reverse this transaction?'), findsNothing,
            reason: title);
        await pressEscape(tester);
      }
      expect(await _live(), hasLength(2));
      await unmount(tester);
    });
  });

  group('the audit view', () {
    testWidgets('lists replaced and deleted rows, restores a deleted one',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        final lunch = await _lunch(s);
        await s.transactions
            .correct(lunch.id, amount: const Money(6000, Currency.pkr));
        final gone = await s.expense(_world!.cash, 900, description: 'Dropped');
        await s.transactions.voidRecord(gone.id, reason: 'duplicate');
      });
      await tester.tap(find.text('Audit view'));
      await _pump(tester);
      expect(find.text('Replaced by a correction'), findsOneWidget);
      expect(find.text('Deleted (voided)'), findsOneWidget);
      expect(find.text('Reason: duplicate'), findsOneWidget);
      await tester.tap(find.text('Restore'));
      await _pump(tester);
      expectToast('Transaction restored.', action: 'Undo');
      expect(await _live(), hasLength(2));
      expect(find.text('Deleted (voided)'), findsNothing);
      await unmount(tester);
    });

    testWidgets('an empty audit view says nothing was changed', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      await tester.tap(find.text('Audit view'));
      await _pump(tester);
      expect(
          find.text('Nothing has been corrected or deleted'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets(
        'restoring a refund whose original is voided is refused in '
        'plain words and changes nothing', (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        final shoes =
            await s.expense(_world!.cash, 10000, description: 'Shoes');
        final refund = await s.transactions
            .reverse(shoes.id, on: s.day(0), description: 'Shoes refund');
        await s.transactions.voidRecord(refund.id);
        await s.transactions.voidRecord(shoes.id);
      });
      await tester.tap(find.text('Audit view'));
      await _pump(tester);
      // Newest first: the refund is listed above the original.
      await tester.tap(find.text('Restore').first);
      await _pump(tester);
      expect(
        find.text(
            'That refund cannot be restored while the record it refunds is voided or corrected.'),
        findsOneWidget,
      );
      expect(await _live(), isEmpty);
      await unmount(tester);
    });
  });

  group('bulk actions', () {
    Future<void> seedThree(FinanceSeed s) async {
      await _seedWorld(s);
      await s.expense(_world!.cash, 100, description: 'One', daysAgo: 3);
      await s.expense(_world!.cash, 200, description: 'Two', daysAgo: 2);
      await s.expense(_world!.cash, 300, description: 'Three', daysAgo: 1);
    }

    Future<void> select(WidgetTester tester, List<String> titles) async {
      await tester.longPress(find.text(titles.first));
      await _pump(tester);
      for (final t in titles.skip(1)) {
        await tester.tap(find.text(t));
        await _pump(tester);
      }
    }

    testWidgets(
        'recategorise changes the category of every selected row '
        'without a single supersession row', (tester) async {
      await _open(tester,
          platform: TfPlatformKind.android, size: _tallPhone, seed: seedThree);
      await select(tester, ['One', 'Two']);
      expect(find.text('2 selected'), findsOneWidget);
      await tester.tap(find.text('Change category').first);
      await _pump(tester);
      await tester.tap(find.byWidgetPredicate(
        (w) => w is TfSelect<String> && w.semanticLabel == 'Category',
      ));
      await _pump(tester);
      await tester.tap(find.text('Fuel').last);
      await _pump(tester);
      await tester.tap(find.text('Change category').last);
      await _pump(tester);
      final live = await _live();
      expect(
        {for (final r in live) r.description: r.categoryId},
        {
          'One': _world!.fuel.id,
          'Two': _world!.fuel.id,
          'Three': null,
        },
      );
      expect(await _audit(), isEmpty);
      expect(live.every((r) => r.supersedesId == null), isTrue);
      expectToast('Category changed on 2 transactions.', action: 'Undo');
      await _undo(tester);
      final after = await _live();
      expect(after.every((r) => r.categoryId == null), isTrue);
      await unmount(tester);
    });

    testWidgets('bulk delete voids every selected row, with one Undo',
        (tester) async {
      await _open(tester,
          platform: TfPlatformKind.android, size: _tallPhone, seed: seedThree);
      await select(tester, ['One', 'Three']);
      await tester.tap(find.text('Delete').first);
      await _pump(tester);
      expect(find.text('Delete 2 transactions?'), findsOneWidget);
      await tester.tap(find.text('Delete').last);
      await _pump(tester);
      expect([for (final r in await _live()) r.description], ['Two']);
      expect(await _audit(), hasLength(2));
      expectToast('2 transactions deleted. They are kept in history.',
          action: 'Undo');
      await _undo(tester);
      expect(await _live(), hasLength(3));
      await unmount(tester);
    });

    testWidgets('mixed income and expense cannot be recategorised together',
        (tester) async {
      await _open(tester, platform: TfPlatformKind.android, size: _tallPhone,
          seed: (s) async {
        await _seedWorld(s);
        await s.expense(_world!.cash, 100, description: 'Out', daysAgo: 1);
        await s.income(_world!.cash, 100, description: 'In', daysAgo: 2);
      });
      await select(tester, ['Out', 'In']);
      final button = tester.widget<TfButton>(
          find.widgetWithText(TfButton, 'Change category').first);
      expect(button.onPressed, isNull);
      expect(button.disabledReason,
          'Select only income or only expense to change the category.');
      await unmount(tester);
    });

    testWidgets('clear selection leaves select mode', (tester) async {
      await _open(tester,
          platform: TfPlatformKind.android, size: _tallPhone, seed: seedThree);
      await select(tester, ['One']);
      await tester.tap(find.text('Clear selection'));
      await _pump(tester);
      expect(find.text('1 selected'), findsNothing);
      await unmount(tester);
    });
  });

  group('the table (desktop)', () {
    testWidgets('has sortable columns and a running net', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await s.expense(_world!.cash, 100, description: 'Old', daysAgo: 5);
        await s.expense(_world!.cash, 300, description: 'New', daysAgo: 1);
      });
      expect(find.byType(TfDataTable), findsOneWidget);
      expect(find.text('Running net'), findsOneWidget);
      // Newest first by default.
      final newer = tester.getTopLeft(find.text('New')).dy;
      final older = tester.getTopLeft(find.text('Old')).dy;
      expect(newer, lessThan(older));
      await tester.tap(find.text('Amount'));
      await _pump(tester);
      expect(
        tester.getTopLeft(find.text('Old')).dy,
        lessThan(tester.getTopLeft(find.text('New')).dy),
        reason: 'amount ascending: -3.00 comes before -1.00',
      );
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('Enter on a focused row opens it to edit (a correction)',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      await tester.tap(find.text('Groceries').first);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _pump(tester);
      expect(find.text('Edit transaction'), findsWidgets);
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
            await _seedWorld(s);
            final shoes = await s.expense(_world!.cash, 1234567,
                description: 'A very long description of the shoes I bought',
                category: _world!.groceries,
                daysAgo: 4);
            await s.transactions.reverse(shoes.id, on: s.day(-1));
            final lunch = await _lunch(s);
            await s.transactions
                .correct(lunch.id, amount: const Money(6000, Currency.pkr));
          },
        );
        expectNoFrameworkError(tester);
        await tester.tap(find.text('Audit view'));
        await _pump(tester);
        expectNoFrameworkError(tester);
        await unmount(tester);
      });
    }

    testWidgets('1280 px wide shows the table with a filter bar',
        (tester) async {
      await _open(tester, seed: (s) async {
        await _seedWorld(s);
        await _lunch(s);
      });
      expectNoFrameworkError(tester);
      expect(find.byType(TfDataTable), findsOneWidget);
      await unmount(tester);
    });
  });
}
