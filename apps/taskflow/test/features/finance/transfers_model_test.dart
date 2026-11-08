/// What the transfer form decides before it writes: the path every field
/// takes, the fields that changed, the source balance preview, and the list
/// filter.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/transaction_form/transaction_draft.dart'
    show SavePath;
import 'package:taskflow/src/features/finance/transfers/transfers_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

final _original = TransferOriginal(
  id: 't1',
  amount: const Money(10000, Currency.pkr),
  fromId: 'cash',
  toId: 'bank',
  date: LocalDate(2026, 11, 1),
  fee: const Money(500, Currency.pkr),
  feeAccountId: 'cash',
  description: 'Rent share',
);

TransferDraft _draft({
  Money? amount = const Money(10000, Currency.pkr),
  String? from = 'cash',
  String? to = 'bank',
  LocalDate? date,
  Money? fee = const Money(500, Currency.pkr),
  String? feeAccount = 'cash',
  String description = 'Rent share',
}) =>
    TransferDraft(
      amount: amount,
      fromId: from,
      toId: to,
      date: date ?? LocalDate(2026, 11, 1),
      fee: fee,
      feeAccountId: feeAccount,
      description: description,
    );

TransferRow _row(
  String id, {
  String from = 'cash',
  String to = 'bank',
  int minor = 1000,
  int fee = 0,
  String? feeAccount,
  LocalDate? date,
  String? supersedes,
  String? reverses,
}) =>
    TransferRow(
      id: id,
      hlc: 'h$id',
      updatedAt: 0,
      lastDeviceId: 'd',
      fromAccountId: from,
      toAccountId: to,
      amountMinor: minor,
      currency: Currency.pkr,
      feeMinor: fee,
      feeAccountId: feeAccount,
      date: date ?? LocalDate(2026, 11, 1),
      supersedesId: supersedes,
      reversesId: reverses,
    );

