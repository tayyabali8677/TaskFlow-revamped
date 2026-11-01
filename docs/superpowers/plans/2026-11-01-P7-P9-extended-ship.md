# TaskFlow implementation plan: P7 Extended, P8 Retirement, P9 Ship-ready

Written 2026-11-01 for autonomous coding agents. Plan only; no repo file was edited.
Assumes P0 to P6 delivered: shells (desktop sidebar, Android bottom nav + More), GoRouter, Riverpod DI, ARB i18n (English), sync engine with a per-table recipe, importer framework, backup, MSIX build job, notifications, all core areas (tasks list/board/table, calendar, daily plan, focus hub + floating focus, habits/routine/wellness/goals, notes/reading/templates, finance).

Sources read: `docs/ROADMAP.md` (whole), `specs/00` (esp. §2.1, §2.1.1, §2.1.2), `specs/01` (S-17, S-30..S-35, S-38..S-39, S-49..S-50, S-55..S-56, S-70..S-96, ST-04..ST-12, §L), `specs/02` (C-52..C-54, C-62, C-68..C-73), `specs/03` (§4, §6, §7, §8), `specs/04` (§6, §7, §8, §9, §11), `design/README.md`, `design/TOKENS.md` (§17.5), code state in `packages/tf_data` (registry, 17 tables, schemaVersion 1), and the reference images named in the brief.

Citation form: `00§2.1` = specs/00 section 2.1; `S-xx` = specs/01 entry; `C-xx` = specs/02; `03§7.5`; `04§6`; `RM§6` = ROADMAP section 6.

---

## 0. Findings that change the plan (read first)

1. **The four extra languages are confirmed by the old app**: `/home/user/taskflow/src/lib/i18n.ts` defines `Language = 'en' | 'ur' | 'zh' | 'ar' | 'es'` with `dir: 'rtl'` for ur and ar, and `design/screens/S-84-settings.png` lists the same five. No doc says Simplified vs Traditional Chinese: default **zh-Hans** (owner lives in China). Urdu and Arabic are RTL, so P9 includes real RTL work. The old `TRANSLATIONS` table (about 20 keys per language) is a seed glossary only.
2. **`design/README.md` line "Student mode (S-35) needs no image: it is a project template" is stale.** `00§2.1` revision 3 reversed it and `extras/EX-03-student-mode.png` exists. Build S-35 as its own screen.
3. **Old repo is read-only reference (`00§1.1`: "No commits, no edits").** P8's "switch the web app to read-only" is an edit to that repo. It needs an owner revision recorded in `00`, or the owner just stops using it. Not an agent task (D-09).
4. **Reference images contain things not in the specs; do not build them** (README "Do not copy" plus single-user scope): S-70 shows "Ranking Top 18% among active users", "Community / accountability friends", location, "Equipped Theme", "Customize Profile"; EX-04/S-17 show multi-person assignee avatars; every image has taglines/quotes, uppercase tracked labels and sparkle icons. S-70's attribute names (Focus, Consistency, Planning, Wellness, Learning) differ from the spec's five stats (strength, intelligence, discipline, wisdom, focus). **Follow the spec data (`S-70`), image for composition only** (D-04).
5. **S-74 image merges three spec screens** (S-73 Seasons, S-74 Achievements, S-76 Records) as tabs Overview / Achievements / Records / Seasons. Build one Progression destination with those tabs, keep the S-ids for traceability. EX-10 is the Wrapped view (S-76). EX-09 shows Cards (S-71) and 66-Day (S-72) side by side as one "RPG patterns" screen.
6. **`tf_data` has 17 tables and `schemaVersion = 1`** (`registry/table_registry.dart`). P0 to P6 will have added many more. The registry (`TableSpec` + `DependencyEdge` + `naturalKey`) is the sync recipe; its coverage tests fail the build on an unclassified table. Every new table below must pass them.
7. **Parallel agents will collide on schema version and Drift schema dumps.** Rule O-2 below serialises schema-touching tasks.
8. **China constraint (`RM§4`) breaks the obvious choices** for voice (Google speech service), distraction-blocker websites (VpnService clashes with the user's own VPN), and release hosting; the old Location field links to Google Maps, which is unreliable in China (use `geo:` URIs). Each is handled in the task text.
9. **Old app reality check (read from `/home/user/taskflow/src`; P7 must match this before P8, specs stay authoritative):**
   - **Distraction blocker is only a `beforeunload` "focus lock" warning** (`components/focus/DistractionBlocker.tsx`). Parity floor = an in-app focus lock that warns when leaving the focus session; real OS enforcement is the spike's bonus. This guarantees the feature can ship even if the spike fails.
   - **Voice capture uses the browser Web Speech API** (`tasks/VoiceCapture.tsx`). Parity floor = Android platform recognizer.
   - **All audio is synthesised in the browser, no asset files**: binaural `BinauralBeats.tsx` has 5 presets (Deep Focus 200 Hz base/14 Hz beat, Flow State 40, Calm Focus 8, Deep Relax 5, Deep Sleep 2); `AmbientSounds.tsx` synthesises off/rain/white/brown/cafe from noise buffers. S-49 image adds Forest and Ocean: synthesise those too. No licensed audio assets needed.
   - **Several extended features live in `localStorage`, NOT in the Dexie `AppData` export** (`lib/sync/export.ts` `version: 2` exports ~45 tables plus `settings`): Student mode (`taskflow_student`: subjects with credits and letter grade, assignments with type/done; no exams, no study time), Whiteboard (one global bitmap dataURL + sticky notes), Dashboard widget layout, scheduled triggers (`CronTriggers`, fired map), automation conditions (`ConditionalLogic`), Button-field definitions (`taskflow_task_buttons`: actions complete/notify/log/duplicate), per-project custom statuses (`taskflow_custom_statuses*`), scheduled focus blocks, energy profile, water/steps and gratitude, habit stacking, note-folder association, custom templates, finance currency. **The P0 importer cannot see them.** P7-T44 adds an owner-run console snippet that dumps them (read-only to the old app) and the importer ingests that second file; P8's verification report must include it. This is the largest silent-data-loss risk in the plan.
   - **XP is stored as totals, not events**: `settings.xp/level/comboCount/streakShields/loginRewardClaimed`, `rpgProfile` per-stat XP and hard-mode lives/streak. There is no XP history, so the importer writes one **opening-balance event per counter** (deterministic id) so derived totals equal the old numbers exactly.
   - **Seasons are personal 30-day "solo seasons"** (`RpgSeason`, rival = best previous season), not the calendar seasons shown in the S-74 image ("Spring 2025"). Follow spec/old rules.
   - **An old automation rule is one trigger + one action** with JSON `triggerValue`/`actionValue` (`AutomationRule`); conditions are a separate localStorage feature. The Flutter model is richer (conditions list, several actions, per S-80); importer maps old rules as one trigger, zero or more conditions, one action.
   - **Votes are per-voter toggles** (`taskVotes.ts`: `voterId` from a per-browser id; `Task.voteCount` cached). **Assignees are plain strings on tasks** with an `Assignee{id,name,avatar}` list in `settings`. **Statuses** are a fixed `TaskStatus` union plus per-project custom status sets; **priorities** are the fixed five `very_high..very_low`. Sprint has no points field; `Task.storyPoints` holds 1,2,3,5,8,13.
   - **Knowledge graph** edges = notes sharing tags or overlapping `linkedTaskIds` (SVG, draggable nodes).

---

## 1. Orchestration rules for every agent (apply to all phases)

- **O-1 Spec-first, owner away.** `RM§7` requires brainstorming then an owner-approved spec. Owner is away: each task writes `docs/superpowers/specs/<date>-<task-id>-<slug>.md` itself, marks it `Status: agent-approved (owner absent), review on return`, and proceeds. Default is recorded, not asked.
- **O-2 Schema serialisation.** Tasks tagged `[SCHEMA]` run one at a time, in listed order, each rebasing on main, bumping `schemaVersion` by exactly one, adding a Drift schema dump and one migration test (vN to vN+1) (`00§1.2`). P7 uses at most six bumps: A (T05), B (T14), C (T18), D (T25+T27 together in T27), E (T29+T30 together in T30), F (T36 if statuses need it). UI-only tasks parallelise freely.
- **O-3 Sync recipe "SR"** (for every new table; cite instead of repeating): (a) add `TableSpec(name, class, naturalKey?)` to `schemaTables`; (b) add `DependencyEdge`s for each FK with `cascadesTombstone` decided in writing; (c) mix in `SyncColumns`; naturally-keyed rows get uuidv5 ids (`04§7`); (d) repository stamps hlc/updated_at/last_device_id and filters tombstones, feature code never does (`04§11`); (e) Class 3 values are views or computed, never columns; (f) transport adapter entry (from P2's per-table recipe); (g) importer mapping + reconciliation count (P0 framework); (h) included in full export (P8-T04); (i) tests: registry coverage, stamping, tombstone filtering, two-device merge for that table.
- **O-4 Standard acceptance "AT-std"**: `dart format` clean, `flutter analyze --fatal-infos` clean, `custom_lint` repository-boundary rule clean (widgets never touch Drift), all new strings in `app_en.arb` (no hard-coded literals), each documented component/screen state (default/loading/empty (right kind of the five in README)/error/disabled per `03§4`) has a widget test, `tf_domain` stays pure Dart and at or above 90% line coverage, every screen tested at Compact (390), Medium (700), Expanded (1100), Large (1500) widths with no overflow (`03§6`), keyboard-only path tested on desktop widgets, Semantics labels on icon-only controls, `flutter build apk --debug` and `flutter build windows` pass in CI.
- **O-5 Image use.** Read the named image for composition, density, hierarchy only; values from `TOKENS.md`; skip the README "do not copy" list; Inter for widget titles, Tinos for page title only.
- **O-6 Every P7 task writes its own written acceptance test** `docs/acceptance/P7-<feature>.md` (scripted steps a human can follow in 10 minutes, expected results, which parts are automated). This is the RM P7 exit criterion; 7 days of real use stays an owner action.
- **O-7 Headless limits.** Agents cannot verify: real audio output, microphone, OS-level app blocking, foreground services, Windows toasts, TalkBack/Narrator, touch feel, OEM battery killing, MSIX install on a real PC. Each task states what it can and cannot prove. Anything unproven is listed in the phase's "needs real device" table and the task is "done-pending-device", not "done".
- **O-8 Oracle parity.** The old repo is cloned read-only at `/home/user/taskflow` (never edit it; copy nothing into this repo except generated fixtures). Run its pure TS functions (`lib/gamification.ts` `XP_TABLE`, `xpToLevel`, `xpForNextLevel`; `lib/db/rpg.ts` `statLevel`, `statProgress`, `CARD_CATALOG`; `BADGE_META`; analytics components' calculators; `lib/energyProfile.ts`; streak maths) with `tsx` in Node over a sample `AppData`, store results as JSON in `packages/tf_domain/test/oracle/` plus the generator script `tool/make_oracle.mjs` (reads the path from env), and assert the Dart ports match exactly. Where the old logic is inside React components, extract the pure function by reading it and port by hand with a table test of 20 inputs.
- **O-9 Do not copy from old app UI**; old source is a behaviour reference (`01` "Old app source").
- **O-10 Platform seams.** Platform-specific work sits behind a Dart interface in `apps/taskflow/lib/src/platform/<name>/` with an `Unavailable` implementation and a fake, so UI and tests run headless; native code lives in `apps/taskflow/android/` (Kotlin) and `apps/taskflow/windows/` (C++ runner plugin) or Dart FFI (`package:win32`).

---

# PHASE P7: EXTENDED

**Goal.** Every feature the old app offers exists in Flutter; none of the 20 locked features is cut (`00§2.1`, `RM§2 P7`). P7 comes before retirement (`RM§6`).

**Exit criterion (`RM§2`).** All 20 features built, each with a written acceptance test and 7 days of real use. Headless parts below are what agents can finish; the 7 days is owner-only.

**Headless-verifiable.** All tf_domain rules (gamification, automation, analytics, sprints, GPA, graph layout, CPM, export builders); all repositories and migrations; sync convergence per table; widget tests of every screen at four widths; PDF byte-level checks; build jobs. **Not headless**: audio, mic, blocker enforcement, gestures, 7-day use (see table at end of P7).

## 2. The 20 locked features (`00§2.1`) and where each lands

| # | Feature | Spec / image | Task | Notes |
|---|---|---|---|---|
| 1 | Task votes | S-08 "Votes"; `04§6` Class 3 (count derived) | P7-T05, T07 | counts never stored |
| 2 | Assignees | S-07/S-08/S-11 fields; C-08 Avatar notes; images EX-04, S-17, EX-08 | T05, T07 | single-user "people" list (D-05) |
| 3 | Whiteboard | S-55; `canvas/CV-01-spatial.png` | T04, T14, T15 | scope explicitly per S-55 note |
| 4 | Mind map view | S-07 mode; `canvas/CV-02-node-graph.png` | T10 | |
| 5 | Knowledge graph | S-56; CV-02 | T16 | |
| 6 | Dependency graph | S-32; CV-02 | T11 | alongside task relations |
| 7 | Gantt roadmap | S-33; `canvas/CV-03-time-axis.png` | T09 | |
| 8 | Binaural beats | S-49; `screens/S-49-S-50-focus-audio-blocker.png` | T32 | procedurally generated audio |
| 9 | Voice capture | ST-12, S-02, S-83; `boards/ST-12-voice-capture.png` | T03 spike, T34 | Android required |
| 10 | Distraction blocker | S-50; same image as 8 | T02 spike, T33 | honest per-platform UI |
| 11 | World clock field | S-89, S-08; `00§2.1.1` | T06 | custom field type |
| 12 | Location field | same | T06 | custom field type |
| 13 | Button field | same | T06 | custom field type |
| 14 | Student mode | S-35; `extras/EX-03-student-mode.png` | T30, T31 | own screen (rev 3) |
| 15 | Task PDF export | S-90 merged output | T39 | |
| 16 | Weekly print planner | S-90 merged output | T39 | |
| 17 | Dashboard export | S-90 merged output | T39 | needs T29 |
| 18 | Standup export | S-90 merged output | T39 | |
| 19 | Gallery view | S-07 mode; `extras/EX-08-gallery-files.png` | T08 | |
| 20 | i18n, 5 languages | `00§2.1`, `RM§6`; S-84 image | **P9** (setup was P0) | v1 = P9 |

Other P7 screens (not in the 20): S-17, S-30 (EX-04), S-70..S-76 (EX-09, EX-10), S-77, S-78, S-79..S-82, EX-01 dashboard customisation, S-84..S-96, ST-04..ST-07, S-07 Timeline and Files modes, plus the gap sweep (T01/T45).

## 3. P7 ordered tasks

Size: S/M/L, **L = one agent session maximum**. "Plat" = platform-specific bits. "Dep" = dependencies. All tasks implicitly require O-1..O-6 and AT-std.

### P7-T01 Census, coverage manifest, gap list (M)
- **Why:** P0 to P6 specs do not say which of S-01..S-96 they covered (e.g. S-04, S-05, S-13, S-14, S-16, S-20, S-23, S-34, S-48, S-53, ST-04..07, S-12, S-10). `01§L` promises nothing is dropped.
- **Do:** (1) `docs/handoff/P7-census.md`: every table in `schemaTables`, every route, every ARB key group, mapped to S-ids; (2) `docs/specs/coverage.yaml` mapping each S-01..S-96 and ST-01..ST-12 to `route | overlay | task id | n/a(reason)`; (3) test `apps/taskflow/test/spec_coverage_test.dart` fails if an S-id has no entry or an entry names a missing route; (4) emit the **gap list** (unclaimed screens) and append them as T45 sub-tasks, each L or smaller, in this file's format; (5) record which of these already exist so later tasks skip them: `task_relations`, `story_points`, `energy_zones`, `settings`, `note_task_links`, `focus_sessions`, `mood_logs`, `custom statuses`, NL capture parser, charts package choice, PDF package.
- **Files:** `docs/handoff/P7-census.md`, `docs/specs/coverage.yaml`, `apps/taskflow/test/spec_coverage_test.dart`.
- **Schema:** none. **Plat:** none. **Dep:** P6 done. **AT:** coverage test passes; every `schemaTables` entry has an S-id owner or "infra".

### P7-T02 SPIKE: distraction blocker feasibility (L) [SPIKE] [device-bound]
- **Refs:** S-50, `00§2.1.2 #1`, `screens/S-49-S-50-focus-audio-blocker.png` (shows app + website lists, allow-list, Strict Mode, session override: these are promises the spike must confirm or cut from the UI).
- **Deliverables:** `docs/superpowers/specs/<date>-blocker-spike.md` decision record with a capability matrix; throwaway harness under `spikes/blocker/` (not in the product tree); Dart interface `BlockerCapabilities { appBlocking, websiteBlocking, strictMode, needsPermission[], reason }`.
- **Android matrix to evaluate** (sideloaded APK, no Play policy, no GMS): A) `UsageStatsManager` foreground polling (needs Usage access special permission; needs foreground service; OEM ROMs such as MIUI/ColorOS kill it); B) `AccessibilityService` window-change events + `GLOBAL_ACTION_HOME` or block screen (instant, works sideloaded, URL reading from browser address bars is per-browser and fragile); C) `SYSTEM_ALERT_WINDOW` overlay block screen (Android 10+ background-activity-start limits make this the usual way to show it); D) website blocking via local `VpnService` DNS sinkhole **conflicts with a user's own VPN, likely in China: default exclude**; E) device-owner/lock-task: rejected.
- **Windows matrix** (must test inside an MSIX-packaged build, not `flutter run`): polling `GetForegroundWindow` + `QueryFullProcessImageNameW` via `package:win32` FFI, then `ShowWindow(SW_MINIMIZE)` or `TerminateProcess` (same-user process; MSIX `runFullTrust` capability); websites: hosts-file edit needs elevation and is virtualised under MSIX (**not feasible**); best effort = foreground-window title match of browser tab then minimise/close; UI Automation address-bar read optional.
- **Strict mode** is app-internal only (blocklist locked during a session); prove nothing stronger is promised.
- **Needs real device (owner):** run harness on owner's actual Android phone (its ROM) and a clean Windows PC with the MSIX build; record pass/fail per row in the decision record. Agents build the harness, the checklist, and the `Unavailable`/fake implementations.
- **Dep:** P3 focus hub, P0 MSIX job. **AT (headless):** interface + fake + capability-driven UI states unit-tested; harness compiles (`flutter build apk --debug`, `flutter build windows`).

