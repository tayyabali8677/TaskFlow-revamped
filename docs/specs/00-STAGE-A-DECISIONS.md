> # 🔒 FROZEN
> **Stage A and Stage B documentation is frozen as of 2026-09-15.**
> This document set is the agreed specification for TaskFlow 2. It changes only by explicit owner decision, recorded as a revision here.
> Nothing remains open. The feature cut list was resolved on 2026-09-15 (section 2.1) and the information architecture was resolved on 2026-09-17 by the shell designs (section 2.2).
> Next stage: reference-image design. No Flutter repository exists yet and none is to be created.

---

# Stage A: Decisions Record

Date: 2026-09-15
Last revised: 2026-09-15 (post Stage B review, four corrections applied)
Revision 2: 2026-09-15, owner ruling on the feature cut list. Nothing cut, 12 kept, 8 merged (section 2.1)
Revision 3: 2026-09-17, owner reversed cut list item 14: Student mode is kept as its own screen (S-35), not merged into a project template (section 2.1)
Revision 4: 2026-09-17, information architecture resolved via the Desktop and Android shell designs (section 2.2)
Status: **FROZEN**
Status: **CLOSED. All platform and architecture questions resolved. Feature cut list resolved. One item, the IA, deferred to the design process by decision.**

This document is the authority on what is settled. Anything not listed as LOCKED is not settled, and no downstream document may assume it.

---

## 1. LOCKED decisions

### 1.1 Targets

| Target | Status |
|---|---|
| **Windows** | Primary, first-class |
| **Android** | Primary, first-class |
| Web / PWA | **Not a target for TaskFlow 2.** |
| iOS | Not in scope. Not designed against, not designed out. |
| macOS / Linux | Not in scope. Flutter makes them cheap later if wanted. |

The existing `tayyabali8677/TaskFlow` repository remains the web/PWA implementation and stays deployed. It is **strictly read-only reference material**. No commits, no edits, no migrations, no refactors.

### 1.2 Architecture

Locked exactly as specified in the audit:

- Flutter, new repository, own git history
- **Riverpod** (v3, code generation, `AsyncNotifier`)
- **Drift over SQLite**, with `PRAGMA foreign_keys` enabled in `beforeOpen`
- **GoRouter**
- **`tf_domain`**: pure Dart package, zero Flutter imports, holds all business rules
- **Repository boundary**: widgets never touch Drift. UI to provider to repository to DAO. Enforced by `custom_lint`, not by discipline.
- **`LocalDate`** value type, distinct from `DateTime`, for all calendar dates
- **`Money`** as integer minor units. `double` banned in finance.
- **Strict transactions** around every multi-table write
- **Schema migration testing**: Drift schema dumps, one migration test per step, forever
- **Full test strategy** from audit section 9, all nine tiers, 90% coverage floor on `tf_domain`
- **Sync-ready from schema v1.** Sync is not implemented now, but the schema and domain must carry the identity and change-tracking columns that make cross-device sync addable later without redesigning every entity. See `04-SYNC-READINESS.md`, which must be agreed before Phase 0.

### 1.2.1 Platform decisions

| Decision | Ruling |
|---|---|
| **Windows notifications** | **Real native Windows notifications are a product requirement.** Windows is never designed as in-app-only. The exact plugin or implementation path is validated in Phase 0, but the design assumes parity of promise with Android. |
| **Windows distribution** | **MSIX is the primary distribution.** A portable build is optional and may be added later. |
| **Working data storage** | **App-managed internal storage on both Windows and Android.** Attachments, receipts and the database live in app-managed locations. The user does not choose where TaskFlow's working data lives. |
| **User-chosen locations** | Reserved for **export and backup only**. Never for working data. |
| **Desktop windowing** | **Single window for v1.** No detached timer, no detached note window. |
| **Future sync** | **Intended.** Not built now. The schema must be ready for it from v1. |

### 1.3 Package layout

```
packages/tf_domain   # pure Dart rules
packages/tf_data     # Drift, DAOs, repositories, migrations
packages/tf_ui       # design system, no business logic
apps/taskflow        # features, routing, DI, shell, platform code
docs/design          # reference images: the visual source of truth
docs/specs           # behaviour specs ported from the old repo
```

---

## 2. Audit proposals and deferred items

### 2.1 Feature cut list: RESOLVED

