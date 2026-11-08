/// Maps the four legacy finance collections (plan 2.C rows 43 to 46) to
/// planned `accounts`, `finance_categories`, `transactions` and `transfers`
/// rows. Pure: no database, no clock.
///
/// Money policy, all of it deliberate (see `money_convert.dart` for the
/// conversion rule itself):
///
/// * A money amount that cannot be converted exactly (NaN, Infinity, out of
///   range, sub-minor precision under the default policy) skips THAT record,
///   with a warning and a [SkippedMoneyRecord] naming the accounts whose
///   balance it would have changed. Nothing is ever silently rounded into the
///   ledger, and nothing is guessed. The reconciliation then reports the
///   affected account as `mismatch` rather than hiding the gap.
/// * Transaction and transfer amounts must be positive magnitudes (direction
///   lives in `type`, matching the schema). A negative amount is rejected: the
///   old UI forbids it, so it can only come from a CSV import or a damaged
///   file, and "expense of -5" is not a fact we can interpret for the owner.
///   A zero amount is accepted with a warning (it moves nothing).
/// * An account `baseBalance` is signed (overdraft is legitimate) and
///   required: the old app computes NaN without it, so the account is skipped
///   rather than opened at an invented zero.
/// * Transfer fee: the old app charges ONLY `chargesAccountId`. The new
///   `fee_account_id` defaults to the sender when null, so the mapper always
///   sets it explicitly. A charge with no usable `chargesAccountId` (absent,
///   or naming an account that is not in the plan) charged nobody in the old
///   app; it is imported as fee 0 and reported (`droppedCharge`).
/// * Legacy `tags[]`, `receiptImage`, account `color`/`icon`, category
///   `isDefault` have no destination column yet; they are counted in
///   [FinanceMappingResult.lossCounts] and stay in the archived source.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../legacy/v2/legacy_dataset.dart';
import '../../legacy/v2/legacy_models.dart';
import '../mapping_core.dart';
import '../org_tasks/legacy_time.dart';
import 'money_convert.dart';

/// Knobs for the finance mapping. P6 can change the currency or policy
/// without touching the mapper.
final class FinanceMappingOptions {
  const FinanceMappingOptions({
    this.currency = Currency.pkr,
    this.subMinorPolicy = SubMinorPolicy.reject,
  });

  /// The single currency of the whole export (the old app has one global
  /// setting; owner decision D8, default PKR).
  final Currency currency;

  final SubMinorPolicy subMinorPolicy;
}

/// A money record that was not imported, and whose absence moves balances.
final class SkippedMoneyRecord {
  const SkippedMoneyRecord({
    required this.collection,
    required this.legacyId,
    required this.code,
    required this.affectedLegacyAccountIds,
  });

  final String collection;
  final String legacyId;
  final String code;

  /// Legacy ids of the accounts this record would have changed.
  final List<String> affectedLegacyAccountIds;
}

/// Everything the finance mapper decided.
final class FinanceMappingResult {
  FinanceMappingResult({
    required this.currency,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.transfers,
    required this.context,
    required this.skippedMoney,
    required this.accountIdByLegacyId,
  });

  final Currency currency;
  final List<PlannedRow> accounts;
  final List<PlannedRow> categories;
  final List<PlannedRow> transactions;
  final List<PlannedRow> transfers;

  /// The context the mapper reported into. When one context is shared with
  /// other mappers, [warnings], [counters] and [lossCounts] include theirs.
  final MapperContext context;

  List<MappingWarning> get warnings => context.warnings;

  /// Keyed by export collection key.
  Map<String, CollectionCounters> get counters => context.counters;

  /// Source data that has no destination yet, for example
  /// `financeTransactions.tags: 3` (records that had tags). Stored in the
  /// context extras as `gap.<key>`.
  Map<String, int> get lossCounts => {
        for (final e in context.extras.entries)
          if (e.key.startsWith('gap.')) e.key.substring(4): e.value,
      };

  final List<SkippedMoneyRecord> skippedMoney;

