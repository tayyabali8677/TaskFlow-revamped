/// The P6 tables (schema v8): savings goals and their contributions, debts and
/// their repayments, budgets, the file index and receipt links. (`accounts`,
/// `finance_categories`, `transactions` and `transfers` are in `tables.dart`;
/// v8 gives them a new shape and turns sync on for them.)
///
/// The rules of `tables.dart` apply unchanged, and the finance section comment
/// there explains the two that matter most here: money links are soft
/// references (no foreign key; the restrict edges are declared in the
/// registry and enforced by the repositories and the garbage collector), and
/// the strong CHECKs sit on immutable columns only.
///
/// **Derived values are never columns.** There is no `saved`, `remaining`,
/// `paid`, `spent` or `balance` anywhere in this file: a goal's saved amount is
/// the sum of its live contributions, a debt's remaining is the original minus
/// the sum of its live repayments, a budget's spent is the sum of the live
/// expenses of its category in its month. A test asserts the absence.
///
/// **Money is integer minor units** (`*_minor`). There is no `RealColumn`.
library;

import 'package:drift/drift.dart';

import 'converters.dart';
import 'sync_columns.dart';

// ─── Savings ──────────────────────────────────────────────────────────────

/// A savings goal. Class 1. What has been saved toward it is derived from its
/// contributions and is not a column.
@DataClassName('SavingsGoalRow')
class SavingsGoals extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get emoji => text().nullable()();

  IntColumn get targetMinor => integer()();
  TextColumn get currency => text().map(const CurrencyConverter())();

  TextColumn get targetDate =>
      text().nullable().map(const LocalDateConverter())();

  /// When the person marked the goal achieved (unix millis). A flag the person
  /// sets, not a derivation: reaching the target does not set it.
  IntColumn get achievedAt => integer().nullable()();

  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        'CHECK (target_minor > 0)',
        'CHECK (length(currency) = 3)',
        'CHECK (position >= 0)',
        'CHECK (achieved_at IS NULL OR achieved_at >= 0)',
      ];
}

/// Money moved into (or out of) a goal. Class 2, with the correction machinery.
/// ONE row is both the goal fact and the account effect: the account balance
/// derives from the ledger, so there is no second write to forget (the fix for
/// the old `contributeToGoal` bug).
@DataClassName('SavingsContributionRow')
class SavingsContributions extends Table with SyncColumns, LedgerColumns {
  /// Soft reference to `savings_goals` (restrict by policy).
  TextColumn get goalId => text().customConstraint('NOT NULL COLLATE BINARY')();

  /// The account the money came from or went back to. Null: a contribution
  /// that moves no account (tracked savings held elsewhere). Soft reference.
  TextColumn get accountId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  /// `contribution` or `withdrawal`.
  TextColumn get kind => text()();

  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().map(const CurrencyConverter())();
  TextColumn get date => text().map(const LocalDateConverter())();
  TextColumn get note => text().nullable()();

  @override
  List<String> get customConstraints => [
        "CHECK (kind IN ('contribution', 'withdrawal'))",
        'CHECK (amount_minor > 0)',
        'CHECK (length(currency) = 3)',
        "CHECK (date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
        'CHECK (supersedes_id IS NULL OR supersedes_id <> id)',
        'CHECK (superseded_by_id IS NULL OR superseded_by_id <> id)',
        'CHECK (reverses_id IS NULL OR reverses_id <> id)',
        'CHECK (voided_at IS NULL OR voided_at >= 0)',
      ];
}

// ─── Debts ────────────────────────────────────────────────────────────────

/// Money lent to or borrowed from someone. Class 1. What is still owed is
/// derived from the repayments and is not a column. Creating a debt moves no
/// account; only a repayment does.
@DataClassName('DebtRow')
class Debts extends Table with SyncColumns {
  /// `lent` or `borrowed`.
  TextColumn get direction => text()();

  TextColumn get person => text().nullable()();

  IntColumn get originalMinor => integer()();
  TextColumn get currency => text().map(const CurrencyConverter())();
  TextColumn get date => text().map(const LocalDateConverter())();
  TextColumn get description => text().nullable()();

  /// When the person marked it settled (unix millis). A flag; "remaining is
  /// zero" is derived and independent of it.
  IntColumn get settledAt => integer().nullable()();

  @override
  List<String> get customConstraints => [
        "CHECK (direction IN ('lent', 'borrowed'))",
        'CHECK (original_minor > 0)',
        'CHECK (length(currency) = 3)',
        "CHECK (date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
        'CHECK (settled_at IS NULL OR settled_at >= 0)',
      ];
}