**Owner ruling, 2026-09-15: nothing is cut and nothing is deferred.** Twelve features are kept in full as separate features. Eight are merged into a shared system, which keeps their capability but removes the separate feature.

| # | Feature | Audit proposal | Ruling |
|---|---|---|---|
| 1 | Task votes / `taskVotes` | Cut (single-user app) | **Kept** |
| 2 | Assignees | Cut or collapse to a "context" field | **Kept** as assignees |
| 3 | Whiteboard | Cut | **Kept** |
| 4 | Mind map view | Cut | **Kept** |
| 5 | Knowledge graph | Cut | **Kept** |
| 6 | Dependency graph | Cut (overlaps task relations) | **Kept** alongside task relations |
| 7 | Gantt roadmap | Cut | **Kept** |
| 8 | Binaural beats | Defer | **Kept** in v1 |
| 9 | Voice capture (ST-12) | Defer to a real STT plugin | **Kept** in v1. Android required; Windows ships if the Phase 0 spike proves speech input is reachable |
| 10 | Distraction blocker | Cut (cannot work from a sandboxed app) | **Kept.** Real enforcement per platform is a Phase 0 spike, not a scope question |
| 11 | World clock field | Fold into custom fields | **Merged.** A custom field type |
| 12 | Location field | Fold into custom fields | **Merged.** A custom field type |
| 13 | Button field | Fold into custom fields | **Merged.** A custom field type |
| 14 | Student mode | Fold into Projects as a template | **Kept** as its own screen (S-35). Reversed 2026-09-17 — see revision 3 |
| 15 | Task PDF export | Collapse into one export system | **Merged** into the unified export system |
| 16 | Weekly print planner | Collapse into one export system | **Merged** into the unified export system |
| 17 | Dashboard export | Collapse into one export system | **Merged** into the unified export system |
| 18 | Standup export | Collapse into one export system | **Merged** into the unified export system |
| 19 | Gallery view | Cut | **Kept** |
| 20 | i18n, 5 languages | English only for v1 | **Kept.** All 5 languages in v1 |

#### 2.1.1 What "merged" means

- **Custom fields (11 to 13).** World clock, location and button become field types inside the custom field system (S-89 and the custom fields panel on S-08). No bespoke field UI outside that system. Each type still needs its own display, edit and empty states.
- ~~**Student mode (14).** Subjects, assignments, exams and study time become a built-in project template. S-35 is no longer a separate screen.~~ **Reversed 2026-09-17 (revision 3).** Owner put student mode back as its own screen: subjects, assignments and GPA are a proper product surface, not a settings option. S-35 is in scope again with a reference image (`../design/extras/EX-03-student-mode.png`).
- **Unified export (15 to 18).** One export flow on S-90 with selectable outputs: task PDF, weekly print planner, dashboard export and standup export sit beside JSON, ICS and CSV. One progress, error and file-save path for all of them. Contextual "export" actions elsewhere open this flow preset to the relevant output.

#### 2.1.2 Consequences to carry into Phase 0

1. **Distraction blocker spike.** Prove what enforcement is possible on Android (usage access, accessibility service, and their Play policy implications) and on a packaged Windows app. The feature ships with the real enforcement each platform allows, and its UI states honestly what it can block.
2. **Voice capture spike.** Validate an Android STT plugin and test whether Windows speech recognition is reachable from Flutter. ST-12's `unavailable-on-this-platform` state covers a negative Windows result.
3. **i18n from the first widget.** Every user-facing string goes through localisation from day one. Density-sensitive reference images need a long-string language pass.

### 2.2 Information architecture: RESOLVED

**Owner ruling, 2026-09-17.** The five-destination proposal (Today / Work / Time / Life / Money) is **rejected**. The IA is instead an output of the approved Desktop Shell (`docs/design/shell/SH-01-desktop-shell--today.png`, `SH-02-desktop-shell--compact.png`) and Android Shell (`SH-03-android-shell.png`), exactly as this section originally said it would be.

**Desktop:** a full 12-item sidebar, no promotion needed since there is room for everything — Today, Inbox, Tasks, Calendar, Projects, Habits, Focus, Notes, Finance, Analytics, Automations, Settings, expressed as icon+label (expanded) or icon-only with hover tooltip (collapsed, per `SH-02`).