  /// Legacy account id to new account id, for mapped accounts only.
  final Map<String, String> accountIdByLegacyId;

  /// Every row in foreign-key order (accounts and categories, then
  /// transactions and transfers).
  List<PlannedRow> get rows =>
      [...accounts, ...categories, ...transactions, ...transfers];

  Map<String, Object?> toJson() => {
        'currency': currency.code,
        'rows': [for (final r in rows) r.toJson()],
        'warnings': [for (final w in warnings) w.toJson()],
        'counters': {
          for (final e in counters.entries) e.key: e.value.toJson(),
        },
        'skippedMoney': [
          for (final s in skippedMoney)
            {
              'collection': s.collection,
              'legacyId': s.legacyId,
              'code': s.code,
              'affectedLegacyAccountIds': s.affectedLegacyAccountIds,
            },
        ],
        'lossCounts': lossCounts,
      };
}

const _accountsKey = 'financeAccounts';
const _categoriesKey = 'financeCategories';
const _transactionsKey = 'financeTransactions';
const _transfersKey = 'financeTransfers';

/// Maps the finance collections of [data].
FinanceMappingResult mapFinanceDataset(
  LegacyDataset data, {
  MapperContext? context,
  FinanceMappingOptions options = const FinanceMappingOptions(),
}) =>
    mapFinance(
      context: context,
      accounts: data.financeAccounts,
      categories: data.financeCategories,
      transactions: data.financeTransactions,
      transfers: data.financeTransfers,
      options: options,
    );

/// Maps the four finance collections. Never throws on record content.
FinanceMappingResult mapFinance({
  required List<LegacyFinanceAccount> accounts,
  required List<LegacyFinanceCategory> categories,
  required List<LegacyFinanceTransaction> transactions,
  required List<LegacyFinanceTransfer> transfers,
  MapperContext? context,
  FinanceMappingOptions options = const FinanceMappingOptions(),
}) =>
    _FinanceMapper(context ?? MapperContext(), options)
        .run(accounts, categories, transactions, transfers);

final class _FinanceMapper {
  _FinanceMapper(this.ctx, this.options);

  final MapperContext ctx;
  final FinanceMappingOptions options;
  Currency get currency => options.currency;

  final skippedMoney = <SkippedMoneyRecord>[];
  late final counters = {
    _accountsKey: ctx.of(_accountsKey),
    _categoriesKey: ctx.of(_categoriesKey),
    _transactionsKey: ctx.of(_transactionsKey),
    _transfersKey: ctx.of(_transfersKey),
  };

  void warn(String collection, String id, String code, String message) =>
      ctx.warn(collection, id, code, message);

  void loss(String key) => ctx.count('gap.$key');

  void reportIssues(String collection, LegacyRecord r) {
    for (final issue in r.issues) {
      warn(collection, r.id, 'wrong_type', issue);
    }
  }

  FinanceMappingResult run(
    List<LegacyFinanceAccount> accountRecords,
    List<LegacyFinanceCategory> categoryRecords,
    List<LegacyFinanceTransaction> transactionRecords,
    List<LegacyFinanceTransfer> transferRecords,
  ) {
    final accountIdByLegacy = <String, String>{};
    final accountRows = _mapAccounts(accountRecords, accountIdByLegacy);
    final categoryIdByLegacy = <String, String>{};
    final categoryRows = _mapCategories(categoryRecords, categoryIdByLegacy);
    final txnRows = _mapTransactions(
        transactionRecords, accountIdByLegacy, categoryIdByLegacy);
    final transferRows = _mapTransfers(transferRecords, accountIdByLegacy);

    return FinanceMappingResult(
      currency: currency,
      accounts: accountRows,
      categories: categoryRows,
      transactions: txnRows,
      transfers: transferRows,
      context: ctx,
      skippedMoney: List.unmodifiable(skippedMoney),
      accountIdByLegacyId: Map.unmodifiable(accountIdByLegacy),
    );
  }

  // ─── identity and duplicates ────────────────────────────────────────────

