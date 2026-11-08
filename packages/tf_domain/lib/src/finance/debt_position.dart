/// Derived position of a debt. Nothing here is stored.
///
/// S-66: "Voiding a repayment recomputes remaining from the surviving
/// repayments. It never mutates a stored remaining, because remaining is a
/// derived value."
library;

import '../value_objects/local_date.dart';
import '../value_objects/money.dart';
import 'debt_repayment.dart';

/// Whether a proposed repayment fits inside what is still owed.
final class RepaymentCheck {
  const RepaymentCheck({required this.fits, required this.overpaidBy});

  final bool fits;

  /// How far past the remaining amount the repayment goes; zero when [fits].
  final Money overpaidBy;
}

/// One repayment with the amount still owing after it.
final class RepaymentStep {
  const RepaymentStep({required this.repayment, required this.remainingAfter});

  final DebtRepayment repayment;
  final Money remainingAfter;
}

final class DebtPosition {
  const DebtPosition._({
    required this.debt,
    required this.paid,
    required this.remaining,
    required this.overpayment,
    required this.percentPaid,
    required this.isSettled,
    required this.repaymentCount,
    required this.timeline,
  });

  /// Computes the position from [repayments] (other debts' and voided or
  /// superseded ones are ignored).
  ///
  /// - `paid` = payments minus reversals among live repayments.
  /// - `remaining` = original - paid, **never below zero**. Paying more than
  ///   is owed does not go negative; the excess is reported as `overpayment`.
  /// - `percentPaid` rounds down and is limited to 0..100, so a debt never
  ///   reads 100% before it is cleared.
  /// - `isSettled` = nothing remaining, or the user marked it settled.
  /// - `timeline` lists live repayments by date (ties by id) with the
  ///   remaining amount after each, clamped at zero the same way.
  factory DebtPosition.of(Debt debt, Iterable<DebtRepayment> repayments) {
    final currency = debt.currency;
    final live =
        [
          for (final r in repayments)
            if (r.debtId == debt.id && r.countsTowardBalance) r,
        ]..sort((a, b) {
          final byDate = a.date.compareTo(b.date);
          return byDate != 0 ? byDate : a.id.compareTo(b.id);
        });

    var paid = Money.zero(currency);
    final steps = <RepaymentStep>[];
    for (final r in live) {
      paid += r.paidEffect;
      steps.add(
        RepaymentStep(
          repayment: r,
          remainingAfter: _remaining(debt.originalAmount, paid),
        ),
      );
    }

    final original = debt.originalAmount;
    final remaining = _remaining(original, paid);
    final overpayment = paid > original
        ? paid - original
        : Money.zero(currency);
    var percent = 0;
    if (original.isPositive && paid.isPositive) {
      percent = paid.percentOf(original, mode: RoundingMode.towardZero);
      if (percent > 100) percent = 100;
    }

    return DebtPosition._(
      debt: debt,
      paid: paid,
      remaining: remaining,
      overpayment: overpayment,
      percentPaid: percent,
      isSettled: remaining.isZero || debt.markedSettled,
      repaymentCount: live.length,
      timeline: List.unmodifiable(steps),
    );
  }

  final Debt debt;
  final Money paid;
  final Money remaining;
  final Money overpayment;
  final int percentPaid;
  final bool isSettled;

  /// Live repayments, reversals included.
  final int repaymentCount;
  final List<RepaymentStep> timeline;

  bool get hasOverpayment => overpayment.isPositive;

  /// Whether paying [amount] now would stay within what is owed. S-65: an
  /// overpayment must be blocked or explicitly handled; this says which.
  RepaymentCheck check(Money amount) {
    final over = amount > remaining ? amount - remaining : amount - amount;
    return RepaymentCheck(fits: over.isZero, overpaidBy: over);
  }

  /// The date of the most recent live repayment, if any.
  LocalDate? get lastRepaymentDate =>
      timeline.isEmpty ? null : timeline.last.repayment.date;

  static Money _remaining(Money original, Money paid) =>
      paid >= original ? Money.zero(original.currency) : original - paid;
}

/// What is owed to me, what I owe, and the difference, in one currency.
final class DebtTotals {
  const DebtTotals({required this.owedToMe, required this.iOwe});

  final Money owedToMe;
  final Money iOwe;

  /// Positive: others owe me more than I owe.
  Money get net => owedToMe - iOwe;

  /// Totals the unsettled remaining amounts, one entry per currency (there is
  /// no conversion between currencies). A debt marked settled counts as
  /// nothing owed even if figures remain.
  static Map<Currency, DebtTotals> byCurrency(
    Iterable<DebtPosition> positions,
  ) {
    final owedToMe = <Currency, Money>{};
    final iOwe = <Currency, Money>{};
    for (final p in positions) {
      final currency = p.debt.currency;
      owedToMe.putIfAbsent(currency, () => Money.zero(currency));
      iOwe.putIfAbsent(currency, () => Money.zero(currency));
      if (p.isSettled) continue;
      if (p.debt.direction == DebtDirection.lent) {
        owedToMe[currency] = owedToMe[currency]! + p.remaining;
      } else {
        iOwe[currency] = iOwe[currency]! + p.remaining;
      }
    }
    return {
      for (final c in owedToMe.keys)
        c: DebtTotals(owedToMe: owedToMe[c]!, iOwe: iOwe[c]!),
    };
  }
}
