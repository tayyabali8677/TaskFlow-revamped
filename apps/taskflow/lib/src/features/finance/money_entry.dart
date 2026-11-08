/// Reading a typed amount, with no floating point anywhere.
///
/// A person types an amount into a field (or taps it out on the keypad). This
/// turns the text into `Money` through `Money.parse`, which reads Latin,
/// Arabic-Indic, Urdu and Devanagari digits, refuses more decimals than the
/// currency has, and never goes through a `double`. The result says exactly
/// what is wrong so the field can show a specific message.
library;

import 'package:tf_domain/tf_domain.dart';

/// What is wrong with a typed amount.
enum AmountProblem {
  /// Nothing typed.
  empty,

  /// Not a number (letters, two decimal points).
  notANumber,

  /// More decimal places than the currency has.
  tooManyDecimals,

  /// Thousands separators in the wrong places.
  badGrouping,

  /// Bigger than the largest amount the ledger can hold.
  tooLarge,

  /// The symbol or code of another currency.
  wrongCurrency,

  /// Zero where a transaction needs an amount.
  zero,

  /// Below zero where only a magnitude is allowed (direction is the type).
  negative,
}

/// Which amounts are acceptable.
enum AmountRule {
  /// Any amount, zero and negative included (an opening balance).
  any,

  /// Zero or more (a fee).
  nonNegative,

  /// Above zero (a transaction or a transfer).
  positive,
}

sealed class AmountEntry {
  const AmountEntry();
}

final class AmountOk extends AmountEntry {
  const AmountOk(this.money);
  final Money money;
}

final class AmountBad extends AmountEntry {
  const AmountBad(this.problem);
  final AmountProblem problem;
}

/// Reads [text] as an amount of [currency] under [rule].
AmountEntry parseAmountEntry(
  String text,
  Currency currency, {
  AmountRule rule = AmountRule.positive,
}) {
  final Money money;
  try {
    money = Money.parse(text, currency);
  } on MoneyParseException catch (e) {
    return AmountBad(switch (e.error) {
      MoneyParseError.empty => AmountProblem.empty,
      MoneyParseError.invalidCharacter ||
      MoneyParseError.multipleDecimalPoints =>
        AmountProblem.notANumber,
      MoneyParseError.tooManyDecimals => AmountProblem.tooManyDecimals,
      MoneyParseError.invalidGrouping => AmountProblem.badGrouping,
      MoneyParseError.tooLarge => AmountProblem.tooLarge,
      MoneyParseError.wrongCurrency => AmountProblem.wrongCurrency,
    });
  }
  switch (rule) {
    case AmountRule.any:
      break;
    case AmountRule.nonNegative:
      if (money.isNegative) return const AmountBad(AmountProblem.negative);
    case AmountRule.positive:
      if (money.isNegative) return const AmountBad(AmountProblem.negative);
      if (money.isZero) return const AmountBad(AmountProblem.zero);
  }
  return AmountOk(money);
}

/// [money] as the digits a person would type back into a field: no symbol, no
/// grouping (`1250.50`). Used to fill a form that edits an existing amount.
String amountFieldText(Money money) =>
    money.format(withSymbol: false, withGrouping: false);
