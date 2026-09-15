> # 🔒 FROZEN — 2026-09-15
> Part of the frozen Stage A/B specification. Changes only by explicit owner decision.
> Binding on schema v1. Sections 5.1.1, 5.3 and 6.1 are contracts, not guidance.

# Sync Readiness Strategy

Required before Phase 0. Decided in the Stage B review: **cross-device sync between Windows and Android is intended, will not be built now, and must be addable later without redesigning every entity.**

This document defines what "sync-ready" means concretely, so schema v1 carries the right shape from the first migration.

---

## 1. Why this has to be decided now

Retrofitting sync is expensive in exactly one way: it changes the identity and history of every row in every table.

If schema v1 ships without it, adding sync later means a migration that touches all 40 tables, invents identity for rows that already exist, has no record of what was deleted, and has no way to order edits that happened on two devices. That migration is harder and riskier than the sync engine itself.

The columns cost almost nothing to carry. Writing them from day one is cheap insurance. Backfilling them is not.

---

## 2. What is and is not in scope

### In scope now (Phase 0, schema v1)

- Globally unique, client-generated identity for every row
- A causally orderable change clock on every row
- Deletion recorded as a fact, not as an absence
- A per-entity conflict class decided and documented
- Derived values kept out of the synced surface
- Deterministic ids where a natural uniqueness key exists
- Content-addressed file references
- Tests that these invariants hold

### Explicitly not in scope now

- Any sync engine, server, transport or protocol
- Accounts, auth or identity of a person
- Network code of any kind
- A sync settings screen
- Encryption at rest or in transit
- Conflict resolution UI

**Nothing in the app reads the sync columns in v1.** They are written and maintained, and that is all. No feature depends on them, no screen shows them.

---

## 3. The sync model to design for

Assume, when sync arrives:

- **Local-first.** Every device has a complete local database and works fully offline. The network is an optimisation, never a requirement. This is already true of the app.
- **Two to three devices, one person.** Not multi-user, not real-time collaboration, no presence. That removes an enormous amount of difficulty.
- **Eventual consistency.** Devices converge. There is no authoritative live copy.
- **Replicated changes, not replicated state.** Devices exchange what changed, and each applies it locally.

This is the cheapest model that works and it matches how the app is already built. Designing for anything stronger would be over-engineering.

---

## 4. Identity

### 4.1 Primary keys

**Every primary key is a client-generated UUID, stored as TEXT.** Never an autoincrementing integer.

Prefer **UUIDv7** over v4: it is time-ordered, so it keeps B-tree index locality and sequential insert performance, which v4 destroys. Same uniqueness guarantee, better behaviour as a primary key.

The current app already uses `crypto.randomUUID()` for ids, so this is a continuation, not a change.

### 4.2 Device identity

One row in a `device` table, generated on first launch, never changes:

| Column | Purpose |
|---|---|
| `device_id` | UUID, this install |
| `label` | User-visible name, for a future sync screen |
| `platform` | `windows` or `android` |
| `created_at` | First launch |

Every mutation records the `device_id` that made it. This is what makes "which device wrote this" answerable later.

### 4.3 The task number problem

`tasks.task_number` is a human-facing sequential identifier (TASK-001). **Sequential counters do not survive sync.** Two devices offline will both allocate 42.

Three options, decided now:

| Option | Trade-off |
|---|---|
| **A. Block allocation per device** | Each device claims a range. Numbers stay short but become non-contiguous, which looks odd |
| **B. Assign on first sync** | Contiguous and clean, but a task has no number until it syncs, which is bad offline |
| **C. Device-prefixed** | `A-42`, `B-17`. Always available offline, never collides, slightly uglier |

**Recommendation: C, with the prefix hidden when only one device exists.** A single-device user sees `TASK-042` exactly as today. The prefix appears only once a second device joins, at which point its meaning is obvious. No renumbering, no collision, no offline gap.

