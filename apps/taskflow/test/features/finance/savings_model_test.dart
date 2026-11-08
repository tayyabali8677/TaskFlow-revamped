/// What a contribution, a withdrawal and a correction do to both sides, before
/// they are saved: the account and the goal, from one signed amount.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/savings/savings_model.dart';
import 'package:tf_domain/tf_domain.dart';

Money _m(int minor) => Money(minor, Currency.pkr);

void main() {
  group('previewContribution', () {
    test('a contribution lowers the account and raises the goal', () {
      final p = previewContribution(
        kind: ContributionKind.contribution,
        amount: _m(500000),
        savedBefore: _m(1000000),
        accountBalanceBefore: _m(2000000),
      );
      expect(p.accountChange, _m(-500000));
      expect(p.accountAfter, _m(1500000));
      expect(p.goalChange, _m(500000));
      expect(p.goalAfter, _m(1500000));
      expect(p.belowZero, isFalse);
      expect(p.overWithdraws, isFalse);
    });

    test('a withdrawal raises the account and lowers the goal', () {
      final p = previewContribution(
        kind: ContributionKind.withdrawal,
        amount: _m(300),
        savedBefore: _m(1000),
        accountBalanceBefore: _m(50),
      );
      expect(p.accountAfter, _m(350));
      expect(p.goalAfter, _m(700));
    });

    test('more than the account holds warns, it does not block', () {
      final p = previewContribution(
        kind: ContributionKind.contribution,
        amount: _m(5000),
        savedBefore: _m(0),
        accountBalanceBefore: _m(3000),
      );
      expect(p.accountAfter, _m(-2000));
      expect(p.belowZero, isTrue);
    });

    test('a withdrawal beyond what the goal holds is flagged', () {
      final p = previewContribution(
        kind: ContributionKind.withdrawal,
        amount: _m(900),
        savedBefore: _m(400),
        accountBalanceBefore: _m(0),
      );
      expect(p.goalAfter, _m(-500));
      expect(p.overWithdraws, isTrue);
      // The account is still credited in full.
      expect(p.accountAfter, _m(900));
    });

    test('no account named: only the goal changes', () {
      final p = previewContribution(
        kind: ContributionKind.contribution,
        amount: _m(100),
        savedBefore: _m(0),
      );
      expect(p.accountChange, isNull);
      expect(p.accountAfter, isNull);
      expect(p.belowZero, isFalse);
      expect(p.goalAfter, _m(100));
    });
  });

  test('the account side is always the opposite of the goal side', () {
    for (final kind in ContributionKind.values) {
      expect(
        accountChangeOf(kind, _m(77)) + goalChangeOf(kind, _m(77)),
        _m(0),
      );
    }
  });
}