  /// The new id for [r], or null after recording why not.
  String? newId(String collection, LegacyRecord r, CollectionCounters c) {
    try {
      return legacyId(collection, r.id).toString();
    } on ArgumentError catch (e) {
      c.skippedInvalid++;
      warn(collection, r.id, 'invalid_id',
          'cannot derive an id: ${e.message ?? e}');
      return null;
    }
  }

  /// True (and counted) when [id] was already planned from another record.
  bool isDuplicate(
    String collection,
    LegacyRecord r,
    String id,
    Map<String, String> seen, // new id -> content hash of the kept record
    CollectionCounters c,
  ) {
    final hash = contentHashOf(r.raw);
    final kept = seen[id];
    if (kept == null) {
      seen[id] = hash;
      return false;
    }
    c.collapsedDuplicates++;
    if (kept != hash) {
      warn(collection, r.id, 'conflicting_duplicate',
          'a different record already maps to the same id; the first one is kept');
    }
    return true;
  }

  // ─── accounts ───────────────────────────────────────────────────────────

  List<PlannedRow> _mapAccounts(
    List<LegacyFinanceAccount> records,
    Map<String, String> idByLegacy,
  ) {
    final c = counters[_accountsKey]!;
    final seen = <String, String>{};
    final order = <(LegacyFinanceAccount, int)>[];
    for (var i = 0; i < records.length; i++) {
      order.add((records[i], i));
    }
    // Position follows creation order; ties keep file order.
    order.sort((a, b) {
      final byCreated = (a.$1.createdAt ?? '').compareTo(b.$1.createdAt ?? '');
      return byCreated != 0 ? byCreated : a.$2.compareTo(b.$2);
    });
    final positionOf = {
      for (var p = 0; p < order.length; p++) order[p].$1: p,
    };

    final rows = <PlannedRow>[];
    for (final r in records) {
      c.read++;
      reportIssues(_accountsKey, r);
      final id = newId(_accountsKey, r, c);
      if (id == null) continue;
      if (isDuplicate(_accountsKey, r, id, seen, c)) continue;

      final name = r.name;
      if (name == null || name.trim().isEmpty) {
        c.skippedInvalid++;
        warn(_accountsKey, r.id, 'missing_name', 'account has no name');
        continue;
      }

      final base = r.baseBalance;
      if (base == null) {
        c.skippedInvalid++;
        warn(
            _accountsKey,
            r.id,
            'missing_base_balance',
            'baseBalance is missing; the old app computes NaN for this '
                'account, so it is not opened at an invented zero');
        continue;
      }
      final opening = legacyNumberToMinor(base,
          currency: currency, policy: options.subMinorPolicy);
      if (!opening.isConverted) {
        c.skippedInvalid++;
        warn(_accountsKey, r.id, _rejectCode(opening.rejection!),
            'baseBalance ${opening.rejection!.description}');
        continue;
      }
      if (opening.rounded) {
        warn(_accountsKey, r.id, 'sub_minor_rounded',
            'baseBalance had sub-minor precision and was rounded half away from zero');
      }

      String kind;
      switch (r.type) {
        case 'cash':
          kind = 'cash';
        case 'digital':
          kind = 'wallet';
        default:
          kind = 'cash';
          warn(
              _accountsKey,
              r.id,
              'unknown_account_type',
              'type ${r.type == null ? 'is missing' : '"${r.type}" is unknown'}; '
                  'imported as cash');
      }
      if (r.color != null) loss('$_accountsKey.color');
      if (r.icon != null) loss('$_accountsKey.icon');

      idByLegacy[r.id] = id;
      c.mapped++;
      rows.add(PlannedRow(
        table: 'accounts',
        id: id,
        legacyCollection: _accountsKey,
        legacyId: r.id,
        contentHash: contentHashOf(r.raw),
        values: {
          'name': name,
          'kind': kind,
          'currency': currency,
          'openingBalanceMinor': opening.minor,
          'archived': false,
          'position': positionOf[r],
          'legacyUpdatedAtMillis': parseLegacyInstantMillis(r.updatedAt) ??
              parseLegacyInstantMillis(r.createdAt),
        },
      ));
    }
    return rows;
  }