This must be decided before v1 because the column's format is part of the schema and appears in the UI.

---

## 5. Change tracking

Every synchronisable table carries four columns:

| Column | Type | Meaning |
|---|---|---|
| `hlc` | TEXT | Hybrid logical clock of the last write. The ordering key. |
| `updated_at` | INTEGER | Wall-clock millis UTC. **Display only. Never used for ordering.** |
| `last_device_id` | TEXT | Which device wrote it |
| `deleted_at` | INTEGER, nullable | Tombstone. Null means live. |

### 5.1 Why a hybrid logical clock and not `updated_at`

Device clocks disagree. A phone can be minutes off a laptop, and a user can change a device clock manually. Ordering edits by wall clock therefore produces wrong answers: an older edit can win because that device's clock was fast.

A **hybrid logical clock** is a pair of (wall-clock component, logical counter, device id) that:

- Advances monotonically on each device regardless of clock adjustments
- Absorbs the maximum of any clock it has seen, so causality is preserved across devices
- Stays close to real time, so it remains debuggable and sortable by humans
- Breaks ties deterministically with the device id, so every device reaches the same answer independently

It is roughly 60 lines of pure Dart and belongs in `tf_domain` with its own tests. It is the single most important piece of this document.

**Rule: `hlc` orders. `updated_at` displays. They are never swapped.**

### 5.1.1 Canonical serialised form

`hlc` is stored as TEXT and sorted by the database. Its encoding is therefore part of the schema contract, not an implementation detail. **Lexicographic byte order must equal causal order.** If that property fails, every `ORDER BY hlc` and every comparison silently produces wrong answers.

**Format: 34 characters, fixed width, always.**

```
tttttttttttt-cccc-dddddddddddddddd
│            │    │
│            │    └─ 16 hex chars: device discriminator (64 bits)
│            └────── 4 hex chars: logical counter (16 bits)
└─────────────────── 12 hex chars: physical time, milliseconds (48 bits)
```

| Component | Width | Encoding | Range |
|---|---|---|---|
| Physical time | 12 | Lowercase hex, zero-padded, unsigned millis since Unix epoch | 48 bits, valid to year 10889 |
| Logical counter | 4 | Lowercase hex, zero-padded | 0 to 65535 events within one millisecond |
| Device discriminator | 16 | Lowercase hex, the first 64 bits of the device UUID | Tie-break only |

Example: `0193c4e8a1f0-0000-8f2a11d4c0b37e91`

**Encoding rules, all mandatory:**

1. **Lowercase hex only.** Mixing cases breaks ordering, because `'A'` (0x41) sorts before `'a'` (0x61). The codec rejects uppercase on parse rather than normalising it, so a bad writer is caught immediately.
2. **Fixed width, always zero-padded.** Variable width breaks lexicographic ordering entirely: `"9"` sorts after `"10"`.
3. **Separators are literal `-` (0x2D).** They sit below every hex digit in byte order, so they never disturb ordering between fields. They exist for human readability and to make a malformed value obvious.
4. **Total length is exactly 34.** A length check is the cheapest possible validation.

**Why hex and not zero-padded decimal:** both sort correctly when fixed width. Hex is chosen because it packs 48 bits into 12 characters instead of 15, and it maps directly onto the integer components with no conversion ambiguity.

### 5.1.2 Database column contract

```sql
hlc TEXT NOT NULL COLLATE BINARY
```

**`COLLATE BINARY` is required and must be explicit.** SQLite's default for TEXT is BINARY, which is correct, but an inherited or accidentally applied `NOCASE` collation would make ordering case-insensitive and break the tie-break component. Stating it in the schema makes the requirement visible and makes the schema assertion test meaningful.

Indexes on `hlc` inherit the column collation, so the same rule covers them.

### 5.1.3 Counter overflow

