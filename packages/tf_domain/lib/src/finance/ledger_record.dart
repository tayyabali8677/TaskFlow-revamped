/// Money records and their lifecycle.
///
/// Implements `docs/specs/04-SYNC-READINESS.md` section 6.1. Money records are
/// **append-only facts**. Nothing that moves money is ever edited in place.
///
/// ### Why, concretely
///
/// The old app's worst bug was not arithmetic. `contributeToGoal` wrote
/// `account.balance` directly while `recalcBalance` recomputed it from the
/// transactions, so the next recompute silently erased the contribution. The
/// balance and the ledger behind it were two sources of truth that drifted
/// apart, and the user's money quietly changed.
///
/// A balance is therefore **never stored**. It is `base + sum(live records)`,
/// computed on demand. An append-only ledger also merges trivially under sync:
/// two devices that each add an entry converge by union, whereas two devices
/// that each adjust a stored total lose one of the adjustments.
///
/// ### The three operations
///
/// Every finance screen offers Edit and Delete. Neither mutates anything.
///
/// - **Correct** (shown as Edit): the record was wrong when entered. Writes a
///   new record that supersedes the original. The original is retained.
/// - **Reverse**: the event really happened and was then undone, such as a
///   refund or a bounced transfer. Writes a linked opposite entry. Both stay
///   visible and both count; they net to zero.
/// - **Void** (shown as Delete): the record should never have existed, such as
///   a duplicate. Marked void, excluded from every total, retained in the
///   audit view.
///
/// Void is deliberately not the sync tombstone. `deletedAt` means "gone, will
/// be purged". `voidedAt` means "this fact does not count, but the record of
/// it does". Reconciling a balance against a real bank statement months later
/// needs to see what was voided and when.
library;

import '../value_objects/local_date.dart';
import '../value_objects/money.dart';

/// Whether a record adds to or subtracts from an account.
enum EntryType {
  income('income'),
  expense('expense');

  const EntryType(this.dbValue);

  final String dbValue;

  static EntryType fromDb(String value) => values.firstWhere(
        (t) => t.dbValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'unknown entry type'),
      );
}

/// Lifecycle state shared by every record that moves money.
mixin LedgerLifecycle {
  String get id;

  /// The record this one corrects, if any.
  String? get supersedesId;

  /// The record that corrects this one, if any.
  String? get supersededById;

  /// The record this one reverses, if any.
  String? get reversesId;

  /// When this was voided, in unix millis. Null means it still counts.
  int? get voidedAt;

  String? get voidReason;

  bool get isVoided => voidedAt != null;

  /// Whether a later correction replaced this record.
  bool get isSuperseded => supersededById != null;

  /// Whether this record corrects an earlier one.
  bool get isCorrection => supersedesId != null;

  /// Whether this record reverses an earlier one.
  bool get isReversal => reversesId != null;

  /// Whether this record counts toward balances and totals.
  ///
  /// The single predicate every money query filters on. Keeping it in one
  /// place is what stops a screen inventing its own slightly different
  /// version and reporting a different number from the one beside it.
  bool get countsTowardBalance => !isVoided && !isSuperseded;
}

/// A transaction: money entering or leaving one account.
final class LedgerEntry with LedgerLifecycle {
  const LedgerEntry({
    required this.id,
    required this.amount,
    required this.type,
    required this.accountId,
    required this.date,
    this.categoryId,
    this.description,
    this.supersedesId,
    this.supersededById,
    this.reversesId,
    this.voidedAt,
    this.voidReason,
  });

  @override
  final String id;

  /// Always a positive magnitude. Direction lives in [type], matching the
  /// schema, so a sign error cannot turn an expense into income.
  final Money amount;

  final EntryType type;
  final String accountId;
  final LocalDate date;

  /// Classification. Deliberately mutable: recategorising is a routine bulk
  /// action, and forcing 200 supersession rows to recategorise a year of
  /// groceries would be absurd. The trade-off, accepted in the spec, is that
  /// budget history changes retroactively, which is what users expect.
  final String? categoryId;

  /// Annotation. Freely mutable.
  final String? description;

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

  /// The effect on the account balance: positive for income, negative for
  /// expense.
  Money get signedAmount => type == EntryType.income ? amount : -amount;

  /// Corrects this record. Returns the pair to write: the original marked as
  /// superseded, and the replacement.
  ///
  /// Money-bearing fields are given here because changing one is not an edit,
  /// it is a new fact. To change only a category or description, use
  /// [reclassify] or [annotate], which create no new record.
  (LedgerEntry original, LedgerEntry replacement) correct({
    required String newId,
    Money? amount,
    EntryType? type,
    String? accountId,
    LocalDate? date,
    String? categoryId,
    String? description,
  }) {
    if (isVoided) {
      throw StateError('Cannot correct a voided record ($id). Un-void it '
          'first, or write a new record.');
    }
    if (isSuperseded) {
      throw StateError('Record $id was already corrected by $supersededById. '
          'Correct that one instead, so the chain stays linear.');
    }

    final replacement = LedgerEntry(
      id: newId,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      supersedesId: id,
      reversesId: reversesId,
    );

    return (_copyWith(supersededById: newId), replacement);
  }