  // ─── categories ─────────────────────────────────────────────────────────

  List<PlannedRow> _mapCategories(
    List<LegacyFinanceCategory> records,
    Map<String, String> idByLegacy,
  ) {
    final c = counters[_categoriesKey]!;
    final seen = <String, String>{};
    final rows = <PlannedRow>[];
    for (final r in records) {
      c.read++;
      reportIssues(_categoriesKey, r);
      final id = newId(_categoriesKey, r, c);
      if (id == null) continue;
      if (isDuplicate(_categoriesKey, r, id, seen, c)) continue;

      final name = r.name;
      if (name == null || name.trim().isEmpty) {
        c.skippedInvalid++;
        warn(_categoriesKey, r.id, 'missing_name', 'category has no name');
        continue;
      }
      if (r.type != 'income' && r.type != 'expense') {
        c.skippedInvalid++;
        warn(_categoriesKey, r.id, 'unknown_category_type',
            'type ${r.type == null ? 'is missing' : '"${r.type}" is not income or expense'}');
        continue;
      }
      if (r.isDefault != null) loss('$_categoriesKey.isDefault');

      idByLegacy[r.id] = id;
      c.mapped++;
      rows.add(PlannedRow(
        table: 'finance_categories',
        id: id,
        legacyCollection: _categoriesKey,
        legacyId: r.id,
        contentHash: contentHashOf(r.raw),
        values: {
          'name': name,
          'kind': r.type,
          'colour': _blankToNull(r.color),
          'icon': _blankToNull(r.icon),
          'legacyUpdatedAtMillis': parseLegacyInstantMillis(r.createdAt),
        },
      ));
    }
    return rows;
  }

  // ─── transactions ───────────────────────────────────────────────────────

  List<PlannedRow> _mapTransactions(
    List<LegacyFinanceTransaction> records,
    Map<String, String> accountIds,
    Map<String, String> categoryIds,
  ) {
    final c = counters[_transactionsKey]!;
    final seen = <String, String>{};
    final rows = <PlannedRow>[];
    for (final r in records) {
      c.read++;
      reportIssues(_transactionsKey, r);
      final id = newId(_transactionsKey, r, c);
      if (id == null) {
        _skipMoney(_transactionsKey, r.id, 'invalid_id', [r.accountId]);
        continue;
      }
      if (isDuplicate(_transactionsKey, r, id, seen, c)) continue;

      void invalid(String code, String message) {
        c.skippedInvalid++;
        warn(_transactionsKey, r.id, code, message);
        _skipMoney(_transactionsKey, r.id, code, [r.accountId]);
      }

      final accountId = r.accountId == null ? null : accountIds[r.accountId];
      if (accountId == null) {
        c.skippedOrphans++;
        warn(_transactionsKey, r.id, 'orphan_account',
            'accountId ${r.accountId == null ? 'is missing' : 'does not match an imported account'}');
        _skipMoney(_transactionsKey, r.id, 'orphan_account', [r.accountId]);
        continue;
      }
      if (r.type != 'income' && r.type != 'expense') {
        invalid('unknown_transaction_type',
            'type ${r.type == null ? 'is missing' : '"${r.type}" is not income or expense'}');
        continue;
      }
      final amount = _positiveAmount(r.amount, 'amount');
      if (amount.error != null) {
        invalid(amount.error!.$1, amount.error!.$2);
        continue;
      }
      final date = _parseDate(r.date);
      if (date == null) {
        invalid('invalid_date', 'date "${r.date ?? ''}" is not YYYY-MM-DD');
        continue;
      }
      if (amount.rounded) {
        warn(_transactionsKey, r.id, 'sub_minor_rounded',
            'amount had sub-minor precision and was rounded half away from zero');
      }
      if (amount.minor == 0) {
        // The money schema only stores amounts above zero, and a zero changes
        // no balance, so the record is left out with a warning (it does not
        // count as an unimportable money record, so it cannot block a run).
        c.skippedInvalid++;
        warn(_transactionsKey, r.id, 'zero_amount',
            'amount is zero; not imported (no effect on any balance)');
        continue;
      }
      if (date.$2) {
        warn(_transactionsKey, r.id, 'date_truncated',
            'date had a time part; the date part as written is used');
      }

      String? categoryId;
      final legacyCategory = r.categoryId;
      if (legacyCategory != null && legacyCategory.isNotEmpty) {
        categoryId = categoryIds[legacyCategory];
        if (categoryId == null) {
          warn(_transactionsKey, r.id, 'unknown_category',
              'categoryId does not match an imported category; imported uncategorised');
        }
      }
      if (r.tags.isNotEmpty) loss('$_transactionsKey.tags');
      if (r.receiptImage != null && r.receiptImage!.isNotEmpty) {
        loss('$_transactionsKey.receiptImage');
      }

      c.mapped++;
      rows.add(PlannedRow(
        table: 'transactions',
        id: id,
        legacyCollection: _transactionsKey,
        legacyId: r.id,
        contentHash: contentHashOf(r.raw),
        dependsOn: [
          RowRef('accounts', accountId),
          if (categoryId != null) RowRef('finance_categories', categoryId),
        ],
        values: {
          'accountId': accountId,
          'categoryId': categoryId,
          'entryType': r.type,
          'amountMinor': amount.minor,
          'currency': currency,
          'date': date.$1,
          'description': _blankToNull(r.description),
          'legacyUpdatedAtMillis': parseLegacyInstantMillis(r.updatedAt) ??
              parseLegacyInstantMillis(r.createdAt),
        },
      ));
    }
    return rows;
  }

