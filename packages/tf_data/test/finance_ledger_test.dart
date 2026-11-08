/// The core finance repositories (P6-T04): accounts, categories, transactions
/// and transfers over schema v8, and the read model that is the only builder
/// of the domain `Ledger`.
///
/// The ledger acceptance list of the plan (section 3.5) and the money rules of
/// the audit (DECISIONS, "Money ledger") are asserted here against real SQLite:
/// a second live reversal is refused, a record with a live reversal cannot be
/// voided or corrected, a reversal of a reversal is refused, a voided record
/// cannot be corrected, and a correction writes exactly one row.
library;

import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

const pkr = Currency.pkr;
Money rs(int minor) => Money(minor, pkr);
final d1 = LocalDate(2026, 3, 1);
final d2 = LocalDate(2026, 3, 2);
final d3 = LocalDate(2026, 3, 3);

Matcher violates(LedgerRule rule) => throwsA(
      isA<LedgerRuleViolation>().having((e) => e.rule, 'rule', rule),
    );

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late TombstoneService tombstones;
  late AccountRepository accounts;
  late FinanceCategoryRepository categories;
  late TransactionRepository txs;
  late TransferRepository transfers;
  late LedgerReadModel ledger;

  setUp(() async {
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    tombstones = TombstoneService(db, f.sync);
    accounts = AccountRepository(db, f.sync, tombstones);
    categories = FinanceCategoryRepository(db, f.sync, tombstones);
    txs = TransactionRepository(db, f.sync);
    transfers = TransferRepository(db, f.sync);
    ledger = LedgerReadModel(db);
  });
  tearDown(() => db.close());

  Future<AccountRow> cash([int opening = 100000, String name = 'Cash']) =>
      accounts.create(name: name, kind: 'cash', openingBalance: rs(opening));

  Future<Money> balance(String accountId) async {
    final r = await ledger.balanceOf(accountId);
    return (r as Balance).money;
  }

  Future<Object?> one(String sql) async =>
      (await db.customSelect(sql).getSingle()).data.values.first;

  Future<List<Map<String, Object?>>> moneyColumns(String table) async => [
        for (final r
            in await db.customSelect('SELECT * FROM $table ORDER BY id').get())
          {
            'id': r.data['id'],
            for (final c in ledgerImmutableColumns[table]!) c: r.data[c],
          },
      ];

  group('accounts', () {
    test('create, list, update, archive; the position follows', () async {
      final a = await cash(5000, ' Cash ');
      final b = await accounts.create(
          name: 'Bank', kind: 'bank', openingBalance: rs(0), icon: 'bank');
      expect(a.name, 'Cash');
      expect([a.position, b.position], [0, 1]);
      expect(b.icon, 'bank');
      expect((await accounts.list()).map((r) => r.id), [a.id, b.id]);

      final renamed = await accounts.update(a.id,
          name: const Value('Wallet'), colour: const Value('#00ff00'));
      expect(renamed.name, 'Wallet');
      expect(renamed.colour, '#00ff00');
      expect(renamed.hlc.compareTo(a.hlc), greaterThan(0));

      await accounts.archive(a.id);
      expect((await accounts.list(includeArchived: false)).map((r) => r.id),
          [b.id]);
      await accounts.unarchive(a.id);
      expect(await accounts.list(), hasLength(2));
    });

    test('blank names, unknown kinds and negative positions are refused',
        () async {
      await expectLater(
          accounts.create(name: ' ', kind: 'cash', openingBalance: rs(0)),
          throwsArgumentError);
      await expectLater(
          accounts.create(name: 'x', kind: 'crypto', openingBalance: rs(0)),
          throwsArgumentError);
      final a = await cash();
      await expectLater(accounts.update(a.id, position: const Value(-1)),
          throwsArgumentError);
      await expectLater(accounts.update('nope', name: const Value('x')),
          violates(LedgerRule.unknownAccount));
    });

    test('the opening balance and the currency lock once the account has rows',
        () async {
      final a = await cash(1000);
      expect(
          (await accounts.setOpeningBalance(a.id, rs(2000)))
              .openingBalanceMinor,
          2000);
      expect((await accounts.setCurrency(a.id, Currency.usd)).currency,
          Currency.usd);
      await accounts.setCurrency(a.id, pkr);
      await expectLater(
          accounts.setOpeningBalance(a.id, const Money(5, Currency.usd)),
          violates(LedgerRule.currencyMismatch));

      await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      await expectLater(accounts.setOpeningBalance(a.id, rs(9)),
          violates(LedgerRule.accountInUse));
      await expectLater(accounts.setCurrency(a.id, Currency.usd),
          violates(LedgerRule.accountInUse));
      // The documented way to move a balance afterwards.
      await txs.createAdjustment(
          accountId: a.id, delta: rs(-300), date: d2, reason: 'recount');
      expect(await balance(a.id), rs(2000 - 100 - 300));
      await txs.createAdjustment(
          accountId: a.id, delta: rs(50), date: d3, reason: 'found it');
      expect(await balance(a.id), rs(2000 - 100 - 300 + 50));
      await expectLater(
          txs.createAdjustment(
              accountId: a.id, delta: rs(0), date: d3, reason: 'x'),
          violates(LedgerRule.invalid));
      await expectLater(
          txs.createAdjustment(
              accountId: a.id, delta: rs(1), date: d3, reason: ' '),
          throwsArgumentError);
    });

    test('delete: refused while ANY ledger row names it, even a voided one',
        () async {
      final a = await cash();
      final b = await cash(0, 'Other');
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(10), date: d1);
      await expectLater(
          accounts.delete(a.id), throwsA(isA<DeleteRestrictedException>()));
      await txs.voidRecord(t.id, reason: 'dup');
      await expectLater(
          accounts.delete(a.id), throwsA(isA<DeleteRestrictedException>()),
          reason: 'the audit row still needs its account');
      expect(await accounts.rowCount(a.id), 1);

      // No rows: deletable, undoable.
      final counts = await accounts.delete(b.id);
      expect(await accounts.find(b.id), isNull);
      await accounts.restore(b.id, expectedHlc: counts.deleteHlc!);
      expect(await accounts.find(b.id), isNotNull);
    });

    test('every write is stamped and captured for sync', () async {
      final a = await cash();
      final before = (await one(
              "SELECT hlc FROM sync_field_clock WHERE entity_table = 'accounts' "
              "AND row_id = '${a.id}' AND column_name = 'name'"))
          .toString();
      await accounts.update(a.id, name: const Value('Renamed'));
      final after = (await one(
              "SELECT hlc FROM sync_field_clock WHERE entity_table = 'accounts' "
              "AND row_id = '${a.id}' AND column_name = 'name'"))
          .toString();
      expect(after.compareTo(before), greaterThan(0));
      expect(
          await one("SELECT COUNT(*) FROM sync_outbox WHERE entity_table = "
              "'accounts' AND row_id = '${a.id}'"),
          greaterThanOrEqualTo(1));
    });
  });

  group('finance categories', () {
    test('defaults are deterministic rows, written once, never resurrected',
        () async {
      final n = await categories.ensureDefaults();
      expect(n, builtinFinanceCategories.length);
      expect(await categories.ensureDefaults(), 0);

      // Another device derives the same ids.
      final other = openTestDatabase();
      addTearDown(other.close);
      final of = Fixture(other);
      await of.installDevice();
      await FinanceCategoryRepository(
              other, of.sync, TombstoneService(other, of.sync))
          .ensureDefaults();
      Future<List<String>> ids(TaskFlowDatabase d) async => [
            for (final r in await d
                .customSelect('SELECT id FROM finance_categories ORDER BY id')
                .get())
              r.read<String>('id'),
          ];
      expect(await ids(db), await ids(other));

      final groceries = (await categories.list(kind: 'expense'))
          .firstWhere((c) => c.name == 'Groceries');
      expect(groceries.id, builtinFinanceCategoryId('Groceries', 'expense'));
      await categories.delete(groceries.id);
      expect(await categories.ensureDefaults(), 0,
          reason: 'a deleted default stays deleted');
      expect(
          (await categories.list()).any((c) => c.id == groceries.id), isFalse);
    });

    test(
        'create, rename, name clash, delete refused while a transaction uses it',
        () async {
      final food = await categories.create(name: 'Food', kind: 'expense');
      await expectLater(categories.create(name: 'food', kind: 'expense'),
          throwsArgumentError);
      await categories.create(name: 'Food', kind: 'income'); // other kind: ok
      expect((await categories.update(food.id, name: const Value('Eats'))).name,
          'Eats');
      await expectLater(
          categories.create(name: 'x', kind: 'both'), throwsArgumentError);

      final a = await cash();
      await txs.create(
          accountId: a.id,
          type: EntryType.expense,
          amount: rs(10),
          date: d1,
          categoryId: food.id);
      await expectLater(categories.delete(food.id),
          throwsA(isA<DeleteRestrictedException>()));
      final unused = await categories.create(name: 'Unused', kind: 'expense');
      await categories.delete(unused.id);
      expect(await categories.find(unused.id), isNull);
    });
  });

  group('transactions: create', () {
    test('balance_reconciles: opening plus income minus expense', () async {
      final a = await cash(100000);
      await txs.create(
          accountId: a.id,
          type: EntryType.expense,
          amount: rs(25050),
          date: d1);
      await txs.create(
          accountId: a.id, type: EntryType.income, amount: rs(10000), date: d2);
      expect(await balance(a.id), rs(100000 - 25050 + 10000));
      final s = await ledger.snapshot();
      expect(s.ledger.netWorth(pkr), rs(84950));
      expect(s.isComplete, isTrue);
    });

    test(
        'refuses a zero or negative amount, a missing account or category, '
        'another currency', () async {
      final a = await cash();
      await expectLater(
          txs.create(
              accountId: a.id,
              type: EntryType.expense,
              amount: rs(0),
              date: d1),
          violates(LedgerRule.invalid));
      await expectLater(
          txs.create(
              accountId: a.id,
              type: EntryType.expense,
              amount: rs(-5),
              date: d1),
          violates(LedgerRule.invalid));
      await expectLater(
          txs.create(
              accountId: 'ghost',
              type: EntryType.expense,
              amount: rs(5),
              date: d1),
          violates(LedgerRule.unknownAccount));
      await expectLater(
          txs.create(
              accountId: a.id,
              type: EntryType.expense,
              amount: const Money(5, Currency.usd),
              date: d1),
          violates(LedgerRule.currencyMismatch));
      await expectLater(
          txs.create(
              accountId: a.id,
              type: EntryType.expense,
              amount: rs(5),
              date: d1,
              categoryId: 'no-category'),
          violates(LedgerRule.unknownCategory));
      expect(await one('SELECT COUNT(*) FROM transactions'), 0,
          reason: 'nothing was stored by any refused write');
    });
  });

  group('transactions: correct', () {
    test('writes one new row, marks the original, balance uses the new one',
        () async {
      final a = await cash(1000);
      final t = await txs.create(
          accountId: a.id,
          type: EntryType.expense,
          amount: rs(100),
          date: d1,
          description: 'lunch');
      final c = await txs.correct(t.id, amount: rs(150));
      expect(c.supersedesId, t.id);
      expect(c.description, 'lunch');
      expect(await one('SELECT COUNT(*) FROM transactions'), 2);
      final original = (await txs.find(t.id))!;
      expect(original.supersededById, c.id);
      expect(original.amountMinor, 100, reason: 'the original is untouched');
      expect(await balance(a.id), rs(850));
      expect((await txs.listLive()).map((r) => r.id), [c.id]);
      expect((await txs.audit()).map((r) => r.id), [t.id]);
    });

    test('correction_chain_depth_5: only the newest counts, history in order',
        () async {
      final a = await cash(0);
      final first = await txs.create(
          accountId: a.id, type: EntryType.income, amount: rs(100), date: d1);
      var current = first;
      for (var i = 1; i <= 5; i++) {
        current = await txs.correct(current.id, amount: rs(100 + i * 10));
      }
      expect(await balance(a.id), rs(150));
      final history = await txs.history(current.id);
      expect(history, hasLength(6));
      expect(history.first.id, first.id);
      expect(history.last.id, current.id);
      expect(history.map((r) => r.amountMinor), [100, 110, 120, 130, 140, 150]);
      expect((await txs.history(first.id)).map((r) => r.id),
          history.map((r) => r.id));
      expect(await txs.audit(), hasLength(5));
    });

    test(
        'changing the account moves the effect; needs a live same-currency '
        'account', () async {
      final a = await cash(1000);
      final b = await cash(0, 'B');
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      await expectLater(txs.correct(t.id, accountId: 'ghost'),
          violates(LedgerRule.unknownAccount));
      final usd = await accounts.create(
          name: 'USD',
          kind: 'bank',
          openingBalance: const Money(0, Currency.usd));
      await expectLater(txs.correct(t.id, accountId: usd.id),
          violates(LedgerRule.currencyMismatch));
      final c =
          await txs.correct(t.id, accountId: b.id, type: EntryType.income);
      expect(c.accountId, b.id);
      expect(await balance(a.id), rs(1000));
      expect(await balance(b.id), rs(100));
    });

    test(
        'refuses a voided record, an already corrected one, a no-op, and a '
        'record with a live reversal', () async {
      final a = await cash();
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      await expectLater(txs.correct(t.id), violates(LedgerRule.noChange));
      await expectLater(txs.correct(t.id, amount: rs(100), date: d1),
          violates(LedgerRule.noChange));
      await txs.voidRecord(t.id);
      await expectLater(
          txs.correct(t.id, amount: rs(5)), violates(LedgerRule.voided));
      await txs.unvoid(t.id);
      final c = await txs.correct(t.id, amount: rs(120));
      await expectLater(
          txs.correct(t.id, amount: rs(5)), violates(LedgerRule.superseded));
      await expectLater(
          txs.correct('ghost', amount: rs(5)), violates(LedgerRule.notFound));

      final r = await txs.reverse(c.id, on: d2);
      await expectLater(txs.correct(c.id, amount: rs(5)),
          violates(LedgerRule.hasLiveReversal));
      // Correcting the reversal itself is fine: its reverses link carries over.
      final r2 = await txs.correct(r.id, date: d3);
      expect(r2.reversesId, c.id);
      expect(await balance(a.id), rs(100000 - 120 + 120));
    });

    test('receipts follow a correction to the new row', () async {
      final a = await cash();
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      final sha = 'ab' * 32;
      final file = await f.insert(
          'files',
          {
            'sha256': sha,
            'size_bytes': 3,
            'mime_type': 'image/png',
            'storage_key': 'ab/$sha',
          },
          id: storedFileId(sha));
      await f.insert(
          'transaction_receipts',
          {
            'transaction_id': t.id,
            'file_id': file,
          },
          id: transactionReceiptId(t.id, file));
      final c = await txs.correct(t.id, amount: rs(110));
      final links = await db
          .customSelect('SELECT transaction_id FROM transaction_receipts '
              'WHERE deleted_at IS NULL ORDER BY transaction_id')
          .get();
      expect({for (final l in links) l.read<String>('transaction_id')},
          {t.id, c.id});
    });
  });

  group('transactions: reverse', () {
    test('reversal_nets_to_zero and reverse_is_not_correct', () async {
      final a = await cash(1000);
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(300), date: d1);
      expect(await balance(a.id), rs(700));
      final r = await txs.reverse(t.id, on: d2);
      expect(r.reversesId, t.id);
      expect(r.entryType, 'income');
      expect(r.amountMinor, 300);
      expect(await balance(a.id), rs(1000));
      final original = (await txs.find(t.id))!;
      expect(original.supersededById, isNull,
          reason: 'a reversed row is not corrected');
      expect((await txs.listLive()).map((x) => x.id).toSet(), {t.id, r.id},
          reason: 'both stay visible and both count');
      expect((await txs.reversalOf(t.id))!.id, r.id);
    });

    test('a second live reversal is refused', () async {
      final a = await cash();
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(300), date: d1);
      final r = await txs.reverse(t.id, on: d2);
      await expectLater(
          txs.reverse(t.id, on: d3), violates(LedgerRule.alreadyReversed));
      expect(await one('SELECT COUNT(*) FROM transactions'), 2);
      // Once the reversal is voided the record can be reversed again.
      await txs.voidRecord(r.id);
      final again = await txs.reverse(t.id, on: d3);
      expect(again.reversesId, t.id);
      expect(await balance(a.id), rs(100000));
    });

    test('reversing a reversal, a voided or a corrected record is refused',
        () async {
      final a = await cash();
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(300), date: d1);
      final r = await txs.reverse(t.id, on: d2);
      await expectLater(
          txs.reverse(r.id, on: d3), violates(LedgerRule.reversalOfReversal));

      final v = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(5), date: d1);
      await txs.voidRecord(v.id);
      await expectLater(txs.reverse(v.id, on: d2), violates(LedgerRule.voided));

      final c0 = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(5), date: d1);
      await txs.correct(c0.id, amount: rs(6));
      await expectLater(
          txs.reverse(c0.id, on: d2), violates(LedgerRule.superseded));
      expect(await one('SELECT COUNT(*) FROM transactions'), 5);
    });
  });

  group('transactions: void', () {
    test('void_excluded_everywhere and void_retained_in_audit', () async {
      final a = await cash(1000);
      final t = await txs.create(
          accountId: a.id,
          type: EntryType.expense,
          amount: rs(300),
          date: d1,
          categoryId: (await categories.create(name: 'F', kind: 'expense')).id);
      await txs.voidRecord(t.id, reason: 'duplicate');
      expect(await balance(a.id), rs(1000));
      final s = await ledger.snapshot();
      expect(s.ledger.spendByCategory(d1, d3, pkr), isEmpty);
      expect(s.ledger.totals(d1, d3, pkr).expense, rs(0));
      expect(await txs.listLive(), isEmpty);
      final audit = await txs.audit();
      expect(audit.single.id, t.id);
      expect(audit.single.voidReason, 'duplicate');
      expect(audit.single.voidedAt, isNotNull);
      // Voiding twice changes nothing.
      final hlc = (await txs.find(t.id))!.hlc;
      await txs.voidRecord(t.id);
      expect((await txs.find(t.id))!.hlc, hlc);
    });

    test('a record with a live reversal cannot be voided; its reversal can',
        () async {
      final a = await cash(1000);
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(300), date: d1);
      final r = await txs.reverse(t.id, on: d2);
      await expectLater(
          txs.voidRecord(t.id), violates(LedgerRule.hasLiveReversal));
      expect((await txs.find(t.id))!.voidedAt, isNull);
      await txs.voidRecord(r.id);
      await txs.voidRecord(t.id);
      expect(await balance(a.id), rs(1000));
    });

    test('a corrected original cannot be voided; unvoid restores', () async {
      final a = await cash(1000);
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(300), date: d1);
      final c = await txs.correct(t.id, amount: rs(310));
      await expectLater(txs.voidRecord(t.id), violates(LedgerRule.superseded));
      await txs.voidRecord(c.id);
      expect(await balance(a.id), rs(1000));
      final back = await txs.unvoid(c.id);
      expect(back.voidedAt, isNull);
      expect(back.voidReason, isNull);
      expect(await balance(a.id), rs(690));
    });

    test(
        'unvoiding a reversal is refused when it would count against nothing '
        'or beside another', () async {
      final a = await cash(1000);
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(300), date: d1);
      final r1 = await txs.reverse(t.id, on: d2);
      await txs.voidRecord(r1.id);
      final r2 = await txs.reverse(t.id, on: d3);
      await expectLater(
          txs.unvoid(r1.id), violates(LedgerRule.alreadyReversed));
      await txs.voidRecord(r2.id);
      await txs.voidRecord(t.id);
      await expectLater(txs.unvoid(r1.id), violates(LedgerRule.reversalOrphan));
      expect((await txs.find(r1.id))!.voidedAt, isNotNull);
      expect(await balance(a.id), rs(1000));
    });
  });

  group('transactions: annotations', () {
    test('annotation edits write zero supersession rows', () async {
      final a = await cash();
      final cat = await categories.create(name: 'Food', kind: 'expense');
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      final u = await txs.updateAnnotations(t.id,
          description: const Value('lunch'), categoryId: Value(cat.id));
      expect(u.description, 'lunch');
      expect(u.categoryId, cat.id);
      expect(u.supersedesId, isNull);
      expect(u.supersededById, isNull);
      expect(await one('SELECT COUNT(*) FROM transactions'), 1);
      expect(u.hlc.compareTo(t.hlc), greaterThan(0));
      await txs.updateAnnotations(t.id, categoryId: const Value(null));
      expect((await txs.find(t.id))!.categoryId, isNull);
      await expectLater(
          txs.updateAnnotations(t.id, categoryId: const Value('ghost')),
          violates(LedgerRule.unknownCategory));
    });

    test('only current rows take annotation edits', () async {
      final a = await cash();
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      final c = await txs.correct(t.id, amount: rs(110));
      await expectLater(
          txs.updateAnnotations(t.id, description: const Value('x')),
          violates(LedgerRule.notCurrent));
      await txs.voidRecord(c.id);
      await expectLater(
          txs.updateAnnotations(c.id, description: const Value('x')),
          violates(LedgerRule.notCurrent));
    });

    test('bulk recategorise: one clock, no supersession, all or nothing',
        () async {
      final a = await cash();
      final cat = await categories.create(name: 'Food', kind: 'expense');
      final ids = [
        for (var i = 0; i < 4; i++)
          (await txs.create(
                  accountId: a.id,
                  type: EntryType.expense,
                  amount: rs(10 + i),
                  date: d1))
              .id,
      ];
      await txs.bulkRecategorise(ids, cat.id);
      final rows = [for (final id in ids) (await txs.find(id))!];
      expect(rows.every((r) => r.categoryId == cat.id), isTrue);
      expect(rows.map((r) => r.hlc).toSet(), hasLength(1),
          reason: 'one clock reading for the batch');
      expect(await one('SELECT COUNT(*) FROM transactions'), 4);

      await txs.voidRecord(ids.last);
      final before = canonicalJson(await db.dumpAll());
      await expectLater(
          txs.bulkRecategorise(ids, null), violates(LedgerRule.notCurrent));
      expect(canonicalJson(await db.dumpAll()), before,
          reason: 'a refused batch changes nothing');
    });
  });

  group('transactions: the ledger is never mutated', () {
    test(
        'every public operation leaves the money columns of existing rows '
        'byte-identical', () async {
      final a = await cash(5000);
      final b = await cash(0, 'B');
      final cat = await categories.create(name: 'Food', kind: 'expense');
      final t1 = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      final t2 = await txs.create(
          accountId: a.id, type: EntryType.income, amount: rs(40), date: d1);
      final t3 = await txs.create(
          accountId: b.id, type: EntryType.expense, amount: rs(7), date: d2);
      final snapshot = await moneyColumns('transactions');

      final c = await txs.correct(t1.id, amount: rs(120), accountId: b.id);
      await txs.reverse(t2.id, on: d2);
      await txs.voidRecord(t3.id, reason: 'x');
      await txs.unvoid(t3.id);
      await txs.updateAnnotations(c.id, description: const Value('d'));
      await txs.bulkRecategorise([c.id, t3.id], cat.id);
      await txs.voidRecord(t3.id);

      final after = await moneyColumns('transactions');
      for (final row in snapshot) {
        expect(after.firstWhere((a) => a['id'] == row['id']), row,
            reason: 'a pre-existing row changed');
      }
      // The correction wrote exactly one row, and the only change to the
      // original is its link.
      expect(after, hasLength(snapshot.length + 2));
      final orig = (await txs.find(t1.id))!;
      expect(orig.supersededById, c.id);
      expect(orig.amountMinor, 100);
    });

    test('the database itself refuses an in-place change', () async {
      final a = await cash();
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      final stamp = f.sync.stamp();
      await expectLater(
        db.customStatement(
            'UPDATE transactions SET amount_minor = 1, hlc = ? WHERE id = ?',
            [stamp.hlcSql, t.id]),
        throwsA(anything),
      );
      await expectLater(
        db.customStatement(
            'UPDATE transactions SET deleted_at = 1, hlc = ? WHERE id = ?',
            [f.sync.stamp().hlcSql, t.id]),
        throwsA(anything),
        reason: 'a ledger row is voided, never deleted',
      );
      await expectLater(
          tombstones.softDelete('transactions', t.id), throwsA(anything));
      expect((await txs.find(t.id))!.amountMinor, 100);
    });
  });

  group('atomic multi-row writes', () {
    Future<void> boom(String table, String column) => db.customStatement(
        'CREATE TEMP TRIGGER boom BEFORE UPDATE OF $column ON $table '
        "BEGIN SELECT RAISE(ABORT, 'injected failure'); END");

    test('a correction that fails on its second write leaves zero rows',
        () async {
      final a = await cash();
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      final before = canonicalJson(await db.dumpAll());
      await boom('transactions', 'superseded_by_id');
      await expectLater(txs.correct(t.id, amount: rs(5)), throwsA(anything));
      expect(canonicalJson(await db.dumpAll()), before);
      expect(
          await one('SELECT COUNT(*) FROM sync_outbox WHERE row_id = '
              "(SELECT id FROM transactions LIMIT 1) AND entity_table = "
              "'transactions'"),
          1);
    });

    test(
        'a transfer correction that fails on its second write leaves zero rows',
        () async {
      final a = await cash();
      final b = await cash(0, 'B');
      final w = await transfers.create(
          fromAccountId: a.id, toAccountId: b.id, amount: rs(10), date: d1);
      final before = canonicalJson(await db.dumpAll());
      await boom('transfers', 'superseded_by_id');
      await expectLater(
          transfers.correct(w.row.id, amount: rs(5)), throwsA(anything));
      expect(canonicalJson(await db.dumpAll()), before);
    });
  });

  group('fork_resolution', () {
    // Two devices corrected the same record offline. The rows below are what
    // the sync store leaves after the merge: both replacements, and the
    // original pointing at the later one.
    Future<({String original, String loser, String winner})> fork(
        AccountRow a) async {
      final t = await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(100), date: d1);
      Future<String> replacement(int amount) => f.insert('transactions', {
            'account_id': a.id,
            'entry_type': 'expense',
            'amount_minor': amount,
            'currency': 'PKR',
            'date': '2026-03-01',
            'supersedes_id': t.id,
          });
      final loser = await replacement(150);
      final winner = await replacement(200);
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE transactions SET superseded_by_id = ? WHERE id = ?',
          [winner, t.id]));
      return (original: t.id, loser: loser, winner: winner);
    }

    test(
        'the pointed-at replacement counts; the other is retained, not counted',
        () async {
      final a = await cash(1000);
      final k = await fork(a);
      expect(await balance(a.id), rs(800));
      final s = await ledger.snapshot();
      expect(s.forkLosers, {k.loser});
      expect((await txs.listLive()).map((r) => r.id), [k.winner]);
      expect(
          (await txs.audit()).map((r) => r.id).toSet(), {k.original, k.loser});
      final history = await txs.history(k.original);
      expect(history.map((r) => r.id), [k.original, k.winner, k.loser],
          reason: 'both replacements are kept, the winner first');
    });

    test('a descendant of the loser is dead too; the loser cannot be used',
        () async {
      final a = await cash(1000);
      final k = await fork(a);
      // Correcting the loser would add a second live version of the record.
      await expectLater(
          txs.correct(k.loser, amount: rs(1)), violates(LedgerRule.superseded));
      await expectLater(
          txs.reverse(k.loser, on: d2), violates(LedgerRule.superseded));
      await expectLater(
          txs.voidRecord(k.loser), violates(LedgerRule.superseded));
      final child = await f.insert('transactions', {
        'account_id': a.id,
        'entry_type': 'expense',
        'amount_minor': 999,
        'currency': 'PKR',
        'date': '2026-03-01',
        'supersedes_id': k.loser,
      });
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE transactions SET superseded_by_id = ? WHERE id = ?',
          [child, k.loser]));
      expect(await balance(a.id), rs(800));
      expect((await ledger.snapshot()).forkLosers, {k.loser, child});
    });

    test('deadRows is a pure function of the links', () {
      ({String id, String? supersedesId, String? supersededById}) l(
              String id, String? s, String? by) =>
          (id: id, supersedesId: s, supersededById: by);
      expect(deadRows([l('a', null, 'b'), l('b', 'a', null)]), isEmpty);
      expect(
          deadRows([l('a', null, 'b'), l('b', 'a', null), l('c', 'a', null)]),
          {'c': 'b'});
      expect(
          deadRows([
            l('a', null, 'b'),
            l('b', 'a', null),
            l('c', 'a', 'd'),
            l('d', 'c', null)
          ]),
          {'c': 'b', 'd': 'c'});
      // A parent that has not arrived leaves the row alive; a loop cannot hang.
      expect(deadRows([l('x', 'missing', null)]), isEmpty);
      expect(deadRows([l('p', 'q', 'q'), l('q', 'p', 'p')]),
          isA<Map<String, String>>());
    });
  });

  group('transfers', () {
    test('moves two balances with one row; the fee is charged separately',
        () async {
      final a = await cash(10000);
      final b = await cash(500, 'B');
      final bank = await cash(100, 'Bank');
      final w = await transfers.create(
        fromAccountId: a.id,
        toAccountId: b.id,
        amount: rs(3000),
        fee: rs(25),
        feeAccountId: bank.id,
        date: d1,
      );
      expect(w.warnings, isEmpty);
      expect(await balance(a.id), rs(7000));
      expect(await balance(b.id), rs(3500));
      expect(await balance(bank.id), rs(75));
      expect(await one('SELECT COUNT(*) FROM transfers'), 1);

      // The fee defaults to the source account.
      final w2 = await transfers.create(
          fromAccountId: a.id,
          toAccountId: b.id,
          amount: rs(100),
          fee: rs(5),
          date: d2);
      expect(w2.row.feeAccountId, isNull);
      expect(await balance(a.id), rs(7000 - 100 - 5));
    });

    test(
        'refuses the same account twice, a non-positive amount, another '
        'currency, a missing account', () async {
      final a = await cash();
      final b = await cash(0, 'B');
      final usd = await accounts.create(
          name: 'USD',
          kind: 'bank',
          openingBalance: const Money(0, Currency.usd));
      await expectLater(
          transfers.create(
              fromAccountId: a.id, toAccountId: a.id, amount: rs(1), date: d1),
          violates(LedgerRule.invalid));
      await expectLater(
          transfers.create(
              fromAccountId: a.id, toAccountId: b.id, amount: rs(0), date: d1),
          violates(LedgerRule.invalid));
      await expectLater(
          transfers.create(
              fromAccountId: a.id,
              toAccountId: usd.id,
              amount: rs(1),
              date: d1),
          violates(LedgerRule.currencyMismatch));
      await expectLater(
          transfers.create(
              fromAccountId: a.id,
              toAccountId: 'ghost',
              amount: rs(1),
              date: d1),
          violates(LedgerRule.unknownAccount));
      await expectLater(
          transfers.create(
              fromAccountId: a.id,
              toAccountId: b.id,
              amount: rs(1),
              fee: const Money(1, Currency.usd),
              date: d1),
          violates(LedgerRule.currencyMismatch));
      expect(await one('SELECT COUNT(*) FROM transfers'), 0);
    });

    test('overdraw is a warning carried by the result, never an exception',
        () async {
      final a = await cash(100);
      final b = await cash(0, 'B');
      final w = await transfers.create(
          fromAccountId: a.id, toAccountId: b.id, amount: rs(250), date: d1);
      expect(w.warnings.single.accountId, a.id);
      expect(w.warnings.single.balanceAfter, rs(-150));
      expect(await balance(a.id), rs(-150));
      expect((await transfers.wouldOverdraw(w.row.id)).single.accountId, a.id);
    });

    test(
        'correct, reverse (principal only), void, unvoid; the same money rules',
        () async {
      final a = await cash(10000);
      final b = await cash(0, 'B');
      final w = await transfers.create(
          fromAccountId: a.id,
          toAccountId: b.id,
          amount: rs(1000),
          fee: rs(10),
          date: d1);
      final c = await transfers.correct(w.row.id, amount: rs(1500));
      expect(c.row.supersedesId, w.row.id);
      expect(c.row.feeMinor, 10, reason: 'the fee carries over');
      expect(await balance(a.id), rs(10000 - 1500 - 10));
      expect(await balance(b.id), rs(1500));
      await expectLater(transfers.correct(w.row.id, amount: rs(1)),
          violates(LedgerRule.superseded));
      await expectLater(
          transfers.correct(c.row.id), violates(LedgerRule.noChange));

      final r = await transfers.reverse(c.row.id, on: d2);
      expect(r.reversesId, c.row.id);
      expect(await balance(a.id), rs(10000 - 10),
          reason: 'the principal returns, the fee stays spent');
      expect(await balance(b.id), rs(0));
      await expectLater(transfers.reverse(c.row.id, on: d3),
          violates(LedgerRule.alreadyReversed));
      await expectLater(transfers.reverse(r.id, on: d3),
          violates(LedgerRule.reversalOfReversal));
      await expectLater(
          transfers.voidRecord(c.row.id), violates(LedgerRule.hasLiveReversal));
      await expectLater(transfers.correct(c.row.id, amount: rs(5)),
          violates(LedgerRule.hasLiveReversal));

      await transfers.voidRecord(r.id);
      expect(await balance(b.id), rs(1500));
      await transfers.unvoid(r.id);
      expect((await transfers.find(r.id))!.voidedAt, isNull);
      await transfers.voidRecord(r.id);
      await transfers.voidRecord(c.row.id, reason: 'oops');
      await expectLater(
          transfers.unvoid(r.id), violates(LedgerRule.reversalOrphan));
      await expectLater(transfers.correct(c.row.id, amount: rs(5)),
          violates(LedgerRule.voided));
      expect(await balance(a.id), rs(10000));
      expect((await transfers.audit()).length, 3);
      expect(await transfers.listLive(), isEmpty);
    });

    test(
        'a transfer is its own row in the audit and the description is an '
        'annotation', () async {
      final a = await cash(1000);
      final b = await cash(0, 'B');
      final w = await transfers.create(
          fromAccountId: a.id, toAccountId: b.id, amount: rs(10), date: d1);
      final u = await transfers.updateDescription(w.row.id, 'rent share');
      expect(u.description, 'rent share');
      expect(u.supersedesId, isNull);
      expect(await one('SELECT COUNT(*) FROM transfers'), 1);
      expect((await transfers.listLive(accountId: b.id)).map((r) => r.id),
          [w.row.id]);
      final c = await transfers.correct(w.row.id, date: d2);
      await expectLater(transfers.updateDescription(w.row.id, 'x'),
          violates(LedgerRule.notCurrent));
      expect(c.row.date, d2);
    });
  });

  group('the read model: no false zero', () {
    test('an unknown account is explicitly unavailable, not zero', () async {
      final r = await ledger.balanceOf('ghost');
      expect(r, isA<BalanceUnavailable>());
      final all = await ledger.allBalances();
      expect(all.error, isNull);
    });

    test('a failing database read is unavailable, not an empty ledger',
        () async {
      final a = await cash(100);
      await db.customStatement('DROP TABLE debt_repayments');
      final r = await ledger.balanceOf(a.id);
      expect(r, isA<BalanceUnavailable>());
      expect((await ledger.allBalances()).balances, isNull);
    });

    test(
        'rows that name an account this database lacks are reported, not '
        'silently dropped', () async {
      final a = await cash(1000);
      await f.insert('transactions', {
        'account_id': 'ghost',
        'entry_type': 'expense',
        'amount_minor': 70,
        'currency': 'PKR',
        'date': '2026-03-01',
      });
      final s = await ledger.snapshot();
      expect(s.isComplete, isFalse);
      expect(s.anomalies.single.table, 'transactions');
      expect(s.ledger.balanceOf(a.id), rs(1000));
    });

    test('a deleted account that records still name keeps counting', () async {
      final a = await cash(1000);
      await txs.create(
          accountId: a.id, type: EntryType.expense, amount: rs(10), date: d1);
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE accounts SET deleted_at = 5 WHERE id = ?', [a.id]));
      final s = await ledger.snapshot();
      expect(s.ledger.balanceOf(a.id), rs(990));
      expect(s.anomalies.single.table, 'accounts');
    });

    test(
        'property: balances equal an independent SQL fold over many random '
        'operations (seeded)', () async {
      for (var seed = 1; seed <= 12; seed++) {
        final rnd = Random(seed);
        final database = openTestDatabase();
        addTearDown(database.close);
        final fx = Fixture(database);
        await fx.installDevice();
        final ts = TombstoneService(database, fx.sync);
        final acc = AccountRepository(database, fx.sync, ts);
        final tx = TransactionRepository(database, fx.sync);
        final tr = TransferRepository(database, fx.sync);
        final rm = LedgerReadModel(database);
        final accts = [
          for (var i = 0; i < 3; i++)
            await acc.create(
                name: 'A$i',
                kind: 'cash',
                openingBalance: rs(rnd.nextInt(5000))),
        ];
        final ids = <String>[];
        final tids = <String>[];
        for (var step = 0; step < 40; step++) {
          try {
            switch (rnd.nextInt(7)) {
              case 0 || 1:
                ids.add((await tx.create(
                        accountId: accts[rnd.nextInt(3)].id,
                        type: rnd.nextBool()
                            ? EntryType.income
                            : EntryType.expense,
                        amount: rs(1 + rnd.nextInt(900)),
                        date: LocalDate(2026, 3, 1 + rnd.nextInt(20))))
                    .id);
              case 2 when ids.isNotEmpty:
                ids.add((await tx.correct(ids[rnd.nextInt(ids.length)],
                        amount: rs(1 + rnd.nextInt(900))))
                    .id);
              case 3 when ids.isNotEmpty:
                ids.add((await tx.reverse(ids[rnd.nextInt(ids.length)],
                        on: LocalDate(2026, 3, 21)))
                    .id);
              case 4 when ids.isNotEmpty:
                await tx.voidRecord(ids[rnd.nextInt(ids.length)]);
              case 5 when ids.isNotEmpty:
                await tx.unvoid(ids[rnd.nextInt(ids.length)]);
              default:
                final from = rnd.nextInt(3);
                final to = (from + 1 + rnd.nextInt(2)) % 3;
                final w = await tr.create(
                    fromAccountId: accts[from].id,
                    toAccountId: accts[to].id,
                    amount: rs(1 + rnd.nextInt(400)),
                    fee: rnd.nextBool() ? rs(rnd.nextInt(10)) : null,
                    date: LocalDate(2026, 3, 1 + rnd.nextInt(20)));
                tids.add(w.row.id);
                if (rnd.nextInt(4) == 0) await tr.voidRecord(w.row.id);
            }
          } on LedgerRuleViolation {
            // Refused by a rule: nothing was stored. Keep going.
          }
        }
        final snapshot = await rm.snapshot();
        for (final a in accts) {
          final rows = await database.customSelect(
            'SELECT '
            'a.opening_balance_minor '
            "+ COALESCE((SELECT SUM(CASE WHEN entry_type = 'income' THEN "
            'amount_minor ELSE -amount_minor END) FROM transactions t '
            'WHERE t.account_id = a.id AND superseded_by_id IS NULL '
            'AND voided_at IS NULL), 0) '
            '+ COALESCE((SELECT SUM(amount_minor) FROM transfers WHERE '
            'to_account_id = a.id AND superseded_by_id IS NULL '
            'AND voided_at IS NULL), 0) '
            '- COALESCE((SELECT SUM(amount_minor) FROM transfers WHERE '
            'from_account_id = a.id AND superseded_by_id IS NULL '
            'AND voided_at IS NULL), 0) '
            '- COALESCE((SELECT SUM(fee_minor) FROM transfers WHERE '
            'COALESCE(fee_account_id, from_account_id) = a.id '
            'AND superseded_by_id IS NULL AND voided_at IS NULL), 0) AS b '
            'FROM accounts a WHERE a.id = ?',
            variables: [Variable<String>(a.id)],
          ).getSingle();
          expect(
              snapshot.ledger.balanceOf(a.id).minorUnits, rows.read<int>('b'),
              reason: 'seed $seed account ${a.name}');
        }
        // The sum of balances is the net worth.
        expect(snapshot.balances().values.fold<Money>(rs(0), (s, m) => s + m),
            snapshot.ledger.netWorth(pkr),
            reason: 'seed $seed');
        expect(await database.foreignKeyViolations(), isEmpty);
      }
    });
  });
}