  /// Reverses this record: the event happened and was then undone.
  ///
  /// Both records stay visible and both count. They net to zero. This is the
  /// only correct treatment when the original event was real, because a
  /// correction would falsify history.
  LedgerEntry reverse({
    required String newId,
    required LocalDate on,
    String? description,
  }) {
    if (isVoided) {
      throw StateError('Cannot reverse a voided record ($id).');
    }
    if (isSuperseded) {
      throw StateError('Record $id was corrected by $supersededById, so it '
          'no longer counts. Reverse that one instead.');
    }
    if (isReversal) {
      // CategoryFlow reads an income-typed reversal as a refunded expense and
      // an expense-typed one as a clawed-back income. Reversing a reversal
      // would flip the type back and be read the wrong way round.
      throw StateError('Record $id is itself a reversal of $reversesId. '
          'Record a new entry instead of reversing a reversal.');
    }
    return LedgerEntry(
      id: newId,
      amount: amount,
      type: type == EntryType.income ? EntryType.expense : EntryType.income,
      accountId: accountId,
      date: on,
      categoryId: categoryId,
      description: description ?? 'Reversal of ${this.description ?? id}',
      reversesId: id,
    );
  }

  /// Marks this record void: it should never have existed.
  ///
  /// Excluded from every total, retained in the audit view. Reversible until
  /// tombstone garbage collection.
  LedgerEntry voidRecord({required int at, String? reason}) {
    if (isVoided) return this;
    return _copyWith(voidedAt: at, voidReason: reason);
  }

  /// Un-voids a record voided by mistake.
  LedgerEntry unvoid() => LedgerEntry(
        id: id,
        amount: amount,
        type: type,
        accountId: accountId,
        date: date,
        categoryId: categoryId,
        description: description,
        supersedesId: supersedesId,
        supersededById: supersededById,
        reversesId: reversesId,
      );

  /// Changes the category in place. Creates no new record, because a category
  /// is classification rather than a money fact.
  LedgerEntry reclassify(String? categoryId) =>
      _copyWith(categoryId: categoryId, clearCategory: categoryId == null);

  /// Changes the description in place. Annotation, not a money fact.
  LedgerEntry annotate(String? description) => _copyWith(
      description: description, clearDescription: description == null);

  LedgerEntry _copyWith({
    String? supersededById,
    int? voidedAt,
    String? voidReason,
    String? categoryId,
    String? description,
    bool clearCategory = false,
    bool clearDescription = false,
  }) =>
      LedgerEntry(
        id: id,
        amount: amount,
        type: type,
        accountId: accountId,
        date: date,
        categoryId: clearCategory ? null : categoryId ?? this.categoryId,
        description: clearDescription ? null : description ?? this.description,
        supersedesId: supersedesId,
        supersededById: supersededById ?? this.supersededById,
        reversesId: reversesId,
        voidedAt: voidedAt ?? this.voidedAt,
        voidReason: voidReason ?? this.voidReason,
      );

  @override
  bool operator ==(Object other) =>
      other is LedgerEntry &&
      other.id == id &&
      other.amount == amount &&
      other.type == type &&
      other.accountId == accountId &&
      other.date == date &&
      other.categoryId == categoryId &&
      other.description == description &&
      other.supersedesId == supersedesId &&
      other.supersededById == supersededById &&
      other.reversesId == reversesId &&
      other.voidedAt == voidedAt;

  @override
  int get hashCode => Object.hash(id, amount, type, accountId, date, categoryId,
      description, supersedesId, supersededById, reversesId, voidedAt);

  @override
  String toString() {
    final marks = [
      if (isVoided) 'voided',
      if (isSuperseded) 'superseded',
      if (isCorrection) 'correction',
      if (isReversal) 'reversal',
    ];
    return 'LedgerEntry($id ${type.dbValue} ${amount.format()} on $date'
        '${marks.isEmpty ? '' : ' [${marks.join(', ')}]'})';
  }
}

/// Money moved between two accounts, optionally with a fee.
///
/// The fee is charged to a third account rather than being folded into the
/// amount. That detail comes from the old app and is worth keeping: a transfer
/// fee is a real expense and hiding it inside the transferred amount makes it
/// invisible in spending analysis.
final class Transfer with LedgerLifecycle {
  const Transfer({
    required this.id,
    required this.amount,
    required this.fromAccountId,
    required this.toAccountId,
    required this.date,
    this.charges,
    this.chargesAccountId,
    this.description,
    this.supersedesId,
    this.supersededById,
    this.reversesId,
    this.voidedAt,
    this.voidReason,
  });