### P7-T03 SPIKE: voice capture feasibility (L) [SPIKE] [device-bound]
- **Refs:** ST-12, `00§2.1.2 #2`, `boards/ST-12-voice-capture.png` (9 states).
- **Candidates:** (1) Android `SpeechRecognizer` via `speech_to_text` (depends on a recognition service on the phone; `isRecognitionAvailable` is false on many GMS-less China devices); (2) **on-device `sherpa_onnx` Flutter package** (offline, one engine for Windows and Android, no GMS; models: streaming zipformer bilingual zh-en, or multilingual Whisper tiny/base for Urdu/Arabic/Spanish; model size 70 to 200MB is the cost; model must be bundled or downloaded from a host reachable from China, D-06); (3) Windows `Windows.Media.SpeechRecognition` via FFI/C++ (needs "Online speech recognition" privacy setting, poor in China) rejected unless it passes.
- **Capture:** `record` package, 16 kHz mono PCM; MSIX manifest must declare `microphone` device capability (spike confirms); Android `RECORD_AUDIO` runtime permission.
- **Deliverables:** decision record with latency, accuracy on 10 scripted sentences per language, APK size delta; harness in `spikes/voice/`; `VoiceCapabilities { available, engine, languages[], reason }`; pure Dart `VoiceCaptureStateMachine` with the 9 ST-12 states (idle, permissionRequest, listening(level,elapsed), understanding(partial), transcribing(progress), review(parsed), noSpeech, permissionDenied, unavailable) tested with a fake engine.
- **Needs real device (owner):** microphone, permission prompts, accuracy numbers.
- **Dep:** P3 NL capture parser (transcript goes through it). **AT (headless):** state machine tests for every transition incl. cancel from any state; transcript-to-parsed-token tests using the existing parser.

### P7-T04 Canvas foundation in `tf_ui` (L)
- **Refs:** `canvas/CV-01..CV-03`, `03§7.1` (zoom, drag vs tap), `03§7.5` last row, C-32 Timeline, C-33 Tree.
- **Do:** `TfCanvasViewport` (pan, wheel/ctrl+wheel zoom, pinch, min/max zoom, fit, minimap), selection model, hit-testing, undo/redo stack (command pattern, in `tf_domain` as pure `CommandHistory`), `TfNodeGraph` (node/edge widgets, ports, edge routing, cycle highlight), `TfTimeAxis` (day/week/month/quarter scale, frozen label column, today line, bar drag/resize), **touch alternative to drag-to-connect** (select node, tap "link to", tap target, per CV-02 and `03§7.5`), keyboard operation (arrows move selection, Enter open, Delete), `Semantics` tree with text summary ("12 nodes, 14 links"), RTL-agnostic geometry (canvases are not mirrored, labels are).
- **Files:** `packages/tf_ui/lib/src/canvas/*`, `packages/tf_domain/lib/src/canvas/{command_history,graph_layout,cpm}.dart` (layered DAG layout, force layout with fixed seed for determinism, critical path, cycle detection).
- **Schema:** none. **Plat:** none (pure Flutter). **Dep:** tf_ui foundation. **AT:** layout determinism tests, cycle detection incl. self-loop, CPM against hand-computed fixtures, widget tests for pan/zoom/select/drag with `tester.timedDrag`, 5,000-node build does not exceed a frame-count budget in a profile-less widget benchmark (viewport culling proven by counting built nodes).

### P7-T05 [SCHEMA A] Custom fields, assignees, votes, relations, sprints, story points (L)
- **Tables (all new unless census says present):**
  - `custom_field_defs` Class 1: name, type (text, number, url, checkbox, select, rating, date, **worldClock, location, button**), options JSON, default, position, visible_views JSON.
  - `custom_field_values` Class 1, `naturalKey [task_id, field_id]` (uuidv5), value JSON typed per type. Edges: task to values cascade; def to values cascade.
  - `assignees` Class 1: name, avatar emoji/colour; `tasks.assignee_id` nullable column (additive migration; deleting an assignee unassigns). Importer: old tasks hold an assignee **string** and `settings.assignees` holds the list; create/merge by normalised name.
  - `task_votes` **Class 5 set membership, naturalKey `[task_id, voter_id]`** (matches old per-voter toggle in `taskVotes.ts`; removing a vote tombstones the row so a stale add cannot revive it); `voter_id` = device id for new votes, old voterIds kept as-is on import. Count via view `task_vote_counts` (Class 3; old cached `Task.voteCount` is ignored and reconciled against the view). Cascade from tasks.
  - `task_relations` Class 5 (if absent): from, to, kind (related, duplicate, parent_of, blocked_by); id deterministic over (from|to|kind) so a re-add after removal revives one row.
  - `sprints` Class 1: name, goal, start, end, status; `sprint_tasks` Class 5; `tasks.story_points` nullable int.
- **Migration:** additive, backfill none; test v(N) to v(N+1) preserves task rows; Drift dump committed.
- **Importer:** map old `taskVotes`, assignee strings (old app stores a name; create/merge `assignees` by normalised name), custom fields + values, sprints.
- **Dep:** T01. **AT:** SR full list; vote count view equals sum of deltas after two-device merge; task delete tombstones values/votes/sprint links, not the assignee.

