# P2 sync design: amendments to 04-SYNC-READINESS and decisions record

Status: adopted by default on 2026-11-02 while the owner is away (MASTER-PLAN, "Owner decisions taken by default"). The four items marked **needs owner OK** change a frozen contract and are not final until the owner confirms them. Everything else is additive to schema v1 and needs no confirmation.

`docs/specs/04-SYNC-READINESS.md` is frozen and is **not edited**. This file amends it by reference: where the two disagree, this file wins for P2 and later, and the frozen text stays as the record of what schema v1 was built to. Plan: `docs/superpowers/plans/2026-11-01-P2-sync.md`. Defaults log: `docs/handoff/DECISIONS.md` (section "P2-T01").

## 1. What this amends

| 04-SYNC-READINESS | Says | Now |
|---|---|---|
| §2 "Explicitly not in scope now" (sync engine, transport, network code, sync settings screen, conflict UI) | Out of scope for v1 | In scope from P2. The sentence described Phase 0 and stays true of schema v1. |
| §4.3 task number format | `<2hex>-<n>`, "two offline devices never collide" | **Needs owner OK.** Prefix is a hash of the full device id, at least 4 base32 characters, and a residual collision is renumbered deterministically at merge (section 5). The UI still shows `TASK-<n>`. |
| §5.2 tombstones | A delete sets `deleted_at` and advances `hlc` | Unchanged, plus the rule in section 3.1: `deleted_at` has its own clock and only a write to it changes it. |
| §5.3.4 tombstone GC | Purge after the retention window | Purge also requires that every active peer has acknowledged the tombstone (section 3.4). |
| §6 Class 1 "Cost" | Row-level `hlc` now, field layer later | Field layer arrives as a side table (section 3.2). Entity tables are untouched, as §10 promised. |
| §6 Class 6 | Loser goes to `note_versions` | `note_versions` does not exist before P5. Until then the loser goes to local table `sync_conflict`, and P5 migrates it (section 3.3). |
| §7 deterministic id table | Eight tables | **Needs owner OK.** Adds `task_tags(task_id, tag_id)`: `id = uuidv5(ns_task_tags, task_id|tag_id)`. Concurrent adds collapse to one row; re-add after remove revives the same row. |
| §10 deferred items | Transport, field clocks, conflict UI, encryption | Decided in sections 3.2, 4 and 6. Multi-user and real-time stay out. |

## 2. Scope of P2

**Needs owner OK** (widens ROADMAP wording "tasks and projects only"). P2 syncs the whole task domain: `areas, projects, tasks, subtasks, tags, task_tags, recurrence_rules, recurrence_overrides`. A task tombstone cascades into `recurrence_rules` and `task_tags`; syncing the parent without those children would make local cascade state diverge. Other tables stay `syncEnabled: false` until their phase; each phase follows the plan's "extend sync to my tables" recipe (plan section 7). Attachments and files are not synced in P2. Restore-subtree is not a P2 feature (the revive rule supports it).

## 3. Engine rules

### 3.1 Delete semantics
`deleted_at` is a normal field with its own clock. A tombstone state changes only through a write that sets `deleted_at`. A concurrent edit to any other field never revives a deleted row, even with a higher clock; edits to a tombstoned row still merge into its other fields so a later restore shows them. Revive is an explicit write of `deleted_at = NULL` with a clock higher than the tombstone's. A live child arriving under a parent that was tombstoned later than the child's creation is applied already tombstoned with the parent's tombstone clock (deterministic, no extra message).

### 3.2 Field clocks live in a side table
Row-level `hlc` stays as is. Per-field clocks go in local-only table `sync_field_clock(table_name, row_id, column_name, hlc, prev_hlc)`, filled by generated triggers, plus an outbox and a few other local-only tables (plan section 2.3). The wire unit is a `RowState`: a map of column to `{value, hlc, prev}` plus `deleted_at` as one more field. Merge is per field, higher `hlc` wins. This is a delta-state CRDT: commutative, associative and idempotent, so duplicated, reordered or retried delivery cannot change the outcome.

### 3.3 Long text (Class 6)
Live value by field clock. A write is concurrent with the version it replaced when the winning write's `prev` is not the losing write's clock. The loser is returned as a conflict record and stored in `sync_conflict` (user-visible in diagnostics) so no writing session is lost. A write that skipped an intermediate version looks concurrent too: that creates an extra recoverable entry and never loses text. In P2 this covers `tasks.notes` and `projects.description`.

