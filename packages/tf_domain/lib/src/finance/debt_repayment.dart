/// Debts and the repayments against them.
///
/// The old app stored `remaining` on the debt and decremented it, so voiding
/// or correcting a repayment could never restore it. Here `remaining` is
/// **derived** (`DebtPosition`): original amount minus the live repayments.
/// A repayment is one immutable record (`docs/specs/04-SYNC-READINESS.md`
/// section 6.1), and an optional account moves with it through the same
/// record.
library;

import '../value_objects/local_date.dart';
import '../value_objects/money.dart';
import 'ledger_record.dart';

/// Which way the money originally went.
enum DebtDirection {
  /// I lent money. Repayments come back to me: an account goes up.
  lent('lent'),

  /// I borrowed money. Repayments go out from me: an account goes down.
  borrowed('borrowed');

  const DebtDirection(this.dbValue);

  final String dbValue;

  static DebtDirection fromDb(String value) => values.firstWhere(
        (d) => d.dbValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'unknown debt direction'),
      );
}

/// A debt or loan. Only the facts: `remaining`, `paid` and `settled` are
/// derived from the repayments (see `DebtPosition`).
final class Debt {
  const Debt({
    required this.id,
    required this.direction,
    required this.originalAmount,
    required this.date,
    this.person,
    this.description,
    this.markedSettled = false,
  });

  final String id;
  final DebtDirection direction;

  /// What was lent or borrowed. A positive magnitude.
  final Money originalAmount;
  final LocalDate date;

  /// The counterparty.
  final String? person;
  final String? description;

  /// The user chose "mark settled" regardless of the figures, for example
  /// forgiving the rest. A user decision, so it is a stored flag; whether the
  /// debt is settled by the numbers is derived.
  final bool markedSettled;

  Currency get currency => originalAmount.currency;
}

enum RepaymentKind {
  /// A payment against the debt.
  payment('payment'),

  /// Undoes a payment that bounced or was refunded; the debt grows back.
  reversal('reversal');

  const RepaymentKind(this.dbValue);

  final String dbValue;

  static RepaymentKind fromDb(String value) => values.firstWhere(
        (k) => k.dbValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'unknown repayment kind'),
      );

  RepaymentKind get opposite => this == RepaymentKind.payment
      ? RepaymentKind.reversal
      : RepaymentKind.payment;
}

/// One repayment against a [Debt].
final class DebtRepayment with LedgerLifecycle {
  DebtRepayment({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.date,
    this.kind = RepaymentKind.payment,
    this.accountId,
    this.note,
    this.supersedesId,
    this.supersededById,
    this.reversesId,
    this.voidedAt,
    this.voidReason,
  }) {
    if (amount.isNegative) {
      throw ArgumentError.value(
        amount,
        'amount',
        'a positive magnitude; direction lives in kind',
      );
    }
  }

  @override
  final String id;
  final String debtId;

  /// Always a non-negative magnitude. Direction lives in [kind].
  final Money amount;
  final LocalDate date;
  final RepaymentKind kind;

  /// The account the money moved through, if tracked. Null moves no account.
  final String? accountId;
  final String? note;

  @override
  final String? supersedesId;
  @override
  final String? supersededById;
  @override
  final String? reversesId;
  @override
  final int? voidedAt;
  @override
  final String? voidReason;

  /// The change to the amount paid so far: positive for a payment, negative
  /// for a reversal.
  Money get paidEffect => kind == RepaymentKind.payment ? amount : -amount;

  /// The change to the named account for a debt going [direction]. Lent: a
  /// payment brings money in. Borrowed: a payment sends money out. A reversal
  /// is the opposite.
  Money accountEffect(DebtDirection direction) =>
      direction == DebtDirection.lent ? paidEffect : -paidEffect;

  (DebtRepayment original, DebtRepayment replacement) correct({
    required String newId,
    Money? amount,
    RepaymentKind? kind,
    String? accountId,
    bool clearAccount = false,
    LocalDate? date,
    String? note,
  }) {
    if (isVoided) {
      throw StateError('Cannot correct a voided repayment ($id).');
    }
    if (isSuperseded) {
      throw StateError('Repayment $id was already corrected by '
          '$supersededById. Correct that one instead.');
    }
    final replacement = DebtRepayment(
      id: newId,
      debtId: debtId,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      kind: kind ?? this.kind,
      accountId: clearAccount ? null : accountId ?? this.accountId,
      note: note ?? this.note,
      supersedesId: id,
      reversesId: reversesId,
    );
    return (_copyWith(supersededById: newId), replacement);
  }

  /// Reverses this repayment, for example one that bounced. Both records
  /// count and net to zero.
  DebtRepayment reverse({required String newId, required LocalDate on}) {
    if (isVoided) {
      throw StateError('Cannot reverse a voided repayment ($id).');
    }
    if (isSuperseded) {
      throw StateError('Repayment $id was corrected by $supersededById, so '
          'it no longer counts. Reverse that one instead.');
    }
    return DebtRepayment(
      id: newId,
      debtId: debtId,
      amount: amount,
      date: on,
      kind: kind.opposite,
      accountId: accountId,
      note: 'Reversal of ${note ?? id}',
      reversesId: id,
    );
  }

  DebtRepayment voidRecord({required int at, String? reason}) {
    if (isVoided) return this;
    return _copyWith(voidedAt: at, voidReason: reason);
  }

  DebtRepayment unvoid() => DebtRepayment(
        id: id,
        debtId: debtId,
        amount: amount,
        date: date,
        kind: kind,
        accountId: accountId,
        note: note,
        supersedesId: supersedesId,
        supersededById: supersededById,
        reversesId: reversesId,
      );

  /// Changes the note in place. Annotation, not a money fact.
  DebtRepayment annotate(String? note) => DebtRepayment(
        id: id,
        debtId: debtId,
        amount: amount,
        date: date,
        kind: kind,
        accountId: accountId,
        note: note,
        supersedesId: supersedesId,
        supersededById: supersededById,
        reversesId: reversesId,
        voidedAt: voidedAt,
        voidReason: voidReason,
      );

  DebtRepayment _copyWith({
    String? supersededById,
    int? voidedAt,
    String? voidReason,
  }) =>
      DebtRepayment(
        id: id,
        debtId: debtId,
        amount: amount,
        date: date,
        kind: kind,
        accountId: accountId,
        note: note,
        supersedesId: supersedesId,
        supersededById: supersededById ?? this.supersededById,
        reversesId: reversesId,
        voidedAt: voidedAt ?? this.voidedAt,
        voidReason: voidReason ?? this.voidReason,
      );

  @override
  bool operator ==(Object other) =>
      other is DebtRepayment &&
      other.id == id &&
      other.debtId == debtId &&
      other.amount == amount &&
      other.date == date &&
      other.kind == kind &&
      other.accountId == accountId &&
      other.note == note &&
      other.supersedesId == supersedesId &&
      other.supersededById == supersededById &&
      other.reversesId == reversesId &&
      other.voidedAt == voidedAt;

  @override
  int get hashCode => Object.hash(id, debtId, amount, date, kind, accountId,
      note, supersedesId, supersededById, reversesId, voidedAt);

  @override
  String toString() => 'DebtRepayment($id ${kind.dbValue} ${amount.format()} '
      'debt $debtId on $date'
      '${isVoided ? ' [voided]' : ''}${isSuperseded ? ' [superseded]' : ''})';
}