If more than 65535 events occur within a single millisecond on one device, the counter saturates. The handling is defined, not left to chance: **advance the physical time component by one millisecond and reset the counter to zero.** The clock stays monotonic and slightly ahead of real time, which is exactly what an HLC is allowed to do.

This is unreachable in practice for this app, but an undefined overflow is a silent corruption, so it is specified.

### 5.1.4 Required tests

| Test | Asserts |
|---|---|
| Lexicographic equals causal | For a large random sample of clock pairs, `a.toString().compareTo(b.toString())` has the same sign as `a.compareTo(b)` |
| Fixed width invariant | Every generated value is exactly 34 characters, across the full range including epoch-zero and maximum values |
| Charset invariant | Only lowercase hex and `-` are ever emitted |
| Parse rejects malformed | Wrong length, uppercase hex, missing separators and non-hex characters all fail, loudly |
| Round trip | Parse then serialise returns the identical string |
| SQLite ordering agrees | Rows inserted in random order and read back with `ORDER BY hlc` come out in causal order. **Run against real SQLite, not just Dart comparison**, because the storage layer is where a collation mistake would appear |
| Counter overflow | Exceeding 65535 events in one millisecond advances physical time and stays monotonic |
| Monotonic under clock regression | Moving the device clock backwards never produces a value that sorts earlier than the previous one |
| Cross-device tie-break | Two devices at an identical time and counter resolve deterministically, and both devices agree on the winner |

### 5.2 Tombstones

A delete sets `deleted_at` and advances `hlc`. The row is not removed.

Without this, a delete on device A cannot beat an edit on device B, and the deleted row comes back. Resurrection is the most common and most confusing sync bug.

Consequences:

- Every query filters `deleted_at IS NULL`. This must live in the repository layer so no feature can forget it. A Drift view per table, or a shared query mixin.
- Tombstones need a retention policy: purge after a period comfortably longer than the longest realistic offline gap. Ninety days is a reasonable starting point. Purging is a maintenance job, not a user action.
- Tombstone purge must be tested, because purging too early causes resurrection.

### 5.3 Tombstones versus foreign-key cascades

This is the point where the relational design and the sync design collide, and getting it wrong destroys data silently.

**The conflict.** The audit requires `PRAGMA foreign_keys = ON` and real `ON DELETE CASCADE` constraints. But a physical cascade removes child rows without leaving tombstones. Device A deletes a project, SQLite physically erases its 40 tasks, and nothing records that those tasks were deleted. Device B never learns. On the next merge, B's 40 tasks come back as orphans pointing at a project that no longer exists.

**The rule: user-facing deletion is always soft. Physical cascade is reserved for garbage collection.**

#### 5.3.1 Two distinct operations

| Operation | Trigger | Mechanism | Replicates |
|---|---|---|---|
| **Soft delete** | Every user-facing delete, without exception | Sets `deleted_at` and advances `hlc` on the parent **and on every synchronisable descendant**, in one transaction | Yes |
| **Physical purge** | Tombstone GC only, after the retention window | Physically removes rows whose tombstones have expired | No. By then the deletion has replicated |

A user delete never issues a `DELETE` statement against a synchronisable table.

#### 5.3.2 Cascade policy per relationship

Foreign keys stay declared, because they still enforce referential integrity against bugs. What changes is the action.

| Child class | FK action | Deletion handling |
|---|---|---|
| **Synchronisable child** (subtasks, key results, milestones, habit completions, repayments, comments, note versions) | `ON DELETE RESTRICT` or `NO ACTION` | The repository writes tombstones to the whole subtree transactionally. Physical deletion is blocked, which is the point: it makes an accidental hard delete fail loudly instead of silently erasing history |
| **Local-only child** (caches, local indexes, the `device` table, any local-only derived table) | `ON DELETE CASCADE` | Physical cascade is fine. Nothing replicates, so nothing is lost |
| **Set membership** (task_tags, sprint_tasks, note_task_links) | `ON DELETE RESTRICT` | Membership rows get their own tombstones per Class 5. A physical cascade here causes the reappearing-tag bug |
| **Restrict-by-policy** (transactions to accounts) | `ON DELETE RESTRICT` | Already required by the audit. The user must reassign or the delete is refused |