  @override
  final String id;

  final Money amount;
  final String fromAccountId;
  final String toAccountId;
  final LocalDate date;

  /// The fee, if any.
  final Money? charges;

  /// Which account pays the fee. Defaults to [fromAccountId] when charges
  /// exist but no account is named.
  final String? chargesAccountId;

  final String? description;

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

  /// The account that actually bears the fee.
  String? get effectiveChargesAccountId =>
      charges == null ? null : (chargesAccountId ?? fromAccountId);

  /// This transfer's effect on [accountId].
  Money effectOn(String accountId, Currency currency) {
    var total = Money.zero(currency);
    if (fromAccountId == accountId) total -= amount;
    if (toAccountId == accountId) total += amount;

    final fee = charges;
    if (fee != null && effectiveChargesAccountId == accountId) {
      total -= fee;
    }
    return total;
  }

  Transfer voidRecord({required int at, String? reason}) {
    if (isVoided) return this;
    return _copyWith(voidedAt: at, voidReason: reason);
  }

  /// Un-voids a transfer voided by mistake.
  Transfer unvoid() => Transfer(
        id: id,
        amount: amount,
        fromAccountId: fromAccountId,
        toAccountId: toAccountId,
        date: date,
        charges: charges,
        chargesAccountId: chargesAccountId,
        description: description,
        supersedesId: supersedesId,
        supersededById: supersededById,
        reversesId: reversesId,
      );

  /// Corrects this transfer, returning the original marked superseded plus
  /// the replacement.
  (Transfer original, Transfer replacement) correct({
    required String newId,
    Money? amount,
    String? fromAccountId,
    String? toAccountId,
    LocalDate? date,
    Money? charges,
    String? chargesAccountId,
    String? description,
  }) {
    if (isVoided) {
      throw StateError('Cannot correct a voided transfer ($id).');
    }
    if (isSuperseded) {
      throw StateError(
          'Transfer $id was already corrected by $supersededById.');
    }

    final replacement = Transfer(
      id: newId,
      amount: amount ?? this.amount,
      fromAccountId: fromAccountId ?? this.fromAccountId,
      toAccountId: toAccountId ?? this.toAccountId,
      date: date ?? this.date,
      charges: charges ?? this.charges,
      chargesAccountId: chargesAccountId ?? this.chargesAccountId,
      description: description ?? this.description,
      supersedesId: id,
      reversesId: reversesId,
    );

    return (_copyWith(supersededById: newId), replacement);
  }

  /// Reverses this transfer, for example a transfer that bounced.
  Transfer reverse({required String newId, required LocalDate on}) {
    if (isVoided) {
      throw StateError('Cannot reverse a voided transfer ($id).');
    }
    if (isSuperseded) {
      throw StateError('Transfer $id was corrected by $supersededById, so it '
          'no longer counts. Reverse that one instead.');
    }
    return Transfer(
      id: newId,
      amount: amount,
      fromAccountId: toAccountId,
      toAccountId: fromAccountId,
      date: on,
      description: 'Reversal of ${description ?? id}',
      reversesId: id,
    );
  }

  Transfer _copyWith({
    String? supersededById,
    int? voidedAt,
    String? voidReason,
  }) =>
      Transfer(
        id: id,
        amount: amount,
        fromAccountId: fromAccountId,
        toAccountId: toAccountId,
        date: date,
        charges: charges,
        chargesAccountId: chargesAccountId,
        description: description,
        supersedesId: supersedesId,
        supersededById: supersededById ?? this.supersededById,
        reversesId: reversesId,
        voidedAt: voidedAt ?? this.voidedAt,
        voidReason: voidReason ?? this.voidReason,
      );

  @override
  bool operator ==(Object other) =>
      other is Transfer &&
      other.id == id &&
      other.amount == amount &&
      other.fromAccountId == fromAccountId &&
      other.toAccountId == toAccountId &&
      other.date == date &&
      other.charges == charges &&
      other.chargesAccountId == chargesAccountId &&
      other.supersededById == supersededById &&
      other.voidedAt == voidedAt;

  @override
  int get hashCode => Object.hash(id, amount, fromAccountId, toAccountId, date,
      charges, chargesAccountId, supersededById, voidedAt);

  @override
  String toString() =>
      'Transfer($id ${amount.format()} $fromAccountId -> $toAccountId on $date'
      '${isVoided ? ' [voided]' : ''}${isSuperseded ? ' [superseded]' : ''})';
}
