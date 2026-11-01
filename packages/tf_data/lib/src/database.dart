/// The database, its pragmas and its migrations.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import 'registry/table_registry.dart';
import 'tables/converters.dart';
import 'tables/tables.dart';

part 'database.g.dart';

/// Schema v2 (v1 plus the local-only import ledger).
///
/// The connection is supplied by the caller, because it differs per platform
/// and this package must not know which platform it is on. Tests pass an
/// in-memory native connection; the app passes its own.
@DriftDatabase(
  tables: [
    Device,
    DevicePreferences,
    Areas,
    Projects,
    Tasks,
    Subtasks,
    Tags,
    TaskTags,
    Habits,
    HabitCompletions,
    HabitSkips,
    RecurrenceRules,
    RecurrenceOverrides,
    Accounts,
    FinanceCategories,
    Transactions,
    Transfers,
    ImportRuns,
    ImportRecords,
  ],
)
class TaskFlowDatabase extends _$TaskFlowDatabase {
  TaskFlowDatabase(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          for (final statement in _indexStatements) {
            await customStatement(statement);
          }
        },
        onUpgrade: (m, from, to) async {
          // One step per version, forever (A section 1.2): a user on v1 runs
          // exactly the steps between their version and the current one.
          if (from < 2) {
            await m.createTable(importRuns);
            await m.createTable(importRecords);
            for (final statement in _importLedgerIndexStatements) {
              await customStatement(statement);
            }
          }
        },
        beforeOpen: (details) async {
          // ── The pragma the whole design rests on ──────────────────────────
          //
          // SQLite ships with foreign key enforcement OFF, per connection, for
          // backwards compatibility. Without this line every FOREIGN KEY in the
          // schema is a comment: RESTRICT restricts nothing, a delete that
          // should be refused succeeds, and orphan rows accumulate silently.
          //
          // It has to run on every connection, not once at creation, and it
          // cannot be set inside a transaction — hence beforeOpen. A test
          // asserts it is actually on, because a typo here fails silently and
          // would not show up until data was already corrupt.
          await customStatement('PRAGMA foreign_keys = ON');

          // Write-ahead logging: readers do not block the writer. The old app
          // froze the UI during finance recalculation for exactly this reason.
          await customStatement('PRAGMA journal_mode = WAL');

          // Wait rather than throw when another connection holds the write
          // lock. The default is to fail instantly with SQLITE_BUSY.
          await customStatement('PRAGMA busy_timeout = 5000');

          if (details.wasCreated) {
            // Nothing to seed yet. The device row is written by the app on
            // first launch, because only it knows the platform and label.
          }
        },
      );

  /// Whether foreign key enforcement is actually on for this connection.
  ///
  /// Exposed so the check is a real query rather than a belief about what
  /// `beforeOpen` did.
  Future<bool> foreignKeysEnabled() async {
    final row = await customSelect('PRAGMA foreign_keys').getSingle();
    return row.data.values.first == 1;
  }

  /// Rows that violate a foreign key, if any.
  ///
  /// Empty is the only acceptable answer. Used by the database health screen
  /// and by tests after a migration, since a migration is the one operation
  /// that can leave a well-formed schema holding malformed data.
  Future<List<QueryRow>> foreignKeyViolations() =>
      customSelect('PRAGMA foreign_key_check').get();
}

/// Indexes created alongside the schema.
///
/// **SQLite does not index foreign keys automatically.** Most databases do, and
/// the assumption that this one does too is a standard and expensive mistake:
/// without these, every `ON DELETE RESTRICT` check and every "children of this
/// row" query is a full table scan. It also makes the subtree walk that
/// tombstoning depends on scale with the size of the whole table rather than
/// the size of the subtree.
///
/// Built from [dependencyGraph] rather than listed by hand, so a new edge
/// cannot be declared without getting its index.
final List<String> _indexStatements = [
  ..._importLedgerIndexStatements,
  for (final edge in dependencyGraph)
    'CREATE INDEX IF NOT EXISTS idx_${edge.child}_${edge.childColumn} '
        'ON ${edge.child} (${edge.childColumn})',

  // Tombstone filtering runs on every read of every replicating table, so the
  // column it filters on is indexed everywhere it exists.
  for (final spec in schemaTables)
    if (spec.replicates)
      'CREATE INDEX IF NOT EXISTS idx_${spec.name}_deleted_at '
          'ON ${spec.name} (deleted_at)',

  // The ordering key. COLLATE BINARY is inherited from the column, which is
  // why the column states it explicitly.
  for (final spec in schemaTables)
    if (spec.replicates)
      'CREATE INDEX IF NOT EXISTS idx_${spec.name}_hlc ON ${spec.name} (hlc)',

  // Balance and statement queries always filter by account and date together.
  'CREATE INDEX IF NOT EXISTS idx_transactions_account_date '
      'ON transactions (account_id, date)',
  'CREATE INDEX IF NOT EXISTS idx_transfers_date ON transfers (date)',

  // Streak calculation walks a single habit backwards through dates.
  'CREATE INDEX IF NOT EXISTS idx_habit_completions_habit_date '
      'ON habit_completions (habit_id, date)',

  // ── Uniqueness among live rows only ────────────────────────────────────
  //
  // A plain table-level UNIQUE constraint cannot tell a live collision from
  // a tombstoned one: the row a soft delete marks gone still physically
  // exists, so it would keep blocking a name or number that is, from the
  // user's point of view, available again. A partial index is the correct
  // tool — SQLite evaluates the WHERE clause per row, so a tombstoned row
  // simply is not indexed and cannot conflict.
  //
  // habit_completions, habit_skips and recurrence_overrides carry the same
  // problem in principle (their naturalKey-derived ids would collide with a
  // tombstoned row's id on "undo then redo"), but no repository touches
  // those tables yet. Whoever builds one should either apply the same fix
  // here or design deliberate revive-on-id-collision semantics instead —
  // this is a known gap, not a decision that reusing an id is fine.
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_tasks_task_number '
      'ON tasks (task_number) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_tags_name '
      'ON tags (name) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_task_tags_pair '
      'ON task_tags (task_id, tag_id) WHERE deleted_at IS NULL',
];

/// Indexes for the v2 import ledger. Shared by `onCreate` and the v1 -> v2
/// upgrade so the two paths cannot drift apart.
const List<String> _importLedgerIndexStatements = [
  // "What did this run touch" and "which ledger rows point at this target".
  'CREATE INDEX IF NOT EXISTS idx_import_records_run_id '
      'ON import_records (run_id)',
  'CREATE INDEX IF NOT EXISTS idx_import_records_target '
      'ON import_records (target_table, target_id)',
  'CREATE INDEX IF NOT EXISTS idx_import_runs_source_sha256 '
      'ON import_runs (source_sha256)',
];
