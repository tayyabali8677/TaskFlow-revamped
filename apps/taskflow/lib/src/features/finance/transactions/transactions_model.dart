/// The transactions list as data: filter, search, sort, group and total.
///
/// Pure and integer-only, so the rules are testable without a widget. The
/// rows come from the repository's live read (voided, corrected and
/// fork-losing rows are already left out: they live in the audit view); this
/// file never decides what counts. Totals use the domain's `CategoryFlow`, the
/// same rule budgets and statements use, so a refund lowers spending here as
/// it does there.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../transaction_form/transaction_draft.dart';

/// How the list is grouped.
enum TxGroup { none, day, week, month, category }

/// A sortable column of the table.
enum TxSortColumn { date, description, account, category, amount }

/// Which transactions are shown. Immutable; the `with*` methods return a copy.
///
/// [categoryId] picks one category; [uncategorised] picks the transactions
/// with no category at all (P17-N4). They exclude each other: choosing one
/// clears the other.
final class TxFilter {
  const TxFilter({
    this.accountId,
    this.categoryId,
    this.uncategorised = false,
    this.type,
    this.from,
    this.to,
    this.text = '',
    this.currency,
  }) : assert(
          !uncategorised || categoryId == null,
          'a category and "no category" exclude each other',
        );

  final String? accountId;
  final String? categoryId;

  /// Only transactions with no category.
  final bool uncategorised;
  final EntryType? type;
  final LocalDate? from;
  final LocalDate? to;

  /// Matched against the description, case-insensitively.
  final String text;

  /// Null means the currency the person has selected.
  final Currency? currency;

  /// Whether anything narrows the list (the currency does not count).
  bool get isActive =>
      accountId != null ||
      categoryId != null ||
      uncategorised ||
      type != null ||
      from != null ||
      to != null ||
      text.trim().isNotEmpty;

  TxFilter withAccount(String? v) => TxFilter(
        accountId: v,
        categoryId: categoryId,
        uncategorised: uncategorised,
        type: type,
        from: from,
        to: to,
        text: text,
        currency: currency,
      );

  /// Picks [v] (null: every category) and drops "no category".
  TxFilter withCategory(String? v) => TxFilter(
        accountId: accountId,
        categoryId: v,
        type: type,
        from: from,
        to: to,
        text: text,
        currency: currency,
      );

  /// Picks the transactions with no category and drops a chosen category.
  TxFilter withUncategorised() => TxFilter(
        accountId: accountId,
        uncategorised: true,
        type: type,
        from: from,
        to: to,
        text: text,
        currency: currency,
      );

  TxFilter withType(EntryType? v) => TxFilter(
        accountId: accountId,
        categoryId: categoryId,
        uncategorised: uncategorised,
        type: v,
        from: from,
        to: to,
        text: text,
        currency: currency,
      );

  TxFilter withFrom(LocalDate? v) => TxFilter(
        accountId: accountId,
        categoryId: categoryId,
        uncategorised: uncategorised,
        type: type,
        from: v,
        to: to,
        text: text,
        currency: currency,
      );

  TxFilter withTo(LocalDate? v) => TxFilter(
        accountId: accountId,
        categoryId: categoryId,
        uncategorised: uncategorised,
        type: type,
        from: from,
        to: v,
        text: text,
        currency: currency,
      );

  TxFilter withText(String v) => TxFilter(
        accountId: accountId,
        categoryId: categoryId,
        uncategorised: uncategorised,
        type: type,
        from: from,
        to: to,
        text: v,
        currency: currency,
      );

  TxFilter withCurrency(Currency? v) => TxFilter(
        accountId: accountId,
        categoryId: categoryId,
        uncategorised: uncategorised,
        type: type,
        from: from,
        to: to,
        text: text,
        currency: v,
      );

  /// The same filter with nothing narrowing the list (the currency stays).
  TxFilter cleared() => TxFilter(currency: currency);
}

/// A stored row as the domain entry (the same reading the ledger uses).
LedgerEntry ledgerEntryOfRow(TransactionRow r) => LedgerEntry(
      id: r.id,
      amount: Money(r.amountMinor, r.currency),
      type: EntryType.fromDb(r.entryType),
      accountId: r.accountId,
      date: r.date,
      categoryId: r.categoryId,
      description: r.description,
      supersedesId: r.supersedesId,
      supersededById: r.supersededById,
      reversesId: r.reversesId,
      voidedAt: r.voidedAt,
      voidReason: r.voidReason,
    );

