/// The transactions list as data: filters, search, ordering, grouping, totals
/// and the running net, with refunds netting off spending and the reversal
/// index that lets a row say it was refunded.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/transaction_form/transaction_draft.dart';
import 'package:taskflow/src/features/finance/transactions/transactions_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

TransactionRow _row(
  String id, {
  required int minor,
  String type = 'expense',
  String account = 'cash',
  String? category,
  LocalDate? date,
  String? description,
  Currency currency = Currency.pkr,
  String? supersedes,
  String? reverses,
}) =>
    TransactionRow(
      id: id,
      hlc: 'h$id',
      updatedAt: 0,
      lastDeviceId: 'd',
      accountId: account,
      categoryId: category,
      entryType: type,
      amountMinor: minor,
      currency: currency,
      date: date ?? LocalDate(2026, 11, 1),
      description: description,
      supersedesId: supersedes,
      reversesId: reverses,
    );

TxView _build(
  List<TransactionRow> rows, {
  TxFilter filter = const TxFilter(),
  Currency currency = Currency.pkr,
  TxSortColumn sort = TxSortColumn.date,
  bool ascending = false,
  Set<String> receipts = const {},
}) =>
    buildTxView(
      rows: rows,
      filter: filter,
      currency: currency,
      accountNames: const {'cash': 'Cash', 'bank': 'Bank'},
      categoryNames: const {'food': 'Food', 'fuel': 'Fuel', 'pay': 'Salary'},
      withReceipts: receipts,
      reversedIds: reversalIndex(rows),
      sort: sort,
      ascending: ascending,
    );

