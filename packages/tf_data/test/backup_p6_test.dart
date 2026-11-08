/// Backup and restore of the schema v8 tables (P6): the whole ledger travels
/// in a backup, voided and corrected rows included (they are the audit trail),
/// together with budgets, goals, debts and the file INDEX. The file BYTES do
/// not (see DECISIONS, "P6 data layer"): a restored receipt whose bytes are not
/// on the device reads as missing and can be repaired.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

BackupService _svc(TaskFlowDatabase db) =>
    BackupService(db, appVersion: 't', now: () => DateTime.utc(2026, 11, 8));

const _p6Tables = [
  'accounts',
  'finance_categories',
  'transactions',
  'transfers',
  'savings_goals',
  'savings_contributions',
  'debts',
  'debt_repayments',
  'budgets',
  'files',
  'transaction_receipts',
];

Money rs(int minor) => Money(minor, Currency.pkr);
final d1 = LocalDate(2026, 3, 1);
final d2 = LocalDate(2026, 3, 2);
Uint8List bytesOf(String s) => Uint8List.fromList(s.codeUnits);

/// Turns a current backup into the shape a v7 build wrote: the seven tables
/// v8 added are absent and the new columns are not there.
Uint8List _asV7(Uint8List bytes) {
  final doc =
      jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>;
  doc['schemaVersion'] = 7;
  final tables = doc['tables']! as Map<String, Object?>;
  final counts = doc['counts']! as Map<String, Object?>;
  for (final t in [
    'savings_goals',
    'savings_contributions',
    'debts',
    'debt_repayments',
    'budgets',
    'files',
    'transaction_receipts',
  ]) {
    tables.remove(t);
    counts.remove(t);
  }
  for (final r in (tables['accounts']! as List).cast<Map<String, Object?>>()) {
    r
      ..remove('icon')
      ..remove('colour');
  }
  for (final r
      in (tables['finance_categories']! as List).cast<Map<String, Object?>>()) {
    r.remove('position');
  }
  doc['sha256'] = crypto.sha256
      .convert(utf8.encode(canonicalJson(doc['tables'])))
      .toString();
  return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));
}

