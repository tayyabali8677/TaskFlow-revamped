# P9-T09 large-data budgets (ST-11)

The generator is `packages/tf_data/lib/large_data.dart` (`LargeDataGenerator`, seed 20261109, deterministic). From the command line:

```bash
dart tool/make_large_db.dart /tmp/taskflow-large.sqlite [seed]   # repository root; refuses to overwrite
```

Default size: 10,000 tasks (about 55 percent completed over five years, 40 projects, 6 areas, 30 tags, about 10,000 tag links), 20,000 ledger rows over five years in two currencies (6 accounts, 20 categories, 3 percent voided), 25 habits with about 32,000 completions, 2,000 notes in five scripts with the search index built, 5,000 focus sessions. The file is about 39 MB. It writes with change capture suspended (as an import does), so no outbox rows exist; that matches a database that finished syncing. It also fills an old schema (skips tables and columns the version does not have), which is how the v1 migration test gets its data.

## Where the budgets are tests

| Test | Runs in the gate | What it asserts |
|---|---|---|
| `packages/tf_data/test/perf/large_data_budget_test.dart` | yes (about 5 s) | list, Today, Inbox/Upcoming/Someday, project by title, text filters, task and note search (ASCII, accented, Chinese, Arabic, Urdu), analytics read and calculators, finance ledger snapshot and month figures; generator determinism |
| `apps/taskflow/test/perf/large_lists_test.dart` | yes (about 27 s) | Tasks, Notes, Transactions (table and grouped list) on the large database: only a screenful of rows is built (fewer than 120 sliver children), still true after scrolling 60,000 to 80,000 px, first frames inside a budget |
| `packages/tf_data/test/perf/large_migration_test.dart` | no, tag `large` (about 57 s) | a large v1 database migrates to the latest version inside the bound, rows and links preserved, no foreign key broken; a large latest-version file reopens inside the startup budget |

The gate (`tool/gate.sh`) skips the `large` tag (`dart test -x large`); `tool/gate.sh --large` or `dart test -t large` in `packages/tf_data` runs it. CI's tf_data job runs plain `dart test`, so it includes the tagged test.

## Reference run (Linux container, in-memory SQLite, 2026-11-09)

Budgets are ceilings at least ten times the measurement, except the migration (about 5 times; it is a one-off, and its real cost is the finding below).

| Measurement | Measured | Budget |
|---|---|---|
| generate the whole data set | 1.4 s | 120 s |
| list: all tasks, first emission | 112 ms | 5 s |
| list: Today | 23 ms | 5 s |
| list: Inbox, Upcoming, Someday | 9 to 13 ms | 5 s each |
| list: a project by title | 6 ms | 5 s |
| list: text filter ASCII, non-ASCII | 12 ms, 46 ms | 5 s |
| search tasks: ASCII, accented | 18 to 20 ms | 5 s |
| search tasks: Chinese, Arabic (Dart fold of 10k rows) | 104 to 109 ms | 5 s |
| search notes (FTS, any language) | 0 to 22 ms | 3 s |
| analytics: reader plus six calculators over a year | 232 ms | 20 s |
| finance: ledger snapshot (20,000 rows) | 267 ms | 15 s |
| finance: month figures (both currencies) | 41 ms | 10 s |
| finance trends: net worth, cash flow, categories for every period and both currencies (P15-T07) | 268 ms | 5 s |
| finance trends: snapshot plus the all-time window, as the screen runs it | 306 ms | 5 s |
| year heatmap: completion days for one year and for five years (P15-T05) | 46 ms | 2 s |
| year heatmap: focus minutes per day for one year and for five years (P16) | 8 ms | 2 s |
| finance trends with the P16 insights (savings rate, projection, payees, weekday pattern), every period and both currencies | 241 ms | 5 s |
| finance trends: every month compared with the one before, five years (P16) | 103 ms | 5 s |
| finance trends: the all-time CSV through the exporter (P16) | 305 ms | 5 s |
| statements: recorded instants and the as-recorded month-against-month for every account, 12 months (P16) | 166 ms | 5 s |
| Tasks screen, first frames on 10k tasks | 2.7 s | 30 s |
| Notes screen on 2k notes | 0.4 s | 20 s |
| Transactions table / grouped list on 20k rows | 2.6 s / 1.2 s | 60 s each |
| reopen the 39 MB file and answer a query | 29 ms | 10 s |
| migrate a large v1 database to v10 | 53 s | 300 s |

## Finding: the migration of a large old database is slow

A v1 database with 10,000 tasks, 20,000 ledger rows and 32,000 habit completions takes 53 s to migrate (measured per step: v5 to v6 about 19.5 s, the habit field-clock backfill; v7 to v8 about 32 s, the ledger rebuild with CHECKs; every other step under 1 s). It runs in one transaction and is safe, but a phone may take three to five times as long, and the user sees a stalled launch. Only a person with a very old v1-v5 database holding that much data meets it (a v9 database upgrades in well under a second). The steps are released, append-only code, so this task did not touch them. Options if it matters: a progress screen during upgrade (the pre-update backup of P9-T12 already runs first), or batching the two backfills (multi-row inserts, one statement per few thousand rows instead of one per row).

## Not measured here (needs a device)

Frame timing on a low-end Android phone (`flutter drive --profile`), memory, and cold start of the real app; the numbers above are a desktop CPU with in-memory SQLite.