/// One row of the list with what the screen shows beside it.
final class TxItem {
  const TxItem({
    required this.row,
    required this.entry,
    required this.accountName,
    required this.categoryName,
    required this.categoryIcon,
    required this.edited,
    required this.reversedBy,
    required this.hasReceipt,
  });

  final TransactionRow row;
  final LedgerEntry entry;
  final String accountName;
  final String? categoryName;

  /// The stored icon name of the category, if any.
  final String? categoryIcon;

  /// A correction of an earlier version: it carries an "edited" indicator
  /// that opens the history.
  final bool edited;

  /// The id of the live refund of this row, if any.
  final String? reversedBy;
  final bool hasReceipt;

  String get id => row.id;
  bool get isReversal => row.reversesId != null;
  bool get isReversed => reversedBy != null;

  /// The effect on the account: income adds, expense takes away.
  Money get signed =>
      entry.type == EntryType.income ? entry.amount : -entry.amount;
}

/// The list the screen shows.
final class TxView {
  const TxView({
    required this.items,
    required this.income,
    required this.expense,
    required this.net,
    required this.running,
    required this.totalBeforeFilter,
  });

  /// Rows after the filter, in the requested order.
  final List<TxItem> items;
  final Money income;
  final Money expense;
  final Money net;

  /// The running net after each row in date order (oldest first), by row id.
  final Map<String, Money> running;

  /// Rows of the chosen currency before any narrowing: tells "no transactions
  /// yet" from "no transactions match".
  final int totalBeforeFilter;

  bool get hasNone => totalBeforeFilter == 0;
  bool get hasNoMatches => totalBeforeFilter > 0 && items.isEmpty;
}

/// Filters, orders and totals [rows].
///
/// [reversedIds] maps a row id to the id of its live refund (over every live
/// row, filtered or not, so a filter cannot hide that a row was refunded).
TxView buildTxView({
  required List<TransactionRow> rows,
  required TxFilter filter,
  required Currency currency,
  required Map<String, String> accountNames,
  required Map<String, String> categoryNames,
  Map<String, String> categoryIcons = const {},
  required Set<String> withReceipts,
  required Map<String, String> reversedIds,
  TxSortColumn sort = TxSortColumn.date,
  bool ascending = false,
}) {
  final inCurrency = [
    for (final r in rows)
      if (r.currency == currency) r,
  ];
  final needle = filter.text.trim().toLowerCase();
  bool keep(TransactionRow r) {
    if (filter.accountId != null && r.accountId != filter.accountId) {
      return false;
    }
    if (filter.categoryId != null && r.categoryId != filter.categoryId) {
      return false;
    }
    if (filter.uncategorised && r.categoryId != null) return false;
    if (filter.type != null && r.entryType != filter.type!.dbValue) {
      return false;
    }
    if (filter.from != null && r.date < filter.from!) return false;
    if (filter.to != null && r.date > filter.to!) return false;
    if (needle.isNotEmpty &&
        !(r.description ?? '').toLowerCase().contains(needle)) {
      return false;
    }
    return true;
  }

  final items = [
    for (final r in inCurrency)
      if (keep(r))
        TxItem(
          row: r,
          entry: ledgerEntryOfRow(r),
          accountName: accountNames[r.accountId] ?? '',
          categoryName:
              r.categoryId == null ? null : categoryNames[r.categoryId],
          categoryIcon:
              r.categoryId == null ? null : categoryIcons[r.categoryId],
          edited: r.supersedesId != null,
          reversedBy: reversedIds[r.id],
          hasReceipt: withReceipts.contains(r.id),
        ),
  ];

  var income = Money.zero(currency);
  var expense = Money.zero(currency);
  for (final item in items) {
    income += CategoryFlow.income(item.entry);
    expense += CategoryFlow.spending(item.entry);
  }

  // Running net in date order, oldest first, ties by id (a stable order).
  final chronological = [...items]..sort(_byDateThenId);
  final running = <String, Money>{};
  var total = Money.zero(currency);
  for (final item in chronological) {
    total += item.signed;
    running[item.id] = total;
  }

  final ordered = [...items]..sort(_comparator(sort, ascending));
  return TxView(
    items: ordered,
    income: income,
    expense: expense,
    net: income - expense,
    running: running,
    totalBeforeFilter: inCurrency.length,
  );
}

int _byDateThenId(TxItem a, TxItem b) {
  final c = a.row.date.compareTo(b.row.date);
  return c != 0 ? c : a.id.compareTo(b.id);
}