void main() {
  late TaskFlowDatabase source;
  late TaskFlowDatabase target;
  late Fixture sf;
  late MemoryFileStore store;

  Future<Object?> one(TaskFlowDatabase db, String sql) async =>
      (await db.customSelect(sql).getSingle()).data.values.first;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    source = openTestDatabase();
    target = openTestDatabase();
    sf = Fixture(source);
    await sf.installDevice();
    await Fixture(target).installDevice();
    store = MemoryFileStore();
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  /// Everything the ledger can hold: corrections, a reversal, a void, a
  /// transfer with a fee that was corrected, goals, debts, a budget, a removed
  /// budget, a deleted category, receipts (one detached).
  Future<Map<String, Money>> seedFinance() async {
    final t = TombstoneService(source, sf.sync);
    final accounts = AccountRepository(source, sf.sync, t);
    final cats = FinanceCategoryRepository(source, sf.sync, t);
    final txs = TransactionRepository(source, sf.sync);
    final transfers = TransferRepository(source, sf.sync);
    final savings = SavingsRepository(source, sf.sync, t);
    final debts = DebtRepository(source, sf.sync, t);
    final budgets = BudgetRepository(source, sf.sync, t);
    final files = FileRepository(source, sf.sync, store, t);
    final receipts = ReceiptRepository(source, sf.sync, files, t);

    final cash = await accounts.create(
        name: 'Cash', kind: 'cash', openingBalance: rs(50000));
    final bank = await accounts.create(
        name: 'Bank', kind: 'bank', openingBalance: rs(1000000));
    final food = await cats.create(name: 'Food', kind: 'expense');
    final oldCat = await cats.create(name: 'Old', kind: 'expense');
    await cats.delete(oldCat.id);

    final lunch = await txs.create(
        accountId: cash.id,
        type: EntryType.expense,
        amount: rs(1500),
        date: d1,
        categoryId: food.id,
        description: 'lunch');
    final fixed = await txs.correct(lunch.id, amount: rs(1800));
    final refund = await txs.create(
        accountId: cash.id, type: EntryType.expense, amount: rs(700), date: d1);
    await txs.reverse(refund.id, on: d2);
    final mistake = await txs.create(
        accountId: bank.id,
        type: EntryType.income,
        amount: rs(99999),
        date: d1);
    await txs.voidRecord(mistake.id, reason: 'typo');

    final tr = await transfers.create(
        fromAccountId: bank.id,
        toAccountId: cash.id,
        amount: rs(20000),
        fee: rs(100),
        date: d1);
    await transfers.correct(tr.row.id, amount: rs(25000));

    final goal = await savings.createGoal(name: 'Trip', target: rs(500000));
    final c1 = await savings.contribute(goal.id,
        amount: rs(10000), date: d1, accountId: bank.id);
    await savings.contribute(goal.id, amount: rs(500), date: d2);
    await savings.withdraw(goal.id,
        amount: rs(2000), date: d2, accountId: bank.id);
    await savings.voidRecord(c1.row.id);

    final debt = await debts.create(
        direction: DebtDirection.lent,
        original: rs(30000),
        date: d1,
        person: 'Sam');
    final p1 = await debts.addRepayment(debt.id,
        amount: rs(10000), date: d1, accountId: cash.id);
    await debts.reverse(p1.row.id, on: d2);
    await debts.addRepayment(debt.id, amount: rs(5000), date: d2);

    await budgets.setLimit(
        categoryId: food.id, month: LocalMonth(2026, 3), limit: rs(20000));
    await budgets.setLimit(
        categoryId: food.id, month: LocalMonth(2026, 4), limit: rs(25000));
    await budgets.remove(food.id, LocalMonth(2026, 4));

    final l1 = await receipts.attach(fixed.id,
        bytes: bytesOf('receipt one'), mimeType: 'image/jpeg');
    final l2 = await receipts.attach(fixed.id,
        bytes: bytesOf('receipt two'), mimeType: 'application/pdf');
    await receipts.detach(fixed.id, l2.fileId);
    expect(l1.fileId, isNot(l2.fileId));

    final snap = await LedgerReadModel(source).snapshot();
    return {
      for (final a in [cash, bank])
        a.id:
            ((await LedgerReadModel(source).balanceOf(a.id)) as Balance).money,
    }..addAll({'anomalies': rs(snap.anomalies.length)});
  }

  test('every P6 table is in a backup, parents before children', () {
    final tables = backupTablesInInsertOrder();
    expect(tables, containsAll(_p6Tables));
    expect(
        tables.indexOf('accounts'), lessThan(tables.indexOf('transactions')));
    expect(tables.indexOf('savings_goals'),
        lessThan(tables.indexOf('savings_contributions')));
    expect(
        tables.indexOf('debts'), lessThan(tables.indexOf('debt_repayments')));
    expect(tables.indexOf('transactions'),
        lessThan(tables.indexOf('transaction_receipts')));
  });

  test(
      'a restore is identical, voided and corrected rows and tombstones '
      'included, and every balance is the same', () async {
    final balances = await seedFinance();
    final bytes = await _svc(source).createBackup();
    await _svc(target).restore(bytes);

    expect(canonicalJson(await target.dumpAll()),
        canonicalJson(await source.dumpAll()));
    for (final e in balances.entries) {
      if (e.key == 'anomalies') continue;
      final r = await LedgerReadModel(target).balanceOf(e.key);
      expect((r as Balance).money, e.value, reason: e.key);
    }
    expect(await one(target, 'SELECT COUNT(*) FROM transactions'), 5,
        reason: 'original, correction, refund, reversal and the voided one');
    expect(
        await one(
            target,
            'SELECT COUNT(*) FROM transactions '
            'WHERE voided_at IS NOT NULL'),
        1);
    expect(
        await one(
            target,
            'SELECT COUNT(*) FROM transactions '
            'WHERE superseded_by_id IS NOT NULL'),
        1);
    expect(await one(target, 'SELECT COUNT(*) FROM budgets'), 2);
    expect(
        await one(
            target, 'SELECT COUNT(*) FROM budgets WHERE deleted_at IS NULL'),
        1);
    expect(await one(target, 'SELECT COUNT(*) FROM files'), 2);
    expect(await one(target, 'SELECT COUNT(*) FROM transaction_receipts'), 2);
    expect(
        await one(
            target,
            'SELECT COUNT(*) FROM transaction_receipts '
            'WHERE deleted_at IS NOT NULL'),
        1,
        reason: 'the detached link stays a tombstone');
    expect(await target.foreignKeyViolations(), isEmpty);
    expect((await LedgerReadModel(target).snapshot()).anomalies, isEmpty);
  });

  test('a restore rebuilds the sync clocks and queue of every P6 table',
      () async {
    await seedFinance();
    await _svc(target).restore(await _svc(source).createBackup());
    for (final t in _p6Tables) {
      final rows = await target.customSelect('SELECT id, hlc FROM $t').get();
      expect(rows, isNotEmpty, reason: '$t was seeded');
      for (final r in rows) {
        final clocks = await target.customSelect(
          'SELECT hlc FROM sync_field_clock WHERE entity_table = ? '
          'AND row_id = ?',
          variables: [
            Variable<String>(t),
            Variable<String>(r.read<String>('id')),
          ],
        ).get();
        expect(clocks, hasLength((await target.trackedColumns(t)).length),
            reason: t);
      }
      expect(
          await one(target,
              "SELECT COUNT(*) FROM sync_outbox WHERE entity_table = '$t'"),
          rows.length,
          reason: '$t: the restored content is queued once');
    }
  });

  test(
      'the guards are back after a restore: a restored fact is still '
      'immutable', () async {
    await seedFinance();
    await _svc(target).restore(await _svc(source).createBackup());
    await expectLater(
        target.customStatement('UPDATE transactions SET amount_minor = 1'),
        throwsA(anything));
    await expectLater(
        target.customStatement(
            'UPDATE transactions SET deleted_at = 1 WHERE 1 = 1'),
        throwsA(anything));
  });

  test(
      'the bytes are not in the backup; restored receipts read as missing '
      'and repair from the same bytes', () async {
    await seedFinance();
    final bytes = await _svc(source).createBackup();
    final text = utf8.decode(gzip.decode(bytes));
    expect(text.contains('receipt one'), isFalse);
    await _svc(target).restore(bytes);

    final empty = MemoryFileStore();
    final t = TombstoneService(target, Fixture(target).sync);
    final files = FileRepository(target, Fixture(target).sync, empty, t);
    final live = await (target.select(target.files)
          ..where((f) => f.deletedAt.isNull()))
        .get();
    expect(live, hasLength(2));
    final one1 = live.firstWhere((f) => f.mimeType == 'image/jpeg');
    for (final f in live) {
      expect(await files.status(f.id), FileStatus.missing);
    }
    await expectLater(files.repair(one1.id, bytesOf('not it')),
        throwsA(isA<FileHashMismatch>()));
    expect(await files.repair(one1.id, bytesOf('receipt one')), FileStatus.ok);
    expect(await files.read(one1.id), bytesOf('receipt one'));
  });

  test(
      'a v7 backup restores into v8: the ledger is kept, the new tables '
      'are empty', () async {
    await seedFinance();
    final v7 = _asV7(await _svc(source).createBackup());
    await _svc(target).restore(v7);
    expect(await one(target, 'SELECT COUNT(*) FROM transactions'), 5);
    expect(await one(target, 'SELECT COUNT(*) FROM accounts'), 2);
    expect(
        await one(target, 'SELECT COUNT(*) FROM accounts WHERE icon IS NULL'),
        2);
    expect(
        await one(
            target,
            'SELECT COUNT(*) FROM finance_categories '
            'WHERE position IS NOT NULL'),
        2);
    for (final t in [
      'savings_goals',
      'debts',
      'budgets',
      'files',
      'transaction_receipts'
    ]) {
      expect(await one(target, 'SELECT COUNT(*) FROM $t'), 0, reason: t);
    }
  });

  test(
      'a backup whose ledger row breaks a rule is refused whole and the '
      'database is untouched', () async {
    await seedFinance();
    final doc =
        jsonDecode(utf8.decode(gzip.decode(await _svc(source).createBackup())))
            as Map<String, Object?>;
    final tables = doc['tables']! as Map<String, Object?>;
    (tables['transactions']! as List)
        .cast<Map<String, Object?>>()
        .first['amount_minor'] = 0;
    doc['sha256'] = crypto.sha256
        .convert(utf8.encode(canonicalJson(doc['tables'])))
        .toString();
    final bad = Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));

    final tf = Fixture(target);
    final acct = await AccountRepository(
            target, tf.sync, TombstoneService(target, tf.sync))
        .create(name: 'Mine', kind: 'cash', openingBalance: rs(1));
    final before = canonicalJson(await target.dumpAll());
    await expectLater(_svc(target).restore(bad), throwsA(anything));
    expect(canonicalJson(await target.dumpAll()), before);
    expect(
        (await AccountRepository(
                    target, tf.sync, TombstoneService(target, tf.sync))
                .find(acct.id))!
            .name,
        'Mine');
  });
}