### P7-T06 Custom fields S-89 + panel in task detail + three merged types (L)
- **Refs:** S-89, S-08 "Custom field values / World clock, location and button", `00§2.1.1` (each type needs display, edit, empty states). No dedicated image: derive from F-02/F-03 patterns and the S-08 image.
- **Do:** S-89 table/list with inline edit (desktop) or edit sheet (Android), usage count, delete with value-loss count (C-54 confirm), field-editor and option-editor overlays; typed editors via domain `CustomFieldType` strategy (validate, serialise, display). **World clock:** IANA zone id + label; display local time there, uses `timezone` package data bundled (no network). **Location:** free-text address string (old `LocationField`; add optional lat/lng), tap opens a `geo:` URI via `url_launcher` with an OpenStreetMap web fallback (**not Google Maps**, China; no map SDK, no GMS). **Button:** old actions are exactly `complete | notify | log | duplicate` with label, colour, click count (stored in localStorage in the old app, so imported from the T44 dump); keep those four, add "run automation rule" once T27 exists; executes only on explicit tap, shows result toast. World clock uses the old common-timezone list as the picker seed. Fields appear in S-08, optionally as a table column (S-07), included in S-11 filter and export.
- **Plat:** `url_launcher` on both; nothing else. **Dep:** T05 (T27 for the automation button action, feature-flagged until then). **AT:** per type: display/edit/empty/invalid states, timezone DST edge fixtures (Asia/Karachi, Asia/Shanghai, America/New_York), button action fake, delete-with-values count.

### P7-T07 Assignees and votes UI (M)
- **Refs:** S-07, S-08, S-11 (assignee filter), C-08 Avatar, EX-04/S-17 for density only (avatars small, no teams).
- **Do:** assignee picker (C-18 combobox) with create-inline, avatar chip in task row/detail/table/gallery/Eisenhower, assignee filter in S-11, group-by-assignee, "People" management under settings; votes control in S-08 (stepper, shows count, undo), sort by votes in S-07, `task_vote_counts` provider.
- **Dep:** T05. **AT:** filter composition tests, vote +/-/undo produces reversing rows not row mutation, count equals sum, accessibility labels announce "3 votes".