  // ─── transfers ──────────────────────────────────────────────────────────

  List<PlannedRow> _mapTransfers(
    List<LegacyFinanceTransfer> records,
    Map<String, String> accountIds,
  ) {
    final c = counters[_transfersKey]!;
    final seen = <String, String>{};
    final rows = <PlannedRow>[];
    for (final r in records) {
      c.read++;
      reportIssues(_transfersKey, r);
      final touched = [r.fromAccountId, r.toAccountId, r.chargesAccountId];
      final id = newId(_transfersKey, r, c);
      if (id == null) {
        _skipMoney(_transfersKey, r.id, 'invalid_id', touched);
        continue;
      }
      if (isDuplicate(_transfersKey, r, id, seen, c)) continue;

      void invalid(String code, String message) {
        c.skippedInvalid++;
        warn(_transfersKey, r.id, code, message);
        _skipMoney(_transfersKey, r.id, code, touched);
      }

      final from = r.fromAccountId == null ? null : accountIds[r.fromAccountId];
      final to = r.toAccountId == null ? null : accountIds[r.toAccountId];
      if (from == null || to == null) {
        c.skippedOrphans++;
        warn(_transfersKey, r.id, 'orphan_account',
            'fromAccountId or toAccountId does not match an imported account');
        _skipMoney(_transfersKey, r.id, 'orphan_account', touched);
        continue;
      }
      if (from == to) {
        invalid('self_transfer',
            'from and to are the same account; the table forbids it');
        continue;
      }
      final amount = _positiveAmount(r.amount, 'amount');
      if (amount.error != null) {
        invalid(amount.error!.$1, amount.error!.$2);
        continue;
      }
      final date = _parseDate(r.date);
      if (date == null) {
        invalid('invalid_date', 'date "${r.date ?? ''}" is not YYYY-MM-DD');
        continue;
      }

      var feeMinor = 0;
      String? feeAccountId;
      var feeRounded = false;
      final charges = r.charges;
      if (charges != null && charges != 0 && !charges.isNaN) {
        final fee = _positiveAmount(charges, 'charges');
        if (fee.error != null) {
          invalid(fee.error!.$1, fee.error!.$2);
          continue;
        }
        feeRounded = fee.rounded;
        final chargesAccount =
            r.chargesAccountId == null ? null : accountIds[r.chargesAccountId];
        if (fee.minor! > 0) {
          if (chargesAccount == null) {
            warn(
                _transfersKey,
                r.id,
                'dropped_charge',
                'charges of ${fee.minor} minor units name no imported '
                    'chargesAccountId; the old app charged nobody, so the fee is 0');
          } else {
            feeMinor = fee.minor!;
            feeAccountId = chargesAccount;
          }
        }
      } else if (charges != null && charges.isNaN) {
        invalid('not_a_number', 'charges is NaN');
        continue;
      }

      if (amount.rounded || feeRounded) {
        warn(_transfersKey, r.id, 'sub_minor_rounded',
            'amount or charges had sub-minor precision and was rounded half away from zero');
      }
      if (amount.minor == 0) {
        // The money schema only stores amounts above zero, and a zero changes
        // no balance, so the record is left out with a warning (it does not
        // count as an unimportable money record, so it cannot block a run).
        c.skippedInvalid++;
        warn(_transfersKey, r.id, 'zero_amount',
            'amount is zero; not imported (no effect on any balance)');
        continue;
      }
      if (date.$2) {
        warn(_transfersKey, r.id, 'date_truncated',
            'date had a time part; the date part as written is used');
      }

      c.mapped++;
      rows.add(PlannedRow(
        table: 'transfers',
        id: id,
        legacyCollection: _transfersKey,
        legacyId: r.id,
        contentHash: contentHashOf(r.raw),
        dependsOn: [
          RowRef('accounts', from),
          RowRef('accounts', to),
          if (feeAccountId != null) RowRef('accounts', feeAccountId),
        ],
        values: {
          'fromAccountId': from,
          'toAccountId': to,
          'amountMinor': amount.minor,
          'currency': currency,
          'feeMinor': feeMinor,
          'feeAccountId': feeAccountId,
          'date': date.$1,
          'description': _blankToNull(r.description),
          'legacyUpdatedAtMillis': parseLegacyInstantMillis(r.createdAt),
        },
      ));
    }
    return rows;
  }

