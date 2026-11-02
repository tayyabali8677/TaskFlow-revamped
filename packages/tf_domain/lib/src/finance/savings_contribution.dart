/// Savings goals and the contributions that fund them.
///
/// The old app's `contributeToGoal` wrote `savedAmount` on the goal and
/// `balance` on the account as two separate stored numbers, and the next
/// recompute erased the account side. Here a contribution is **one immutable
/// record** (`docs/specs/04-SYNC-READINESS.md` section 6.1). It carries both
/// effects, and nothing else is stored:
///
/// - the goal's saved amount is `sum(live contributions)`, derived;
/// - the account balance moves through the same record, via
///   [SavingsContribution.accountEffect], when the record names an account.
///
/// Because both numbers are folds over the same rows they cannot disagree.
library;

import '../value_objects/local_date.dart';
import '../value_objects/money.dart';
import 'ledger_record.dart';

enum ContributionKind {
  /// Money moves from the account into the goal.
  contribution('contribution'),

  /// Money moves from the goal back to the account.
  withdrawal('withdrawal');

  const ContributionKind(this.dbValue);

  final String dbValue;

  static ContributionKind fromDb(String value) => values.firstWhere(
        (k) => k.dbValue == value,
        orElse: () => throw ArgumentError.value(
            value, 'value', 'unknown contribution kind'),
      );

  ContributionKind get opposite => this == ContributionKind.contribution
      ? ContributionKind.withdrawal
      : ContributionKind.contribution;
}

/// One movement of money into or out of a savings goal.
final class SavingsContribution with LedgerLifecycle {
  SavingsContribution({
    required this.id,
    required this.goalId,
    required this.amount,
    required this.kind,
    required this.date,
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
  final String goalId;

  /// Always a non-negative magnitude. Direction lives in [kind].
  final Money amount;
  final ContributionKind kind;
  final LocalDate date;

  /// The account the money came from or returned to. Null means the goal was
  /// funded without touching a tracked account; the record then moves no
  /// account balance.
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

  /// The change to the goal's saved amount: positive for a contribution.
  Money get goalEffect =>
      kind == ContributionKind.contribution ? amount : -amount;

  /// The change to the account's balance, the opposite of [goalEffect]:
  /// contributing lowers the account, withdrawing raises it. Only applies
  /// when [accountId] is not null.
  Money get accountEffect => -goalEffect;

  /// Corrects this record: it was wrong when entered. Returns the original
  /// marked superseded and the replacement. Set [clearAccount] to detach the
  /// replacement from an account.
  (SavingsContribution original, SavingsContribution replacement) correct({
    required String newId,
    Money? amount,
    ContributionKind? kind,
    String? accountId,
    bool clearAccount = false,
    LocalDate? date,
    String? note,
  }) {
    if (isVoided) {
      throw StateError('Cannot correct a voided contribution ($id).');
    }
    if (isSuperseded) {
      throw StateError('Contribution $id was already corrected by '
          '$supersededById. Correct that one instead.');
    }
    final replacement = SavingsContribution(
      id: newId,
      goalId: goalId,
      amount: amount ?? this.amount,
      kind: kind ?? this.kind,
      date: date ?? this.date,
      accountId: clearAccount ? null : accountId ?? this.accountId,
      note: note ?? this.note,
      supersedesId: id,
      reversesId: reversesId,
    );
    return (_copyWith(supersededById: newId), replacement);
  }

  /// Reverses this record: the event happened and was then undone. Both
  /// records count and net to zero; the reversal has the opposite kind.
  SavingsContribution reverse({required String newId, required LocalDate on}) {
    if (isVoided) {
      throw StateError('Cannot reverse a voided contribution ($id).');
    }
    if (isSuperseded) {
      throw StateError('Contribution $id was corrected by $supersededById, '
          'so it no longer counts. Reverse that one instead.');
    }
    return SavingsContribution(
      id: newId,
      goalId: goalId,
      amount: amount,
      kind: kind.opposite,
      date: on,
      accountId: accountId,
      note: 'Reversal of ${note ?? id}',
      reversesId: id,
    );
  }

  /// Marks this record void: it should never have existed.
  SavingsContribution voidRecord({required int at, String? reason}) {
    if (isVoided) return this;
    return _copyWith(voidedAt: at, voidReason: reason);
  }

  /// Un-voids a record voided by mistake.
  SavingsContribution unvoid() => SavingsContribution(
        id: id,
        goalId: goalId,
        amount: amount,
        kind: kind,
        date: date,
        accountId: accountId,
        note: note,
        supersedesId: supersedesId,
        supersededById: supersededById,
        reversesId: reversesId,
      );

  /// Changes the note in place. Annotation, not a money fact.
  SavingsContribution annotate(String? note) => SavingsContribution(
        id: id,
        goalId: goalId,
        amount: amount,
        kind: kind,
        date: date,
        accountId: accountId,
        note: note,
        supersedesId: supersedesId,
        supersededById: supersededById,
        reversesId: reversesId,
        voidedAt: voidedAt,
        voidReason: voidReason,
      );

  SavingsContribution _copyWith({
    String? supersededById,
    int? voidedAt,
    String? voidReason,
  }) =>
      SavingsContribution(
        id: id,
        goalId: goalId,
        amount: amount,
        kind: kind,
        date: date,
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
      other is SavingsContribution &&
      other.id == id &&
      other.goalId == goalId &&
      other.amount == amount &&
      other.kind == kind &&
      other.date == date &&
      other.accountId == accountId &&
      other.note == note &&
      other.supersedesId == supersedesId &&
      other.supersededById == supersededById &&
      other.reversesId == reversesId &&
      other.voidedAt == voidedAt;

  @override
  int get hashCode => Object.hash(id, goalId, amount, kind, date, accountId,
      note, supersedesId, supersededById, reversesId, voidedAt);

  @override
  String toString() => 'SavingsContribution($id ${kind.dbValue} '
      '${amount.format()} goal $goalId on $date'
      '${isVoided ? ' [voided]' : ''}${isSuperseded ? ' [superseded]' : ''})';
}
