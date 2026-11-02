/// Tests for `ImportWriter` and `ImportLedger` (P0-T18).
library;

import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

void main() {
  late TaskFlowDatabase db;
  late Fixture fixture;
  late ImportWriter writer;
  late ImportLedger ledger;

  setUp(() async {
    db = openTestDatabase();
    await db.customSelect('SELECT 1').get();
    fixture = Fixture(db);
    await fixture.installDevice();
    writer = ImportWriter(db, fixture.sync);
    ledger = ImportLedger(db);
  });

  tearDown(() => db.close());

  const area = 'aaaaaaaa-0000-4000-8000-000000000001';
  const project = 'aaaaaaaa-0000-4000-8000-000000000002';
  const task = 'aaaaaaaa-0000-4000-8000-000000000003';
  final date = LocalDate.parse('2026-03-03');

  // Test setup that marks a row deleted by hand is not a stamped write; stand
  // the capture triggers and their stamp guard down for it (like applying a
  // remote change).
  Future<void> unstamped(String sql, [List<Object?> args = const []]) =>
      db.withCaptureSuspended(() => db.customStatement(sql, args));

  Future<int> count(String table, {bool live = true}) async {
    final where = live ? ' WHERE deleted_at IS NULL' : '';
    final row = await db
        .customSelect('SELECT COUNT(*) AS n FROM $table$where')
        .getSingle();
    return row.read<int>('n');
  }

  Future<void> seedTask() async {
    await writer.upsertArea(id: area, name: 'Work');
    await writer.upsertProject(id: project, areaId: area, name: 'Rewrite');
    await writer.upsertTask(id: task, projectId: project, title: 'Audit');
  }

  group('upserts', () {
    test('a second call with the same id updates, never duplicates', () async {
      await writer.upsertArea(id: area, name: 'Work');
      await writer.upsertArea(id: area, name: 'Work renamed', colour: '#fff');
      expect(await count('areas'), 1);
      expect(await fixture.read<String>('areas', area, 'name'), 'Work renamed');
      expect(await fixture.read<String>('areas', area, 'colour'), '#fff');
    });

    test('every table the importer fills accepts insert then update', () async {
      await seedTask();
      const habit = 'aaaaaaaa-0000-4000-8000-000000000010';
      const acct = 'aaaaaaaa-0000-4000-8000-000000000020';
      const acct2 = 'aaaaaaaa-0000-4000-8000-000000000021';
      const cat = 'aaaaaaaa-0000-4000-8000-000000000022';
      const rule = 'aaaaaaaa-0000-4000-8000-000000000030';

      Future<void> everything(String suffix) async {
        await writer.upsertSubtask(
          id: 'aaaaaaaa-0000-4000-8000-000000000004',
          taskId: task,
          title: 'sub $suffix',
        );
        await writer.upsertHabit(
          id: habit,
          name: 'Read $suffix',
          scheduleDays: '1234567',
          startDate: date,
        );
        await writer.upsertHabitCompletion(
          id: habitCompletionId(habit, date).toString(),
          habitId: habit,
          date: date,
          recordedAt: 1,
        );
        await writer.upsertHabitSkip(
          id: habitSkipId(habit, date).toString(),
          habitId: habit,
          date: date,
          reason: suffix,
        );
        await writer.upsertRecurrenceRule(
          id: rule,
          taskId: task,
          frequency: Frequency.lastDayOfMonth,
          startDate: date,
        );
        await writer.upsertRecurrenceOverride(
          id: recurrenceOverrideId(rule, date).toString(),
          ruleId: rule,
          occurrenceDate: date,
          rescheduledTo: date.addDays(1),
          status: TaskStatus.completed,
          priority: Priority.high,
          notes: suffix,
        );
        await writer.upsertAccount(
          id: acct,
          name: 'Cash $suffix',
          kind: 'cash',
          currency: Currency.pkr,
          openingBalanceMinor: 1999,
        );
        await writer.upsertAccount(
          id: acct2,
          name: 'Wallet',
          kind: 'wallet',
          currency: Currency.pkr,
          openingBalanceMinor: 0,
        );
        await writer.upsertFinanceCategory(
          id: cat,
          name: 'Food $suffix',
          kind: 'expense',
        );
        await writer.upsertTransaction(
          id: 'aaaaaaaa-0000-4000-8000-000000000040',
          accountId: acct,
          categoryId: cat,
          entryType: 'expense',
          amountMinor: 1999,
          currency: Currency.pkr,
          date: date,
          description: suffix,
        );
        await writer.upsertTransfer(
          id: 'aaaaaaaa-0000-4000-8000-000000000041',
          fromAccountId: acct,
          toAccountId: acct2,
          amountMinor: 500,
          currency: Currency.pkr,
          feeMinor: 25,
          feeAccountId: acct,
          date: date,
          description: suffix,
        );
      }

      await everything('one');
      final first = await writer.liveCounts();
      await everything('two');
      expect(await writer.liveCounts(), first, reason: 'no duplicates');
      expect(first['subtasks'], 1);
      expect(first['habit_completions'], 1);
      expect(first['recurrence_overrides'], 1);
      expect(first['transactions'], 1);
      expect(first['transfers'], 1);
      expect(await fixture.read<String>('habits', habit, 'name'), 'Read two');
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('money is stored as integer minor units', () async {
      await writer.upsertAccount(
        id: 'aaaaaaaa-0000-4000-8000-000000000020',
        name: 'Cash',
        kind: 'cash',
        currency: Currency.pkr,
        openingBalanceMinor: 1999,
      );
      final row = await db
          .customSelect(
            'SELECT typeof(opening_balance_minor) AS t, opening_balance_minor '
            'AS v FROM accounts',
          )
          .getSingle();
      expect(row.read<String>('t'), 'integer');
      expect(row.read<int>('v'), 1999);
    });

    test('stamps are strictly increasing and hlc is returned', () async {
      final a = await writer.upsertArea(id: area, name: 'a');
      final b = await writer.upsertArea(id: area, name: 'b');
      final c = await writer.upsertProject(id: project, name: 'p');
      expect(Hlc.parse(b), greaterThan(Hlc.parse(a)));
      expect(Hlc.parse(c), greaterThan(Hlc.parse(b)));
      expect(await fixture.read<String>('areas', area, 'hlc'), b);
      expect(await fixture.read<String>('projects', project, 'hlc'), c);
    });

    test('legacy updatedAt overrides the display value only', () async {
      fixture.clock.millis = 1900000000000;
      final hlc = await writer.upsertArea(
        id: area,
        name: 'a',
        legacyUpdatedAtMillis: 1600000000000,
      );
      expect(
          await fixture.read<int>('areas', area, 'updated_at'), 1600000000000);
      // The ordering key still comes from this device's clock.
      expect(Hlc.parse(hlc).millis, 1900000000000);
      expect(
        await fixture.read<String>('areas', area, 'last_device_id'),
        fixture.device.toString(),
      );
    });

    test('rows written are indistinguishable from repository writes', () async {
      await writer.upsertArea(id: area, name: 'a');
      expect(await fixture.read<String>('areas', area, 'hlc'), isNotNull);
      expect(await fixture.read<int>('areas', area, 'updated_at'), isNotNull);
      expect(
        await fixture.read<String>('areas', area, 'last_device_id'),
        isNotNull,
      );
      expect(await fixture.read<int>('areas', area, 'deleted_at'), isNull);
    });
  });

  group('tasks', () {
    test('numbers are allocated per device, ascending, and survive update',
        () async {
      await writer.upsertTask(id: task, title: 'one');
      const second = 'aaaaaaaa-0000-4000-8000-000000000099';
      await writer.upsertTask(id: second, title: 'two');
      final n1 = await fixture.read<String>('tasks', task, 'task_number');
      final n2 = await fixture.read<String>('tasks', second, 'task_number');
      final prefix = n1!.split('-').first;
      expect(n1, '$prefix-1');
      expect(n2, '$prefix-2');

      await writer.upsertTask(id: task, title: 'one, edited');
      expect(await fixture.read<String>('tasks', task, 'task_number'), n1);
    });

    test('an explicit number is honoured on insert', () async {
      await writer.upsertTask(id: task, title: 'x', taskNumber: 'ZZ-7');
      expect(await fixture.read<String>('tasks', task, 'task_number'), 'ZZ-7');
    });

    test('a number clash among live tasks is refused', () async {
      await writer.upsertTask(id: task, title: 'x', taskNumber: 'ZZ-7');
      expect(
        () => writer.upsertTask(
          id: 'aaaaaaaa-0000-4000-8000-000000000099',
          title: 'y',
          taskNumber: 'ZZ-7',
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('tags', () {
    const tagA = 'bbbbbbbb-0000-4000-8000-000000000001';
    const tagB = 'bbbbbbbb-0000-4000-8000-000000000002';

    test('ensureTag is idempotent and does not restamp', () async {
      final first = await writer.ensureTag(id: tagA, name: 'urgent');
      expect(first.wrote, isTrue);
      final second = await writer.ensureTag(id: tagA, name: 'urgent');
      expect(second.wrote, isFalse);
      expect(second.hlc, first.hlc);
      expect(await count('tags'), 1);
    });

    test('an existing tag with the same name in other case is reused',
        () async {
      await writer.ensureTag(id: tagA, name: 'Urgent');
      final again = await writer.ensureTag(id: tagB, name: 'urgent');
      expect(again.id, tagA);
      expect(again.wrote, isFalse);
      expect(await count('tags'), 1);
    });

    test('a tombstoned tag is refused, not revived', () async {
      await writer.ensureTag(id: tagA, name: 'urgent');
      await unstamped(
        'UPDATE tags SET deleted_at = 5 WHERE id = ?',
        [tagA],
      );
      await expectLater(
        writer.ensureTag(id: tagA, name: 'urgent'),
        throwsA(isA<TombstonedRowException>()),
      );
      expect(await fixture.isLive('tags', tagA), isFalse);
    });

    test('a tombstoned membership is refused, not revived', () async {
      await seedTask();
      await writer.ensureTag(id: tagA, name: 'urgent');
      const tt = 'cccccccc-0000-4000-8000-000000000001';
      await writer.ensureTaskTag(id: tt, taskId: task, tagId: tagA);
      await unstamped(
        'UPDATE task_tags SET deleted_at = 5 WHERE id = ?',
        [tt],
      );
      await expectLater(
        writer.ensureTaskTag(id: tt, taskId: task, tagId: tagA),
        throwsA(isA<TombstonedRowException>()),
      );
    });

    test('ensureTaskTag is idempotent and reuses a pair under another id',
        () async {
      await seedTask();
      await writer.ensureTag(id: tagA, name: 'urgent');
      final first = await writer.ensureTaskTag(
        id: 'cccccccc-0000-4000-8000-000000000001',
        taskId: task,
        tagId: tagA,
      );
      final second = await writer.ensureTaskTag(
        id: 'cccccccc-0000-4000-8000-000000000002',
        taskId: task,
        tagId: tagA,
      );
      expect(second.wrote, isFalse);
      expect(second.id, first.id);
      expect(await count('task_tags'), 1);
    });
  });

  group('natural keys', () {
    const habit = 'aaaaaaaa-0000-4000-8000-000000000010';

    setUp(() => writer.upsertHabit(
          id: habit,
          name: 'Read',
          scheduleDays: '1234567',
          startDate: date,
        ));

    test('a tombstoned completion is refused, not revived', () async {
      final id = habitCompletionId(habit, date).toString();
      await writer.upsertHabitCompletion(
        id: id,
        habitId: habit,
        date: date,
        recordedAt: 1,
      );
      await unstamped(
        'UPDATE habit_completions SET deleted_at = 5 WHERE id = ?',
        [id],
      );
      await expectLater(
        writer.upsertHabitCompletion(
          id: id,
          habitId: habit,
          date: date,
          recordedAt: 2,
        ),
        throwsA(isA<TombstonedRowException>()),
      );
      expect(await fixture.isLive('habit_completions', id), isFalse);
      expect(
          await fixture.read<int>('habit_completions', id, 'recorded_at'), 1);
    });

    test('a non-derived id for a natural-key table is rejected', () async {
      expect(
        () => writer.upsertHabitCompletion(
          id: Uuid.v7().toString(),
          habitId: habit,
          date: date,
          recordedAt: 1,
        ),
        throwsArgumentError,
      );
      expect(
        () => writer.upsertHabitSkip(
          id: Uuid.v7().toString(),
          habitId: habit,
          date: date,
        ),
        throwsArgumentError,
      );
      expect(
        () => writer.upsertRecurrenceOverride(
          id: Uuid.v7().toString(),
          ruleId: 'r',
          occurrenceDate: date,
        ),
        throwsArgumentError,
      );
    });
  });

  group('recurrence rules', () {
    test('end kind is derived from the end fields', () async {
      await seedTask();
      const rule = 'aaaaaaaa-0000-4000-8000-000000000030';
      Future<List<Object?>> write({LocalDate? until, int? count}) async {
        await writer.upsertRecurrenceRule(
          id: rule,
          taskId: task,
          frequency: Frequency.daily,
          startDate: date,
          endDate: until,
          endAfterOccurrences: count,
        );
        return [
          await fixture.read<String>('recurrence_rules', rule, 'end_kind'),
          await fixture.read<String>('recurrence_rules', rule, 'end_date'),
          await fixture.read<int>(
              'recurrence_rules', rule, 'end_after_occurrences'),
        ];
      }

      expect(await write(), ['never', null, null]);
      expect(await write(until: date), ['date', '2026-03-03', null]);
      expect(await write(count: 3), ['count', null, 3]);
      expect(() => write(until: date, count: 3), throwsArgumentError);
      expect(() => write(count: 0), throwsArgumentError);
    });
  });

  group('money facts', () {
    const a = 'aaaaaaaa-0000-4000-8000-000000000020';
    const b = 'aaaaaaaa-0000-4000-8000-000000000021';
    const txn = 'aaaaaaaa-0000-4000-8000-000000000040';
    const xfer = 'aaaaaaaa-0000-4000-8000-000000000041';

    setUp(() async {
      for (final id in [a, b]) {
        await writer.upsertAccount(
          id: id,
          name: id,
          kind: 'cash',
          currency: Currency.pkr,
          openingBalanceMinor: 0,
        );
      }
      await writer.upsertFinanceCategory(
        id: 'aaaaaaaa-0000-4000-8000-000000000022',
        name: 'Food',
        kind: 'expense',
      );
    });

    Future<String> txnWith({
      int amount = 1000,
      String? category,
      String? description,
      LocalDate? on,
    }) =>
        writer.upsertTransaction(
          id: txn,
          accountId: a,
          categoryId: category,
          entryType: 'expense',
          amountMinor: amount,
          currency: Currency.pkr,
          date: on ?? date,
          description: description,
        );

    test('classification and annotation may change in place', () async {
      await txnWith();
      await txnWith(
        category: 'aaaaaaaa-0000-4000-8000-000000000022',
        description: 'lunch',
      );
      expect(await fixture.read<String>('transactions', txn, 'description'),
          'lunch');
      expect(await count('transactions'), 1);
    });

    test('a changed amount or date is refused as a money fact', () async {
      await txnWith();
      expect(() => txnWith(amount: 1001),
          throwsA(isA<MoneyFactChangedException>()));
      expect(() => txnWith(on: date.addDays(1)),
          throwsA(isA<MoneyFactChangedException>()));
      expect(
          await fixture.read<int>('transactions', txn, 'amount_minor'), 1000);
    });

    test('a transfer: description yes, fee no', () async {
      Future<String> xf({int fee = 10, String? description}) =>
          writer.upsertTransfer(
            id: xfer,
            fromAccountId: a,
            toAccountId: b,
            amountMinor: 500,
            currency: Currency.pkr,
            feeMinor: fee,
            feeAccountId: a,
            date: date,
            description: description,
          );
      await xf();
      await xf(description: 'rent');
      expect(
          await fixture.read<String>('transfers', xfer, 'description'), 'rent');
      expect(() => xf(fee: 11), throwsA(isA<MoneyFactChangedException>()));
    });

    test('a correction supersedes the original and keeps it', () async {
      const fix = 'aaaaaaaa-0000-4000-8000-000000000050';
      await txnWith();
      expect(
        await writer.transactionMoneyChanged(
          id: txn,
          accountId: a,
          entryType: 'expense',
          amountMinor: 1000,
          currency: Currency.pkr,
          date: date,
        ),
        isFalse,
      );
      expect(
        await writer.transactionMoneyChanged(
          id: txn,
          accountId: a,
          entryType: 'expense',
          amountMinor: 1200,
          currency: Currency.pkr,
          date: date,
        ),
        isTrue,
      );
      final before = await fixture.read<String>('transactions', txn, 'hlc');
      final hlc = await writer.supersedeTransaction(
        oldId: txn,
        newId: fix,
        accountId: a,
        entryType: 'expense',
        amountMinor: 1200,
        currency: Currency.pkr,
        date: date,
      );
      expect(await count('transactions'), 2);
      expect(await fixture.read<String>('transactions', fix, 'supersedes_id'),
          txn);
      expect(await fixture.read<String>('transactions', fix, 'hlc'), hlc);
      expect(
          await fixture.read<String>('transactions', txn, 'superseded_by_id'),
          fix);
      expect(
          await fixture.read<int>('transactions', txn, 'amount_minor'), 1000);
      expect(await fixture.read<String>('transactions', txn, 'hlc'),
          isNot(before));
      // The original cannot be corrected twice, and the new id is taken.
      await expectLater(
        writer.supersedeTransaction(
          oldId: txn,
          newId: 'aaaaaaaa-0000-4000-8000-000000000051',
          accountId: a,
          entryType: 'expense',
          amountMinor: 1300,
          currency: Currency.pkr,
          date: date,
        ),
        throwsStateError,
      );
    });

    test('a transfer is corrected the same way, and a tombstone refuses',
        () async {
      const fix = 'aaaaaaaa-0000-4000-8000-000000000052';
      Future<String> xf({int amount = 500}) => writer.upsertTransfer(
            id: xfer,
            fromAccountId: a,
            toAccountId: b,
            amountMinor: amount,
            currency: Currency.pkr,
            date: date,
          );
      await xf();
      expect(
        await writer.transferMoneyChanged(
          id: xfer,
          fromAccountId: a,
          toAccountId: b,
          amountMinor: 600,
          currency: Currency.pkr,
          feeMinor: 0,
          feeAccountId: null,
          date: date,
        ),
        isTrue,
      );
      await unstamped(
          'UPDATE transfers SET deleted_at = 5 WHERE id = ?', [xfer]);
      await expectLater(
        writer.supersedeTransfer(
          oldId: xfer,
          newId: fix,
          fromAccountId: a,
          toAccountId: b,
          amountMinor: 600,
          currency: Currency.pkr,
          date: date,
        ),
        throwsA(isA<TombstonedRowException>()),
      );
      await unstamped(
          'UPDATE transfers SET deleted_at = NULL WHERE id = ?', [xfer]);
      await writer.supersedeTransfer(
        oldId: xfer,
        newId: fix,
        fromAccountId: a,
        toAccountId: b,
        amountMinor: 600,
        currency: Currency.pkr,
        date: date,
      );
      expect(
          await fixture.read<String>('transfers', fix, 'supersedes_id'), xfer);
    });

    test('a self-transfer violates the table CHECK', () async {
      expect(
        () => writer.upsertTransfer(
          id: xfer,
          fromAccountId: a,
          toAccountId: a,
          amountMinor: 1,
          currency: Currency.pkr,
          date: date,
        ),
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('transactionality', () {
    test('an orphan reference throws and the transaction rolls back to zero',
        () async {
      final before = await writer.canonicalDump();

      await expectLater(
        db.transaction(() async {
          await writer.upsertArea(id: area, name: 'Work');
          await writer.upsertProject(id: project, areaId: area, name: 'P');
          await writer.upsertTask(id: task, projectId: project, title: 'T');
          // Orphan: no such task.
          await writer.upsertSubtask(
            id: 'aaaaaaaa-0000-4000-8000-000000000004',
            taskId: 'ffffffff-0000-4000-8000-00000000dead',
            title: 'orphan',
          );
        }),
        throwsA(isA<SqliteException>()),
      );

      expect(await writer.canonicalDump(), before);
      expect(await writer.liveCounts(), {
        for (final s in schemaTables)
          if (!syncBookkeepingTables.contains(s.name))
            s.name: s.name == 'device' ? 1 : 0,
      });
    });

    test('a full fixture import leaves no foreign key violations', () async {
      await db.transaction(seedTask);
      expect(await db.foreignKeyViolations(), isEmpty);
    });
  });

  group('ledger', () {
    test('put then find round-trips, put again refreshes', () async {
      expect(await ledger.find('tasks', 'old-1'), isNull);
      await ledger.put(
        legacyCollection: 'tasks',
        legacyId: 'old-1',
        targetTable: 'tasks',
        targetId: task,
        contentHash: 'h1',
        targetHlc: 'hlc1',
        runId: 'run1',
      );
      final row = await ledger.find('tasks', 'old-1');
      expect(row?.targetId, task);
      expect(row?.contentHash, 'h1');

      await ledger.put(
        legacyCollection: 'tasks',
        legacyId: 'old-1',
        targetTable: 'tasks',
        targetId: task,
        contentHash: 'h2',
        targetHlc: 'hlc2',
        runId: 'run2',
      );
      expect(await ledger.count(), 1);
      expect((await ledger.find('tasks', 'old-1'))?.targetHlc, 'hlc2');
    });

    test('list is ordered and filterable', () async {
      for (final (c, i) in [('tasks', 'b'), ('areas', 'z'), ('tasks', 'a')]) {
        await ledger.put(
          legacyCollection: c,
          legacyId: i,
          targetTable: c,
          targetId: i,
          contentHash: 'h',
          targetHlc: 'x',
          runId: 'r',
        );
      }
      expect([
        for (final r in await ledger.list())
          '${r.legacyCollection}/${r.legacyId}'
      ], [
        'areas/z',
        'tasks/a',
        'tasks/b'
      ]);
      expect((await ledger.list(legacyCollection: 'tasks')).length, 2);
    });

    test('targetStates reports hlc and tombstone state in one scan', () async {
      final hlc = await writer.upsertArea(id: area, name: 'a');
      await writer.upsertArea(
        id: 'aaaaaaaa-0000-4000-8000-0000000000ff',
        name: 'gone',
      );
      await unstamped(
        'UPDATE areas SET deleted_at = 5 WHERE id = ?',
        ['aaaaaaaa-0000-4000-8000-0000000000ff'],
      );
      final states = await ledger.targetStates('areas');
      expect(states[area]?.hlc, hlc);
      expect(states[area]?.deleted, isFalse);
      expect(states['aaaaaaaa-0000-4000-8000-0000000000ff']?.deleted, isTrue);
      expect(() => ledger.targetStates('import_records'), throwsArgumentError);
      expect(() => ledger.targetStates('nope; DROP'), throwsStateError);
    });

    test('runs are stored and listed newest first', () async {
      for (final (id, at) in [('r1', 1), ('r2', 2)]) {
        await ledger.putRun(
          id: id,
          startedAt: at,
          sourceSha256: 'sha',
          mappingVersion: 1,
          status: 'completed',
          reportJson: '{}',
        );
      }
      expect([for (final r in await ledger.listRuns()) r.id], ['r2', 'r1']);
      expect((await ledger.findRun('r1'))?.status, 'completed');
    });
  });

  group('a user deletion is never undone by an upsert', () {
    const acct = 'aaaaaaaa-0000-4000-8000-000000000020';
    const acct2 = 'aaaaaaaa-0000-4000-8000-000000000021';
    const habit = 'aaaaaaaa-0000-4000-8000-000000000010';
    const rule = 'aaaaaaaa-0000-4000-8000-000000000030';
    const rule2 = 'aaaaaaaa-0000-4000-8000-000000000031';
    const cat = 'aaaaaaaa-0000-4000-8000-000000000022';
    const sub = 'aaaaaaaa-0000-4000-8000-000000000004';
    const txn = 'aaaaaaaa-0000-4000-8000-000000000040';
    const xfer = 'aaaaaaaa-0000-4000-8000-000000000041';

    setUp(() async {
      await seedTask();
      await writer.upsertHabit(
        id: habit,
        name: 'h',
        scheduleDays: '1234567',
        startDate: date,
      );
      for (final id in [acct, acct2]) {
        await writer.upsertAccount(
          id: id,
          name: id,
          kind: 'cash',
          currency: Currency.pkr,
          openingBalanceMinor: 0,
        );
      }
    });

    final cases = <String, (String, String, Future<Object?> Function())>{};
    void add(String table, String id, Future<Object?> Function() call) =>
        cases['$table/$id'] = (table, id, call);

    // Built lazily so `writer` is initialised.
    Map<String, (String, String, Future<Object?> Function())> build() {
      cases.clear();
      add('areas', area, () => writer.upsertArea(id: area, name: 'x'));
      add('projects', project,
          () => writer.upsertProject(id: project, name: 'x'));
      add('tasks', task, () => writer.upsertTask(id: task, title: 'x'));
      add(
          'habits',
          habit,
          () => writer.upsertHabit(
              id: habit, name: 'x', scheduleDays: '1', startDate: date));
      add(
          'accounts',
          acct,
          () => writer.upsertAccount(
              id: acct,
              name: 'x',
              kind: 'cash',
              currency: Currency.pkr,
              openingBalanceMinor: 0));
      add('subtasks', sub, () async {
        await writer.upsertSubtask(id: sub, taskId: task, title: 'a');
        await unstamped(
            'UPDATE subtasks SET deleted_at = 5 WHERE id = ?', [sub]);
        return writer.upsertSubtask(id: sub, taskId: task, title: 'b');
      });
      add('finance_categories', cat, () async {
        await writer.upsertFinanceCategory(id: cat, name: 'a', kind: 'expense');
        await unstamped(
            'UPDATE finance_categories SET deleted_at = 5 WHERE id = ?', [cat]);
        return writer.upsertFinanceCategory(
            id: cat, name: 'b', kind: 'expense');
      });
      add('habit_skips', habitSkipId(habit, date).toString(), () async {
        final id = habitSkipId(habit, date).toString();
        await writer.upsertHabitSkip(id: id, habitId: habit, date: date);
        await unstamped(
            'UPDATE habit_skips SET deleted_at = 5 WHERE id = ?', [id]);
        return writer.upsertHabitSkip(id: id, habitId: habit, date: date);
      });
      add('recurrence_rules', rule, () async {
        await writer.upsertRecurrenceRule(
            id: rule,
            taskId: task,
            frequency: Frequency.daily,
            startDate: date);
        await unstamped(
            'UPDATE recurrence_rules SET deleted_at = 5 WHERE id = ?', [rule]);
        return writer.upsertRecurrenceRule(
            id: rule,
            taskId: task,
            frequency: Frequency.daily,
            startDate: date);
      });
      add('recurrence_overrides', 'x', () async {
        await writer.upsertRecurrenceRule(
            id: rule2,
            taskId: task,
            frequency: Frequency.daily,
            startDate: date);
        final id = recurrenceOverrideId(rule2, date).toString();
        await writer.upsertRecurrenceOverride(
            id: id, ruleId: rule2, occurrenceDate: date);
        await unstamped(
            'UPDATE recurrence_overrides SET deleted_at = 5 WHERE id = ?',
            [id]);
        return writer.upsertRecurrenceOverride(
            id: id, ruleId: rule2, occurrenceDate: date);
      });
      add('transactions', txn, () async {
        Future<String> go() => writer.upsertTransaction(
            id: txn,
            accountId: acct,
            entryType: 'expense',
            amountMinor: 5,
            currency: Currency.pkr,
            date: date);
        await go();
        await unstamped(
            'UPDATE transactions SET deleted_at = 5 WHERE id = ?', [txn]);
        return go();
      });
      add('transfers', xfer, () async {
        Future<String> go() => writer.upsertTransfer(
            id: xfer,
            fromAccountId: acct,
            toAccountId: acct2,
            amountMinor: 5,
            currency: Currency.pkr,
            date: date);
        await go();
        await unstamped(
            'UPDATE transfers SET deleted_at = 5 WHERE id = ?', [xfer]);
        return go();
      });
      return cases;
    }

    test('every upsert refuses a tombstoned row', () async {
      for (final entry in build().entries) {
        final (table, id, call) = entry.value;
        // Tombstone the already-seeded rows up front; the closures that seed
        // their own row tombstone it themselves.
        if (['areas', 'projects', 'tasks', 'habits', 'accounts']
            .contains(table)) {
          await unstamped(
              'UPDATE $table SET deleted_at = 5 WHERE id = ?', [id]);
        }
        await expectLater(
          call(),
          throwsA(isA<TombstonedRowException>()
              .having((e) => e.table, 'table', table)),
          reason: entry.key,
        );
      }
    });

    test('the refused row is left exactly as it was', () async {
      await unstamped('UPDATE areas SET deleted_at = 5 WHERE id = ?', [area]);
      final before = await writer.canonicalDump();
      await expectLater(
        writer.upsertArea(id: area, name: 'renamed'),
        throwsA(isA<TombstonedRowException>()),
      );
      expect(await writer.canonicalDump(), before);
    });
  });
}