  // ─── helpers ────────────────────────────────────────────────────────────

  void _skipMoney(
      String collection, String id, String code, List<String?> legacyAccounts) {
    skippedMoney.add(SkippedMoneyRecord(
      collection: collection,
      legacyId: id,
      code: code,
      affectedLegacyAccountIds: [
        for (final a in legacyAccounts)
          if (a != null && a.isNotEmpty) a,
      ],
    ));
  }

  /// Converts a record amount that must be a non-negative magnitude.
  ({
    int? minor,
    bool rounded,
    (String code, String message)? error,
  }) _positiveAmount(num? value, String field) {
    if (value == null) {
      return (
        minor: null,
        rounded: false,
        error: ('missing_amount', '$field is missing'),
      );
    }
    final converted = legacyNumberToMinor(value,
        currency: currency, policy: options.subMinorPolicy);
    if (!converted.isConverted) {
      return (
        minor: null,
        rounded: false,
        error: (
          _rejectCode(converted.rejection!),
          '$field ${converted.rejection!.description}',
        ),
      );
    }
    if (converted.minor! < 0) {
      return (
        minor: null,
        rounded: false,
        error: (
          'negative_amount',
          '$field is negative; direction belongs in type, so the record is not imported',
        ),
      );
    }
    return (minor: converted.minor, rounded: converted.rounded, error: null);
  }

  /// (date, truncated). `YYYY-MM-DD`, or a datetime whose date part is used
  /// as written (no timezone conversion), via the shared legacy-time rules.
  (LocalDate, bool)? _parseDate(String? s) {
    final d = legacyDatePart(s);
    return d == null ? null : (d, legacyHasTimePart(s));
  }

  String _rejectCode(MoneyRejection r) => switch (r) {
        MoneyRejection.notANumber => 'not_a_number',
        MoneyRejection.infinite => 'infinite_amount',
        MoneyRejection.outOfRange => 'amount_out_of_range',
        MoneyRejection.subMinorPrecision => 'sub_minor_precision',
      };

  String? _blankToNull(String? s) => (s == null || s.trim().isEmpty) ? null : s;
}
