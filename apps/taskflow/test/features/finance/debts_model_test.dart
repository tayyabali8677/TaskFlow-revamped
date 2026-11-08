/// What a repayment does to a debt and to an account, before it is saved:
/// remaining never goes negative, an overpayment is flagged, the account moves
/// the right way for lent and borrowed.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/debts/debts_model.dart';
import 'package:tf_domain/tf_domain.dart';

Money _m(int minor) => Money(minor, Currency.pkr);

Debt _debt(DebtDirection direction, int original) => Debt(
      id: 'd',
      direction: direction,
      originalAmount: _m(original),
      date: LocalDate(2026, 10, 1),
    );

DebtRepayment _paid(String id, int minor, LocalDate date,
        {String? reverses, RepaymentKind kind = RepaymentKind.payment}) =>
    DebtRepayment(
      id: id,
      debtId: 'd',
      amount: _m(minor),
      date: date,
      kind: kind,
      reversesId: reverses,
    );

void main() {
  final oct = LocalDate(2026, 10, 10);

  group('previewRepayment', () {
    test('a payment lowers what is left and never below zero', () {
      final pos = DebtPosition.of(_debt(DebtDirection.lent, 100000), [
        _paid('a', 30000, oct),
      ]);
      final p = previewRepayment(position: pos, amount: _m(20000));
      expect(p.remainingBefore, _m(70000));
      expect(p.remainingAfter, _m(50000));
      expect(p.isOverpayment, isFalse);
    });

    test('paying exactly what is left leaves zero, not an overpayment', () {
      final pos = DebtPosition.of(_debt(DebtDirection.lent, 100000), const []);
      final p = previewRepayment(position: pos, amount: _m(100000));
      expect(p.remainingAfter, _m(0));
      expect(p.isOverpayment, isFalse);
    });

    test('more than is left is flagged with the excess, remaining stays zero',
        () {
      final pos = DebtPosition.of(_debt(DebtDirection.lent, 100000), [
        _paid('a', 90000, oct),
      ]);
      final p = previewRepayment(position: pos, amount: _m(25000));
      expect(p.isOverpayment, isTrue);
      expect(p.overpaidBy, _m(15000));
      expect(p.remainingAfter, _m(0));
    });

    test('a lent debt brings money in, a borrowed one sends it out', () {
      final lent = DebtPosition.of(_debt(DebtDirection.lent, 100000), const []);
      final borrowed =
          DebtPosition.of(_debt(DebtDirection.borrowed, 100000), const []);
      final a = previewRepayment(
        position: lent,
        amount: _m(1000),
        accountBalanceBefore: _m(500),
      );
      expect(a.accountChange, _m(1000));
      expect(a.accountAfter, _m(1500));
      final b = previewRepayment(
        position: borrowed,
        amount: _m(1000),
        accountBalanceBefore: _m(500),
      );
      expect(b.accountChange, _m(-1000));
      expect(b.accountAfter, _m(-500));
      expect(b.belowZero, isTrue);
    });

    test('no account named: the account is untouched', () {
      final pos = DebtPosition.of(_debt(DebtDirection.lent, 100000), const []);
      final p = previewRepayment(position: pos, amount: _m(10));
      expect(p.accountChange, isNull);
      expect(p.belowZero, isFalse);
    });

    test('a bounced payment gives the amount back to what is owed', () {
      final paid = _paid('a', 40000, oct);
      final bounce = _paid('b', 40000, LocalDate(2026, 10, 12),
          reverses: 'a', kind: RepaymentKind.reversal);
      final pos =
          DebtPosition.of(_debt(DebtDirection.lent, 100000), [paid, bounce]);
      expect(pos.remaining, _m(100000));
    });
  });

  test('the account effect follows the direction of the debt', () {
    expect(repaymentAccountChange(DebtDirection.lent, _m(5)), _m(5));
    expect(repaymentAccountChange(DebtDirection.borrowed, _m(5)), _m(-5));
  });
}