### 3.4 Tombstone GC
A tombstone is purgeable when `deleted_at < now - 90 days` (existing retention) **and** its row clock is at or below the ack floor: the minimum over active peers of the newest clock each has acknowledged. With no peers the floor is unbounded (today's behaviour). A peer unseen for more than 83 days is *stale* and excluded from the floor; when GC purges with a stale peer present the group `gc_epoch` increments, and a device behind the epoch is quarantined (rows unknown locally are parked, then it resyncs from a snapshot). "Forget device" removes a peer from the floor for good.

### 3.5 Schema and protocol handshake
Every segment header and device meta carries `schemaVersion` (shape of rows) and `protocolVersion` (wire format). A device below the group's highest `schemaVersion` must not push or ack and shows "Update TaskFlow on this device to sync". A device ingests only segments of its own `schemaVersion`; older-shape segments are held unless a shim is registered, newer-shape segments are held until it upgrades. Held segments stay in the mailbox, are never acked, and nothing is lost. A CI test fails if `schemaVersion` changes without bumping `syncSchemaEpoch` or annotating "no shape change". `protocolVersion` mismatch behaves the same way.

### 3.6 Clock hygiene
Every received clock goes through `SyncContext.observe` before the next local stamp. A remote clock more than 24 hours ahead of local wall time is parked with reason `clock_skew` and shown in diagnostics instead of being absorbed, so one phone set to 2031 cannot drag the group's clock forward.

### 3.7 Uniqueness that only collides at merge
- `task_tags(task_id, tag_id)`: deterministic id (section 1).
- `tags(name)`: deterministic winner (lowest id); the loser is tombstoned with a derived clock and its live memberships are re-pointed to the winner by creating the deterministic memberships. Same result on every replica.
- `recurrence_rules` (one live rule per task, enforced only in repository code today, DECISIONS T04-6): deterministic winner (lowest row `hlc`, then lowest id), loser tombstoned.
- `tasks(task_number)`: see section 5.

## 4. Transport and encryption

One abstraction, the *mailbox*: each device writes only its own append-only log of immutable, content-addressed segments `<deviceId>/<seq>-<sha256>.seg`, plus one small meta document; any holder of a segment may serve it (gossip). The engine is transport-agnostic and every transport passes one contract suite.

- **Built in P2:** LAN HTTP mailbox (primary, and the Android path) and folder mailbox (PC to PC through Syncthing, a shared folder or USB).
- **Optional, needs owner infrastructure or credentials:** self-hosted relay, WebDAV mailbox. Not on the exit path.
- **Rejected:** hosted BaaS (blocked or slow in China, ROADMAP section 4).
- Android does not read a Syncthing folder in P2 (scoped storage); it uses the LAN transport.
- **Encryption:** segments and meta are sealed with an AEAD (AES-GCM) keyed from the pairing code, on for every transport, with `<deviceId>/<seq>` bound as associated data. The cipher is an interface in the codec; the implementation lands in P2-T14.
- Foreground sync only (debounce after a local write, on resume, every 5 minutes, manual). No Android background service in P2.

## 5. Task number prefix collisions (needs owner OK)

Measured: the 2 hex character prefix has 64 real values, so two devices collide about 1 time in 64, and the merge then violates `uq_tasks_task_number`. Fix: (1) prefix = at least 4 base32 characters of a hash of the full device id (about 1 in a million per pair); (2) a residual collision is renumbered at merge: the device with the lowest id keeps its number, the other task takes the next free number under its own prefix; (3) the UI keeps showing `TASK-<n>`. The skipped test `two devices whose prefixes collide still get different numbers` in `packages/tf_data/test/task_repository_test.dart` is un-skipped when this lands, and it must land before sync ships. Not part of P2-T01..T03; recorded here so it is not forgotten.

## 6. Decisions taken by default

| # | Decision | Default taken | Owner OK needed |
|---|---|---|---|
| D1 | Delete vs concurrent edit | Delete wins; only an explicit revive undeletes | no |
| D2 | Primary transport | LAN HTTP mailbox plus folder mailbox; relay and WebDAV optional | no |
| D3 | Encrypt segments | Yes, AEAD from the pairing code, all transports | no |
| D4 | P2 table set | The eight task-domain tables (section 2) | **yes** |
| D5 | `task_tags` id | `uuidv5(task_id|tag_id)` | **yes** |
| D6 | Duplicate tag names | Lowest id wins, loser tombstoned, memberships re-pointed | no |
| D7 | Retention and stale window | 90 days, stale after 83 days, epoch quarantine | no |
| D8 | Future-skew guard | 24 hours | no |
| D9 | Class 6 loser storage until P5 | `sync_conflict`, migrated to `note_versions` in P5 | no |
| D10 | Older-shape segments | Hold unless a shim is registered | no |
| D11 | Sync cadence | Foreground only | no |
| D12 | Attachments | Not synced in P2 | no |
| D13 | Restore-subtree | Not in P2 | no |
| D14 | Task number prefix | Hash prefix of at least 4 base32 characters plus deterministic renumber | **yes** |

## 7. Implementation notes for the core package (P2-T02, P2-T03)

Choices made while building `packages/tf_sync` that the plan left open. None changes behaviour the plan promised.

- **Clocks are strings.** The wire model carries the canonical 34 character clock and compares it as a string (byte order equals causal order, tested in tf_domain). `Hlc.tryParse` validates at every boundary.
- **Row state carries no `schemaVersion`.** The plan listed it on `RowState`; it lives in the segment header and device meta only, because one segment holds rows of one shape and a per-row copy could only disagree with its header.
- **Immutable columns keep the earliest write.** The plan said both "keep the higher-hlc row" and "money-bearing fields are never overwritten". Only the second can be commutative and still protect the original fact: for an immutable column the lower clock wins, a differing value is reported as an `immutableChanged` anomaly, and re-stating the same value under a later clock is harmless.
- **Row metadata.** `updated_at` and `last_device_id` come from the copy whose newest *mutable* write is newest (ties by `updated_at`, then device id). Immutable columns are excluded because a merge can reject them.
- **Two writes claiming one clock** with different values (a duplicated device id, a bug) keep the value with the smaller canonical JSON on every replica and report a `clockCollision` anomaly.
- **Equal clock, equal value, different `prev`** keeps the later `prev`, so merging a delta that lacks it with one that has it is lossless in either order.
- **Segment layout:** gzip of canonical JSON lines (header, then one row state per line, final newline), then the optional cipher, named by the SHA-256 of the stored bytes. The cipher context is `<deviceId>/<seq>`, so a decoder that is not given the expected reference cannot open a sealed segment. Decoded size is capped (default 64 MiB). The gzip trailer length is checked explicitly because the platform decoder accepts a cut-off trailer.
- **Derived values** cannot enter the wire: the schema descriptor lists the replicating columns, refuses derived and local-only tables when enabled, and `checkRow` rejects any column not listed.