int Function(TxItem, TxItem) _comparator(TxSortColumn sort, bool ascending) {
  int base(TxItem a, TxItem b) => switch (sort) {
        TxSortColumn.date => _byDateThenId(a, b),
        TxSortColumn.description =>
          _text(a.row.description).compareTo(_text(b.row.description)),
        TxSortColumn.account =>
          a.accountName.toLowerCase().compareTo(b.accountName.toLowerCase()),
        TxSortColumn.category =>
          _text(a.categoryName).compareTo(_text(b.categoryName)),
        TxSortColumn.amount => a.signed.compareTo(b.signed),
      };
  return (a, b) {
    var c = base(a, b);
    if (c == 0) c = _byDateThenId(a, b);
    return ascending ? c : -c;
  };
}

String _text(String? s) => (s ?? '').toLowerCase();

/// A run of rows under one heading, with the net of the run.
final class TxBlock {
  const TxBlock({
    required this.key,
    required this.items,
    required this.net,
    this.start,
    this.categoryId,
  });

  /// Stable id of the block (a date, a month, a category id).
  final String key;
  final List<TxItem> items;

  /// Income minus spending of the rows in the block (what a daily total
  /// shows).
  final Money net;

  /// The first day the block covers, for day, week and month blocks.
  final LocalDate? start;

  /// For a category block; null for the uncategorised one.
  final String? categoryId;
}

/// Splits [items] (already ordered) into blocks by [group].
List<TxBlock> groupTxItems(
  List<TxItem> items,
  TxGroup group,
  Currency currency,
) {
  if (items.isEmpty) return const [];
  String keyOf(TxItem i) => switch (group) {
        TxGroup.none => 'all',
        TxGroup.day => '${i.row.date}',
        TxGroup.week => '${_weekStart(i.row.date)}',
        TxGroup.month =>
          '${i.row.date.year}-${i.row.date.month.toString().padLeft(2, '0')}',
        TxGroup.category => i.row.categoryId ?? '',
      };
  final order = <String>[];
  final byKey = <String, List<TxItem>>{};
  for (final i in items) {
    final k = keyOf(i);
    if (!byKey.containsKey(k)) order.add(k);
    (byKey[k] ??= []).add(i);
  }
  return [
    for (final k in order)
      TxBlock(
        key: k,
        items: byKey[k]!,
        net: _net(byKey[k]!, currency),
        start: switch (group) {
          TxGroup.day => byKey[k]!.first.row.date,
          TxGroup.week => _weekStart(byKey[k]!.first.row.date),
          TxGroup.month => LocalDate(
              byKey[k]!.first.row.date.year,
              byKey[k]!.first.row.date.month,
              1,
            ),
          _ => null,
        },
        categoryId: group == TxGroup.category && k.isNotEmpty ? k : null,
      ),
  ];
}

LocalDate _weekStart(LocalDate d) => d.addDays(1 - d.weekday);

Money _net(List<TxItem> items, Currency currency) {
  var income = Money.zero(currency);
  var expense = Money.zero(currency);
  for (final i in items) {
    income += CategoryFlow.income(i.entry);
    expense += CategoryFlow.spending(i.entry);
  }
  return income - expense;
}

/// The id of each live row's live refund: `original id -> reversal id`, over
/// every live row. A reversal whose original is not in [rows] is left out.
Map<String, String> reversalIndex(Iterable<TransactionRow> rows) {
  final out = <String, String>{};
  for (final r in rows) {
    final original = r.reversesId;
    if (original == null) continue;
    // Two reversals of one original cannot both be live; if a sync produced
    // that, the smallest id is the one shown.
    final existing = out[original];
    if (existing == null || r.id.compareTo(existing) < 0) {
      out[original] = r.id;
    }
  }
  return out;
}

/// The fields that differ between two stored versions of one record, in the
/// order the history lists them. Used to say what a correction changed.
List<DraftField> versionChanges(TransactionRow before, TransactionRow after) {
  String? clean(String? s) {
    final t = s?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  return [
    if (before.amountMinor != after.amountMinor ||
        before.currency != after.currency)
      DraftField.amount,
    if (before.entryType != after.entryType) DraftField.type,
    if (before.accountId != after.accountId) DraftField.account,
    if (before.date != after.date) DraftField.date,
    if (before.categoryId != after.categoryId) DraftField.category,
    if (clean(before.description) != clean(after.description))
      DraftField.description,
  ];
}
