/// Loan and debt amortisation, in exact integer arithmetic.
///
/// ### Rounding, stated once
///
/// - **Interest** for a period is `balance * annualRate / 12`, with the rate
///   given in basis points (1200 = 12.00 percent a year), rounded **half away
///   from zero** to a whole minor unit. Interest is rounded every period, as
///   a lender's statement does, so the schedule matches printed figures.
/// - The **level payment** is the exact annuity payment
///   `P r (1+r)^n / ((1+r)^n - 1)` with `r = annualRate / 12`, computed in
///   exact rationals (BigInt) and rounded **once**, half away from zero.
/// - The **final payment** is whatever clears the balance (balance plus that
///   period's interest), so the schedule ends at exactly zero. It differs from
///   the level payment by the accumulated rounding, a few minor units.
/// - At a **zero rate** there is no interest and the payments are the
///   principal split as evenly as possible (`Money.split`).
///
/// Dates step monthly from the first payment date, each computed from that
/// first date (not from the previous one), so a payment on the 31st clamps to
/// the month end without drifting the following dates earlier.
library;

import '../value_objects/local_date.dart';
import '../value_objects/money.dart';

/// One payment in a schedule.
final class LoanInstalment {
  const LoanInstalment({
    required this.number,
    required this.date,
    required this.payment,
    required this.interest,
    required this.principal,
    required this.balanceAfter,
  });

  /// 1-based.
  final int number;
  final LocalDate date;
  final Money payment;
  final Money interest;

  /// The part of the payment that reduces the balance.
  final Money principal;
  final Money balanceAfter;
}

final class LoanSchedule {
  const LoanSchedule._({
    required this.principal,
    required this.annualRateBasisPoints,
    required this.instalments,
  });

  /// Level monthly payments over [months] months.
  factory LoanSchedule.level({
    required Money principal,
    required int annualRateBasisPoints,
    required int months,
    required LocalDate firstPaymentDate,
  }) {
    _validate(principal, annualRateBasisPoints);
    if (months < 1 || months > maxMonths) {
      throw ArgumentError.value(months, 'months', 'must be 1..$maxMonths');
    }
    final currency = principal.currency;

    Money level;
    List<Money>? even;
    if (annualRateBasisPoints == 0) {
      even = principal.split(months);
      level = even.first;
    } else {
      final b = BigInt.from(_twelveTenThousand);
      final a = BigInt.from(annualRateBasisPoints);
      final growth = (b + a).pow(months);
      final base = b.pow(months);
      level = Money.roundedRatio(
        BigInt.from(principal.minorUnits) * a * growth,
        b * (growth - base),
        currency,
      );
    }

    var balance = principal;
    final list = <LoanInstalment>[];
    for (var i = 1; i <= months; i++) {
      final interest = _interest(balance, annualRateBasisPoints);
      Money payment;
      Money part;
      if (i == months) {
        part = balance;
        payment = balance + interest;
      } else if (even != null) {
        payment = even[i - 1];
        part = payment;
      } else {
        payment = level;
        part = payment - interest;
        if (part > balance) {
          // Only possible with a principal of a few minor units.
          part = balance;
          payment = balance + interest;
        }
      }
      balance -= part;
      list.add(
        LoanInstalment(
          number: i,
          date: firstPaymentDate.addMonths(i - 1),
          payment: payment,
          interest: interest,
          principal: part,
          balanceAfter: balance,
        ),
      );
    }
    return LoanSchedule._(
      principal: principal,
      annualRateBasisPoints: annualRateBasisPoints,
      instalments: List.unmodifiable(list),
    );
  }

  /// A fixed [payment] every month until the loan is cleared, the last one
  /// being smaller. Throws [StateError] if the payment does not even cover the
  /// interest (the balance would never fall), and [StateError] if it would
  /// take more than [maxMonths] months.
  factory LoanSchedule.fixedPayment({
    required Money principal,
    required int annualRateBasisPoints,
    required Money payment,
    required LocalDate firstPaymentDate,
  }) {
    _validate(principal, annualRateBasisPoints);
    if (!payment.isPositive) {
      throw ArgumentError.value(payment, 'payment', 'must be positive');
    }
    var balance = principal;
    final list = <LoanInstalment>[];
    var i = 0;
    while (balance.isPositive) {
      i++;
      if (i > maxMonths) {
        throw StateError('not paid off within $maxMonths months');
      }
      final interest = _interest(balance, annualRateBasisPoints);
      final Money paid;
      final Money part;
      if (balance + interest <= payment) {
        paid = balance + interest;
        part = balance;
      } else {
        if (payment <= interest) {
          throw StateError(
            'a payment of ${payment.format()} does not cover the '
            '${interest.format()} of interest, so the balance never falls',
          );
        }
        paid = payment;
        part = payment - interest;
      }
      balance -= part;
      list.add(
        LoanInstalment(
          number: i,
          date: firstPaymentDate.addMonths(i - 1),
          payment: paid,
          interest: interest,
          principal: part,
          balanceAfter: balance,
        ),
      );
    }
    return LoanSchedule._(
      principal: principal,
      annualRateBasisPoints: annualRateBasisPoints,
      instalments: List.unmodifiable(list),
    );
  }

  /// The longest schedule built: 100 years.
  static const int maxMonths = 1200;

  /// Highest accepted rate: 1000 percent a year.
  static const int maxRateBasisPoints = 100000;

  static const int _twelveTenThousand = 120000;

  final Money principal;
  final int annualRateBasisPoints;
  final List<LoanInstalment> instalments;

  int get months => instalments.length;

  Money get totalInterest => instalments.fold(
    Money.zero(principal.currency),
    (t, i) => t + i.interest,
  );

  Money get totalPaid =>
      instalments.fold(Money.zero(principal.currency), (t, i) => t + i.payment);

  /// The payment of the first instalment, the "level" payment.
  Money get firstPayment => instalments.first.payment;

  LocalDate get payoffDate => instalments.last.date;

  /// The balance still owed after the instalment on or before [date] (the
  /// whole principal before the first).
  Money balanceOn(LocalDate date) {
    var balance = principal;
    for (final i in instalments) {
      if (i.date > date) break;
      balance = i.balanceAfter;
    }
    return balance;
  }

  static Money _interest(Money balance, int annualRateBasisPoints) =>
      balance.multiplyRatio(annualRateBasisPoints, _twelveTenThousand);

  static void _validate(Money principal, int rate) {
    if (!principal.isPositive) {
      throw ArgumentError.value(principal, 'principal', 'must be positive');
    }
    if (rate < 0 || rate > maxRateBasisPoints) {
      throw ArgumentError.value(
        rate,
        'annualRateBasisPoints',
        'must be 0..$maxRateBasisPoints',
      );
    }
  }
}
