/// Stamped writes for the tables the legacy importer fills.
///
/// There are no repositories yet for habits, completions, skips, recurrence,
/// accounts, categories, transactions or transfers, and the importer must not
/// grow a second, unstamped way into them. This class is that way, kept
/// narrow: it can create or update rows by a **caller-supplied id** and nothing
/// else. It never reads a clock itself and never generates an id.
///
/// ## Contract
///
/// * **Runs inside the caller's transaction.** None of these methods opens one.
///   The importer wraps the whole import in a single `db.transaction`, so a
///   failure anywhere leaves the database untouched.
/// * **Every write is stamped from [SyncContext]** (`hlc`, `updated_at`,
///   `last_device_id`), and each method returns the `hlc` it wrote so the
///   ledger can record it. Re-running the importer later compares that value to
///   the row's current `hlc` to learn whether the row was edited elsewhere.
/// * **Upsert means "ensure this row exists, live, with these values".** A
///   second call with the same id updates; it never duplicates. A row that was
///   tombstoned is **refused** with [TombstonedRowException]: a deletion made
///   in TaskFlow must not be undone by a re-import (spec 04, tombstone rules).
/// * **Foreign keys are enforced.** An orphan reference throws
///   [SqliteException] immediately; the caller's transaction then rolls back.
/// * **Money-bearing fields of a ledger row are immutable** (spec 04, section
///   6.1). [upsertTransaction] and [upsertTransfer] insert new rows, and on an
///   existing row only update classification and annotation fields. A changed
///   money-bearing field throws [MoneyFactChangedException]: the importer must
///   handle it as a correction (a superseding row), never an in-place edit.
///
/// One instance per import run: it caches the task number counter.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import '../registry/table_registry.dart';
import '../repository/sync_context.dart';
import 'task_number_allocator.dart';

/// The outcome of an `ensure*` call that may reuse an existing row.
final class EnsuredRow {
  const EnsuredRow({
    required this.id,
    required this.hlc,
    required this.wrote,
  });

  /// The id of the row that now satisfies the request. May differ from the id
  /// asked for, when an equivalent live row already existed.
  final String id;

  /// That row's `hlc` after the call (unchanged when [wrote] is false).
  final String hlc;

  /// Whether this call changed the database.
  final bool wrote;
}

/// A ledger row already exists with different money-bearing values.
final class MoneyFactChangedException implements Exception {
  const MoneyFactChangedException(this.table, this.id, this.field);

  final String table;
  final String id;

  /// The first money-bearing field found to differ.
  final String field;

  @override
  String toString() =>
      'MoneyFactChangedException: $table/$id changed money-bearing field '
      '"$field". A money fact is corrected by a superseding row, never edited '
      'in place (docs/specs/04-SYNC-READINESS.md section 6.1).';
}

/// An upsert targeted a row that was deleted (tombstoned) after it was
/// imported. Nothing was written. The importer must count this as a conflict
/// and leave the row deleted.
final class TombstonedRowException implements Exception {
  const TombstonedRowException(this.table, this.id);

  final String table;
  final String id;

  @override
  String toString() =>
      'TombstonedRowException: $table/$id was deleted and is not revived by '
      'an import.';
}

final class ImportWriter {
  ImportWriter(this._db, this._sync)
      : _numbers = TaskNumberAllocator(_db, _sync);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TaskNumberAllocator _numbers;

  Stamp _stamp(int? legacyUpdatedAtMillis) => legacyUpdatedAtMillis == null
      ? _sync.stamp()
      : _sync.importStamp(updatedAtMillis: legacyUpdatedAtMillis);

  /// Throws [TombstonedRowException] if [id] exists in [table] but is
  /// tombstoned. A user deletion in TaskFlow must survive a re-import; the
  /// importer reports the conflict instead of undoing it.
  Future<void> _refuseTombstoned(String table, String id) async {
    specFor(table);
    final row = await _db.customSelect(
      'SELECT deleted_at FROM $table WHERE id = ?',
      variables: [Variable<String>(id)],
    ).get();
    if (row.isNotEmpty && row.single.read<int?>('deleted_at') != null) {
      throw TombstonedRowException(table, id);
    }
  }