#### 5.3.3 Transactional subtree tombstoning

**Dependent rows receive tombstones transactionally.** This is a hard requirement, not a preference.

When the user deletes a project:

1. One `transaction()` opens.
2. The repository walks the declared dependency graph to collect every synchronisable descendant.
3. Every collected row gets `deleted_at` and a fresh `hlc`, all sharing the same causal position.
4. The transaction commits, or nothing changes.

A partial subtree tombstone is worse than no tombstone: it produces a parent that is deleted on one device and children that are alive on another, which is exactly the orphan state the design is meant to prevent.

Consequences:

- **The dependency graph must be declared, not discovered.** A registry in `tf_data` names each parent-child edge and whether deletion cascades tombstones. A new table with no declared edges fails the same build check that catches an unclassified sync class.
- Deep subtrees (an area containing projects containing tasks containing subtasks, comments and attachments) can touch thousands of rows. The delete must stay one transaction, and the UI needs a progress state for large deletes.
- The destructive-confirm dialog (O-02) already states real counts. Those counts come from the same subtree walk, so the number the user is shown is the number actually tombstoned.

#### 5.3.4 Tombstone GC

Garbage collection is the only place physical deletion happens.

- It runs parent-last: descendants are purged before ancestors, so no FK constraint is violated mid-purge.
- It only purges rows whose tombstone is older than the retention window **and** whose subtree is fully tombstoned.
- It runs as a maintenance job with its own transaction, never during a user interaction.
- It is surfaced in S-95 Database health as a maintenance action and a reported statistic, not as a user-facing delete.

#### 5.3.5 Required tests

| Test | Asserts |
|---|---|
| No hard delete path | No repository method issues `DELETE` against a synchronisable table outside GC |
| Subtree completeness | Deleting a parent tombstones every declared descendant, at every depth |
| Atomicity | An injected failure mid-subtree leaves zero rows tombstoned |
| Causal coherence | Parent and descendants share one causal position, so no merge can revive a child under a dead parent |
| Cascade actions | No synchronisable FK declares `ON DELETE CASCADE`. This is a schema assertion, checked against the generated schema |
| GC ordering | Purge never violates a foreign key |
| GC eligibility | A row inside the retention window is never purged |
| Declared graph coverage | Every table with a parent has a declared edge |

---

## 6. Conflict classes

Every table is assigned to exactly one class. This is the core design work and it must be recorded per table in the schema documentation.

### Class 1: Field-level last-writer-wins

Mutable records where two devices might edit different fields.

**Tables** tasks, projects, areas, sections, goals, key results, milestones, sprints, habits, routine items, accounts, finance categories, budgets, savings goals, debts, automation rules, saved views, custom fields, note metadata, reading items, recurring rules, note folders, tags.

**Rule** Resolve per field, not per row. If device A changes the title and device B changes the due date, both survive. Row-level LWW would discard one of them for no reason.

**Cost** A per-field clock, or a change log of field-level edits. The simpler v1-compatible approach is to keep row-level `hlc` in the schema now and make the field-level layer additive later, since it needs no column change to the entity tables.

### Class 2: Append-only ledgers

Immutable facts. These are the safest data in the app and should never conflict.

**Tables** finance transactions, transfers, debt repayments, savings contributions, habit completions, habit skips, routine logs, focus sessions, activity log, automation logs, note versions, XP award events, RPG program days, badges, RPG cards.

**Rule** Merge by union. An entry is created once and never edited. Correcting a mistake creates a reversing entry rather than mutating the original.

**Consequence for finance:** this is why transactions must be immutable facts and balances must be derived. A ledger merges trivially. A stored balance cannot merge at all.