**Android:** a 5-slot bottom nav — Today, Tasks, Calendar, **Focus**, More — plus a floating FAB for quick capture. Focus is promoted to a primary destination on Android specifically because touch/phone use leans on focus sessions more than desktop does; every other sidebar item (Inbox, Projects, Habits, Notes, Finance, Analytics, Automations, Settings) sits behind "More" on Android only. This is a deliberate per-platform divergence, not an inconsistency — the two shells do not need to expose the same items at the same navigation depth, they need to expose the same *destinations* at whatever depth suits the platform.

Downstream consequence: the Stage B screen inventory stays organised by **functional domain**, as originally written — this ruling settles where each destination sits in navigation, but does not require renumbering or regrouping Stage B.

Stage B's **navigation-shape requirements** (whether a screen needs to be reachable in one tap, is a drill-down destination, holds its own scroll state, or must survive a tab switch — see `03-OVERLAYS-RESPONSIVE-PLATFORM.md` section 5) still constrain how each destination behaves once placed. Nothing about those requirements changes with this ruling.

---

## 3. Stage B scope

Documentation only. **No code. No visual design. No Flutter widgets. No colour, type, spacing or styling decisions.**

Stage B answers *what a screen must contain and do*. It does not answer *what it looks like*.

Deliverables:

| Doc | Covers |
|---|---|
| `01-SCREEN-INVENTORY.md` | All 96 screens. Data needed, interactions, states, platform differences, responsive behaviour. |
| `02-COMPONENT-INVENTORY.md` | All 73 reusable components and their required states. |
| `03-OVERLAYS-RESPONSIVE-PLATFORM.md` | All 88 overlays. Breakpoints. Desktop vs Android rules. Canonical state definitions. |
| `04-SYNC-READINESS.md` | Identity and change-tracking strategy required before Phase 0, so sync can be added later without an entity redesign. |

---

## 4. What happens after Stage B

1. Owner and ChatGPT produce reference images in four gated phases (A0, A1, B, C — roughly 55 images total, not one per screen), using these documents as the content brief. See `docs/design/README.md` for the phased list.
2. Approved images land in `docs/design/`. They set **design direction**: composition, hierarchy, density, character. They are not pixel contracts, since AI-generated images do not carry exact values.
3. Once A0 is approved, its exact values (colour, type, spacing, radius, elevation, motion) are extracted into `docs/design/TOKENS.md`.
4. Only then does implementation begin: `tf_ui` is built against the tokens and the approved direction, then screens are built the same way. No improvising the interface.
5. Golden tests are written against the **approved Flutter build**, not against the reference images, so a screen that drifts from its own prior approved state fails CI.

---

## 5. Previously open questions: now resolved

All five were answered in the Stage B review. Recorded here for traceability.

| # | Question | Ruling |
|---|---|---|
| A | Windows notifications | **Real native Windows notifications are required.** Not in-app-only, not a degraded promise. Implementation path (plugin choice, WinRT toast, packaged-identity requirements) is validated in Phase 0 as a technical spike, not as a scope question. |
| B | Windows distribution | **MSIX primary.** Portable optional, later. Note that MSIX gives the app a package identity, which is also what native Windows toast notifications need, so A and B reinforce each other. |
| C | Attachment and receipt storage | **App-managed internal storage on both platforms.** User-chosen locations are for export and backup only. |
| D | Desktop windowing | **Single window for v1.** |
| E | Future sync | **Yes, intended.** Not implemented now. Schema and domain must be sync-ready from v1 per `04-SYNC-READINESS.md`. |

### 5.1 Consequences to carry into Phase 0

1. A Windows notification spike is a Phase 0 deliverable, not a Phase 2 discovery. It must prove: a scheduled toast that fires while the app is closed, action buttons, and deep linking back into the app.
2. MSIX packaging must be in CI from Phase 0, because package identity affects notifications and storage paths.
3. Storage paths are app-managed, so the backup screen must make the export path explicit. The user cannot find working data by browsing.
4. Single window means the focus timer lives inside the main window and relies on the OS notification for out-of-app presence on both platforms.
5. Sync-readiness columns exist in schema v1. They are written and maintained from day one even though nothing reads them yet, because backfilling them across 40 tables later is the expensive path.

## 6. Remaining open items

Nothing is open. Information architecture was resolved 2026-09-17 by the Desktop and Android shell designs (section 2.2, revision 4).

Nothing else is open.