  Future<bool> _exists(String table, String id) async {
    final row = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM $table WHERE id = ?',
      variables: [Variable<String>(id)],
    ).getSingle();
    return row.read<int>('n') > 0;
  }

  // ─── Organisation ───────────────────────────────────────────────────────

  Future<String> upsertArea({
    required String id,
    required String name,
    String? colour,
    String? icon,
    int position = 0,
    bool archived = false,
    String? description,
    String? legacyJson,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('areas', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.areas).insertOnConflictUpdate(
          AreasCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            name: Value(name),
            colour: Value(colour),
            icon: Value(icon),
            position: Value(position),
            archived: Value(archived),
            description: Value(description),
            legacyJson: Value(legacyJson),
          ),
        );
    return stamp.hlcSql;
  }

  Future<String> upsertProject({
    required String id,
    String? areaId,
    required String name,
    String? description,
    String? colour,
    int position = 0,
    ProjectStatus status = ProjectStatus.active,
    LocalDate? startDate,
    LocalDate? dueDate,
    String? icon,
    String? legacyJson,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('projects', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.projects).insertOnConflictUpdate(
          ProjectsCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            areaId: Value(areaId),
            name: Value(name),
            description: Value(description),
            colour: Value(colour),
            position: Value(position),
            // D12: status is the truth, the legacy column its mirror.
            status: Value(status.dbValue),
            archived: Value(status == ProjectStatus.archived),
            startDate: Value(startDate),
            dueDate: Value(dueDate),
            icon: Value(icon),
            legacyJson: Value(legacyJson),
          ),
        );
    return stamp.hlcSql;
  }

  /// Creates or updates a task.
  ///
  /// [taskNumber] applies only when the task is new: pass one to fix it, or
  /// leave it null to allocate the next number for this device. An existing
  /// task **keeps its number**; a number, once shown to the user, never
  /// changes.
  Future<String> upsertTask({
    required String id,
    String? projectId,
    required String title,
    String? notes,
    TaskStatus status = TaskStatus.notStarted,
    Priority priority = Priority.medium,
    LocalDate? dueDate,
    LocalDate? scheduledDate,
    int? completedAt,
    int position = 0,
    String? taskNumber,
    LocalDate? startDate,
    int? estimateMinutes,
    bool isPinned = false,
    bool isTemplate = false,
    String? category,
    String? legacyJson,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('tasks', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    final exists = await _exists('tasks', id);
    final companion = TasksCompanion(
      id: Value(id),
      hlc: Value(stamp.hlcSql),
      updatedAt: Value(stamp.updatedAt),
      lastDeviceId: Value(stamp.deviceSql),
      projectId: Value(projectId),
      title: Value(title),
      notes: Value(notes),
      status: Value(status),
      priority: Value(priority),
      dueDate: Value(dueDate),
      scheduledDate: Value(scheduledDate),
      completedAt: Value(completedAt),
      position: Value(position),
      startDate: Value(startDate),
      estimateMinutes: Value(estimateMinutes),
      isPinned: Value(isPinned),
      isTemplate: Value(isTemplate),
      category: Value(category),
      legacyJson: Value(legacyJson),
    );
    if (exists) {
      // An existing task keeps its number: the companion carries none.
      await (_db.update(_db.tasks)..where((t) => t.id.equals(id)))
          .write(companion);
    } else {
      await _db.into(_db.tasks).insert(
            companion.copyWith(
              taskNumber: Value(taskNumber ?? await _numbers.nextCached()),
            ),
          );
    }
    return stamp.hlcSql;
  }

  Future<String> upsertSubtask({
    required String id,
    required String taskId,
    required String title,
    bool done = false,
    int position = 0,
    String? legacyJson,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('subtasks', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.subtasks).insertOnConflictUpdate(
          SubtasksCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            taskId: Value(taskId),
            title: Value(title),
            done: Value(done),
            position: Value(position),
            legacyJson: Value(legacyJson),
          ),
        );
    return stamp.hlcSql;
  }

  /// Ensures a live tag named [name] exists.
  ///
  /// Reuses, without writing, a live tag that already has [id] or already has
  /// this name (compared case-insensitively for ASCII, since the unique index
  /// is case-sensitive and the old app's tags were free text). The caller
  /// must use the returned [EnsuredRow.id], which is not necessarily [id]:
  /// a tag the user created in Flutter keeps its own id.
  Future<EnsuredRow> ensureTag({
    required String id,
    required String name,
    String? colour,
    int? legacyUpdatedAtMillis,
  }) async {
    final live = await _db.customSelect(
      'SELECT id, hlc FROM tags WHERE deleted_at IS NULL '
      'AND (id = ? OR LOWER(name) = LOWER(?)) '
      'ORDER BY (id = ?) DESC, id LIMIT 1',
      variables: [
        Variable<String>(id),
        Variable<String>(name),
        Variable<String>(id),
      ],
    ).get();
    if (live.isNotEmpty) {
      return EnsuredRow(
        id: live.single.read<String>('id'),
        hlc: live.single.read<String>('hlc'),
        wrote: false,
      );
    }

    await _refuseTombstoned('tags', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.tags).insertOnConflictUpdate(
          TagsCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            name: Value(name),
            colour: Value(colour),
          ),
        );
    return EnsuredRow(id: id, hlc: stamp.hlcSql, wrote: true);
  }

  /// Ensures a live membership of [tagId] on [taskId].
  ///
  /// Reuses a live pair that already exists under any id, revives [id] if it
  /// exists tombstoned, otherwise inserts.
  Future<EnsuredRow> ensureTaskTag({
    required String id,
    required String taskId,
    required String tagId,
    int? legacyUpdatedAtMillis,
  }) async {
    final live = await _db.customSelect(
      'SELECT id, hlc FROM task_tags WHERE deleted_at IS NULL '
      'AND task_id = ? AND tag_id = ? LIMIT 1',
      variables: [Variable<String>(taskId), Variable<String>(tagId)],
    ).get();
    if (live.isNotEmpty) {
      return EnsuredRow(
        id: live.single.read<String>('id'),
        hlc: live.single.read<String>('hlc'),
        wrote: false,
      );
    }

    await _refuseTombstoned('task_tags', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.taskTags).insertOnConflictUpdate(
          TaskTagsCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            taskId: Value(taskId),
            tagId: Value(tagId),
          ),
        );
    return EnsuredRow(id: id, hlc: stamp.hlcSql, wrote: true);
  }

  // ─── Habits ─────────────────────────────────────────────────────────────

  Future<String> upsertHabit({
    required String id,
    required String name,
    String? colour,
    String? icon,
    required String scheduleDays,
    required LocalDate startDate,
    int shieldsAvailable = 0,
    bool archived = false,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('habits', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.habits).insertOnConflictUpdate(
          HabitsCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            name: Value(name),
            colour: Value(colour),
            icon: Value(icon),
            scheduleDays: Value(scheduleDays),
            startDate: Value(startDate),
            shieldsAvailable: Value(shieldsAvailable),
            archived: Value(archived),
          ),
        );
    return stamp.hlcSql;
  }

  /// [id] must be `habitCompletionId(habitId, date)`; anything else would
  /// break the primary key / unique constraint agreement (spec 04, section 7).
  Future<String> upsertHabitCompletion({
    required String id,
    required String habitId,
    required LocalDate date,
    required int recordedAt,
    int? legacyUpdatedAtMillis,
  }) async {
    _requireNaturalId(
        id, habitCompletionId(habitId, date), 'habit_completions');
    await _refuseTombstoned('habit_completions', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.habitCompletions).insertOnConflictUpdate(
          HabitCompletionsCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            habitId: Value(habitId),
            date: Value(date),
            recordedAt: Value(recordedAt),
          ),
        );
    return stamp.hlcSql;
  }

  /// [id] must be `habitSkipId(habitId, date)`.
  Future<String> upsertHabitSkip({
    required String id,
    required String habitId,
    required LocalDate date,
    String? reason,
    int? legacyUpdatedAtMillis,
  }) async {
    _requireNaturalId(id, habitSkipId(habitId, date), 'habit_skips');
    await _refuseTombstoned('habit_skips', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.habitSkips).insertOnConflictUpdate(
          HabitSkipsCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            habitId: Value(habitId),
            date: Value(date),
            reason: Value(reason),
          ),
        );
    return stamp.hlcSql;
  }

  // ─── Recurrence ─────────────────────────────────────────────────────────

  /// Stored `end_kind` is derived: `never` when neither end is given, `date`
  /// with [endDate], `count` with [endAfterOccurrences]. Giving both is an
  /// error.
  Future<String> upsertRecurrenceRule({
    required String id,
    required String taskId,
    required Frequency frequency,
    int interval = 1,
    required LocalDate startDate,
    LocalDate? endDate,
    int? endAfterOccurrences,
    int? pausedAt,
    String? legacyJson,
    int? legacyUpdatedAtMillis,
  }) async {
    if (endDate != null && endAfterOccurrences != null) {
      throw ArgumentError('A rule ends on a date or after a count, not both.');
    }
    if (endAfterOccurrences != null && endAfterOccurrences < 1) {
      throw ArgumentError.value(
        endAfterOccurrences,
        'endAfterOccurrences',
        'must be at least 1',
      );
    }
    final kind = endDate != null
        ? 'date'
        : endAfterOccurrences != null
            ? 'count'
            : 'never';
    await _refuseTombstoned('recurrence_rules', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.recurrenceRules).insertOnConflictUpdate(
          RecurrenceRulesCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            taskId: Value(taskId),
            frequency: Value(frequency.dbValue),
            interval: Value(interval),
            startDate: Value(startDate),
            endKind: Value(kind),
            endDate: Value(endDate),
            endAfterOccurrences: Value(endAfterOccurrences),
            pausedAt: Value(pausedAt),
            legacyJson: Value(legacyJson),
          ),
        );
    return stamp.hlcSql;
  }

  /// [id] must be `recurrenceOverrideId(ruleId, occurrenceDate)`.
  Future<String> upsertRecurrenceOverride({
    required String id,
    required String ruleId,
    required LocalDate occurrenceDate,
    LocalDate? rescheduledTo,
    TaskStatus? status,
    Priority? priority,
    String? notes,
    int? legacyUpdatedAtMillis,
  }) async {
    _requireNaturalId(
      id,
      recurrenceOverrideId(ruleId, occurrenceDate),
      'recurrence_overrides',
    );
    await _refuseTombstoned('recurrence_overrides', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.recurrenceOverrides).insertOnConflictUpdate(
          RecurrenceOverridesCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            ruleId: Value(ruleId),
            occurrenceDate: Value(occurrenceDate),
            rescheduledTo: Value(rescheduledTo),
            status: Value(status),
            priority: Value(priority),
            notes: Value(notes),
          ),
        );
    return stamp.hlcSql;
  }

  // ─── Reminders ──────────────────────────────────────────────────────────

  /// Creates or updates an **absolute** reminder (the only kind the old app
  /// had: a single `reminderAt`). [remindDate] and [remindMinute] are floating
  /// local time, like `tasks.due_time_minute`.
  Future<String> upsertReminder({
    required String id,
    required String taskId,
    required LocalDate remindDate,
    required int remindMinute,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('reminders', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.reminders).insertOnConflictUpdate(
          RemindersCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            taskId: Value(taskId),
            mode: const Value('absolute'),
            offsetMinutes: const Value(null),
            remindDate: Value(remindDate),
            remindMinute: Value(remindMinute),
          ),
        );
    return stamp.hlcSql;
  }

  // ─── Finance ────────────────────────────────────────────────────────────

  /// Money is [openingBalanceMinor], an integer in the currency's minor unit.
  Future<String> upsertAccount({
    required String id,
    required String name,
    required String kind,
    required Currency currency,
    required int openingBalanceMinor,
    bool archived = false,
    int position = 0,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('accounts', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.accounts).insertOnConflictUpdate(
          AccountsCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            name: Value(name),
            kind: Value(kind),
            currency: Value(currency),
            openingBalanceMinor: Value(openingBalanceMinor),
            archived: Value(archived),
            position: Value(position),
          ),
        );
    return stamp.hlcSql;
  }

  Future<String> upsertFinanceCategory({
    required String id,
    required String name,
    required String kind,
    String? colour,
    String? icon,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('finance_categories', id);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.financeCategories).insertOnConflictUpdate(
          FinanceCategoriesCompanion(
            id: Value(id),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            name: Value(name),
            kind: Value(kind),
            colour: Value(colour),
            icon: Value(icon),
          ),
        );
    return stamp.hlcSql;
  }

  /// Inserts a transaction, or updates an existing one's classification
  /// ([categoryId]) and annotation ([description]) only.
  ///
  /// Throws [MoneyFactChangedException] if a row with [id] exists and differs
  /// in account, type, amount, currency or date.
  Future<String> upsertTransaction({
    required String id,
    required String accountId,
    String? categoryId,
    required String entryType,
    required int amountMinor,
    required Currency currency,
    required LocalDate date,
    String? description,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('transactions', id);
    final existing = await _db.customSelect(
      'SELECT account_id, entry_type, amount_minor, currency, date '
      'FROM transactions WHERE id = ?',
      variables: [Variable<String>(id)],
    ).get();
    if (existing.isNotEmpty) {
      final r = existing.single;
      _requireSame('transactions', id, {
        'account_id': (r.read<String>('account_id'), accountId),
        'entry_type': (r.read<String>('entry_type'), entryType),
        'amount_minor': (r.read<int>('amount_minor'), amountMinor),
        'currency': (r.read<String>('currency'), currency.code),
        'date': (r.read<String>('date'), date.toString()),
      });
    }

    final stamp = _stamp(legacyUpdatedAtMillis);
    final companion = TransactionsCompanion(
      id: Value(id),
      hlc: Value(stamp.hlcSql),
      updatedAt: Value(stamp.updatedAt),
      lastDeviceId: Value(stamp.deviceSql),
      accountId: Value(accountId),
      categoryId: Value(categoryId),
      entryType: Value(entryType),
      amountMinor: Value(amountMinor),
      currency: Value(currency),
      date: Value(date),
      description: Value(description),
    );
    if (existing.isEmpty) {
      await _db.into(_db.transactions).insert(companion);
    } else {
      // A plain update: the ledger refuses an insert over an existing id (an
      // upsert would look like a replace), and the money columns are equal.
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id)))
          .write(companion.copyWith(id: const Value.absent()));
    }
    return stamp.hlcSql;
  }

  /// Inserts a transfer, or updates an existing one's [description] only.
  ///
  /// Throws [MoneyFactChangedException] if a row with [id] exists and differs
  /// in either account, amount, currency, fee, fee account or date.
  Future<String> upsertTransfer({
    required String id,
    required String fromAccountId,
    required String toAccountId,
    required int amountMinor,
    required Currency currency,
    int feeMinor = 0,
    String? feeAccountId,
    required LocalDate date,
    String? description,
    int? legacyUpdatedAtMillis,
  }) async {
    await _refuseTombstoned('transfers', id);
    final existing = await _db.customSelect(
      'SELECT from_account_id, to_account_id, amount_minor, currency, '
      'fee_minor, fee_account_id, date FROM transfers WHERE id = ?',
      variables: [Variable<String>(id)],
    ).get();
    if (existing.isNotEmpty) {
      final r = existing.single;
      _requireSame('transfers', id, {
        'from_account_id': (r.read<String>('from_account_id'), fromAccountId),
        'to_account_id': (r.read<String>('to_account_id'), toAccountId),
        'amount_minor': (r.read<int>('amount_minor'), amountMinor),
        'currency': (r.read<String>('currency'), currency.code),
        'fee_minor': (r.read<int>('fee_minor'), feeMinor),
        'fee_account_id': (r.read<String?>('fee_account_id'), feeAccountId),
        'date': (r.read<String>('date'), date.toString()),
      });
    }

    final stamp = _stamp(legacyUpdatedAtMillis);
    final companion = TransfersCompanion(
      id: Value(id),
      hlc: Value(stamp.hlcSql),
      updatedAt: Value(stamp.updatedAt),
      lastDeviceId: Value(stamp.deviceSql),
      fromAccountId: Value(fromAccountId),
      toAccountId: Value(toAccountId),
      amountMinor: Value(amountMinor),
      currency: Value(currency),
      feeMinor: Value(feeMinor),
      feeAccountId: Value(feeAccountId),
      date: Value(date),
      description: Value(description),
    );
    if (existing.isEmpty) {
      await _db.into(_db.transfers).insert(companion);
    } else {
      await (_db.update(_db.transfers)..where((t) => t.id.equals(id)))
          .write(companion.copyWith(id: const Value.absent()));
    }
    return stamp.hlcSql;
  }

  // ─── Corrections (spec 04 section 6.1) ──────────────────────────────────

  /// Whether the stored transaction [id] differs from the given money-bearing
  /// values (account, type, amount, currency, date). False when no such row
  /// exists. Lets a planner choose between an in-place update and a correction
  /// without provoking [MoneyFactChangedException].
  Future<bool> transactionMoneyChanged({
    required String id,
    required String accountId,
    required String entryType,
    required int amountMinor,
    required Currency currency,
    required LocalDate date,
  }) async {
    final existing = await _db.customSelect(
      'SELECT account_id, entry_type, amount_minor, currency, date '
      'FROM transactions WHERE id = ?',
      variables: [Variable<String>(id)],
    ).get();
    if (existing.isEmpty) return false;
    final r = existing.single;
    return r.read<String>('account_id') != accountId ||
        r.read<String>('entry_type') != entryType ||
        r.read<int>('amount_minor') != amountMinor ||
        r.read<String>('currency') != currency.code ||
        r.read<String>('date') != date.toString();
  }

  /// The transfer counterpart of [transactionMoneyChanged].
  Future<bool> transferMoneyChanged({
    required String id,
    required String fromAccountId,
    required String toAccountId,
    required int amountMinor,
    required Currency currency,
    required int feeMinor,
    required String? feeAccountId,
    required LocalDate date,
  }) async {
    final existing = await _db.customSelect(
      'SELECT from_account_id, to_account_id, amount_minor, currency, '
      'fee_minor, fee_account_id, date FROM transfers WHERE id = ?',
      variables: [Variable<String>(id)],
    ).get();
    if (existing.isEmpty) return false;
    final r = existing.single;
    return r.read<String>('from_account_id') != fromAccountId ||
        r.read<String>('to_account_id') != toAccountId ||
        r.read<int>('amount_minor') != amountMinor ||
        r.read<String>('currency') != currency.code ||
        r.read<int>('fee_minor') != feeMinor ||
        r.read<String?>('fee_account_id') != feeAccountId ||
        r.read<String>('date') != date.toString();
  }

  /// Corrects transaction [oldId]: inserts [newId] as a row that supersedes
  /// it and marks the original `superseded_by_id`. The original is retained
  /// (spec 04 section 6.1, "Correct"); its money facts are never edited.
  ///
  /// Returns the new row's `hlc`. Refuses a tombstoned or already-superseded
  /// original, and a [newId] that already exists.
  Future<String> supersedeTransaction({
    required String oldId,
    required String newId,
    required String accountId,
    String? categoryId,
    required String entryType,
    required int amountMinor,
    required Currency currency,
    required LocalDate date,
    String? description,
    int? legacyUpdatedAtMillis,
  }) async {
    await _requireSupersedable('transactions', oldId, newId);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.transactions).insert(
          TransactionsCompanion(
            id: Value(newId),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            accountId: Value(accountId),
            categoryId: Value(categoryId),
            entryType: Value(entryType),
            amountMinor: Value(amountMinor),
            currency: Value(currency),
            date: Value(date),
            description: Value(description),
            supersedesId: Value(oldId),
          ),
        );
    await _markSuperseded('transactions', oldId, newId);
    return stamp.hlcSql;
  }

  /// The transfer counterpart of [supersedeTransaction].
  Future<String> supersedeTransfer({
    required String oldId,
    required String newId,
    required String fromAccountId,
    required String toAccountId,
    required int amountMinor,
    required Currency currency,
    int feeMinor = 0,
    String? feeAccountId,
    required LocalDate date,
    String? description,
    int? legacyUpdatedAtMillis,
  }) async {
    await _requireSupersedable('transfers', oldId, newId);
    final stamp = _stamp(legacyUpdatedAtMillis);
    await _db.into(_db.transfers).insert(
          TransfersCompanion(
            id: Value(newId),
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            fromAccountId: Value(fromAccountId),
            toAccountId: Value(toAccountId),
            amountMinor: Value(amountMinor),
            currency: Value(currency),
            feeMinor: Value(feeMinor),
            feeAccountId: Value(feeAccountId),
            date: Value(date),
            description: Value(description),
            supersedesId: Value(oldId),
          ),
        );
    await _markSuperseded('transfers', oldId, newId);
    return stamp.hlcSql;
  }

  Future<void> _requireSupersedable(
    String table,
    String oldId,
    String newId,
  ) async {
    final old = await _db.customSelect(
      'SELECT deleted_at, superseded_by_id FROM $table WHERE id = ?',
      variables: [Variable<String>(oldId)],
    ).get();
    if (old.isEmpty) {
      throw StateError('$table/$oldId does not exist, so it cannot be '
          'corrected.');
    }
    if (old.single.read<int?>('deleted_at') != null) {
      throw TombstonedRowException(table, oldId);
    }
    if (old.single.read<String?>('superseded_by_id') != null) {
      throw StateError('$table/$oldId was already corrected; correct its '
          'current replacement instead.');
    }
    if (await _exists(table, newId)) {
      throw StateError('$table/$newId already exists.');
    }
  }

  Future<void> _markSuperseded(String table, String oldId, String newId) async {
    final stamp = _stamp(null);
    await _db.customStatement(
      'UPDATE $table SET superseded_by_id = ?, hlc = ?, updated_at = ?, '
      'last_device_id = ? WHERE id = ?',
      [newId, stamp.hlcSql, stamp.updatedAt, stamp.deviceSql, oldId],
    );
  }

  /// Fills in `legacy_json` (and, for tasks, `category`) on a row that was
  /// edited here before the mapping that produces them was applied, and
  /// touches nothing else: no user-edited field, no `updated_at`. A value
  /// already present is never overwritten. `legacy_json` is a normal
  /// replicated field, so a row that changes gets a fresh `hlc`/device stamp.
  ///
  /// Returns true when the row changed.
  Future<bool> backfillLegacyJson({
    required String table,
    required String id,
    required String legacyJson,
    String? category,
  }) async {
    const allowed = {
      'tasks',
      'projects',
      'areas',
      'subtasks',
      'recurrence_rules',
    };
    if (!allowed.contains(table)) {
      throw ArgumentError.value(table, 'table', 'has no legacy_json');
    }
    await _refuseTombstoned(table, id);
    final withCategory = table == 'tasks' && category != null;
    final rows = await _db.customSelect(
      'SELECT legacy_json AS lj'
      '${withCategory ? ', category AS cat' : ''} FROM $table WHERE id = ?',
      variables: [Variable<String>(id)],
    ).get();
    if (rows.isEmpty) return false;
    final needJson = rows.single.read<String?>('lj') == null;
    final needCategory =
        withCategory && rows.single.read<String?>('cat') == null;
    if (!needJson && !needCategory) return false;
    final stamp = _sync.stamp();
    await _db.customStatement(
      'UPDATE $table SET hlc = ?, last_device_id = ?'
      '${needJson ? ', legacy_json = ?' : ''}'
      '${needCategory ? ', category = ?' : ''} WHERE id = ?',
      [
        stamp.hlcSql,
        stamp.deviceSql,
        if (needJson) legacyJson,
        if (needCategory) category,
        id,
      ],
    );
    return true;
  }

  // ─── Reporting ──────────────────────────────────────────────────────────

  /// Live row count of every table in the schema, keyed by table name.
  ///
  /// "Live" means not tombstoned for replicating tables, and every row for
  /// local-only ones. The report proves what was stored by reading this, not
  /// by trusting what the plan said it would store.
  Future<Map<String, int>> liveCounts() async {
    final counts = <String, int>{};
    for (final spec in schemaTables) {
      // Sync bookkeeping is not something the importer stores.
      if (syncBookkeepingTables.contains(spec.name)) continue;
      final where = spec.replicates ? ' WHERE deleted_at IS NULL' : '';
      final row = await _db
          .customSelect('SELECT COUNT(*) AS n FROM ${spec.name}$where')
          .getSingle();
      counts[spec.name] = row.read<int>('n');
    }
    return counts;
  }

  /// Every row of every table as canonical JSON text, for exact before/after
  /// comparison (an import that must change nothing, or a rollback that must
  /// leave the database untouched).
  ///
  /// Tables in registry order, rows sorted by their own serialised form, keys
  /// sorted. Optionally restricted to [tables].
  Future<String> canonicalDump({Iterable<String>? tables}) async {
    final names = [
      ...tables ??
          [
            for (final s in schemaTables)
              if (!syncBookkeepingTables.contains(s.name)) s.name,
          ],
    ]..sort();
    final out = <String, Object?>{};
    for (final name in names) {
      specFor(name); // rejects anything that is not a registered table
      final rows = await _db.customSelect('SELECT * FROM $name').get();
      final encoded = [
        for (final r in rows)
          jsonEncode(Map.fromEntries(
            r.data.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
          )),
      ]..sort();
      out[name] = encoded;
    }
    return jsonEncode(out);
  }

  // ─── Helpers ────────────────────────────────────────────────────────────

  void _requireNaturalId(String id, Uuid expected, String table) {
    if (id != expected.toString()) {
      throw ArgumentError.value(
        id,
        'id',
        '$table ids are derived from the natural key; expected $expected',
      );
    }
  }

  void _requireSame(
    String table,
    String id,
    Map<String, (Object?, Object?)> fields,
  ) {
    for (final entry in fields.entries) {
      if (entry.value.$1 != entry.value.$2) {
        throw MoneyFactChangedException(table, id, entry.key);
      }
    }
  }
}