This class also resolves the audit's finding about float drift and the `contributeToGoal` corruption bug. The same design choice fixes both problems at once.

**See section 6.1.** An immutable ledger and a normal edit-and-delete interface are not automatically compatible. The reconciliation is specified there and is binding on every finance screen.

### 6.1 Reconciling the immutable ledger with edit and delete

Class 2 says money records are immutable. Every finance screen offers Edit and Delete. Both are true; this section defines how.

**Scope.** Money records are `transactions`, `transfers`, `savings_contributions` and `debt_repayments`. They are the four tables that move money.

#### Field tiers

Not every field on a money record is a money fact.

| Tier | Fields | Mutability |
|---|---|---|
| **Money-bearing** | amount, type, account, from/to account, charges, charges account, date | **Immutable.** Changing one is not an edit, it is a new fact |
| **Classification** | category | **Mutable via field-level LWW**, recorded in the activity log |
| **Annotation** | description, tags, receipt attachment, note | **Mutable via field-level LWW**, freely |

Category is deliberately mutable. Recategorising is a routine bulk action (S-59 offers it), and forcing 200 supersession rows to recategorise a year of groceries would be absurd. The trade-off is that budget and analytics history changes retroactively when a category changes, which is what users actually expect. This is a documented, accepted behaviour, not an oversight.

#### Three operations, three meanings

The UI must distinguish these. Collapsing them into one "edit" button is how ledgers get corrupted.

**1. Correct** (presented as "Edit")

The record was wrong when it was entered. The money event happened, but the recorded amount, account or date is inaccurate.

- Writes a **new row** that supersedes the original: `supersedes_id` points back, and the original gets `superseded_by_id`.
- Balance, budget and analytics computations include only rows that are neither superseded nor voided.
- The superseded row is retained forever (until tombstone GC) and is visible in a history view.
- The list shows one row, the current one, with an "edited" indicator and access to its history.
- Merges cleanly: supersession is append-only. Two devices correcting the same record produce a fork, resolved by taking the later `hlc` as current and retaining both in history. Nothing is lost.

**2. Reverse**

The money event genuinely happened and was then undone in reality: a refund, a returned purchase, a bounced transfer, a repayment that failed.

- Writes a **linked reversing entry** of equal magnitude and opposite effect, dated when the reversal actually occurred.
- **Both rows stay visible and both count.** They net to zero in balance terms but remain in the history, because both events really happened.
- `reverses_id` links the pair.
- This is the only correct treatment when the original event was real. Using Correct here would falsify history.

**3. Void** (presented as "Delete")

The record should never have existed: a duplicate entry, a test row, a mistake caught immediately.

- Sets a `voided_at` marker and advances `hlc`. **Not a physical delete**, and distinct from `deleted_at`.
- Excluded from every computation.
- Retained and visible in an audit view, so a balance discrepancy can always be traced.
- Voiding is itself reversible (un-void) until GC.

#### Why void is separate from the sync tombstone

`deleted_at` means "this row is gone and will be purged". `voided_at` means "this fact does not count but the record of it does". A voided transaction must remain inspectable long after a tombstoned task is purged, because reconciling a balance against a real bank statement months later requires seeing what was voided and when.

Both columns exist. They are never conflated.

#### Schema additions

On each of the four money tables:

| Column | Purpose |
|---|---|
| `supersedes_id` | Nullable FK to the row this corrects |
| `superseded_by_id` | Nullable, the inverse |
| `reverses_id` | Nullable FK to the row this reverses |
| `voided_at` | Nullable, void marker |
| `void_reason` | Nullable, optional user note |

Balance and analytics queries filter `superseded_by_id IS NULL AND voided_at IS NULL AND deleted_at IS NULL`. That predicate belongs in one place in the repository layer, never repeated in feature code.

#### UI consequences, binding on the finance screens