/// A payment against a debt (or the reversal of one). Class 2, with the
/// correction machinery. A repayment that names an account moves it (lent:
/// money in, borrowed: money out); one without is bookkeeping only.
@DataClassName('DebtRepaymentRow')
class DebtRepayments extends Table with SyncColumns, LedgerColumns {
  /// Soft reference to `debts` (restrict by policy). Never null: a repayment
  /// without its debt has no direction, so it could not be counted.
  TextColumn get debtId => text().customConstraint('NOT NULL COLLATE BINARY')();

  /// Soft reference to `accounts`; null for bookkeeping-only repayments.
  TextColumn get accountId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  /// `payment` or `reversal`.
  TextColumn get kind => text()();

  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().map(const CurrencyConverter())();
  TextColumn get date => text().map(const LocalDateConverter())();
  TextColumn get note => text().nullable()();

  @override
  List<String> get customConstraints => [
        "CHECK (kind IN ('payment', 'reversal'))",
        'CHECK (amount_minor > 0)',
        'CHECK (length(currency) = 3)',
        "CHECK (date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
        'CHECK (supersedes_id IS NULL OR supersedes_id <> id)',
        'CHECK (superseded_by_id IS NULL OR superseded_by_id <> id)',
        'CHECK (reverses_id IS NULL OR reverses_id <> id)',
        'CHECK (voided_at IS NULL OR voided_at >= 0)',
      ];
}

// ─── Budgets ──────────────────────────────────────────────────────────────

/// A spending limit for one category in one month. Class 1; the id is
/// `budgetId(category, month)` so two devices that set the same limit write
/// the same row. What has been spent is derived and is not a column.
@DataClassName('BudgetLimitRow')
class Budgets extends Table with SyncColumns {
  /// A category's budgets go with the category (cascading edge), so this one
  /// is a real foreign key: a cascading child whose parent has not arrived is
  /// parked by the sync store, not failed.
  TextColumn get categoryId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES finance_categories(id) ON DELETE RESTRICT')();

  /// `YYYY-MM`.
  TextColumn get periodMonth => text()();

  IntColumn get limitMinor => integer()();
  TextColumn get currency => text().map(const CurrencyConverter())();

  /// Percent of the limit at which the budget reads "near limit".
  IntColumn get alertThresholdPct =>
      integer().withDefault(const Constant(80))();

  @override
  List<String> get customConstraints => [
        "CHECK (period_month GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' "
            "AND substr(period_month, 6, 2) BETWEEN '01' AND '12')",
        'CHECK (limit_minor > 0)',
        'CHECK (length(currency) = 3)',
        'CHECK (alert_threshold_pct BETWEEN 1 AND 100)',
      ];
}

// ─── Receipts ─────────────────────────────────────────────────────────────

/// The index of a stored file. Class 2, content addressed: the id is
/// `storedFileId(sha256)`, so the same bytes added on two devices are one row.
/// The bytes live in app storage (the `FileStore`); the row never holds a path,
/// only the hash, the size, the type and the storage key derived from the hash.
@DataClassName('StoredFileRow')
class Files extends Table with SyncColumns {
  /// Lower-case hex SHA-256 of the bytes.
  TextColumn get sha256 => text()();

  IntColumn get sizeBytes => integer()();
  TextColumn get mimeType => text()();

  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();

  /// `<first two hex>/<sha256>`: relative, derived from the hash, never an
  /// absolute path (04-SR section 8).
  TextColumn get storageKey => text()();

  @override
  List<String> get customConstraints => [
        'CHECK (length(sha256) = 64 AND sha256 NOT GLOB \'*[^0-9a-f]*\')',
        'CHECK (size_bytes >= 0)',
        "CHECK (mime_type <> '')",
        "CHECK (storage_key = substr(sha256, 1, 2) || '/' || sha256)",
        'CHECK (width IS NULL OR width > 0)',
        'CHECK (height IS NULL OR height > 0)',
      ];
}

/// A receipt attached to a transaction. Class 5 membership; the id is
/// `transactionReceiptId(transaction, file)`. Detaching tombstones the link
/// and re-attaching revives it.
@DataClassName('TransactionReceiptRow')
class TransactionReceipts extends Table with SyncColumns {
  /// Cascading edge, so a real foreign key (see [Budgets.categoryId]).
  TextColumn get transactionId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES transactions(id) ON DELETE RESTRICT')();

  /// Soft reference to `files` (restrict by policy): the row may arrive before
  /// the file row on a third device.
  TextColumn get fileId => text().customConstraint('NOT NULL COLLATE BINARY')();
}
