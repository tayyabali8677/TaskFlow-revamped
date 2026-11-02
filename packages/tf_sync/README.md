# tf_sync

TaskFlow's sync core. Pure Dart: depends on `tf_domain` only.

- `lib/src/core`: wire model (`FieldValue`, `RowState`), table descriptors, `Merger`. No IO.
- `lib/src/codec`: segment codec (canonical JSON lines, gzip, optional cipher, SHA-256 name).
- `lib/testing.dart`: simulation harness (added in P2-T04).

Design: `docs/superpowers/specs/2026-11-02-p2-sync-design.md`.
Plan: `docs/superpowers/plans/2026-11-01-P2-sync.md`.

```
dart pub get
dart test
dart analyze --fatal-infos
```

## Convergence suites and scaling

The simulator suites (`test/sim`, `test/sim_smoke_test.dart`) are seeded and
deterministic. The default `dart test` runs a few hundred seeds (about 25 s) and
is what CI job `sync` runs on every push.

| Knob | Effect |
|---|---|
| `SIM_RUNS=n` | Seeds per suite. Each suite has its own default (`simSeeds(fallback:)`); the variable replaces it. |
| `SIM_SEED=n` | Replays exactly one seed. A failure prints the seed and a shrunk script. |

```
SIM_RUNS=5000 dart test test/sim          # what nightly does
SIM_SEED=4711 dart test test/sim          # replay a failure
```

The scheduled workflow `.github/workflows/sync-nightly.yml` runs `SIM_RUNS=5000`
at 03:17 UTC (also by hand from the Actions tab with a `runs` input). Cost grows
linearly with `SIM_RUNS`; leave it unset on a laptop.

## Transports

- `InMemoryMailbox`: simulator and engine tests.
- `FolderMailbox`: a directory (Syncthing, OneDrive, USB, SMB) as the mailbox.
- Every mailbox must pass `test/transport/mailbox_contract.dart`.
