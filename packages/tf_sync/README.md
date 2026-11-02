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
- `FolderMailbox` (`package:tf_sync/folder_mailbox.dart`): a directory
  (Syncthing, OneDrive, USB, SMB) as the mailbox.
- `HttpMailboxServer` / `HttpMailbox` (`package:tf_sync/http_mailbox.dart`): LAN
  hub. One device serves its store; others connect as clients. Requests carry
  an HMAC under the pairing key, bodies are AES-GCM sealed, replays refused.
- `LanDiscovery` (`package:tf_sync/lan_discovery.dart`): UDP beacons on 47600,
  recognised only from devices holding the same pairing code; manual
  `ip:port` via `ManualPeer`.
- Pairing (`PairingSecret`): 128-bit secret, typed as 26 base32 characters;
  HKDF-SHA256 gives the AES key and the auth key. Cipher: `AesGcmCipher`
  (pointycastle 3.9.1, pinned).
- Every mailbox must pass `test/transport/mailbox_contract.dart`.