### P7-T08 Task views: Gallery and Files (M)
- **Refs:** S-07 mode table (Gallery kept #19; Files low priority), `extras/EX-08-gallery-files.png`.
- **Do:** Gallery = card grid (1/2/3/4 columns per `03§6.2`), cover emoji, priority label with icon (not colour only), tags, due, time logged/estimate ring, avatar; Files = attachments across tasks with type filter chips, preview panel, open/download (reuses the attachment storage from P1; copies out via save dialog or SAF), pending-file state per `04§8` (row present, file not yet arrived). Both honour view memory, smart views, saved filters, bulk selection (ST-09).
- **Do not copy:** EX-08's blue brand and "Alternate Views" tab naming; use the TaskFlow shell and view-mode switch.
- **Dep:** P3 workspace, T07 (avatar). **AT:** columns reflow, empty per smart view, Files empty vs no-results, pending-file placeholder, large title/12 tags overflow (F-03 case).

### P7-T09 Time-axis views: Timeline mode (S-07) and Gantt roadmap S-33 (L)
- **Refs:** S-07 Timeline, S-33, `canvas/CV-03-time-axis.png`.
- **Do:** one `TfTimeAxis` feeding both. Gantt: rows per project/milestone/task tree with collapse, group by area, bars start to due with progress fill, today line (copper rule only for today), dependency arrows from `task_relations(blocked_by)`, scale menu (day/week/month/quarter), drag to reschedule and resize (writes start/due through the task repository with undo and revert on failure), frozen label column, critical path highlight toggle from `tf_domain` CPM. Android: horizontal scroll + frozen label column, **move/resize via a sheet with date pickers** (tap bar, "Reschedule") as the touch alternative (`03§7.1`), phone-width readability (core risk in S-33): collapse to two-line label rows and a day-scale minimum column width.
- **Do not copy:** CV-03's arbitrary colours; bar colour = status or project colour, legend states which.
- **Plat:** Android touch alternative. **Dep:** T04, T05 (relations), P3 task views. **AT:** reschedule writes both dates and honours blocked-by constraint warning; leap/DST day maths with `LocalDate` only (no `DateTime`); 500-bar scroll cull test; keyboard move by day with arrow keys; drag revert on repo failure.

### P7-T10 Mind map task view (M)
- **Refs:** S-07 Mind map (#4), CV-02 (node-graph look).
- **Do:** tree layout (task to subtasks, optionally project to tasks) on `TfNodeGraph`; expand/collapse, add child inline, drag to re-parent on desktop, "move to…" on Android, collapse state saved as local preference not synced, export as PNG via `RepaintBoundary` (feeds T39 export system as a mini output later).
- **Dep:** T04, P3 views. **AT:** layout determinism, re-parent updates `subtasks`/parent and rejects cycles, 300-node performance, a11y tree summary.

### P7-T11 Dependency graph S-32 (L)
- **Refs:** S-32, CV-02 (right inspector panel pattern: Details / Related / Activity).
- **Do:** project-scoped graph of `task_relations(blocked_by)`; status colouring plus icon; **cycle warning panel** listing the cycle (never a broken render); critical path; auto layout (layered); highlight chain; select node opens task detail drawer; create edge by drag (desktop) and by **list-based "Add dependency" picker (Android and desktop keyboard path)**; validation refuses cycles at write time in `tf_domain` `RelationPolicy`.
- **Dep:** T04, T05. **AT:** cycle refused with reason, pre-existing cyclic import data renders warning not crash, CPM, empty ("No dependencies defined") vs filtered empty, touch picker path complete without drag.

### P7-T12 Eisenhower matrix S-17 (S)
- **Refs:** S-17, `screens/S-17-eisenhower.png` (shows assignee filter and List toggle; skip the pastel quadrant fills as arbitrary hues, use neutral surface + one semantic accent).
- **Do:** quadrant assignment rule in `tf_domain` (priority + due proximity, user-tunable thresholds in a small settings sheet), drag between quadrants edits priority and/or due; Android: stacked accordion plus tap-to-move sheet; revert on failed drag; project filter. **Dep:** P3 workspace. **AT:** rule table tests, quadrant moves produce the exact field edits, per-quadrant and whole-screen empty.

### P7-T13 Sprints S-30 (L)
- **Refs:** S-30, `extras/EX-04-sprints.png`.
- **Do:** `tf_domain`: sprint lifecycle (planning to active to completed, one active sprint rule, start/complete validations), burndown series (ideal vs actual by day from `completedAt`), velocity (completed points/tasks vs previous sprints), carryover choice on complete (move incomplete to next sprint / back to backlog / leave), story points editing. UI: tabs Planning/Active/Completed, backlog + sprint task panes, burndown and velocity charts (fl_chart or the P3 chart lib), complete-sprint dialog with carryover, task picker. Android: list then detail route, burndown as scrollable card.
- **Do not copy:** EX-04's "Sprint Insights" stat trio and quote; "People/Integrations/Reports" nav items; per-person avatars beyond assignee chip.
- **Dep:** T05, T07. **AT:** burndown fixtures (scope change mid-sprint, weekend), complete with incomplete tasks forces a choice, sprint_tasks membership tombstone merge test (add on A, remove on B).

### P7-T14 [SCHEMA B] Whiteboard data model and engine (L)
- **Refs:** S-55, CV-01. S-55 says "scope explicitly before any image": this task writes that scope.
- **Parity floor (old `notes/Whiteboard.tsx`):** one global board with pen/eraser drawing (bitmap dataURL) and sticky notes, in localStorage. **Scope decision (default), superset per CV-01:** boards belong to a project or are standalone; element kinds: sticky note, text, rectangle/rounded/ellipse/diamond, connector, freehand stroke, frame, linked card (live task/note title/status), and **one `image` kind used only for the imported legacy bitmap** (content-addressed file per `04§8`; no user image insertion in v1, D-07). The old board imports as one standalone board: stickies become sticky elements, the bitmap one image element. Undo stack is in-memory only.
- **Tables:** `whiteboards` Class 1 (title, project_id?, viewport json local-ignored); `whiteboard_elements` Class 1, one row per element so concurrent edits to different elements merge (fields: kind, x, y, w, h, z_index as fractional string, rotation, style json, text, ref_kind/ref_id, points blob for strokes (LWW whole), group_id). Edge: whiteboard to elements cascade. `whiteboards.viewport` is `device_preferences` local-only (not synced).
- **Domain:** pure `WhiteboardDocument` (apply command, hit test, z-order via fractional index so reorder merges), serialisation round-trip, stroke simplification (Ramer-Douglas-Peucker).
- **Dep:** T04. **AT:** SR; two-device merge: A moves element, B edits its text, both survive; delete vs edit conflict policy tested; stroke round trip; fractional z-order insertion 1,000 times without collision.

### P7-T15 Whiteboard UI S-55 (L)
- **Refs:** CV-01 (top toolbar Select/Hand/Connect/Text/Note/Shape/Frame, Undo/Redo, Fit, zoom, minimap).
- **Do:** canvas using T04 viewport; tools; selection handles; connector snapping; pen tool with pressure-agnostic strokes; keyboard (Delete, Ctrl+Z/Y, arrows nudge, Ctrl+D duplicate); Android: two-finger pan/pinch, long-press menu, connector via select + "Connect to" (no drag required); autosave (debounced, per-element writes) with "Saved just now" status; export as PNG (via T39 framework hook); text summary for a11y; context menu per `03§3`.
- **Do not copy:** CV-01's handwritten "Next step" decoration; sample content.
- **Plat:** pointer vs touch gestures; stylus out of scope. **Dep:** T14. **AT:** tool-by-tool widget tests with simulated gestures, undo/redo across tools, 2,000-element scroll/cull, autosave failure shows inline retry and keeps edits (error state).

### P7-T16 Knowledge graph S-56 (M)
- **Refs:** S-56, CV-02.
- **Do:** read-only derived graph: nodes = notes and tasks, edges = wiki-links, backlinks, `note_task_links`, **plus the old app's two rules: notes sharing a tag, and notes with overlapping linked task ids** (`notes/KnowledgeGraph.tsx`; old nodes were draggable, keep drag as a session-only nudge); clustering by tag or folder; filter by type; force layout seeded and cached in memory only (no table); search nodes; click opens note or task; Android: pinch/pan, tap node, "Open", "Show neighbours". Cap: above 2,000 nodes show local sub-graph around a chosen node (D-07 default).
- **Dep:** T04, P5 notes (link parser exists, else add `LinkExtractor` in tf_domain). **AT:** extractor edge cases (unclosed `[[`, alias `[[a|b]]`, duplicate titles), layout determinism, orphan nodes, 3,000-node fallback.

### P7-T17 Gamification domain engine in `tf_domain` (L)
- **Refs:** S-70..S-76, C-52, C-62, C-68, C-69, S-75 note (queueing), old `lib/gamification.ts`, `lib/db/rpg.ts`, `rpg/*` (O-8 oracle).
- **Port exactly from old source:** `XP_TABLE` (task 10, on-time 15, habit 5, streak day 10, streak 7/30/100 = 50/200/500, sprint 80, KR progress 20, focus session 5, focus 1h 20, daily login 5, weekly challenge 100, combo 5/10 = 25/75, badge 10), level curve (`xpToLevel`: level n costs n*50, cap 100), streak shields, combo counter, daily login reward, `WEEKLY_CHALLENGES`, per-stat awards in `lib/db/rpg.ts` (task 4 XP to `statForCategory`, habit 3 to discipline, focus `max(2, mins/5)`), `statLevel`/`statProgress`, `CARD_CATALOG` and `checkAndAwardCards` (+15 XP), hard-mode sweep (`lastCheckDate`).
- **Do (pure Dart):** XP awarding rules per source, five stats (strength, intelligence, discipline, wisdom, focus) mapping, level curve, combo, hard mode (lives, clean-day streak, penalty rules), badge catalogue (50+ with tier, condition, progress function) and card catalogue (key, rarity, unlock rule, hint) as code (not tables), `BadgeEvaluator`/`CardUnlocker` as pure functions over event streams, season rules (date range, rank thresholds Bronze to Legend, rival = best prior season, projected finish), 66-day program rules (idempotent check-in, miss/reset), personal records and wrapped aggregates, `CelebrationQueue` (priority order level-up > badge > card > streak > combo > xp; coalescing; max visible; auto-dismiss; never blocks).
- **Idempotency by construction:** each award has a deterministic key `uuidv5(source_kind|source_id|award_kind)` so re-completing a task cannot double-award and two devices agree (`04§7`); un-completing writes a reversing event (`04§6.1` style), not a delete.
- **Dep:** T01. **AT:** oracle fixtures if available; table-driven tests for every XP source and every badge condition (positive and negative), level boundaries, season rank thresholds, queue ordering with 4 simultaneous celebrations, 90%+ coverage.

### P7-T18 [SCHEMA C] RPG tables and award pipeline (L)
- **Tables:** `xp_events` Class 2 (deterministic id from key above; kind: xp, life_lost, hardmode_on, hardmode_off, login_reward; amount; stat; source_kind; source_id; occurred_on LocalDate); `badges` Class 2 (naturalKey badge_type, earned_at); `rpg_cards` Class 2 (naturalKey card_key); `rpg_profile` Class 4 singleton (display name, hard_mode flag via latest event not column: **derive**, only name/avatar stored); `rpg_program` Class 4 (title, start_date, status); `rpg_program_days` natural key `(program_id, day)` **Class 1, not Class 2**, because the note is editable (S-72 secondary interaction); this deviates from `04§6` which lists it as Class 2: record the deviation in `04` as a revision note; `seasons` Class 1 (naturalKey season_number; rank; finalised_at). Class 3 views: `xp_totals`, `stat_levels`, `season_xp`, `hard_mode_state`, `clean_day_streak`.
- **Award pipeline:** `RpgAwarder` in `tf_data` subscribes to repository write events (post-commit, same transaction so it cannot desync), emits `xp_events`, evaluates badges/cards, produces `CelebrationEvent`s **only for locally originated writes** (sync-applied rows never celebrate: otherwise a phone shows 30 celebrations after first sync). Daily login reward claim (natural key date).
- **Importer:** badges, cards, program/days, seasons map 1:1. **No old XP log exists**, so write **opening-balance `xp_events`** (kind `opening_balance`, deterministic id per counter: total XP, each of five stat XPs, hard-mode lives, clean-day streak, combo, shields, `loginRewardClaimed`) so derived totals equal old values exactly; reconciliation compares them (feeds P8-T06). Hard-mode lives/streak/shields are therefore event-derived with an opening balance, never synced counters.
- **Dep:** T17, T05 (schema serial). **AT:** SR; complete/un-complete/complete a task yields net single award; two offline devices complete the same task: one award after merge; sync-applied events produce no celebration; migration test.

### P7-T19 Character S-70 and hard mode (M)
- **Refs:** S-70, `screens/S-70-character.png` (composition: identity header with level/XP bar, five attribute rows with level and XP, recent XP gains, latest badges, season card). Follow O-5 and finding 4.
- **Do:** screen over the Class 3 views; stat detail sheet (what awards each stat); hard-mode toggle with confirm dialog explaining the penalty (C-54 not needed, simple confirm); empty = level 1 "beginning" state (S-70 empty); XP history log.
- **Dep:** T18. **AT:** new-character state, toggle writes events, lives display from events, stacking on Android keeps level and stats above the fold at 390x844.

### P7-T20 Card collection S-71 and 66-Day Reset S-72 (M)
- **Refs:** S-71, S-72, `extras/EX-09-rpg-collection-66day.png`.
- **Do:** grid with locked silhouettes and unlock hints, rarity filters, progress per rarity, card detail (sheet on Android), reveal animation (C-68, reduced-motion variant); 66-cell grid, check-in with optional note (idempotent per day), miss and reset logic, history, confirm-reset with typed confirmation (C-54), milestones.
- **Do not copy:** EX-09's per-card quotes and "Rules/Milestones" boilerplate unless backed by program rules.
- **Dep:** T18. **AT:** double check-in same day yields one row, reset archives the program, 66th-day completion fires celebration, locked card shows hint not blank.

### P7-T21 Achievements S-74 and Celebration overlay S-75 (L)
- **Refs:** S-74, S-75, C-52, C-69, `screens/S-74-progression.png` (tabs Overview/Achievements/Records/Seasons), `03§8` reduced motion.
- **Do:** badge grid (earned/unearned/progress/new, 4 tiers with shape + label, not colour only), filters, detail sheet with exact condition; **global celebration overlay host** above the shell (desktop centred, Android full width not overlapping the floating focus widget or bottom nav), queue UI from `CelebrationQueue`, settings switch honoured (T35), auto-dismiss on failure, no pointer interception outside its card, announces via `SemanticsService.announce`.
- **Dep:** T18, T19, T20. **AT:** 4 simultaneous events queue in order and all eventually show or coalesce, disabled in settings shows none, overlay never blocks taps behind it (hit-test), reduced motion variant, build with focus widget visible has no overlap (layout test).

### P7-T22 Seasons S-73, Personal records and Yearly Wrapped S-76 (L)
- **Refs:** S-73, S-76, `extras/EX-10-yearly-wrapped.png`.
- **Seasons are 30-day personal seasons** (old `RpgSeason`: number, start/end inclusive, xpEarned, tasksCompleted, rivalXp, rank Bronze..Legend); ignore the image's "Spring 2025 / May 31" calendar-season copy. Season rows from the old export import as-is; new ones are created lazily with deterministic ids.
- **Do:** active season hero (rival XP, gap, projected finish; first season reads encouraging), history table/list, rank explanation; records grid; Wrapped as scrollable story (desktop) / paged full-screen (Android), year picker, "insufficient history" states stating what is needed; **share/save as image** (`RepaintBoundary` PNG; Android `share_plus`, Windows save dialog).
- **Do not copy:** EX-10's six identical stat tiles with delta arrows, the mountain illustration, "Set goals for 2025" CTA.
- **Plat:** `share_plus` Android sheet. **Dep:** T18, T23 (aggregates). **AT:** season boundaries across year-end, season finalise is idempotent across two devices, wrapped with 3 days of data shows "not enough history", leap year.

### P7-T23 Analytics calculators and query layer (L)
- **Refs:** S-77 data list (completion rate, weekly trends and velocity, status/priority, time per priority, estimate vs actual variance, hourly heatmap, mood vs productivity correlation, goal progress and velocity, burndown, monthly report, productivity score, focus totals, habit rates).
- **Do:** pure `tf_domain` calculators; `tf_data` `AnalyticsQueries` with SQL aggregates (indexed, no full-table loads; ST-11 10,000 tasks / 5 years finance); period model (7D/30D/90D/1Y/custom) with previous-period comparison; per-chart `ChartResult.insufficient(needs: "...")` so empty axes never render (S-77 rule). Oracle fixtures for productivity score and correlation (O-8).
- **Dep:** P3..P6 data, T13 (burndown), T18. **AT:** calculators table-tested; correlation with n<3 returns insufficient; DST/timezone hour bucketing uses stored local hour; query timing assertion on 10,000 tasks seeded in-memory SQLite under a generous bound.

### P7-T24 Analytics screen S-77 (L)
- **Refs:** S-77, `screens/S-77-analytics.png`, `03§6.2` charts row, `03§7.5` ("chart variants, not scaled-down").
- **Do:** period selector, one lead tile (not five identical stat cards; README rule) plus compact figures, chart grid; three variants per chart (Full, Simplified for Medium, scrollable single-series for Compact); chart library pinned (`fl_chart`, exact version), each chart has a text summary for screen readers and a data-table fallback; per-chart error isolation and skeleton with fixed dimensions; "choose which charts appear" persisted in settings; export report hook to T39.
- **Do not copy:** "A small step forward" insight banner, blue-only palette, grey/colour inconsistent donuts. Chart colours follow `TOKENS.md` §16 and the dataviz skill's colour-blind-safe set.
- **Dep:** T23, T04 not needed. **AT:** one failing provider leaves other charts rendering; each chart insufficient-data state; widget test at four widths; semantic summary string present.

### P7-T25 Activity log S-78 (M) (table created in T27's schema step D)
- **Refs:** S-78. **Table:** `activity_log` Class 2 (action, entity_type, entity_id, entity_name snapshot, at, meta json); written centrally by a repository-layer `ActivityRecorder` (never by feature code, `04§11`); not recorded for sync-applied writes (the origin device already logged it) to avoid duplicates.
- **UI:** grouped by day with sticky headers, filters, search, range, jump to entity (graceful when deleted), clear-old (tombstones with confirm), counts.
- **Dep:** T27 migration slot (create table there). **AT:** every repository write path produces exactly one entry (parameterised test over repositories); deleted entity renders "no longer exists".

### P7-T26 Automation engine domain (L)
- **Refs:** S-79, S-80 (trigger status changed, due date reached, days before due, time of day, task completed, task created; actions change priority, change status, add tag, send notification, create task, move to section, archive task; conditions), old `automation/*`, `ConditionalLogic.tsx`.
- **Old baseline:** one trigger + one action per rule, JSON params, `runCount`/`lastRunAt` stored on the rule (Flutter: derive from logs, Class 3). Old `ConditionalLogic` conditions and `CronTriggers` live in localStorage (T44 dump).
- **Do:** pure `tf_domain` `AutomationRule` model (trigger, conditions[], actions[]; old rules import as 1 trigger + 1 action), evaluator, `ActionPlan`, **loop prevention** (rule depth limit 3, per-event rule-run set, static detection "this action can re-trigger this rule" returning a warning for the builder), plain-language summary generator (used by builder and list), preview-match counter over a task snapshot. **Determinism for sync:** created entities get deterministic ids `uuidv5(rule_id|source_id|trigger_event_key)`.
- **Dep:** T01. **AT:** exhaustive trigger×action table tests, self-trigger detection (priority change triggered by priority change), depth cutoff, summary strings, 90% coverage.

### P7-T27 [SCHEMA D] Automation data, runtime and activity table (L)
- **Tables:** `automation_rules` Class 1 (name, enabled, trigger json, conditions json, actions json, priority, run_count derived? **no**: run_count and last_run derived from logs, Class 3); `automation_logs` Class 2; `scheduled_triggers` Class 1 (time, frequency, message, enabled; `last_fired_date` stays in `device_preferences` local-only to avoid sync races); plus `activity_log` for T25.
- **Runtime:** `AutomationRunner` in the repository post-commit hook (locally originated events only), time-based triggers via the P1 local-notification scheduler plus a foreground tick; **only the "automation primary device" runs time-based rules that mutate data** (`device_preferences.runs_scheduled_automations`, default Windows PC, switchable in S-81) to prevent both devices creating the same follow-up tasks; deterministic ids are the second line of defence. A trigger that cannot fire on this platform says so (S-81 honesty rule).
- **Dep:** T26, T25 spec, schema serial. **AT:** SR; two-device run of the same time trigger yields one created task after merge; failing rule logs and surfaces "failing repeatedly" signal; runner skips sync-applied events.

### P7-T28 Automation screens S-79, S-80, S-81, S-82 (L)
- **Refs:** S-79..S-82, `screens/S-80-automation-builder.png` (name+enabled header, numbered Trigger/Conditions/Actions sections, Rule Summary, Test & Validate with sample event, Recent runs).
- **Do:** rules list (table with inline toggles / Android cards), failing-rule banner, run now, duplicate, reorder priority; builder (desktop 2-column with summary always visible; Android stepped flow trigger to conditions to action to review), loop warning surfaced as blocking reason, test against current data with result dialog, templates; scheduled triggers list with test fire and honesty notices; logs with filters and clear/export.
- **Do not copy:** the image's "Assign to" multi-user and "Rule health" green dot if not backed by a computed health rule; define health = last 5 runs.
- **Dep:** T27, T06 optional. **AT:** invalid combination blocked with reason, builder round-trip to JSON, preview count matches evaluator, stepped Android flow back/forward keeps state.

### P7-T29 Dashboard customisation (Today widgets) (L)
- **Refs:** S-01 widget system, C-72 Widget frame, `extras/EX-01-dashboard-customization.png`.
- **Do:** widget kinds: Number, Progress (ring or bar), Countdown, Text note, Chart, Quick add, Focus score, Timeline, URL reference (**link card with title and open-externally, not a live web embed**, D-08), plus the existing Today panels as built-in kinds; edit mode: drag reorder and resize (desktop grid 3/2/1 columns), add-widget side panel, configure sheet, remove with confirm; states default/configuring/dragging/resizing/loading/error/empty/remove-confirm (C-72); Android config via sheet, reorder via list handles (no free drag). Per-widget error isolation (S-01).
- **Tables (in step E, created in T30):** `dashboard_widgets` Class 1 (kind, config json, position fractional index, size, enabled); layout shared across devices as order + size hints, columns decided by breakpoint.
- **Do not copy:** red X delete circles on every card, quote copy ("Keep the momentum going"), identical-tile rows.
- **Dep:** T24 (chart widget), P3 focus score. **AT:** reorder produces minimal field edits, a widget with a failing provider shows isolated error, three breakpoint layouts, remove-confirm.

### P7-T30 [SCHEMA E] Student mode domain and data (M)
- **Refs:** S-35, EX-03.
- **Tables:** `subjects` Class 1 (name, colour, icon, teacher, credits, semester label, target grade), `assignments` Class 1 (subject_id, title, type, due, status, grade, weight, optional `task_id`), `exams` Class 1 (subject_id, date, weight, grade), `study_logs` Class 2 (subject_id, minutes, on_date, optional focus_session_id). Plus `dashboard_widgets` from T29. Edges: subject to assignments/exams/study_logs restrict-by-policy (delete subject asks to archive).
- **Old baseline (`student/StudentMode.tsx`, localStorage, imported via the T44 dump):** subjects {name, colour, credits, letter grade}, assignments {subject, name, due, type homework/quiz/exam/project/lab, done}, GPA from the letter map `GRADE_POINTS` (A+/A 4.0, A- 3.7, B+ 3.3 ... F 0). Exams, study time, semesters and trend in EX-03/S-35 are **new** (spec-required): exams = assignments of type exam plus the new `exams` table for date/weight.
- **Domain:** `GradeScale` (default = the old letter map, credit-weighted; percent grades optional; configurable, D-10), GPA, weighted course grade, credits completed, GPA trend by semester, projected GPA, exam countdown, study heatmap totals. **Do not use `double` for money; grades use fixed-point basis points** (consistency with `Money` rule).
- **Dep:** T29 spec, schema serial. **AT:** SR, GPA fixtures including incomplete grades, projected GPA, scale override.

### P7-T31 Student mode screen S-35 (M)
- **Refs:** S-35, `extras/EX-03-student-mode.png` (assignments table with Overdue/Upcoming filters, GPA card + trend, subject cards with grade).
- **Do:** setup empty state ("Not set up yet": offers the setup), subject cards (multi-column desktop, stacked Android), assignments table (card list on Compact), add subject/assignment forms, log study time (also fed by focus sessions linked to subject), exam countdown, study heatmap, link assignment to task/project (creates a linked task on demand). Visible only when module enabled (T41).
- **Do not copy:** "Disciplined today. The future you will thank you." quote, sidebar "Student Mode" breaking IA (it is a drill-down entry from Projects or More, not a 13th sidebar item).
- **Dep:** T30. **AT:** overdue/upcoming filters, GPA card reacts to grade edit, study log total per subject, empty setup state.

### P7-T32 Focus audio and binaural beats S-49 (L)
- **Refs:** S-49, `screens/S-49-S-50-focus-audio-blocker.png` (left half: ambient grid Rain/Cafe/Forest/Brown/White/Ocean, binaural Off/Deep Focus/Relaxed, volume, presets), `03§7.3` (silent mode, audio focus), `03§7.2` (process death).
- **Do:** `AudioEngine` interface with `audioplayers` (Windows + Android) behind it; **everything procedurally generated, as in the old app** (no asset files, no licensing): white/brown noise, rain and cafe ported from `AmbientSounds.tsx` synthesis, Forest and Ocean new (filtered/modulated noise), binaural with the **old 5 presets** (Deep Focus 200 Hz/14, Flow State 40, Calm Focus 8, Deep Relax 5, Deep Sleep 2) plus the image's Off/Deep Focus/Relaxed grouping, built as looping PCM buffers in pure Dart (`tf_domain` `ToneSynth`, verifiable headless by FFT/zero-crossing tests); mixing several sounds, per-sound volume, default preset, "headphones required" notice for binaural plus "not a medical treatment" copy (image has it); survives backgrounding on Android through the existing focus foreground service with `audio_session` audio focus, pauses on call/notification ducking; degrade silently with notice if audio fails (S-49 error rule), never breaks the timer.
- **Table:** presets in `settings`/`device_preferences` JSON (no new table).
- **Plat:** Android foreground service (type `mediaPlayback`, Android 14 requires declared type); Windows plain playback. **Needs real device:** all actual sound, ducking, backgrounding.
- **Dep:** P3 focus hub/service. **AT (headless):** synth frequency/phase tests, loop seam continuity (first/last sample delta), engine fake tests for fail-to-load, state restoration after process death (persisted selection reapplied).

### P7-T33 Distraction blocker implementation S-50 (L) [after T02] [device-bound]
- **Refs:** S-50, T02 decision record, right half of the S-49/50 image.
- **Parity floor, always shipped (headless-verifiable):** the old app's behaviour = in-app **focus lock** during a running focus session: leaving the focus screen or closing the window while a session runs shows a warning dialog with "stay / leave anyway"; Windows window-close hook and Android back/home handling (`PopScope`, lifecycle observer) route through it. OS-level blocking is layered on top only where T02 proved it.
- **Do:** implement only what T02 proved beyond that floor; UI states per `BlockerCapabilities` ("Blocks apps on this device; cannot block websites" etc.), blocklist (apps picked from installed-app list on Android via `PackageManager`, processes/exe names on Windows; website groups stored as patterns), allow-list, session binding (active only during focus sessions), strict mode (locks blocklist edits in-app), session override (5/15 min/unlock-once, logged), permission onboarding (Usage access, Accessibility, Overlay) with deep links to system settings and a re-check on resume, blocking screen with "return to focus".
- **Tables:** `blocklist_items` Class 1 (kind app/site, pattern, platform scope, enabled), `blocker_events` Class 2 optional (attempts, for stats). Lists sync; capability does not.
- **Plat:** Android Kotlin service + MethodChannel (`apps/taskflow/android/.../blocker/`), Windows `package:win32` poller. **Needs real device:** everything enforcement. **Headless:** capability-driven UI, pattern matcher in tf_domain (`SiteMatcher` incl. subdomains, punycode), override timers, strict-mode rules, plugin compiles.
- **Dep:** T02, T32 optional. **AT:** matcher tests (`m.youtube.com` vs `youtube.com`, `notyoutube.com`), session lifecycle on fake blocker, unavailable-state UI.

### P7-T34 Voice capture implementation ST-12 (L) [after T03] [device-bound]
- **Refs:** ST-12, `boards/ST-12-voice-capture.png`, S-02, S-83 (Android voice entry).
- **Do:** wire `VoiceCaptureStateMachine` to the engine chosen in T03; mic affordance in quick capture and Android search; live level meter; transcript through the NL parser to chips (C-71) then **review-before-commit** (edit transcript, edit fields, discard); every one of the 9 states reachable; Windows ships only if T03 says reachable, else `unavailable` state with "Type instead"; model download/management UI if sherpa path chosen (progress, cancel, delete, storage-full ST-07 handling); language follows app locale where the model supports it.
- **Plat:** Android `RECORD_AUDIO`; Windows MSIX `microphone` capability; native `record` plugin. **Needs real device:** recognition quality, latency, permission flows, interruptions (call during listening).
- **Dep:** T03, P3 NL parser. **AT (headless):** state transitions with fake engine, permission-denied and unavailable paths, parsed review form validation, screens at four widths.

### P7-T35 Settings hub, Appearance (S-84, S-85) (M)
- **Refs:** S-84, S-85, `screens/S-84-settings.png` (two-pane; Appearance + Language & Accessibility).
- **Do:** two-pane (Android list then route); sections per spec: appearance, task defaults, categories & priorities (T36), notifications (T37), energy zones (T37), custom fields (T06), data & backup (T38), about (T43); settings search; appearance: theme light/dark/system, **accent from a small curated set + custom hex that is contrast-checked against `TOKENS.md` rules and rejected/adjusted when failing**, font family (Sans/Serif/Mono), size, density, live preview; accessibility group: interface scale, high contrast mode (token variant), reduce motion override, focus-ring visibility (default on, can't be removed below a visible minimum), keyboard hints; language selector listing only locales with complete ARB (P9 enables others); celebrations on/off; **RTL follows locale automatically, no manual toggle** (D-12).
- **Do not copy:** "Danger Zone" red nav item (put wipe inside Data & backup behind C-54), sidebar tagline.
- **Storage:** `settings` Class 4 (synced prefs) vs `device_preferences` local-only (window size, collapsed sidebar, this-device automation role): classify each key in a `SettingKey` registry with a coverage test.
- **Dep:** P0 shell. **AT:** every setting applies immediately, reset defaults, custom accent failing contrast is refused, key registry covers all keys.

### P7-T36 [SCHEMA F if needed] Categories, priorities, statuses S-86 (L)
- **Refs:** S-86 (CategoryManager, PriorityManager, CustomStatusEditor).
- **Risk:** `tasks.status` and `priority` use fixed converters (`TaskStatusConverter`, `PriorityConverter`). **Old behaviour:** fixed `TaskStatus` union plus **per-project (or global) custom status sets** with name/colour/emoji in localStorage (`CustomStatusEditor`, key per project; T44 dump); priorities are the fixed five `very_high..very_low` with editable name/colour in `settings.priorities`; categories and `StatusOption` lists in `settings`. **Default:** priorities stay the fixed five plus none (C-63) and are only renameable/recolourable (stored in settings); categories fully user-defined (`categories` Class 1); **statuses** become data (global rows plus optional `project_id` scope to match per-project sets): `task_statuses` Class 1 (key, label, colour, order, `kind` open/active/done/cancelled) with seeded defaults, tasks keep storing the stable `key`, all domain logic switches on `kind`, never on label. Needs a migration that seeds keys equal to today's enum values so no task row changes.
- **Do:** inline editable lists with drag reorder (Android edit sheet + reorder mode), usage counts, delete-in-use dialog stating count and reassignment target, prevent deleting last item, reset to defaults.
- **Dep:** T35. **AT:** migration preserves every task's status; deleting a used status reassigns atomically in one transaction; domain tests prove no code path matches on status label.

### P7-T37 Notification settings S-87 and Energy zones S-88 (M)
- **Refs:** S-87 (no capability-difference notice; both platforms real), S-88, C-70.
- **Do:** permission status banner, per-type toggles (task, habit, streak-at-risk, scheduled triggers, celebration sounds), quiet hours, default offsets, test notification (real toast on Windows, real notification on Android), states: Windows OS notifications off, Focus Assist; Android permission denied, exact alarm missing (13+), battery optimisation notice (deep link). Energy zones: 24h timeline editor (desktop drag/resize/delete), Android list of ranges with time pickers, overlap prevented, default profile, apply to planner. `energy_zones` Class 1 (skip if the census says P3 built it).
- **Plat:** both platform notification APIs (from P0 spikes). **Needs real device:** all delivery states. **AT (headless):** setting logic, overlap resolver, quiet-hours maths across midnight.
- **Dep:** T35, P1 notifications. 

### P7-T38 Unified export framework: JSON, ICS, CSV (L)
- **Refs:** S-90 (`00§2.1.1`: one flow, one progress/error/save path), `03§7.3`.
- **Do:** `ExportJob` abstraction (selectable outputs, scope/subset, real progress with count and **cancel**, partial file cleanup on failure, specific error reasons) in `tf_domain` interface + `tf_data` implementation; outputs: full TaskFlow JSON v2 (all tables, schema version header, attachments as content-addressed zip), old-app-format export (extends P1 to all areas the old format supports), ICS (tasks with dates, recurring RRULE, events), CSV per module; destination: native save dialog (Windows, remembered backup folder), SAF `CreateDocument` (Android); contextual "export" actions elsewhere open this flow preset; S-90 screen (DB size, counts, last backup, auto-backup toggle/schedule, backup now, restore, wipe with typed confirmation).
- **Plat:** `file_picker`/`file_selector` Windows; SAF Android via platform channel or plugin; share sheet Android. **Dep:** P0 backup, P1 export, T35. **AT:** round trip full JSON export then import into empty DB equals original by canonical hash; export interrupted at 50% leaves no partial file; cancel works; ICS validated against a parser fixture; export includes tombstoned rows only when "include deleted" option set.

### P7-T39 Print outputs: Task PDF, Weekly print planner, Dashboard export, Standup export (L)
- **Refs:** S-90 merged outputs 15 to 18, old `WeeklyPrintPlanner`, `TaskPDFExport`, `DashboardExport`, `StandupExport`.
- **Do:** `pdf` + `printing` (pure Dart PDF, works on both platforms, no native deps); outputs as `ExportOutput` plugins into T38: task PDF (selection or view), weekly print planner (7-day grid, time blocks, habits strip), dashboard export (renders the T29 widget set to PDF/PNG), standup (Markdown/plain text: done yesterday, doing today, blockers; copy to clipboard and save). **Fonts:** embed Inter/Tinos for Latin; for Urdu/Arabic/CJK the PDF needs Noto fonts (see P9-T02), until then PDF uses fallback and a visible warning for unsupported scripts.
- **Dep:** T38, T29, T24. **AT:** generated PDFs parse (page count, text extractable), 500-task export does not exceed memory budget (stream pages), standup text snapshot test, weekly planner snapshot.

### P7-T40 Import conflict resolution S-91, competitor importers, import-merge (L)
- **Refs:** S-91, `screens/S-91-import-conflict.png` (conflict n of N, local vs imported columns, differences list, Keep Local / Use Imported / Choose field by field / Merge and Continue), S-90 import sources, old `importCompetitor.ts`.
- **Do:** `ImportPlanner` in `tf_domain`: given an incoming snapshot and local DB, produce per-entity diffs **using the same field-level merge function as sync** (an import is a merge with an offline device; this also gives P8 its test), strategies merge / replace everything / skip conflicts / keep newest, field-by-field resolution, preview of outcome, apply in **one transaction** (failed import leaves DB untouched, S-90), incompatible schema explanation with "migration possible?" answer, summary of incoming counts/export date/schema version; screen (desktop side-by-side, Android one conflict at a time), global "apply to similar"; competitor importers: read old `importCompetitor.ts` to learn the supported sources (likely Todoist/TickTick-style CSV/JSON), port each as an `ImportSource` in the P0 framework, each with a fixture file.
- **Dep:** T38, P0 importer. **AT:** 1,000-conflict plan builds in bounded time; strategy matrix tests; atomicity test (inject failure at row N: zero rows changed); corrupt file rejected before any write with a specific reason.

### P7-T41 Onboarding S-92 and module enablement (L)
- **Refs:** S-92, ST-01, ST-02, `screens/S-92-onboarding.png` (focus Work/Personal/Study, module checkboxes, notifications, appearance, demo data, step rail). Skip the sparkle "Why this helps" panel and taglines.
- **Do:** 3-step wizard (preferences, optional tour using C-53, ready), re-runnable from settings; **module registry**: each of the ~20 modules has an id, destination, enabled flag in `settings`; shell (desktop sidebar, Android More sheet, command palette, routes) hides disabled modules and redirects deep links gracefully; "Study" focus enables Student mode; initial categories; demo data load with progress and a dismissible demo banner (ST-02) plus "remove demo data" (tracked by a `demo` marker set, deletes only those rows via tombstones); restore-from-backup branch; transactional setup (a failed setup leaves no half-configured app).
- **Dep:** T35, T31 (study module), shell. **AT:** disabled module disappears from nav and search, re-enabling restores data intact (data is never deleted by hiding), demo removal leaves user data untouched, failure mid-setup rolls back.

### P7-T42 Help S-93 and Keyboard shortcuts S-94 (L)
- **Refs:** S-93 (34 sections in old `HelpPage.tsx`), S-94, C-53.
- **Do:** help content authored as ARB-backed or markdown assets keyed per topic (**so P9 can translate**; no hard-coded prose), searchable topics, jump-to-screen links, replayable tour with spotlight and step bubbles handling off-screen/non-existent targets (C-53), version/build info; shortcuts modal grouped by context (global, list, editor, timer) generated from the **single shortcut registry** the app already uses (so the list cannot drift), search, custom binding left as a documented expansion point (not built).
- **Dep:** T41 (tour), shell shortcuts. **AT:** every registered shortcut appears in the modal (registry test), tour step with missing target skips gracefully, help search ranking test.

### P7-T43 Database health S-95, About S-96, system states ST-04..ST-07 (M)
- **Refs:** S-95, S-96, ST-04, ST-05, ST-06, ST-07, `boards/BD-01-system-states.png`.
- **Do:** health screen (schema version, size, row counts per table, orphan counts, `PRAGMA integrity_check` with real progress, vacuum, repair orphans with confirm, diagnostics export), launch migration-progress screen, **corrupt DB recovery screen (restore backup or reset; this must exist)**, storage-full blocking notice, permission-denied banners; About: version, build, platform, licences (Flutter `LicenseRegistry` + bundled font/audio licences from `fonts/LICENSES.md`), check-for-updates readout per MSIX/APK path (wired in P9-T08/T09), copy diagnostics.
- **Dep:** T38. **AT:** corrupt-file fixture opens recovery screen, orphan detection finds seeded orphans and repair removes only them, integrity check progress callbacks, out-of-space injected via fake file system shows ST-07.

### P7-T44 Importer extension for all P7 tables and reconciliation (L)
- **localStorage supplement (critical, see finding 9):** `tool/old_app_localstorage_dump.js`, a snippet the owner pastes into the old web app's devtools console (reads `localStorage` only, edits nothing, downloads `taskflow-localstorage.json`); a versioned `LegacyLocalStorageSource` in the importer framework ingests it: student data, whiteboard bitmap + stickies, dashboard widget layout, cron triggers + fired map, automation conditions, button fields, per-project custom statuses, scheduled focus blocks, energy profile, water/steps + gratitude, habit stacking, note-folder association, custom templates, finance currency, language, voter id. Keys not recognised are listed, never dropped silently. Also add a one-line prompt in S-90/S-92 explaining the two files. **Owner action O7-1:** run the snippet on each browser/profile that holds old data (localStorage is per-browser; the Android Capacitor build has its own copy).
- **Do:** per-table importer mappings for everything new in P7 (assignees, votes, custom fields, sprints, whiteboards, xp log/badges/cards/program/seasons, activity log, automation rules/logs/triggers, energy zones, subjects/assignments/exams, widget layout, settings, categories/statuses, blocklist), idempotency keyed on old ids (uuidv5 of old id per table namespace), reconciliation report extended with counts per table and **derived-value comparison** (XP total, level, stat XP, badge count, GPA if old data exist) against oracle fixtures (O-8); unmapped-key detector: every JSON key seen in the old export is classified mapped / derived / dropped(with reason); re-import creates zero duplicates test.
- **Dep:** T05..T43 tables exist (runs per batch as tables land; final pass here). **AT:** re-run importer twice, zero new rows; counts equal source per table; unmapped keys list empty or all justified.

### P7-T45 Gap-sweep implementations (variable, L each)
- Created from T01's gap list. Likely candidates if P0 to P6 did not cover them: S-04 Daily note, S-05 Daily ritual, S-13 Someday, S-14 Logbook, S-16 Task templates, S-20 Schedule, S-23 Heatmap (`03§7.5`: full year on desktop, scroll on Android), S-34 Project templates, S-48 Focus history, S-53 Note folders, S-12 Saved views, S-10 Bulk actions, ST-11 very large data behaviour. Each follows the same task format; image mapping: only S-23 lacks an image (derive from BD-04 heatmap).

### P7-T46 P7 exit gate (M)
- **Do:** assemble `docs/acceptance/P7-index.md` linking all 20 acceptance tests; **sync conformance** test iterating `schemaTables`: every replicating table passes SR items (e), (f), (i) via two-device scenario generator; run importer on the real export and print the reconciliation report; spec-coverage test green; generate the owner checklist for the 7-day real-use log (`docs/handoff/P7-use-log.md`, one row per feature per day). **Cannot be completed by agents:** the 7 days.
- **Dep:** all P7. **AT:** CI job `p7-gate` passes.

## 4. P7 dependency spine

`T01` first. Spikes `T02/T03` start immediately and run in parallel with everything. `T04` before T09, T10, T11, T15, T16. Schema order: `T05` then `T14` then `T18` then `T27` then `T30` then `T36`. Domain-only tasks (`T17`, `T23`, `T26`) can run during schema waits. UI tasks follow their schema task. `T35` early (settings keys, celebration switch). `T38` before `T39`, `T40`, `T43`. `T41` after the modules it toggles exist. `T44` and `T46` last. Suggested parallel lanes: (1) schema chain, (2) canvas lane T04, T09..T11, T15, T16, (3) RPG lane T17..T22, (4) automation T26..T28, (5) settings/export T35..T43, (6) spikes.

## 5. P7 "needs real devices" table

| Item | Agents can finish | Needs owner/real device |
|---|---|---|
| T02 blocker spike | harness, interface, fakes, matrix doc skeleton | run on owner's phone ROM and a Windows MSIX install, fill matrix |
| T33 blocker | UI, matcher, session logic | enforcement on both platforms |
| T03 voice spike | state machine, harness | mic, engine accuracy, model size, permissions |
| T34 voice | UI, state flow, parser wiring | real recognition on Android (required) and Windows (if reachable) |
| T32 audio | synth maths, engine fake, UI | actual sound, ducking, background survival |
| T37 notifications | logic | delivery, Focus Assist, battery optimisation |
| T09/T15/T11 touch | simulated gestures | real touch feel, stylus |
| All features | acceptance scripts | 7 days of real use |

---

# PHASE P8: RETIREMENT

**Goal.** The old web app goes unopened for 30 days; every table syncs; the web app is kept read-only as a fallback, not deleted (`RM§2`, `RM§3`). The old app has no backend and read-only mode is outside this repo (finding 3), so TaskFlow itself must prove it is a complete, verifiable replacement.

**Exit criteria.** (1) Every replicating table converges across three devices; (2) full export and import round-trip lossless; (3) migration verification report shows zero unexplained differences from the final old-app export; (4) restore-from-backup and fresh-device bootstrap drills pass; (5) owner: 30 days unopened, web app read-only and still reachable, sell/don't-sell decision recorded (`RM§6`).

**Headless-verifiable:** sync coverage gate, convergence property tests, round-trip and oracle harness, verification report generation, backup/restore drills in simulated environments. **Owner-only:** 30-day clock, switching the web app to read-only, the sell decision, 3-device soak.

### P8-T01 Sync table coverage gate (S)
- Test iterating `schemaTables`: every table with `replicates == true` has a transport adapter entry, an export entry, an importer entry, and a reconciliation entry; only `device` and `device_preferences` may be `localOnly`; new table without all four fails CI. **Files:** `packages/tf_data/test/sync_coverage_test.dart`. **Dep:** P7 done. **AT:** deliberately remove an adapter in a scratch branch and see it fail.

### P8-T02 Multi-device convergence property tests across all tables (L)
- Simulated N=3 devices with independent clocks (including clock skew and backwards jumps), random op sequences per table class from the SR recipe (create/edit different fields/delete/re-add membership/append ledger), random partitions and delivery orders; assert eventual identical state (canonical hash per table), no lost field edit (Class 1), union for Class 2, tombstone wins only per `04§5.2`, Class 5 re-add after remove, Class 6 loser preserved in `note_versions` (`04§6`), ledger corrections per `04§6.1`, deterministic-id tables never duplicate (`04§7`), Class 3 never appears in change feed. Seeds logged; failing seed replays. **Files:** `packages/tf_data/test/convergence/*`. **Dep:** T01. **AT:** 1,000 seeds per table class in CI nightly, 50 in PR.

### P8-T03 Long-offline device, tombstone GC, schema-version-refusal soak (M)
- Scenario tests: phone offline 60 days then syncs (tombstones past retention must not resurrect deleted rows: define safe GC horizon = min acknowledged hlc across known devices, otherwise keep); device on older schema refuses to push (`RM§2 P2`); rolling upgrade where MSIX and APK update on different days after P7's up to six migrations; a device wiped and re-added. **Files:** `packages/tf_data/test/soak/*`, doc `docs/handoff/P8-sync-risks.md`. **AT:** zombie-row test (deleted row never returns), refusal message surfaced in S-96/S-95.

### P8-T04 Full export, new format and old format (L)
- Complete T38 for **every** table: TaskFlow JSON v2 includes every replicating table, tombstones optional, attachments/receipts via content-addressed files; extend the "export back to old app's format" (P1) to all areas the old format has (tasks, notes, habits, finance, rpg, sprints, goals, settings...). A table the old format cannot represent is listed in an export "lossy" manifest. **Files:** `packages/tf_data/lib/src/export/*`. **Dep:** T01. **AT:** every `schemaTables` entry is exported or explicitly marked non-exportable with reason; manifest test.

### P8-T05 Round-trip and oracle parity harness (L)
- Pipeline test: old `AppData` export, then importer, then Flutter DB, then old-format export, then structural comparison with the source (canonical JSON, ignoring generated ids and timestamps, comparing by old id): zero loss. Oracle fixtures (O-8) for derived values: habit streaks, XP/levels/stats, badge set, analytics figures, finance balances to the paisa (`RM§P6`) over the owner's **real export** (kept outside the repo; harness reads a path from env, CI uses the synthetic export). **Files:** `apps/taskflow/test/migration/*`, `tool/make_oracle.mjs` (run against old repo read-only). **AT:** synthetic export covers every old table with edge rows (emoji, Urdu text, zero amounts, deleted, recurring).

### P8-T06 Migration verification report (L)
- **Must include the localStorage supplement** (P7-T44): the report lists each legacy key group found in `taskflow-localstorage.json`, its imported count, and any key present in the old app's code but missing from the dump (generated by grepping `/home/user/taskflow/src` for `localStorage.getItem` keys, kept as `tool/legacy_keys.json` and re-checked in CI), so unseen old data fails the gate.
- `MigrationVerificationReport` (tf_domain model, tf_data builder, screen in S-90/S-95): per table old count vs imported vs live (with tombstones), finance per-account balance old vs derived (zero tolerance), derived values vs oracle, orphan references, attachment hash/size verification, importer unmapped-key list with dispositions, re-import dry run (must create zero), schema version; output as in-app screen, Markdown and JSON saved to the backup folder; **verdict PASS/FAIL with the blocking reasons**; "unexplained differences = 0" is the retirement gate. **Dep:** T04, T05, P7-T44. **AT:** seeded mismatches are each detected (count off by one, balance off by 1 paisa, missing attachment).

### P8-T07 Fresh-device bootstrap and restore drills (M)
- Tests: new device syncs from empty to identical state; restore backup onto a device that has newer data (merge, not clobber: reuse `ImportPlanner`); restore after corrupt DB through ST-05 recovery; backup produced by app version N restores in N+1 after a migration. **Dep:** T02, P7-T40/T43. **AT:** hash equality assertions.

### P8-T08 Retirement tracking docs (S)
- `docs/handoff/P8-retirement-log.md` with a 30-day table (date, web app opened Y/N, reason, area), final import runbook (freeze old app, final export, run importer, report, compare, backup), rollback plan (export-to-old-format path), sell decision record template `docs/decisions/P8-distribution.md` (Play Store, student edition, LMS, local MCP: all deferred to here by `RM§6`). **AT:** doc lint only.

### P8 owner-only actions (not agent tasks)
O8-1 final export from web app and run runbook; O8-2 make web app read-only or just stop opening it (needs `00§1.1` revision if any edit to the old repo, D-09); O8-3 30 days unopened; O8-4 3-device soak week; O8-5 sell decision (D-13).

---

# PHASE P9: SHIP-READY

**Goal.** v1 (`RM§6`): five languages, accessibility audited, golden tests, signed MSIX and APK pipelines. P9 date is set at the sell decision (`RM§2`).

**Exit criteria.** All five locales complete and reviewed with RTL verified; accessibility checklist green; goldens approved by owner and enforced in CI; tag-triggered pipelines produce signed MSIX and APK; install and update paths documented and tested; Play Store only if D-13 flips.

**Headless-verifiable:** ARB completeness, pseudo-locale overflow, RTL layout tests, Flutter accessibility guideline tests, golden tests on Linux CI, unsigned artifact builds, GMS-free manifest check. **Needs owner/real devices:** native-speaker review, signing secrets, TalkBack/Narrator passes, real install/update.

### P9-T01 Localisation infrastructure audit and tooling (M)
- **Refs:** `RM§2 P0`, `00§2.1.2 #3`. **Do:** tool `tool/l10n_check.dart`: every ARB key exists in all five files with identical placeholders and ICU plural/select structure; no unused keys; **hard-coded string lint** (custom_lint rule or analyzer script flagging `Text('literal')`, `tooltip:`, `semanticsLabel:` literals and `SnackBar` strings) with allow-list; pseudo-locale (`en-XA`: accents + 40% expansion + bracket markers) and RTL pseudo-locale generated from `app_en.arb` for tests; locale-aware formatters via `intl` for dates, numbers, **`Money`** (minor units, currency symbol position; PKR/CNY/USD), week-start by locale, optional Arabic-Indic digits (S-84 "Number format"). **Files:** `tool/`, `apps/taskflow/lib/l10n/`, `packages/tf_domain/lib/src/format/`. **Dep:** P7 done. **AT:** tool fails on a missing key / mismatched placeholder fixture; money formatting table for 5 locales.

### P9-T02 Fonts and script support (M)
- **Why:** Tinos and Inter (`packages/tf_ui/fonts`) have no Arabic, Urdu or CJK glyphs. **Do:** add Noto Naskh Arabic (Arabic) and **Noto Nastaliq Urdu** (default for Urdu per D-14; it needs larger line-height and clipping checks) or Noto Naskh as the safer fallback; CJK relies on system fallback (Microsoft YaHei on Windows, Noto/Source Han on Android) via `fontFamilyFallback`, **no bundled CJK** (size; D-14); locale-specific `TextTheme` line-height scale in `tf_ui` (TOKENS §7 extension recorded as a TOKENS revision); OFL licence entries in `fonts/LICENSES.md`; PDF export (P7-T39) embeds the same fonts. **AT:** widget tests render sample strings per locale with `matchesGoldenFile` deferred to T07; no tofu: test asserts glyph availability for sample strings using font metrics fixtures.

### P9-T03 Translations: Urdu, Chinese (Simplified), Arabic, Spanish (L each, one per agent session)
- Four tasks **P9-T03a..d**, same recipe: machine-translate from `app_en.arb` (seed the glossary from the old app's `lib/i18n.ts` `TRANSLATIONS`, which the owner already used) with a glossary (`docs/i18n/glossary-<lang>.md` for domain terms: task, habit, streak, sprint, ledger, tombstone-free user terms, "paisa" amounts untouched), ICU plurals per language rules (Arabic has six forms; Urdu and Chinese differ: Chinese has none), placeholders untouched, length budget notes for dense surfaces (task row, table headers, chips), no machine-translated legal/safety copy without flag. Output `app_<lang>.arb` plus `docs/i18n/review-<lang>.md` listing low-confidence keys. **Owner/native review is a blocker for "done"** (D-01). Help content (P7-T42) and onboarding included. **AT:** T01 checker green, pseudo-run of every screen in that locale at four widths with no overflow, plural-form tests for count 0,1,2,3,11,100.

### P9-T04 RTL (Urdu, Arabic) layout pass (L)
- **Do:** global `Directionality` from locale; replace `EdgeInsets`/`Alignment`/`Positioned` with directional variants (lint rule); mirror navigation: sidebar on the right, back chevrons, list-swipe semantic directions (swipe to complete direction follows reading direction), progress bars fill direction, Gantt/timeline/charts: **time axis keeps its own direction rule (D-12 default: timeline and calendar columns mirror in RTL, whiteboard and graph canvases do not)**; bidi text isolation for mixed Urdu/English titles with `Unicode` isolates around user content; keyboard shortcuts unchanged; icon mirroring list (arrows yes, check no). **AT:** every screen golden candidates in `ur` and `ar` at Expanded width, widget tests asserting `TextDirection.rtl` descendants and no overflow, mixed-direction title fixtures.

### P9-T05 CJK, search and parsing per language (M)
- **Do:** SQLite FTS: unicode61 does not segment Chinese; switch FTS tokenizer to `trigram` for notes/tasks search (migration + reindex, version bump) and test Chinese/Urdu/Arabic diacritics normalisation (Arabic tashkeel stripping, Urdu yeh/kaf variants); sorting collation via `Intl.Collator`-style in Dart for lists (DB stays BINARY, `04§5.1.2`); **NL capture parsing stays English-first**; other locales parse structured tokens only (`#tag`, `!priority`, ISO dates) with localized relative words added as a later enhancement (D-15). **Dep:** T01. **AT:** search fixtures per language; migration test; no regression on English ranking.

### P9-T06 Long-string and text-scale pass (M)
- **Do:** run all screens under pseudo-locale and textScale 1.0, 1.5, 2.0 at Compact and Large: automated `RenderFlex overflow` detection test sweep driven by the route manifest from `docs/specs/coverage.yaml`; fix with ellipsis plus tooltip/accessible full text (`03§6.3`), wrapping, or layout switch; density-sensitive screens (S-07 table, S-21, S-77) get explicit long-string cases. **AT:** zero overflow exceptions across the sweep; list of intentional truncations documented.

### P9-T07 Accessibility audit (L)
- **Refs:** `03§8` (10 requirements), TOKENS §4 §11 §17.5 §18. **Automated (headless):** (1) Flutter `meetsGuideline(textContrastGuideline, androidTapTargetGuideline, labeledTapTargetGuideline)` on every screen in light and dark; (2) extend `tool/verify_tokens.py` to include any new tokens (high-contrast variant, locale colours) and fail CI; (3) semantics-tree audit: every `IconButton`-like control has a label, every chart has a text summary and data-table fallback, every progress indicator has value semantics; (4) keyboard traversal test per screen (Tab loop returns to start, no trap, Escape closes overlays, focus visible via a focus-ring golden); (5) colour-not-only audit: priority, status, budget state, mood, rarity, Gantt statuses each have icon/shape/label (enumerated test per component); (6) reduced-motion: celebration, page transitions, timer animation each have a reduced variant tested via `MediaQuery.disableAnimations`; (7) error announcements via live regions (`SemanticsService.announce`) on form errors and import/export failures; (8) no information-bearing auto-dismiss (toast audit: actionable errors persistent); (9) text scale 200% (T06). **Manual (owner/real device):** Narrator on Windows, TalkBack on Android, Switch Access optional; checklist `docs/a11y/manual-checklist.md` with scripted flows (capture a task, complete it, run a focus session, add a transaction, import, export). **Android instrumentation** (Espresso + Accessibility Test Framework) in CI emulator is optional (D-16). **Output:** `docs/a11y/audit.md` with findings and fixes. **AT:** CI job `a11y` green.

### P9-T08 Golden tests against approved Flutter screens (L)
- **Refs:** `00§4` step 5, `design/README.md` chain of authority: **goldens are taken from the approved Flutter build, never from the reference images.** **Do:** adopt `alchemist` (or `golden_toolkit` successor) with bundled fonts only and `flutter_test` font loading so Linux CI and local agree; deterministic seed data fixtures per screen; matrix kept bounded: each route at Large light, Large dark, Compact light (3 x about 100 screens = about 300) plus Medium for list/detail and shell screens, RTL for 10 representative screens, plus the 22 `tf_ui` components x states; goldens stored in `apps/taskflow/test/goldens/` (Git LFS decision D-17 if repo size > threshold); **Owner approval gate:** agents generate candidate sheets (`docs/goldens/review/*.png` contact sheets + index) and a PR labelled `golden-approval`; baselines are blessed only by a manual `workflow_dispatch` `update-goldens` run after the owner approves (until then goldens run in "report only" mode). CI runs Linux only; Windows renderer differences are out of scope (documented). **Not headless:** the approval itself. **AT:** CI fails on a 1px layout change in a seeded screen; update path documented.

### P9-T09 Performance and large-data gate (M)
- **Refs:** ST-11 (10,000 tasks, 5 years of transactions), `03§7.2` process death. **Do:** seeded large DB generator in `tool/`; headless query timing budgets for list, Today, analytics, search, finance dashboards; list virtualisation and pagination tests (widget tests verify only visible rows build); startup time budget on `flutter test` integration for DB open and migration of a large DB; migration-from-v1-to-latest test on a large DB under a time bound. **Needs real device:** frame timing on a low-end Android phone (`flutter drive --profile`). **AT:** budgets as failing tests.

### P9-T10 MSIX release pipeline (L) [needs owner secrets]
- **Refs:** `00§1.2.1` (MSIX primary), `RM§P0` (MSIX build in CI exists), S-96 (update status readout).
- **Do:** `.github/workflows/release-windows.yml` on `v*` tag: `flutter build windows --release`, `dart run msix:create` with identity name, **publisher string equal to the signing certificate subject**, 4-part version `x.y.z.0`, capabilities (`runFullTrust`, `microphone` only if T34 shipped on Windows, notifications as needed per P0 spike), sign with `signtool` using certificate secrets, upload MSIX + `.appinstaller` + checksum as release assets, version-from-tag script, changelog extract. **Update path:** `.appinstaller` with `UpdateSettings` hosted at a China-reachable URL (D-18); S-96 "check now" opens App Installer update; fallback readout reads `version.json`. **Headless:** unsigned MSIX build and manifest lint on `windows-latest`, install-and-launch smoke test in CI by importing a throwaway self-signed cert into `TrustedPeople` and `Add-AppxPackage`, asserting the process starts (best effort). 
- **OWNER SECRETS REQUIRED (blocker):** code-signing certificate (PFX) or a trusted-signing service, its password, and publisher name; store as repo/Environment secrets `MSIX_PFX_BASE64`, `MSIX_PFX_PASSWORD`, `MSIX_PUBLISHER`. Without them, the workflow builds an **unsigned** MSIX plus self-signed test package and stops before publishing. A self-signed cert works only on machines that trust it (acceptable for the owner's own PCs: add cert to Trusted People once). Public distribution needs a real certificate (cost) or Store (D-13).
- **AT:** workflow lint (`actionlint`), unsigned build green, manifest identity check script.

### P9-T11 APK release pipeline (L) [needs owner secrets]
- **Do:** `.github/workflows/release-android.yml`: `flutter build apk --release --split-per-abi --obfuscate --split-debug-info`, signing config reading `key.properties` generated from secrets, `versionCode` from tag (`major*10000+minor*100+patch` plus run offset), R8 keep rules for plugins in use (audio, record, sherpa, win/Android channels), upload per-ABI APKs + universal APK + SHA256 + debug symbols as release assets; **GMS-free gate**: script inspects merged manifest and `./gradlew :app:dependencies` and fails if `com.google.android.gms`, `firebase`, `play-services` appear (`RM§4`); **permissions manifest audit** golden: allowed list (POST_NOTIFICATIONS, SCHEDULE_EXACT_ALARM/USE_EXACT_ALARM as decided in P1, FOREGROUND_SERVICE + typed variants for Android 14, RECORD_AUDIO, PACKAGE_USAGE_STATS, SYSTEM_ALERT_WINDOW, BIND_ACCESSIBILITY_SERVICE only if T02 chose it, REQUEST_INSTALL_PACKAGES only if in-app update), any new permission fails CI until approved; install smoke test on CI emulator (headless `reactivecircus/android-emulator-runner`: install, launch, assert first frame, capture screenshot artifact); in-app update for sideload: S-96 checks `version.json` (hosted where owner decides, D-18), downloads APK, verifies SHA256 and signature continuity, hands to system installer.
- **OWNER SECRETS REQUIRED (blocker):** **upload/release keystore** (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`). **The keystore must be backed up offsite by the owner: losing it means installed devices can never update.** Agents must not generate and commit a real keystore; CI without secrets signs with a debug key and labels artifacts `UNSIGNED-DEBUG-KEY`.
- **Needs real device:** OEM install prompts, battery optimisation, foreground service on target ROM.
- **AT:** workflow lint, unsigned build green, GMS-free and permission gates tested with a failing fixture.

### P9-T12 Release process, versioning, update safety (M)
- **Do:** `tool/release.dart` (bump version in pubspec + msix_config + changelog, create tag), `CHANGELOG.md` format, **pre-update auto-backup** (app backs up the DB before first launch after an update that changes schema, using P0 backup), post-update verification screen entry, release checklist `docs/release/CHECKLIST.md` (run migration verification report P8-T06, goldens approved, a11y green, secrets present, GMS-free, install smoke), rollback procedure (keep prior APK/MSIX assets; schema-version refusal means downgrading needs a restore), third-party licence bundle generation, privacy statement text (local-first, no telemetry, no network except the sync transport and update check), no crash reporting service (China, local-first): diagnostics export only.
- **AT:** version-bump tool tests, backup-before-migrate test with a v-1 fixture.

### P9-T13 Play Store release (CONDITIONAL, default: not built)
- Only if D-13 (decided at P8) says yes. **Plan stub (do not execute otherwise):** Google Play developer account (owner, fee), AAB build (`flutter build appbundle`), Play App Signing enrolment, data-safety form and privacy policy URL, target SDK compliance, permission declarations: **accessibility-service, usage-access and overlay permissions used by the blocker are tightly restricted by Play policy**, expect rejection or a `play` product flavor with app blocking disabled (`BlockerCapabilities.appBlocking=false` already models this), exact-alarm declaration, foreground-service type declarations, **no GMS dependency is required but the app must not break on GMS devices**, store listing assets and screenshots in 5 languages, content rating. Also a student edition (RM rejected list) stays out of scope unless D-13 says otherwise.

### P9-T14 Final ship docs and v1 gate (M)
- **Do:** README rewritten for users and contributors, in-repo user guide, `docs/handoff/P9-ship-report.md` listing every gate with evidence links, a `v1-gate` CI workflow aggregating: l10n check, a11y job, goldens, GMS-free, permissions, unsigned builds, migration report fixture, coverage floor (tf_domain 90%). **Owner-only remaining:** native-speaker review sign-off, golden approval, secrets, TalkBack/Narrator pass, real-device install and update runs.
- **Dep:** T01..T12.

## 6. P9 ordered dependency spine
`T01` then `T02` then `T03a..d` (parallel) with `T04` after at least `ur` exists; `T05` anytime after `T01`; `T06` after `T03`; `T07` after `T06`; `T08` after `T04, T06, T07` (goldens last, so they do not churn); `T09` anytime; `T10`, `T11` parallel after P7 (can start before translations; they gate only publishing); `T12` after `T10, T11`; `T13` conditional; `T14` last.

---

# 7. Owner decision blockers (defaults used if no answer; agents proceed on the default)

| ID | Decision | Default | Needed by | Cost of wrong default |
|---|---|---|---|---|
| D-01 | Chinese script (languages themselves confirmed: old `i18n.ts` and S-84 image) | **ur, zh-Hans, ar, es** | P9-T03 | rework 1 ARB |
| D-02 | Native-speaker review of translations | owner reviews ur and zh; ar and es by owner-chosen reviewer; until then marked "machine, unreviewed" | P9 exit | ship quality |
| D-03 | Is P7 spec self-approval acceptable (O-1) | yes, flagged for review | P7 start | rework |
| D-04 | RPG stat names: spec (strength, intelligence, discipline, wisdom, focus) vs image (Focus, Consistency, Planning, Wellness, Learning) | spec names (old app parity, oracle tests) | P7-T17 | label rename + importer map |
| D-05 | Assignees model: single-user "people" list vs none | people list, single assignee per task | P7-T05 | schema change |
| D-06 | Voice engine and model hosting (platform recognizer vs offline sherpa-onnx; where to host 70 to 200MB model reachable from China) | recommend sherpa-onnx offline, model as optional in-app download from owner-controlled host, fallback to platform recognizer if available | P7-T03/T34 | Android voice unavailable on GMS-less phones |
| D-07 | Whiteboard v1 scope (no images; element list in T14) and knowledge-graph size cap | as stated | P7-T14/T16 | feature gap |
| D-08 | Dashboard URL widget: live embed vs link card | link card (no webview dependency) | P7-T29 | none |
| D-09 | Old repo read-only vs `00§1.1` "no edits" | owner just stops opening it; no edit to old repo | P8 | needs owner edit of old repo |
| D-10 | Student grade scale | 4.0 scale, configurable | P7-T30 | GPA numbers differ (MBBS may use other scale) |
| D-11 | ~~Ambient audio assets~~ resolved: old app synthesises all audio | synthesise everything incl. Forest/Ocean; no assets | P7-T32 | sound quality only |
| D-21 | Run the localStorage dump snippet in the old app (O7-1) | owner runs it once per browser before P8 final import | P7-T44 | student/whiteboard/dashboard/cron data lost |
| D-12 | RTL behaviour and canvas mirroring | automatic by locale; time axes mirror, spatial canvases do not | P9-T04 | rework layouts |
| D-13 | Distribution: Play Store, student edition, selling | sideloaded APK + MSIX only (`RM§6`); decision at P8 | P8 end | P9-T13 scope |
| D-14 | Urdu font (Nastaliq vs Naskh); CJK via system fallback | Naskh for safety; Nastaliq optional | P9-T02 | readability preference |
| D-15 | NL capture parsing in other languages | English-first, structured tokens elsewhere | P9-T05 | feature scope |
| D-16 | Android instrumented a11y tests in CI | optional, skipped | P9-T07 | coverage |
| D-17 | Golden storage (git vs LFS) and approval flow | git, bounded matrix, owner approves via labelled PR | P9-T08 | repo size |
| D-18 | Where release files and `version.json`/`.appinstaller` are hosted (reachable from China) | GitHub Releases (may be slow in China; owner to supply mirror) | P9-T10/T11 | updates unreachable |
| D-19 | Signing material | **cannot default**: no secrets means unsigned artifacts only | P9-T10/T11 | blocks real release |
| D-20 | Blocker website blocking on Android via VPN DNS | excluded (clashes with user's own VPN) | P7-T02 | feature promise |

# 8. Risks

1. **Schema churn.** P7 adds about 30 tables in up to six migrations; every migration bumps schema version and old devices refuse to push (P2). Mitigation: O-2 serialisation, migrations additive, release P7 to all devices together.
2. **Autonomous drift from specs.** Agents write their own specs (O-1). Mitigation: coverage test (T01), acceptance docs (O-6), "review on return" flags.
3. **Award/automation double-execution across devices** (RPG, automations, scheduled triggers). Mitigation: deterministic ids, local-origin-only side effects, primary-device rule, convergence tests (P8-T02).
4. **Spikes may reduce scope.** Blocker and voice can legitimately conclude "Android app-blocking only" / "Windows voice unavailable"; both are allowed outcomes (`00§2.1`), UI states honestly. Android voice is required: if no engine works on the owner's phone, fall back to sherpa-onnx at an APK-size cost.
5. **Canvas features are large** (whiteboard, three graphs): hence T04 foundation first and L-sized splits; touch alternatives are mandatory, not optional.
6. **Custom statuses (T36)** touch the task domain core: highest regression risk in P7; run the full P1 to P6 suite after it.
7. **Reference images disagree with specs/README** (finding 4); agents might copy taglines, sparkles, multi-user UI. Mitigation: O-5 and per-task "do not copy" notes.
8. **Oracle parity needs the old repo**, which agents may not reach; parity then rests on ported specs (lower confidence), so P8-T05 against the owner's real export is the true check.
9. **China-specific:** model/asset hosting, GitHub Releases speed, no GMS, VPN interference; covered by D-06, D-11, D-18, D-20 and the GMS-free gate.
10. **Signing and keystore loss** are single points of failure (D-19); keystore offsite backup is the owner's job.
11. **Goldens churn:** generating baselines before UI settles wastes effort; hence T08 is last in P9 and gated on owner approval.
12. **Translation quality** (medical user, daily-use app): unreviewed machine translation is acceptable only as labelled interim.
13. **Repo size and CI time** grow with goldens (about 400 images), convergence property tests and emulator smoke; keep PR runs bounded, nightly runs heavy.
14. **Gap sweep size unknown** until T01; P7 could grow by 5 to 12 L tasks.
