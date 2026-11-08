/// What the transaction form decides before it writes: the path every field
/// takes, the fields that changed, and the balance preview.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/transaction_form/transaction_draft.dart';
import 'package:tf_domain/tf_domain.dart';

final _original = TransactionOriginal(
  id: 't1',
  type: EntryType.expense,
  accountId: 'cash',
  categoryId: 'food',
  date: LocalDate(2026, 11, 1),
  amount: const Money(5000, Currency.pkr),
  description: 'Lunch',
);

TransactionDraft _same() => TransactionDraft(
      type: EntryType.expense,
      accountId: 'cash',
      categoryId: 'food',
      date: LocalDate(2026, 11, 1),
      amount: const Money(5000, Currency.pkr),
      description: 'Lunch',
    );

TransactionDraft _with({
  EntryType? type,
  String? accountId,
  String? categoryId,
  LocalDate? date,
  Money? amount,
  String? description,
}) =>
    TransactionDraft(
      type: type ?? EntryType.expense,
      accountId: accountId ?? 'cash',
      categoryId: categoryId ?? 'food',
      date: date ?? LocalDate(2026, 11, 1),
      amount: amount ?? const Money(5000, Currency.pkr),
      description: description ?? 'Lunch',
    );

void main() {
  group('every field and the path it takes', () {
    // The table the SI S-60 rule is: amount, type, account and date are
    // money-bearing (a correction); category and description are annotations.
    final cases = <DraftField, ({TransactionDraft draft, SavePath path})>{
      DraftField.amount: (
        draft: _with(amount: const Money(6000, Currency.pkr)),
        path: SavePath.correction,
      ),
      DraftField.type: (
        draft: _with(type: EntryType.income),
        path: SavePath.correction,
      ),
      DraftField.account: (
        draft: _with(accountId: 'bank'),
        path: SavePath.correction,
      ),
      DraftField.date: (
        draft: _with(date: LocalDate(2026, 10, 31)),
        path: SavePath.correction,
      ),
      DraftField.category: (
        draft: _with(categoryId: 'fuel'),
        path: SavePath.annotationsOnly,
      ),
      DraftField.description: (
        draft: _with(description: 'Dinner'),
        path: SavePath.annotationsOnly,
      ),
    };

    test('the table covers every field', () {
      expect(cases.keys.toSet(), DraftField.values.toSet());
    });

    for (final entry in cases.entries) {
      test('${entry.key.name} -> ${entry.value.path.name}', () {
        final changed = changedFields(_original, entry.value.draft);
        expect(changed, {entry.key});
        expect(savePathFor(true, changed), entry.value.path);
      });
    }

    test('money-bearing fields are exactly amount, type, account, date', () {
      expect(moneyBearingFields, {
        DraftField.amount,
        DraftField.type,
        DraftField.account,
        DraftField.date,
      });
    });

    test('an annotation together with a money field is still a correction', () {
      final changed = changedFields(
        _original,
        _with(description: 'Dinner', amount: const Money(1, Currency.pkr)),
      );
      expect(changed, {DraftField.description, DraftField.amount});
      expect(savePathFor(true, changed), SavePath.correction);
    });

    test('nothing changed writes nothing; a new one is a create', () {
      expect(changedFields(_original, _same()), isEmpty);
      expect(savePathFor(true, const {}), SavePath.nothing);
      expect(savePathFor(false, const {}), SavePath.create);
      expect(savePathFor(false, {DraftField.amount}), SavePath.create);
    });

    test('a blank description equals no description', () {
      final none = TransactionOriginal(
        id: 't2',
        type: EntryType.income,
        accountId: 'cash',
        categoryId: null,
        date: LocalDate(2026, 11, 1),
        amount: const Money(100, Currency.pkr),
        description: null,
      );
      final draft = TransactionDraft(
        type: EntryType.income,
        accountId: 'cash',
        categoryId: null,
        date: LocalDate(2026, 11, 1),
        amount: const Money(100, Currency.pkr),
        description: '   ',
      );
      expect(changedFields(none, draft), isEmpty);
      expect(draft.storedDescription, isNull);
    });

    test('an amount that does not parse counts as changed', () {
      final draft = TransactionDraft(
        type: EntryType.expense,
        accountId: 'cash',
        categoryId: 'food',
        date: LocalDate(2026, 11, 1),
        amount: null,
        description: 'Lunch',
      );
      expect(changedFields(_original, draft), {DraftField.amount});
    });
  });

  group('previewBalance', () {
    const now = Money(100000, Currency.pkr);

    test('a new expense takes its amount off, an income adds it', () {
      expect(
        previewBalance(
          current: now,
          type: EntryType.expense,
          amount: const Money(2500, Currency.pkr),
          accountId: 'cash',
        ),
        const Money(97500, Currency.pkr),
      );
      expect(
        previewBalance(
          current: now,
          type: EntryType.income,
          amount: const Money(2500, Currency.pkr),
          accountId: 'cash',
        ),
        const Money(102500, Currency.pkr),
      );
    });

    test('editing on the same account takes the old effect out first', () {
      // The stored 50.00 expense is already in the 1,000.00.
      expect(
        previewBalance(
          current: now,
          type: EntryType.expense,
          amount: const Money(6000, Currency.pkr),
          original: _original,
          accountId: 'cash',
        ),
        const Money(99000, Currency.pkr),
      );
    });

    test('moving to another account does not take the old effect out there',
        () {
      expect(
        previewBalance(
          current: now,
          type: EntryType.expense,
          amount: const Money(6000, Currency.pkr),
          original: _original,
          accountId: 'bank',
        ),
        const Money(94000, Currency.pkr),
      );
    });

    test('no amount or no account means no preview', () {
      expect(
        previewBalance(
            current: now,
            type: EntryType.expense,
            amount: null,
            accountId: 'cash'),
        isNull,
      );
      expect(
        previewBalance(
            current: now,
            type: EntryType.expense,
            amount: const Money(1, Currency.pkr),
            accountId: null),
        isNull,
      );
    });

    test('an amount in another currency has no preview', () {
      expect(
        previewBalance(
          current: now,
          type: EntryType.expense,
          amount: const Money(1, Currency.usd),
          accountId: 'cash',
        ),
        isNull,
      );
    });

    test('can go below zero (a warning, not a refusal)', () {
      final after = previewBalance(
        current: const Money(1000, Currency.pkr),
        type: EntryType.expense,
        amount: const Money(5000, Currency.pkr),
        accountId: 'cash',
      );
      expect(after!.isNegative, isTrue);
    });
  });
}