void main() {
  final rows = [
    _row('a',
        minor: 5000,
        category: 'food',
        description: 'Lunch at Zoe',
        date: LocalDate(2026, 11, 1)),
    _row('b',
        minor: 200000,
        type: 'income',
        category: 'pay',
        description: 'October pay',
        date: LocalDate(2026, 10, 31)),
    _row('c',
        minor: 1500,
        category: 'fuel',
        account: 'bank',
        description: 'Petrol',
        date: LocalDate(2026, 10, 31)),
    _row('d',
        minor: 700,
        category: 'food',
        description: 'tea',
        date: LocalDate(2026, 10, 25)),
  ];

  group('filters', () {
    test('each field narrows the list', () {
      List<String> ids(TxFilter f) =>
          [for (final i in _build(rows, filter: f).items) i.id]..sort();
      expect(ids(const TxFilter()), ['a', 'b', 'c', 'd']);
      expect(ids(const TxFilter(accountId: 'bank')), ['c']);
      expect(ids(const TxFilter(categoryId: 'food')), ['a', 'd']);
      expect(ids(const TxFilter(type: EntryType.income)), ['b']);
      // P17-N4: "no category" is a choice of its own.
      final loose = [
        ...rows,
        _row('e', minor: 300, description: 'Loose'),
        _row('f', minor: 900, type: 'income', description: 'Loose pay'),
      ];
      List<String> looseIds(TxFilter f) =>
          [for (final i in _build(loose, filter: f).items) i.id]..sort();
      expect(looseIds(const TxFilter(uncategorised: true)), ['e', 'f']);
      expect(
        looseIds(
          const TxFilter(uncategorised: true, type: EntryType.expense),
        ),
        ['e'],
      );
      expect(ids(TxFilter(from: LocalDate(2026, 10, 31))), ['a', 'b', 'c']);
      expect(ids(TxFilter(to: LocalDate(2026, 10, 30))), ['d']);
      expect(
        ids(TxFilter(
            from: LocalDate(2026, 10, 31), to: LocalDate(2026, 10, 31))),
        ['b', 'c'],
      );
    });

    test('search matches the description, ignoring case and spaces', () {
      List<String> ids(String t) =>
          [for (final i in _build(rows, filter: TxFilter(text: t)).items) i.id];
      expect(ids('  LUNCH '), ['a']);
      expect(ids('pay'), ['b']);
      expect(ids('nothing like it'), isEmpty);
    });

    test('a search with a percent sign is a literal, not a wildcard', () {
      final tricky = [..._rowsWith('e', description: '50% off')];
      expect(
        [
          for (final i
              in _build(tricky, filter: const TxFilter(text: '50%')).items)
            i.id
        ],
        ['e'],
      );
      expect(
        _build(tricky, filter: const TxFilter(text: '5_%')).items,
        isEmpty,
      );
    });

    test('filters combine', () {
      final v =
          _build(rows, filter: const TxFilter(categoryId: 'food', text: 'tea'));
      expect([for (final i in v.items) i.id], ['d']);
    });

    test('isActive ignores the currency and cleared() keeps it', () {
      expect(const TxFilter(currency: Currency.usd).isActive, isFalse);
      expect(const TxFilter(text: ' ').isActive, isFalse);
      expect(const TxFilter(text: 'x').isActive, isTrue);
      final c =
          const TxFilter(accountId: 'a', currency: Currency.usd).cleared();
      expect(c.isActive, isFalse);
      expect(c.currency, Currency.usd);
    });

    test('rows of another currency are never mixed in', () {
      final mixed = [
        ...rows,
        _row('u', minor: 999, currency: Currency.usd, description: 'USD lunch'),
      ];
      expect(_build(mixed).items.map((i) => i.id), isNot(contains('u')));
      final usd = _build(mixed, currency: Currency.usd);
      expect([for (final i in usd.items) i.id], ['u']);
      expect(usd.expense, const Money(999, Currency.usd));
    });

    test('no transactions vs no matches', () {
      expect(_build(const []).hasNone, isTrue);
      expect(_build(const []).hasNoMatches, isFalse);
      final none = _build(rows, filter: const TxFilter(text: 'zzz'));
      expect(none.hasNone, isFalse);
      expect(none.hasNoMatches, isTrue);
      expect(none.totalBeforeFilter, 4);
    });
  });

  group('totals', () {
    test('income, expense and net of the rows shown', () {
      final v = _build(rows);
      expect(v.income, const Money(200000, Currency.pkr));
      expect(v.expense, const Money(7200, Currency.pkr));
      expect(v.net, const Money(192800, Currency.pkr));
    });

    test('totals follow the filter', () {
      final v = _build(rows, filter: const TxFilter(categoryId: 'food'));
      expect(v.expense, const Money(5700, Currency.pkr));
      expect(v.income, const Money(0, Currency.pkr));
    });

    test('a refund lowers spending instead of counting as income', () {
      final refunded = [
        _row('x', minor: 10000, description: 'Shoes'),
        _row('y',
            minor: 10000, type: 'income', reverses: 'x', description: 'Refund'),
      ];
      final v = _build(refunded);
      expect(v.expense, const Money(0, Currency.pkr));
      expect(v.income, const Money(0, Currency.pkr));
      expect(v.net, const Money(0, Currency.pkr));
    });
  });

  group('ordering and the running net', () {
    test('default: newest first, ties by id', () {
      final v = _build(rows);
      expect([for (final i in v.items) i.id], ['a', 'c', 'b', 'd']);
    });

    test('amount sorts by signed value', () {
      List<String> ids(bool asc) => [
            for (final i
                in _build(rows, sort: TxSortColumn.amount, ascending: asc)
                    .items)
              i.id,
          ];
      // signed: a -50.00, b +2000.00, c -15.00, d -7.00
      expect(ids(true), ['a', 'c', 'd', 'b']);
      expect(ids(false), ['b', 'd', 'c', 'a']);
    });

    test('description, account and category sort case-insensitively', () {
      List<String> ids(TxSortColumn c) =>
          [for (final i in _build(rows, sort: c, ascending: true).items) i.id];
      expect(ids(TxSortColumn.description), ['a', 'b', 'c', 'd']);
      expect(ids(TxSortColumn.account).first, 'c'); // Bank before Cash
      expect(ids(TxSortColumn.account).last, anyOf('a', 'b', 'd'));
      expect(ids(TxSortColumn.category).first, anyOf('a', 'd'));
    });

    test('the running net is the cumulative net in date order', () {
      final v = _build(rows);
      // d (-7.00), then b (+2000.00) and c (-15.00) on the same day by id,
      // then a (-50.00).
      expect(v.running['d'], const Money(-700, Currency.pkr));
      expect(v.running['b'], const Money(199300, Currency.pkr));
      expect(v.running['c'], const Money(197800, Currency.pkr));
      expect(v.running['a'], const Money(192800, Currency.pkr));
    });

    test('the running net does not change when the sort does', () {
      final a = _build(rows).running;
      final b =
          _build(rows, sort: TxSortColumn.amount, ascending: true).running;
      expect(b, a);
    });
  });

  group('grouping', () {
    final spread = [
      _row('1', minor: 100, date: LocalDate(2026, 11, 2), category: 'food'),
      _row('2', minor: 200, date: LocalDate(2026, 11, 2), category: 'fuel'),
      _row('3', minor: 300, date: LocalDate(2026, 10, 31)),
      _row('4',
          minor: 400,
          type: 'income',
          date: LocalDate(2026, 10, 29),
          category: 'pay'),
    ];

    test('by day: blocks in list order, each with its net', () {
      final v = _build(spread);
      final blocks = groupTxItems(v.items, TxGroup.day, Currency.pkr);
      expect([for (final b in blocks) b.key],
          ['2026-11-02', '2026-10-31', '2026-10-29']);
      expect(blocks.first.net, const Money(-300, Currency.pkr));
      expect(blocks.last.net, const Money(400, Currency.pkr));
      expect(blocks.first.start, LocalDate(2026, 11, 2));
    });

    test('by week: weeks start on Monday', () {
      final blocks =
          groupTxItems(_build(spread).items, TxGroup.week, Currency.pkr);
      // 2026-11-02 is a Monday; 10-31 and 10-29 are in the week of 10-26.
      expect([for (final b in blocks) b.start],
          [LocalDate(2026, 11, 2), LocalDate(2026, 10, 26)]);
      expect(blocks.last.items, hasLength(2));
    });

    test('by month', () {
      final blocks =
          groupTxItems(_build(spread).items, TxGroup.month, Currency.pkr);
      expect([for (final b in blocks) b.key], ['2026-11', '2026-10']);
      expect(blocks.first.start, LocalDate(2026, 11, 1));
    });

    test('by category keeps the uncategorised ones together', () {
      final blocks =
          groupTxItems(_build(spread).items, TxGroup.category, Currency.pkr);
      expect(
        {for (final b in blocks) b.categoryId},
        {'food', 'fuel', 'pay', null},
      );
    });

    test('no grouping is one block; nothing is none', () {
      final v = _build(spread);
      expect(groupTxItems(v.items, TxGroup.none, Currency.pkr), hasLength(1));
      expect(groupTxItems(const [], TxGroup.day, Currency.pkr), isEmpty);
    });
  });

  group('marks', () {
    test('edited, refund, refunded and receipt', () {
      final all = [
        _row('o', minor: 100, description: 'orig'),
        _row('c1', minor: 200, supersedes: 'o', description: 'fixed'),
        _row('p', minor: 500, description: 'bought'),
        _row('r', minor: 500, type: 'income', reverses: 'p'),
      ];
      final v = _build(all, receipts: {'p'});
      TxItem item(String id) => v.items.firstWhere((i) => i.id == id);
      expect(item('c1').edited, isTrue);
      expect(item('o').edited, isFalse);
      expect(item('p').isReversed, isTrue);
      expect(item('p').reversedBy, 'r');
      expect(item('p').hasReceipt, isTrue);
      expect(item('r').isReversal, isTrue);
      expect(item('r').isReversed, isFalse);
    });

    test('a filter cannot hide that a row was refunded', () {
      final all = [
        _row('p', minor: 500, category: 'food', description: 'bought'),
        _row('r', minor: 500, type: 'income', reverses: 'p'),
      ];
      final v = _build(all, filter: const TxFilter(categoryId: 'food'));
      expect([for (final i in v.items) i.id], ['p']);
      expect(v.items.single.isReversed, isTrue);
    });

    test(
        'reversalIndex ignores a reversal with no original and keeps the '
        'smallest id of two', () {
      final index = reversalIndex([
        _row('r2', minor: 1, reverses: 'p'),
        _row('r1', minor: 1, reverses: 'p'),
        _row('plain', minor: 1),
      ]);
      expect(index, {'p': 'r1'});
    });
  });

  group('versionChanges', () {
    test('lists exactly the fields that differ', () {
      final a = _row('a', minor: 5000, category: 'food', description: 'Lunch');
      final b = _row('b',
          minor: 6000,
          category: 'food',
          description: ' Lunch ',
          supersedes: 'a');
      expect(versionChanges(a, b), [DraftField.amount]);
      final c = _row('c',
          minor: 5000,
          type: 'income',
          account: 'bank',
          category: 'pay',
          description: null,
          date: LocalDate(2026, 10, 1));
      expect(versionChanges(a, c), [
        DraftField.type,
        DraftField.account,
        DraftField.date,
        DraftField.category,
        DraftField.description,
      ]);
    });
  });
}

List<TransactionRow> _rowsWith(String id, {required String description}) =>
    [_row(id, minor: 100, description: description)];
