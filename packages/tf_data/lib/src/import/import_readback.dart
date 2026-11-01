/// Reads back what the importer stored, as domain objects, so the
/// reconciliation report proves the database and not the plan.
library;

import 'package:tf_domain/tf_domain.dart';

import '../database.dart';

/// The stored facts of one habit that a streak needs.
final class StoredHabitFacts {
  const StoredHabitFacts({
    required this.scheduleDays,
    required this.startDate,
    required this.shieldsAvailable,
    required this.completions,
    required this.skips,
  });

  /// ISO weekday digits, for example `135`.
  final String scheduleDays;
  final LocalDate startDate;
  final int shieldsAvailable;
  final Set<LocalDate> completions;
  final Set<LocalDate> skips;
}

/// Read-only queries over the tables the importer fills.
final class ImportReadback {
  ImportReadback(this._db);

  final TaskFlowDatabase _db;

  /// A [Ledger] over the stored, live accounts in [accountIds] and the money
  /// records that belong to the import.
  ///
  /// "Belong to the import" means [transactionIds] / [transferIds] (the
  /// import ledger's current targets) plus every row connected to them by a
  /// supersession link, so a correction chain is complete. Records a person
  /// added in TaskFlow are not part of what the old app's balance described
  /// and are left out. Voided rows are included (they carry `voidedAt`, so the
  /// ledger excludes them from balances itself).
  Future<Ledger> importedLedger({
    required Set<String> accountIds,
    required Set<String> transactionIds,
    required Set<String> transferIds,
  }) async {
    final accounts = await _db
        .customSelect(
          'SELECT id, opening_balance_minor, currency FROM accounts '
          'WHERE deleted_at IS NULL',
        )
        .get();
    final openings = <AccountOpening>[];
    for (final r in accounts) {
      final id = r.read<String>('id');
      if (!accountIds.contains(id)) continue;
      openings.add(
        AccountOpening(
          accountId: id,
          openingBalance: Money(
            r.read<int>('opening_balance_minor'),
            Currency.byCode(r.read<String>('currency')),
          ),
        ),
      );
    }

    final txRows = await _db
        .customSelect(
          'SELECT id, account_id, entry_type, amount_minor, currency, date, '
          'category_id, description, supersedes_id, superseded_by_id, '
          'reverses_id, voided_at, void_reason FROM transactions '
          'WHERE deleted_at IS NULL',
        )
        .get();
    final txOwned = _closure(
      owned: transactionIds,
      links: {
        for (final r in txRows)
          r.read<String>('id'): [
            r.read<String?>('supersedes_id'),
            r.read<String?>('superseded_by_id'),
          ],
      },
    );
    final entries = <LedgerEntry>[
      for (final r in txRows)
        if (txOwned.contains(r.read<String>('id')) &&
            accountIds.contains(r.read<String>('account_id')))
          LedgerEntry(
            id: r.read<String>('id'),
            amount: Money(
              r.read<int>('amount_minor'),
              Currency.byCode(r.read<String>('currency')),
            ),
            type: EntryType.fromDb(r.read<String>('entry_type')),
            accountId: r.read<String>('account_id'),
            date: LocalDate.parse(r.read<String>('date')),
            categoryId: r.read<String?>('category_id'),
            description: r.read<String?>('description'),
            supersedesId: r.read<String?>('supersedes_id'),
            supersededById: r.read<String?>('superseded_by_id'),
            reversesId: r.read<String?>('reverses_id'),
            voidedAt: r.read<int?>('voided_at'),
            voidReason: r.read<String?>('void_reason'),
          ),
    ];

    final trRows = await _db
        .customSelect(
          'SELECT id, from_account_id, to_account_id, amount_minor, currency, '
          'fee_minor, fee_account_id, date, description, supersedes_id, '
          'superseded_by_id, reverses_id, voided_at, void_reason FROM transfers '
          'WHERE deleted_at IS NULL',
        )
        .get();
    final trOwned = _closure(
      owned: transferIds,
      links: {
        for (final r in trRows)
          r.read<String>('id'): [
            r.read<String?>('supersedes_id'),
            r.read<String?>('superseded_by_id'),
          ],
      },
    );
    final transfers = <Transfer>[];
    for (final r in trRows) {
      if (!trOwned.contains(r.read<String>('id'))) continue;
      final currency = Currency.byCode(r.read<String>('currency'));
      final fee = r.read<int>('fee_minor');
      transfers.add(
        Transfer(
          id: r.read<String>('id'),
          amount: Money(r.read<int>('amount_minor'), currency),
          fromAccountId: r.read<String>('from_account_id'),
          toAccountId: r.read<String>('to_account_id'),
          date: LocalDate.parse(r.read<String>('date')),
          charges: fee > 0 ? Money(fee, currency) : null,
          chargesAccountId: r.read<String?>('fee_account_id'),
          description: r.read<String?>('description'),
          supersedesId: r.read<String?>('supersedes_id'),
          supersededById: r.read<String?>('superseded_by_id'),
          reversesId: r.read<String?>('reverses_id'),
          voidedAt: r.read<int?>('voided_at'),
          voidReason: r.read<String?>('void_reason'),
        ),
      );
    }

    return Ledger(accounts: openings, entries: entries, transfers: transfers);
  }

  /// Facts for the live habits in [habitIds], keyed by habit id. A habit that
  /// is missing or tombstoned is absent from the result.
  Future<Map<String, StoredHabitFacts>> habitFacts(
    Set<String> habitIds,
  ) async {
    if (habitIds.isEmpty) return {};
    final habits = await _db
        .customSelect(
          'SELECT id, schedule_days, start_date, shields_available FROM habits '
          'WHERE deleted_at IS NULL',
        )
        .get();
    final completions = <String, Set<LocalDate>>{};
    for (final r in await _db
        .customSelect(
          'SELECT habit_id, date FROM habit_completions WHERE deleted_at IS NULL',
        )
        .get()) {
      (completions[r.read<String>('habit_id')] ??= {})
          .add(LocalDate.parse(r.read<String>('date')));
    }
    final skips = <String, Set<LocalDate>>{};
    for (final r in await _db
        .customSelect(
          'SELECT habit_id, date FROM habit_skips WHERE deleted_at IS NULL',
        )
        .get()) {
      (skips[r.read<String>('habit_id')] ??= {})
          .add(LocalDate.parse(r.read<String>('date')));
    }
    return {
      for (final r in habits)
        if (habitIds.contains(r.read<String>('id')))
          r.read<String>('id'): StoredHabitFacts(
            scheduleDays: r.read<String>('schedule_days'),
            startDate: LocalDate.parse(r.read<String>('start_date')),
            shieldsAvailable: r.read<int>('shields_available'),
            completions: completions[r.read<String>('id')] ?? const {},
            skips: skips[r.read<String>('id')] ?? const {},
          ),
    };
  }

  static Set<String> _closure({
    required Set<String> owned,
    required Map<String, List<String?>> links,
  }) {
    final out = <String>{};
    final stack = [
      for (final id in owned)
        if (links.containsKey(id)) id,
    ];
    while (stack.isNotEmpty) {
      final id = stack.removeLast();
      if (!out.add(id)) continue;
      for (final next in links[id] ?? const <String?>[]) {
        if (next != null && links.containsKey(next) && !out.contains(next)) {
          stack.add(next);
        }
      }
    }
    return out;
  }
}
