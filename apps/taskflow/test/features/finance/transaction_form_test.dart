/// The transaction form (S-60): typing and the numeric keypad, validation,
/// create, save and add another, edit as correction (annotation edits write
/// no history), the balance preview, receipts, and the layout at 360 px and 2x
/// text on both platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/finance/transaction_form/amount_keypad.dart';
import 'package:taskflow/src/features/finance/transaction_form/transaction_draft.dart';
import 'package:taskflow/src/features/finance/transaction_form/transaction_form.dart';
import 'package:taskflow/src/features/finance/transaction_form/transaction_form_providers.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart'
    as gateway;
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import 'finance_harness.dart';

/// What the form last returned, so a test can look at it.
TransactionFormOutcome? _outcome;

class _Host extends StatelessWidget {
  const _Host({this.editFirst = false});

  /// Opens the form on the first live transaction (to edit it).
  final bool editFirst;

  @override
  Widget build(BuildContext context) => Center(
        child: TextButton(
          onPressed: () async {
            TransactionRow? edit;
            if (editFirst) {
              final repo = ProviderScope.containerOf(context)
                  .read(transactionRepositoryProvider);
              edit = (await repo.listLive()).first;
            }
            if (!context.mounted) return;
            _outcome = await openTransactionForm(context, edit: edit);
          },
          child: const Text('open form'),
        ),
      );
}

class _FakeGateway implements gateway.FileGateway {
  _FakeGateway(this.next);

  gateway.PickedFile? next;
  Object? failWith;

  @override
  Future<gateway.PickedFile?> pickFile({
    required String dialogTitle,
    required int maxBytes,
  }) async {
    if (failWith != null) throw failWith!;
    return next;
  }

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async =>
      true;
}

late AppHarness _h;

Future<void> _pump(WidgetTester tester) async {
  await _h.settle();
  await tester.pumpAndSettle();
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1800),
  double textScale = 1,
  Future<void> Function(FinanceSeed s)? seed,
  Widget host = const _Host(),
  _FakeGateway? files,
  bool openForm = true,
}) async {
  _outcome = null;
  _h = await openFinance(
    tester,
    host,
    platform: platform,
    size: size,
    textScale: textScale,
    seed: seed,
    overrides: [
      if (files != null) gateway.fileGatewayProvider.overrideWithValue(files),
    ],
  );
  if (openForm) {
    await tester.tap(find.text('open form'));
    await _pump(tester);
  }
  return _h;
}

Finder _field(String label) => find.byWidgetPredicate(
      (w) => w is TfTextField && w.semanticLabel == label,
      description: 'text field "$label"',
    );

Finder _amountField() => find.byWidgetPredicate(
      (w) =>
          w is TfTextField &&
          (w.semanticLabel?.startsWith('Amount (') ?? false),
      description: 'amount field',
    );

Future<void> _typeAmount(WidgetTester tester, String text) async {
  await tester.enterText(
    find.descendant(of: _amountField(), matching: find.byType(EditableText)),
    text,
  );
  await tester.pump();
}

String _amountText(WidgetTester tester) =>
    tester.widget<TfTextField>(_amountField()).controller!.text;

/// Scrolls the form's list until [finder] is built and on screen (the list
/// builds only what is near the viewport).
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      120,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String label, String option) async {
  final select = find.byWidgetPredicate(
    (w) => w is TfSelect<String> && w.semanticLabel == label,
  );
  await _reveal(tester, select);
  await tester.tap(select);
  await _pump(tester);
  await tester.tap(find.text(option).last);
  await _pump(tester);
}

Future<void> _tapButton(WidgetTester tester, String label) async {
  final b = find.text(label).last;
  await _reveal(tester, b);
  await tester.tap(b);
  await _pump(tester);
}

TransactionRepository _repo() =>
    _h.container.read(transactionRepositoryProvider);