void main() {
  group('every field and the path it takes', () {
    final cases = <TransferField, ({TransferDraft draft, SavePath path})>{
      TransferField.amount: (
        draft: _draft(amount: const Money(20000, Currency.pkr)),
        path: SavePath.correction,
      ),
      TransferField.from: (
        draft: _draft(from: 'wallet', feeAccount: 'cash'),
        path: SavePath.correction,
      ),
      TransferField.to: (
        draft: _draft(to: 'wallet'),
        path: SavePath.correction,
      ),
      TransferField.date: (
        draft: _draft(date: LocalDate(2026, 10, 31)),
        path: SavePath.correction,
      ),
      TransferField.fee: (
        draft: _draft(fee: const Money(900, Currency.pkr)),
        path: SavePath.correction,
      ),
      TransferField.feeAccount: (
        draft: _draft(feeAccount: 'bank'),
        path: SavePath.correction,
      ),
      TransferField.description: (
        draft: _draft(description: 'Rent, October'),
        path: SavePath.annotationsOnly,
      ),
    };

    test('the table covers every field', () {
      expect(cases.keys.toSet(), TransferField.values.toSet());
    });

    for (final entry in cases.entries) {
      test('${entry.key.name} -> ${entry.value.path.name}', () {
        final changed = changedTransferFields(_original, entry.value.draft);
        expect(changed.contains(entry.key), isTrue, reason: '$changed');
        expect(transferSavePath(true, changed), entry.value.path);
      });
    }

    test('only the description is an annotation', () {
      expect(transferMoneyFields.contains(TransferField.description), isFalse);
      expect(transferMoneyFields.length, TransferField.values.length - 1);
    });

    test('nothing changed writes nothing; new is a create', () {
      expect(changedTransferFields(_original, _draft()), isEmpty);
      expect(transferSavePath(true, const {}), SavePath.nothing);
      expect(transferSavePath(false, const {}), SavePath.create);
    });

    test(
        'a fee of zero is no fee, and without a fee the paying account does '
        'not matter', () {
      final none = TransferOriginal(
        id: 't2',
        amount: const Money(100, Currency.pkr),
        fromId: 'cash',
        toId: 'bank',
        date: LocalDate(2026, 11, 1),
        fee: null,
        feeAccountId: null,
        description: null,
      );
      final draft = _draft(
        amount: const Money(100, Currency.pkr),
        fee: const Money(0, Currency.pkr),
        feeAccount: 'bank',
        description: '',
      );
      expect(changedTransferFields(none, draft), isEmpty);
    });

    test('an unset fee account means the source pays', () {
      final draft = _draft(feeAccount: null);
      expect(changedTransferFields(_original, draft), isEmpty);
    });

    test('an amount that does not parse counts as changed', () {
      expect(
        changedTransferFields(_original, _draft(amount: null)),
        contains(TransferField.amount),
      );
    });
  });

  group('sourceBalanceAfter', () {
    const now = Money(100000, Currency.pkr);

    test('the amount leaves the source; the fee too when the source pays', () {
      expect(
        sourceBalanceAfter(
          current: now,
          amount: const Money(20000, Currency.pkr),
          fee: const Money(500, Currency.pkr),
          fromId: 'cash',
          feeAccountId: 'cash',
        ),
        const Money(79500, Currency.pkr),
      );
    });

    test('a fee borne by another account does not leave the source', () {
      expect(
        sourceBalanceAfter(
          current: now,
          amount: const Money(20000, Currency.pkr),
          fee: const Money(500, Currency.pkr),
          fromId: 'cash',
          feeAccountId: 'bank',
        ),
        const Money(80000, Currency.pkr),
      );
    });

    test('no fee account named means the source pays', () {
      expect(
        sourceBalanceAfter(
          current: now,
          amount: const Money(1000, Currency.pkr),
          fee: const Money(100, Currency.pkr),
          fromId: 'cash',
          feeAccountId: null,
        ),
        const Money(98900, Currency.pkr),
      );
    });

    test('editing takes the transfer being edited out first', () {
      // The stored 100.00 + 5.00 fee are already in the 1,000.00.
      expect(
        sourceBalanceAfter(
          current: now,
          amount: const Money(20000, Currency.pkr),
          fee: const Money(500, Currency.pkr),
          fromId: 'cash',
          feeAccountId: 'cash',
          original: _original,
        ),
        // 1000 + 100 + 5 - 200 - 5
        const Money(90000, Currency.pkr),
      );
    });

    test('no amount or no source means no preview; a currency mismatch too',
        () {
      expect(
        sourceBalanceAfter(
            current: now,
            amount: null,
            fee: null,
            fromId: 'cash',
            feeAccountId: null),
        isNull,
      );
      expect(
        sourceBalanceAfter(
            current: now,
            amount: const Money(1, Currency.pkr),
            fee: null,
            fromId: null,
            feeAccountId: null),
        isNull,
      );
      expect(
        sourceBalanceAfter(
            current: now,
            amount: const Money(1, Currency.usd),
            fee: null,
            fromId: 'cash',
            feeAccountId: null),
        isNull,
      );
    });

    test('can go below zero (a warning, not a refusal)', () {
      final after = sourceBalanceAfter(
        current: const Money(1000, Currency.pkr),
        amount: const Money(5000, Currency.pkr),
        fee: null,
        fromId: 'cash',
        feeAccountId: null,
      );
      expect(after!.isNegative, isTrue);
    });
  });

  group('the list', () {
    final rows = [
      _row('a', date: LocalDate(2026, 11, 1), fee: 100, feeAccount: 'wallet'),
      _row('b', from: 'bank', to: 'wallet', date: LocalDate(2026, 10, 20)),
      _row('c', date: LocalDate(2026, 10, 25), supersedes: 'x'),
      _row('r', from: 'bank', to: 'cash', reverses: 'a'),
    ];
    const names = {'cash': 'Cash', 'bank': 'Bank', 'wallet': 'Wallet'};

    List<String> ids(TransferFilter f) => [
          for (final i in buildTransferItems(
            rows: rows,
            filter: f,
            accountNames: names,
          ))
            i.id,
        ];

    test('newest first', () {
      // a and r are the same day: the larger id first.
      expect(ids(const TransferFilter()), ['r', 'a', 'c', 'b']);
    });

    test('by account: source, destination or fee account', () {
      expect(ids(const TransferFilter(accountId: 'wallet')), ['a', 'b']);
      expect(
        ids(const TransferFilter(accountId: 'bank')),
        ['r', 'a', 'c', 'b'],
      );
    });

    test('by date range', () {
      expect(
        ids(TransferFilter(from: LocalDate(2026, 10, 21))),
        ['r', 'a', 'c'],
      );
      expect(ids(TransferFilter(to: LocalDate(2026, 10, 25))), ['c', 'b']);
    });

    test('marks and the fee shown apart from the amount', () {
      final items = buildTransferItems(
        rows: rows,
        filter: const TransferFilter(),
        accountNames: names,
      );
      TransferItem item(String id) => items.firstWhere((i) => i.id == id);
      expect(item('a').isReversed, isTrue);
      expect(item('a').reversedBy, 'r');
      expect(item('r').isReversal, isTrue);
      expect(item('c').edited, isTrue);
      expect(item('a').fee, const Money(100, Currency.pkr));
      expect(item('a').feeAccountName, 'Wallet');
      expect(item('b').fee, isNull);
      expect(item('a').amount, const Money(1000, Currency.pkr));
    });
  });

  test('transferOriginalOf names the source as the fee account by default', () {
    final o = transferOriginalOf(_row('z', fee: 50));
    expect(o.fee, const Money(50, Currency.pkr));
    expect(o.feeAccountId, 'cash');
    expect(transferOriginalOf(_row('y')).feeAccountId, isNull);
  });
}