- **S-60 Transaction form** in edit mode is a correction. It must communicate that a corrected record is retained, not overwritten. A money-bearing change and an annotation-only change behave differently and should look different.
- **S-59 Transactions** shows superseded and voided rows only in a history or audit view, not in the default list. Rows that have been corrected carry an indicator.
- **S-59, S-62, S-64, S-66** all offer Delete. Every one of them is a Void.
- **Reverse needs its own action**, distinct from both Edit and Delete, on transactions, transfers and repayments. Refunds are common enough in a personal finance app to deserve a first-class path.
- **S-66 Debt detail** deleting a repayment is a void, and the remaining balance recomputes from the surviving repayments. It never mutates a stored remaining.
- **S-68 Statements** must reflect a specific point in time. A statement for a past month shows the rows that were current for that month, with corrections visible as such.
- An audit view is needed somewhere, most naturally in S-68 or S-95, showing every superseded and voided record with its reason.

#### Required tests

| Test | Asserts |
|---|---|
| Correction chain | Balance uses only the current row in a supersession chain of any depth |
| Void exclusion | A voided row affects no balance, budget, or analytic |
| Void retention | A voided row is still retrievable in the audit view |
| Reversal netting | An original plus its reversal net to zero, and both remain visible |
| Reversal is not a correction | A reversed row is not marked superseded |
| No mutation path | No repository method updates a money-bearing field in place, on any of the four tables |
| Annotation edits | Changing description, tags or category never creates a supersession row |
| Merge of concurrent corrections | Two devices correcting the same row converge on one current value with both retained in history |
| Balance equivalence | Balance computed from the ledger equals the hand-computed expected value across a fixture containing corrections, reversals and voids |

### Class 3: Derived, never synced

**Never stored as a synced column, in any table.**

Account balance, habit streak and longest streak, debt remaining, savings goal saved amount, XP total, level, stat XP totals, note word count, task vote count, season XP and task counts, budget spent, completion percentages.

**Rule** Each device computes these locally from its Class 1 and Class 2 data. They are either SQL views or values recomputed inside the transaction that invalidates them.

Syncing a derived value guarantees corruption: two devices each apply a delta to the same total and one is lost silently. The audit already documented this failure happening in the current app without any sync at all.

If a cached column is needed for performance, it must be marked as local-only and excluded from the change feed.

### Class 4: Singletons

**Tables** rpg_profile, rpg_program, settings, player_state, device.

**Rule** Field-level LWW, same as Class 1. The `device` table is local-only and never syncs.

### Class 5: Sets and join tables

**Tables** task_tags, sprint_tasks, task_relations, habit_target_days, note_task_links, transaction_tags.

**Rule** Membership needs its own tombstones, otherwise a removal loses to a stale addition and the tag reappears. Treat each membership row as a first-class row with its own id, `hlc` and `deleted_at`, not as a bare pair of foreign keys.

### Class 6: Long text bodies

**Tables** notes body, task description and notes, daily notes, journal entries, reflections.

**Rule** Field-level LWW would silently discard one device's writing session. That is the worst possible outcome for a notes app.

**Policy** LWW for the live value, but on a detected conflict the losing version is written into `note_versions` with a marker. Nothing is ever lost; the user can recover it from version history, which already exists as a feature.

Character-level merging (CRDT text) is deliberately out of scope. It is a large amount of complexity for a single-user two-device case where simultaneous editing of the same note is rare.

---

## 7. Deterministic ids for naturally unique rows

Several tables have a natural uniqueness key. The schema enforces it with a UNIQUE constraint:

- `habit_completions(habit_id, date)`
- `routine_logs(item_id, date)`
- `recurrence_overrides(rule_id, occurrence_date)`
- `budgets(category_id, period_month)`
- `mood_logs(date)`, `sleep_logs(date)`
- `rpg_program_days(day)`
- `badges(badge_type)`
- `rpg_cards(card_key)`

Under sync these create a problem. If both devices log the same habit on the same day offline, each generates a random UUID, and on merge you get either a constraint violation or two rows that should be one.