Future<List<TransactionRow>> _all() => _h.write(() async {
      final live = await _repo().listLive();
      final audit = await _repo().audit();
      return [...live, ...audit];
    });

Future<void> _seedWorld(FinanceSeed s) async {
  await s.account('Cash', opening: 100000);
  await s.category('Groceries');
  await s.category('Fuel');
  await s.category('Salary', kind: 'income');
}

void main() {
  group('smart defaults (P13-T01)', () {
    late String bank;
    late String fuel;

    Future<void> world(FinanceSeed s) async {
      await _seedWorld(s);
      bank = (await s.account('Bank', opening: 0)).id;
      fuel = (await s.category('Fuel 2')).id;
    }

    testWidgets('a new entry starts from the last account and category',
        (tester) async {
      await _open(tester, seed: world, openForm: false);
      _h.container.read(moneyFormMemoryProvider)
        ..accountId = bank
        ..categoryByType[EntryType.expense] = fuel;
      await tester.tap(find.text('open form'));
      await _pump(tester);
      await _typeAmount(tester, '12');
      await _tapButton(tester, 'Save');
      final row = (await _all()).single;
      expect(row.accountId, bank);
      expect(row.categoryId, fuel);
      await unmount(tester);
    });

    testWidgets('saving a new entry is remembered; untouched form is clean',
        (tester) async {
      await _open(tester, seed: world);
      await _typeAmount(tester, '5');
      await _pick(tester, 'Category', 'Fuel 2');
      await _tapButton(tester, 'Save');
      final memory = _h.container.read(moneyFormMemoryProvider);
      expect(memory.categoryByType[EntryType.expense], fuel);
      expect(memory.accountId, (await _all()).single.accountId);
      // Opening again and closing untouched asks nothing: a default is not
      // an edit.
      await tester.tap(find.text('open form'));
      await _pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _pump(tester);
      expect(find.text('Save'), findsNothing);
      await unmount(tester);
    });

    testWidgets('a remembered category that is gone is never used',
        (tester) async {
      await _open(tester, seed: world, openForm: false);
      _h.container
          .read(moneyFormMemoryProvider)
          .categoryByType[EntryType.expense] = 'gone-category';
      await tester.tap(find.text('open form'));
      await _pump(tester);
      await _typeAmount(tester, '12');
      await _tapButton(tester, 'Save');
      expect(await _all(), isEmpty);
      expect(find.text('Choose a category.'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('entering on a keyboard (Windows)', () {
    testWidgets('type an amount, pick a category, save', (tester) async {
      await _open(tester, seed: _seedWorld);
      await _typeAmount(tester, '1,250.50');
      await _pick(tester, 'Category', 'Groceries');
      await _tapButton(tester, 'Save');
      final rows = await _all();
      expect(rows, hasLength(1));
      expect(rows.single.amountMinor, 125050);
      expect(rows.single.entryType, 'expense');
      expect(_outcome, isA<TransactionFormSaved>());
      await unmount(tester);
    });

    testWidgets('Urdu digits and the Arabic decimal mark are read exactly',
        (tester) async {
      await _open(tester, seed: _seedWorld);
      await _typeAmount(tester, '۱۲۳٫۵۰');
      await _pick(tester, 'Category', 'Fuel');
      await _tapButton(tester, 'Save');
      expect((await _all()).single.amountMinor, 12350);
      await unmount(tester);
    });

    testWidgets('Enter in the amount field saves', (tester) async {
      await _open(tester, seed: _seedWorld);
      await _pick(tester, 'Category', 'Groceries');
      await _typeAmount(tester, '10');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _pump(tester);
      expect((await _all()).single.amountMinor, 1000);
      expect(_outcome, isA<TransactionFormSaved>());
      await unmount(tester);
    });

    testWidgets('Enter in the description saves', (tester) async {
      await _open(tester, seed: _seedWorld);
      await _pick(tester, 'Category', 'Groceries');
      await _typeAmount(tester, '10');
      await tester.enterText(
        find.descendant(
            of: _field('Description'), matching: find.byType(EditableText)),
        'Bread',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _pump(tester);
      final rows = await _all();
      expect(rows, hasLength(1));
      expect(rows.single.description, 'Bread');
      await unmount(tester);
    });

    testWidgets('Ctrl+Enter saves', (tester) async {
      await _open(tester, seed: _seedWorld);
      await _pick(tester, 'Category', 'Groceries');
      await _typeAmount(tester, '20');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await _pump(tester);
      expect((await _all()).single.amountMinor, 2000);
      await unmount(tester);
    });

    testWidgets('the amount is a normal numeric field: no on-screen keypad',
        (tester) async {
      await _open(tester, seed: _seedWorld);
      final field = tester.widget<TfTextField>(_amountField());
      expect(field.readOnly, isFalse);
      expect(field.keyboardType,
          const TextInputType.numberWithOptions(decimal: true));
      expect(find.byType(AmountKeypad), findsNothing);
      // The amount has the focus when the form opens: typing starts at once.
      await _typeAmount(tester, '45.5');
      expect(_amountText(tester), '45.5');
      await unmount(tester);
    });
  });

  group('validation', () {
    Future<void> expectBlocked(
      WidgetTester tester,
      String typed,
      String message,
    ) async {
      await _typeAmount(tester, typed);
      await _tapButton(tester, 'Save');
      expect(find.text(message), findsWidgets, reason: typed);
      expect(_amountText(tester), typed, reason: 'typed text is kept');
      expect(await _all(), isEmpty, reason: 'nothing written for "$typed"');
    }

    testWidgets('zero, negative, non-numeric, too many decimals, empty',
        (tester) async {
      await _open(tester, seed: _seedWorld);
      await _pick(tester, 'Category', 'Groceries');
      await expectBlocked(tester, '0', 'The amount must be more than zero.');
      await expectBlocked(tester, '-5', 'The amount cannot be negative.');
      await expectBlocked(
          tester, 'abc', 'Use numbers and at most one decimal point.');
      await expectBlocked(
          tester, '12.345', 'PKR has at most 2 decimal places.');
      await expectBlocked(tester, '', 'Enter an amount.');
      await unmount(tester);
    });

    testWidgets('a currency without decimals refuses any decimal place',
        (tester) async {
      await _open(tester, seed: (s) async {
        await s.account('Yen', currency: Currency.jpy);
        await s.category('Groceries');
      });
      await _pick(tester, 'Category', 'Groceries');
      await expectBlocked(tester, '5.5', 'JPY has at most no decimal places.');
      await unmount(tester);
    });

    testWidgets('a missing category blocks save and says so', (tester) async {
      await _open(tester, seed: _seedWorld);
      await _typeAmount(tester, '10');
      await _tapButton(tester, 'Save');
      expect(find.text('Choose a category.'), findsOneWidget);
      expect(await _all(), isEmpty);
      await unmount(tester);
    });

    testWidgets('no account blocks save and says so', (tester) async {
      await _open(tester, seed: (s) async {
        await s.category('Groceries');
      });
      await _typeAmount(tester, '10');
      await _pick(tester, 'Category', 'Groceries');
      await _tapButton(tester, 'Save');
      expect(find.text('Choose an account.'), findsOneWidget);
      expect(await _all(), isEmpty);
      await unmount(tester);
    });

    testWidgets('a save the repository refuses keeps every typed field',
        (tester) async {
      final h = await _open(tester, seed: _seedWorld);
      await _typeAmount(tester, '77.25');
      await _pick(tester, 'Category', 'Groceries');
      // The account is removed behind the open form.
      final account =
          (await h.write(() => FinanceSeed(h.container).accounts.list()))
              .single;
      await h.write(() => FinanceSeed(h.container).accounts.delete(account.id));
      await _tapButton(tester, 'Save');
      expect(find.text('That account no longer exists.'), findsOneWidget);
      expect(_amountText(tester), '77.25');
      expect(_outcome, isNull, reason: 'the form is still open');
      expect(await _all(), isEmpty);
      await unmount(tester);
    });
  });

  group('income, categories and the preview', () {
    testWidgets('the Income tab lists income categories only and saves income',
        (tester) async {
      await _open(tester, seed: _seedWorld);
      await tester.tap(find.text('Income'));
      await _pump(tester);
      await _typeAmount(tester, '500');
      await _pick(tester, 'Category', 'Salary');
      await _tapButton(tester, 'Save');
      final row = (await _all()).single;
      expect(row.entryType, 'income');
      expect(row.amountMinor, 50000);
      await unmount(tester);
    });

    testWidgets('switching type clears a category of the other kind',
        (tester) async {
      await _open(tester, seed: _seedWorld);
      await _pick(tester, 'Category', 'Groceries');
      await tester.tap(find.text('Income'));
      await _pump(tester);
      await _typeAmount(tester, '5');
      await _tapButton(tester, 'Save');
      expect(find.text('Choose a category.'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets(
        'the preview shows the balance after saving, and warns below '
        'zero without blocking', (tester) async {
      await _open(tester, seed: _seedWorld);
      expect(find.text('Balance now'), findsOneWidget);
      await _typeAmount(tester, '250');
      await tester.pump();
      expect(find.text('Balance after saving'), findsOneWidget);
      expect(spoken('₨ 750.00'), findsWidgets);
      await _typeAmount(tester, '1500');
      await tester.pump();
      expect(spoken('-₨ 500.00'), findsWidgets);
      expect(
        find.text('This leaves the account below zero. You can still save.'),
        findsOneWidget,
      );
      await _pick(tester, 'Category', 'Groceries');
      await _tapButton(tester, 'Save');
      expect((await _all()).single.amountMinor, 150000);
      await unmount(tester);
    });

    testWidgets('often used categories are offered as shortcuts',
        (tester) async {
      await _open(tester, seed: (s) async {
        final cash = await s.account('Cash', opening: 100000);
        final groceries = await s.category('Groceries');
        await s.category('Fuel');
        await s.expense(cash, 100, category: groceries);
        await s.expense(cash, 200, category: groceries);
      });
      expect(find.text('Often used'), findsOneWidget);
      await tester.tap(find.widgetWithText(TfChip, 'Groceries'));
      await _pump(tester);
      await _typeAmount(tester, '3');
      await _tapButton(tester, 'Save');
      final rows = await _all();
      expect(
          rows.where((r) => r.amountMinor == 300).single.categoryId, isNotNull);
      await unmount(tester);
    });

    testWidgets('a recent transaction can be used as a starting point',
        (tester) async {
      await _open(tester, seed: (s) async {
        final cash = await s.account('Cash', opening: 100000);
        final fuel = await s.category('Fuel');
        await s.expense(cash, 450000 ~/ 100,
            description: 'Petrol', category: fuel);
      });
      await tester.tap(find.text('Use a recent one'));
      await _pump(tester);
      await tester.tap(find.textContaining('Petrol'));
      await _pump(tester);
      expect(_amountText(tester), '45.00');
      await _tapButton(tester, 'Save');
      final rows = await _all();
      expect(rows, hasLength(2));
      await unmount(tester);
    });
  });

  group('save and add another', () {
    testWidgets('stays open, clears the amount and keeps the account',
        (tester) async {
      await _open(tester, seed: _seedWorld);
      await _pick(tester, 'Category', 'Groceries');
      await _typeAmount(tester, '12');
      await _tapButton(tester, 'Save and add another');
      expect(_outcome, isNull);
      expect(_amountText(tester), '');
      expect(find.text('Saved. Ready for the next one.'), findsOneWidget);
      await _typeAmount(tester, '34');
      await _tapButton(tester, 'Save');
      final rows = await _all();
      expect([for (final r in rows) r.amountMinor]..sort(), [1200, 3400]);
      await unmount(tester);
    });
  });

  group('editing is a correction', () {
    Future<void> seedLunch(FinanceSeed s) async {
      await _seedWorld(s);
      final cash = (await s.accounts.list()).first;
      final groceries = (await s.categories.list(kind: 'expense')).firstWhere(
        (c) => c.name == 'Groceries',
      );
      await s.expense(cash, 5000, description: 'Lunch', category: groceries);
    }

    Future<void> openEdit(WidgetTester tester) => _open(
          tester,
          host: const _Host(editFirst: true),
          seed: seedLunch,
        );

    testWidgets('an annotation-only edit is quiet: no banner, no history',
        (tester) async {
      await openEdit(tester);
      expect(find.byKey(const ValueKey('correction-banner')), findsNothing);
      await tester.enterText(
        find.descendant(
            of: _field('Description'), matching: find.byType(EditableText)),
        'Late lunch',
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('correction-banner')), findsNothing);
      await _tapButton(tester, 'Save');
      final rows = await _all();
      expect(rows, hasLength(1), reason: 'no supersession row');
      expect(rows.single.supersededById, isNull);
      expect(rows.single.supersedesId, isNull);
      expect(rows.single.description, 'Late lunch');
      expect(rows.single.amountMinor, 5000);
      expect((_outcome as TransactionFormSaved).saved.path,
          SavePath.annotationsOnly);
      await unmount(tester);
    });

    testWidgets('changing the category alone is an annotation too',
        (tester) async {
      await openEdit(tester);
      await _pick(tester, 'Category', 'Fuel');
      expect(find.byKey(const ValueKey('correction-banner')), findsNothing);
      await _tapButton(tester, 'Save');
      final rows = await _all();
      expect(rows, hasLength(1));
      expect(rows.single.supersedesId, isNull);
      await unmount(tester);
    });

    testWidgets('touching the amount shows the banner and saves a correction',
        (tester) async {
      await openEdit(tester);
      final original = (await _all()).single;
      expect(find.byKey(const ValueKey('correction-banner')), findsNothing);
      await _typeAmount(tester, '60');
      await _pump(tester);
      expect(
        tester
            .widget<TfBanner>(find.byKey(const ValueKey('correction-banner')))
            .message,
        'Saving creates a correction. The original is kept in history.',
      );
      await _tapButton(tester, 'Save');
      final live = await _h.write(() => _repo().listLive());
      final audit = await _h.write(() => _repo().audit());
      expect(live, hasLength(1));
      expect(live.single.amountMinor, 6000);
      expect(live.single.supersedesId, original.id);
      expect(live.single.description, 'Lunch');
      expect(audit.single.id, original.id);
      expect(audit.single.amountMinor, 5000, reason: 'the original is kept');
      expect(audit.single.supersededById, live.single.id);
      expect(
          (_outcome as TransactionFormSaved).saved.path, SavePath.correction);
      await unmount(tester);
    });

    testWidgets('a correction that also clears the description clears it',
        (tester) async {
      await openEdit(tester);
      await _typeAmount(tester, '61');
      await tester.enterText(
        find.descendant(
            of: _field('Description'), matching: find.byType(EditableText)),
        '',
      );
      await tester.pump();
      await _tapButton(tester, 'Save');
      final live = await _h.write(() => _repo().listLive());
      expect(live.single.amountMinor, 6100);
      expect(live.single.description, isNull);
      await unmount(tester);
    });

    testWidgets('changing the type also shows the banner', (tester) async {
      await openEdit(tester);
      await tester.tap(find.text('Income'));
      await _pump(tester);
      expect(find.byKey(const ValueKey('correction-banner')), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('the preview does not count the edited row twice',
        (tester) async {
      await openEdit(tester);
      // 1,000.00 - 50.00 = 950.00 now; the edit to 60.00 leaves 940.00.
      await _typeAmount(tester, '60');
      await tester.pump();
      expect(spoken('₨ 940.00'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('Transfer is not offered when editing', (tester) async {
      await openEdit(tester);
      final control = tester.widget<TfSegmentedControl<dynamic>>(
        find.byWidgetPredicate((w) => w is TfSegmentedControl),
      );
      expect(control.segments.last.enabled, isFalse);
      await unmount(tester);
    });

    testWidgets(
        'a correction refused (the record was voided meanwhile) says '
        'why and keeps the typed amount', (tester) async {
      await openEdit(tester);
      final row = (await _all()).single;
      await _typeAmount(tester, '60');
      await _h.write(() => _repo().voidRecord(row.id));
      await _tapButton(tester, 'Save');
      expect(
        find.text(
            'That record was voided. Restore it first if you want to change it.'),
        findsOneWidget,
      );
      expect(_amountText(tester), '60');
      await unmount(tester);
    });
  });

  group('the Transfer tab', () {
    testWidgets('hands off to the transfer form', (tester) async {
      await _open(tester, seed: _seedWorld);
      await tester.tap(find.text('Transfer'));
      await _pump(tester);
      expect(_outcome, isA<TransactionFormSwitchedToTransfer>());
      await unmount(tester);
    });
  });

  group('receipts', () {
    testWidgets('a picked photo is attached to the saved transaction',
        (tester) async {
      final files = _FakeGateway(
        gateway.PickedFile(
          name: 'till.jpg',
          bytes: Uint8List.fromList(List<int>.generate(64, (i) => i)),
        ),
      );
      await _open(tester, seed: _seedWorld, files: files);
      await _typeAmount(tester, '9');
      await _pick(tester, 'Category', 'Groceries');
      await _tapButton(tester, 'Attach a receipt');
      expect(find.text('till.jpg will be attached when you save.'),
          findsOneWidget);
      await _tapButton(tester, 'Save');
      final row = (await _all()).single;
      final receipts = await _h.write(() async {
        final repo = await _h.container.read(receiptRepositoryProvider.future);
        return repo.receiptsOf(row.id);
      });
      expect(receipts, hasLength(1));
      expect(receipts.single.file.mimeType, 'image/jpeg');
      await unmount(tester);
    });

    testWidgets('a text file is refused with a reason', (tester) async {
      final files = _FakeGateway(
        gateway.PickedFile(name: 'notes.txt', bytes: Uint8List(4)),
      );
      await _open(tester, seed: _seedWorld, files: files);
      await _tapButton(tester, 'Attach a receipt');
      expect(
        find.text('Attach a photo (JPG, PNG, WebP or HEIC) or a PDF.'),
        findsOneWidget,
      );
      await unmount(tester);
    });

    testWidgets('a file over 10 MB is refused with a reason', (tester) async {
      final files = _FakeGateway(null)
        ..failWith = const gateway.FileTooLargeException(20 * 1024 * 1024);
      await _open(tester, seed: _seedWorld, files: files);
      await _tapButton(tester, 'Attach a receipt');
      expect(find.text('That file is larger than 10 MB.'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('the keypad (Android)', () {
    Future<AppHarness> openPhone(
      WidgetTester tester, {
      Future<void> Function(FinanceSeed s)? seed,
      double textScale = 1,
    }) =>
        _open(
          tester,
          platform: TfPlatformKind.android,
          size: const Size(360, 740),
          textScale: textScale,
          seed: seed ?? _seedWorld,
        );

    Future<void> tapKey(WidgetTester tester, String label) async {
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pump();
    }

    testWidgets(
        'replaces the system keyboard: the field is read-only and '
        'the keys type the amount', (tester) async {
      final handle = tester.ensureSemantics();
      await openPhone(tester);
      expect(find.byType(AmountKeypad), findsOneWidget);
      final field = tester.widget<TfTextField>(_amountField());
      expect(field.readOnly, isTrue);
      expect(field.keyboardType, TextInputType.none);
      for (final k in ['1', '2', 'Decimal point', '5', '0']) {
        await tapKey(tester, k);
      }
      expect(_amountText(tester), '12.50');
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('backspace removes one; holding it clears', (tester) async {
      final handle = tester.ensureSemantics();
      await openPhone(tester);
      for (final k in ['7', '8', '9']) {
        await tapKey(tester, k);
      }
      await tapKey(tester, 'Backspace, hold to clear');
      expect(_amountText(tester), '78');
      await tester.longPress(find.bySemanticsLabel('Backspace, hold to clear'));
      await tester.pump();
      expect(_amountText(tester), '');
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('the point is disabled for a currency without decimals',
        (tester) async {
      final handle = tester.ensureSemantics();
      await openPhone(tester, seed: (s) async {
        await s.account('Yen', currency: Currency.jpy);
        await s.category('Groceries');
      });
      await tapKey(tester, '5');
      await tapKey(tester, 'Decimal point, not used by this currency');
      await tapKey(tester, '0');
      expect(_amountText(tester), '50');
      handle.dispose();
      await unmount(tester);
    });

    testWidgets('keys are at least 48 dp and labelled for a screen reader',
        (tester) async {
      final handle = tester.ensureSemantics();
      await openPhone(tester);
      for (final label in [
        for (var d = 0; d <= 9; d++) '$d',
        'Decimal point',
        'Backspace, hold to clear',
      ]) {
        final finder = find.bySemanticsLabel(label);
        expect(finder, findsOneWidget, reason: label);
        final size = tester.getSize(finder);
        expect(size.height, greaterThanOrEqualTo(48), reason: label);
        expect(size.width, greaterThanOrEqualTo(48), reason: label);
      }
      handle.dispose();
      await unmount(tester);
    });

    testWidgets(
        'a hardware keyboard types too (digits, numpad, period, '
        'backspace)', (tester) async {
      await openPhone(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad2);
      await tester.sendKeyEvent(LogicalKeyboardKey.period);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit7);
      await tester.pump();
      expect(_amountText(tester), '42.7');
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(_amountText(tester), '42.');
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();
      expect(_amountText(tester), '');
      await unmount(tester);
    });

    testWidgets('what the keys build is saved exactly', (tester) async {
      final handle = tester.ensureSemantics();
      await openPhone(tester);
      for (final k in ['1', '2', 'Decimal point', '5']) {
        await tapKey(tester, k);
      }
      await _pick(tester, 'Category', 'Groceries');
      await _tapButton(tester, 'Save');
      expect((await _all()).single.amountMinor, 1250);
      handle.dispose();
      await unmount(tester);
    });

    testWidgets(
        'the keypad gives way to the system keyboard on the '
        'description', (tester) async {
      await openPhone(tester);
      expect(find.byType(AmountKeypad), findsOneWidget);
      final description = find.descendant(
          of: _field('Description'), matching: find.byType(EditableText));
      await _reveal(tester, description);
      await tester.tap(description);
      await _pump(tester);
      expect(find.byType(AmountKeypad), findsNothing);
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
            final c = await s.category('Bills and utilities');
            await s.category('Salary', kind: 'income');
            await s.expense(cash, 12345, description: 'Power', category: c);
          },
        );
        expectNoFrameworkError(tester);
        await tester.drag(find.byType(ListView).last, const Offset(0, -400));
        await tester.pump();
        expectNoFrameworkError(tester);
        await unmount(tester);
      });
    }
  });

  testWidgets('Cancel closes the form when nothing was typed', (tester) async {
    await _open(tester, seed: _seedWorld);
    await tester.tap(find.text('Cancel'));
    await _pump(tester);
    expect(find.text('Save'), findsNothing);
    expect(_outcome, isNull);
    await unmount(tester);
  });
}