**Solution: derive the id deterministically from the natural key.**

```
id = uuidv5(namespace_for_table, "<habit_id>|<date>")
```

Both devices independently produce the **same id** for the same logical fact. The merge is then an ordinary LWW resolution on one row, not a duplicate-detection problem. The UNIQUE constraint and the primary key agree by construction.

This costs nothing now and removes an entire category of future bug. It must be applied in v1, because changing an id scheme later means rewriting every row and every foreign key that points at it.

---

## 8. Files

Attachments and receipts live in app-managed internal storage (Stage A decision).

**Rule** The database row stores `sha256`, `size_bytes`, `mime_type` and a storage key derived from the hash. It never stores an absolute path.

Content addressing means:

- The same file added on two devices deduplicates automatically
- File sync becomes a separate, resumable concern from row sync, which matters because a receipt photo is far larger than any row
- A row can arrive before its file. The UI needs a **pending-file state**: the attachment is known but not yet available locally. This is a real state to design, though not in v1.
- Integrity is verifiable. A corrupt file is detectable rather than silently wrong.

For v1 this is simply how files are stored. The sync benefit is free.

---

## 9. What this changes in Phase 0

### Schema

Every synchronisable table gains four columns (`hlc`, `updated_at`, `last_device_id`, `deleted_at`) plus a UUID text primary key. One new local-only `device` table. Deterministic ids on the eight naturally-keyed tables. Content-addressed file references.

### Domain (`tf_domain`)

- An `Hlc` value type with comparison, merge and serialisation
- A `DeviceId` value type
- A `SyncClass` annotation or registry, so every entity declares its class explicitly and a test can assert none is unclassified
- Deterministic id derivation helpers

### Data (`tf_data`)

- The repository layer stamps `hlc`, `updated_at` and `last_device_id` on every write. **No feature code ever sets them.**
- Every read filters tombstones. Enforced centrally, not per query.
- A tombstone purge job
- Derived values as views or transaction-scoped recomputation, never as synced columns

### Tests

Additions to the audit's Tier 1 and Tier 4:

| Test | Asserts |
|---|---|
| HLC monotonicity | The clock never goes backwards, including when the device wall clock jumps backwards |
| HLC causality | Merging a remote clock preserves happens-before ordering |
| HLC tie-break | Two devices resolve an identical timestamp to the same winner |
| Tombstone filtering | No repository read ever returns a tombstoned row, across every table |
| Tombstone purge | Purging respects the retention window |
| Deterministic ids | The same natural key produces the same id on two simulated devices |
| Sync class coverage | **Every table is assigned a class.** A new table with no class fails the build |
| No derived columns synced | No Class 3 value appears in the change surface |
| Stamping | Every write path sets the tracking columns. A write that skips them fails |

The "every table has a class" test is the one that keeps this honest over time. Without it, table 41 gets added in Phase 6 with no class and the whole strategy quietly lapses.

---

## 10. What is deliberately deferred

| Deferred | Why |
|---|---|
| Transport and protocol | Cannot be chosen sensibly before the app exists. Self-hosted, a file in a cloud folder, or a small server are all still open |
| Field-level clocks | Row-level `hlc` in v1 is sufficient. The field layer is additive and needs no entity schema change |
| Conflict resolution UI | Nothing to resolve until sync exists |
| Encryption | A separate decision, and easier once the transport is known |
| Multi-user | Not a product goal |
| Real-time | Not a product goal |

---

## 11. The rule that makes this work

**Sync-readiness is maintained by the repository layer and verified by tests. It is never a feature author's responsibility.**

If writing a feature requires remembering to stamp a clock or filter a tombstone, it will be forgotten, and one forgotten call site is enough to corrupt a merge. The same discipline that keeps widgets away from Drift keeps sync correctness out of feature code.

This is the same architectural boundary the audit already requires, doing a second job for free.
