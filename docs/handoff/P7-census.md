# P7 census (P7-T01)

Written 2026-11-09. The machine-checked part is `docs/specs/coverage.txt`
(one line per screen S-01 to S-96, state ST-01 to ST-12 and locked feature F-01
to F-20) and `apps/taskflow/test/spec_coverage_test.dart`. This page is the
readable summary: what the census found, the gap list, and what already exists
so later tasks do not rebuild it.

## Result

| | Count |
|---|---|
| Screens in `01-SCREEN-INVENTORY.md` | 96 |
| States ST-01 to ST-12 | 12 |
| Locked features (`00` section 2.1) | 20 |
| Mapped to code and a test (`built`) | see the manifest; every one names a file that exists and a test file with tests |
| Partly built | F-20 (five languages: the four translations are machine-made and unreviewed). S-50, F-10, ST-12 and F-09 became built (device-bound) in P15, see the end of this page |
| Gaps | none since P15-T12 (2026-11-16): every P7-T45 item is built, see the end of this page |
| Deliberately skipped | S-91 (old-app import), ST-03 (offline: not applicable) |

The test fails when a screen, state or feature appears in or disappears from the
specs without a manifest line, when a named file is missing, when a named test
file has no tests, when the set of gaps differs from `knownGaps` in the test,
and when `app_routes.dart` gets a new top-level path constant nobody has
accounted for.

## Gap list (after this census)

Closed in this phase (the first column became `built`, or `partial` where a device-bound part remains):

| Item | Closed by |
|---|---|
| S-50 Distraction blocker, F-10: partial (P7-B1) | P7-T33 |
| ST-12 Voice capture, F-09: partial (P7-W1) | P7-T34 |
| F-15 Task PDF, F-16 Weekly print planner, F-17 Dashboard export, F-18 Standup export | P7-T39 |

Still open at the end of P7 (all closed since; see "State after P15" at the end of this page):

| Item | What is missing | Size |
|---|---|---|
| S-04 Daily note | no "the note for this date" entry point | S |
| S-12 Saved views | filters cannot be stored under a name | M |
| S-14 Logbook | no list of completed tasks grouped by day | S |
| S-20 Schedule | no dedicated occurrences screen (occurrences show in lists) | M |
| S-23 Heatmap | habits have a year heatmap, no calendar-wide one | M |
| S-68 Statements | no monthly statement view or export | M |
| S-69 Finance analytics | trend screen beyond the dashboard | L |
| ST-11 Very large data | lists are lazy; no 10,000-task behaviour test | M (P9-T09) |
| F-20 Five languages | P9 | L each |
| S-91 Import conflict resolution | skipped on purpose (old-app import is out of scope) | n/a |

## What already exists (so nothing is rebuilt)

Tables in `schemaTables` (schema v9), by owner. Infra means a sync, search or
device-local table with no screen of its own.

| Owner | Tables |
|---|---|
| Tasks S-07 to S-11, S-13, S-17 | `tasks`, `subtasks`, `tags`, `task_tags`, `task_relations`, `task_votes`, `assignees`, `custom_field_defs`, `custom_field_values` |
| Projects, goals, sprints S-25 to S-33 | `projects`, `areas`, `milestones`, `goals`, `key_results`, `goal_links`, `sprints`, `sprint_tasks`, `weekly_reviews` |
| Templates S-16, S-34 | `templates`, `template_items` |
| Recurrence and reminders S-18, S-19, S-24 | `recurrence_rules`, `recurrence_overrides`, `reminders`, `reminder_registrations` (infra) |
| Time S-06, S-88 | `energy_zones`, daily plan blocks on `tasks` |
| Habits, routine, wellness S-36 to S-45 | `habits`, `habit_completions`, `habit_skips`, `habit_challenges`, `routine_items`, `routine_logs`, `ritual_logs`, `mood_logs`, `sleep_logs`, `gratitude_entries`, `wellness_days` |
| Focus S-46 to S-49 | `focus_sessions`, `focus_timer_state` (infra) |
| Notes S-51 to S-57 | `notes`, `note_folders`, `note_tags`, `note_versions`, `note_task_links`, `note_link_index` (infra), `notes_fts` (infra), `whiteboards`, `whiteboard_elements`, `reading_items`, `reading_item_tags` |
| Finance S-58 to S-67 | `accounts`, `transactions`, `transfers`, `finance_categories`, `budgets`, `savings_goals`, `savings_contributions`, `debts`, `debt_repayments`, `transaction_receipts`, `files` |
| Character S-70 to S-76 | `xp_events`, `badges`, `rpg_cards`, `rpg_profiles`, `rpg_programs`, `rpg_program_days` |
| Automation and activity S-77 to S-82 | `automation_rules`, `automation_logs`, `scheduled_triggers`, `activity_log` |
| Student S-35 | `subjects`, `assignments`, `exams`, `study_logs` |
| Today widgets (EX-01) | `dashboard_widgets` |
| Infra (sync, device, import) | `device`, `device_preferences`, `import_runs`, `import_records`, `sync_*` |

Existing pieces the later tasks reuse: the natural-language capture parser
(`tf_domain/lib/src/nlp`), the export framework (`ExporterRegistry`,
`ExportContext`, cancellation and progress; `tf_domain/lib/src/export`), the
`FileGateway` save dialog, `FocusController` (session running state), the
module enablement guard (`modules.dart`, `route_guard.dart`), the device
preference store. Energy zones, story points, task relations, custom statuses
(fixed set by decision P7-D2), `settings` keys and charts all exist. The PDF
package is chosen in P7-T39 (`pdf`, see `docs/superpowers/specs/`).

## P7-T45 gap sweep: nothing implemented, sub-tasks listed

The sweep looked for gaps small enough to build without a schema change or a new entry point. None qualified: each open item below needs a route and a way to reach it (the reachability test requires one), a table or a stored query, or a new screen with its own states, which is more than a sweep item. They are listed as tasks in the format of the plan, in the order the owner would want them.

| Id | Item | Do | Dep | Acceptance | State |
|---|---|---|---|---|---|
| T45-a | S-14 Logbook (S) | `/logbook` under the Tasks branch: tasks completed, newest first, grouped by completion day (local), lazy list, empty/loading/error states, a link from the Tasks screen and a palette command. Read-only query on `tasks.completed_at`; no schema. | none | grouped by local day in any `TZ`; archived and deleted rows excluded; 360 px at 2x on both platform kinds | built (P15-T01) |
| T45-b | S-04 Daily note (S) | "Today's note": find or create a note titled with the local date in a "Daily" folder, open the editor. Entry points: Today screen and palette. | notes repository | creating twice opens the same note; works with the Notes module hidden? (it must hide with it) | built (P15-T02) |
| T45-c | S-12 Saved views (M) | Store a named filter (view, project, tag, priority) as a device preference list first; promote to a synced table only if the owner wants it on both devices. | decision on sync | save, rename, delete, apply; a view naming a deleted project falls back to no filter and says so | built (P15-T03) |
| T45-d | S-20 Schedule (M) | A screen of upcoming occurrences of repeating tasks for the next 30 days, from the existing occurrence projector. | none | agrees with the projector tests; empty state for no rules | built (P15-T04) |
| T45-e | S-23 Heatmap (M) | A year heatmap of completions across all habits and tasks on Calendar, reusing `year_heatmap.dart`; full year on desktop, horizontal scroll on Android (`03` section 7.5). | none | counts equal the sum of completions per day | built (P15-T05) |
| T45-f | S-68 Statements (M) | Monthly statement per account from `StatementBuilder` (exists in tf_domain, `statement_builder_test`), as a screen and as a PDF/CSV print output through the export framework. | P7-T39 | closing balance equals the ledger | built (P15-T06) |
| T45-g | S-69 Finance analytics (L) | Trend screen: net worth over time, category trends, cash flow, from `finance_analytics` in tf_domain. | none | chart numbers equal the table beside them | built (P15-T07) |
| T45-h | ST-11 Very large data (M) | A 10,000-task and 5-year-transaction behaviour test for the lists; fixes where a list is not lazy. | P9-T09 | scroll and filter stay under the P9-T09 budget | built (P9-T09) |

## P15 last lane (P15-T08 to T11, 2026-11-16)

| Item | State after this lane |
|---|---|
| S-93 Help, guided tour (C-53) | built: first-run offer, Help button and palette command; overlay that lets taps through (P15-F1, F2) |
| S-96 About, update check | built: user-initiated check of `version.json` on GitHub Releases, weekly check off by default, no in-app download (P15-F3, F4); a real release is device-bound |
| ST-12 Voice capture, F-09 | built on Android with sherpa-onnx and a downloaded English model, off by default (P15-F5, F6); device-bound, recognition not proven on a phone (P15-F7) |
| S-50 Distraction blocker, F-10 | built on Android with usage access and an overlay, off by default, bound to the focus session (P15-F8, F9); device-bound, the native side not built or run here (P15-F10) |

## State after P15 (P15-T12, 2026-11-16)

Every item of the P15 plan section is built; nothing in it is left as a gap. The manifest (`docs/specs/coverage.txt`) has no `gap` line; `knownGaps` in `spec_coverage_test.dart` is empty. Device-bound parts stay on `OWNER-CHECKLIST.md`.

| Task | Item | State |
|---|---|---|
| P15-T01 | S-14 Logbook | built: `/logbook`, by local completion day, paged; range selector, category filter, export and reopen are not built (said in the manifest note) |
| P15-T02 | S-04 Daily note | built: "Today's note" from Today and the palette; no day-by-day navigation |
| P15-T03 | S-12 Saved views | built: device-only list (D-11), up to 20; reorder, icon and pinning to navigation are not built |
| P15-T04 | S-20 Schedule | built: next 30 days of occurrences with complete, skip and move; fixed range |
| P15-T05 | S-23 Year heatmap | built on Calendar |
| P15-T06 | S-68 Monthly statements | built, with PDF and CSV export |
| P15-T07 | S-69 Finance trends | built: net worth, cash flow, category trends; compare periods, top merchants and projections are not built |
| P15-T08 | S-93 Guided tour (C-53) | built |
| P15-T09 | S-96 Update check | built; needs a real `version.json` on GitHub Releases to be proven (owner) |
| P15-T10 | ST-12 / F-09 Voice capture | built on Android; device-bound (owner checklist) |
| P15-T11 | S-50 / F-10 Distraction blocker | built on Android; device-bound (owner checklist) |
| (P9-T09) | ST-11 Very large data | built: it was still marked a gap here, but the large-data tests of P9-T09 cover it (`apps/taskflow/test/perf/large_lists_test.dart`, `packages/tf_data/test/perf/large_data_budget_test.dart`) |
| (P9) | F-20 Five languages | partial: built in P9; the four translations are machine-made and wait for native review (owner) |
| | S-91 Import conflict resolution | skipped on purpose |

Theme pass (P14-T01, same date): every screen above is drawn in all eight themes, light and dark, at 360 px with 2x text, with framework errors, text contrast and labelled tap targets checked (`apps/taskflow/test/theme/`).

## P16 lane J: Finance and Calendar depth (2026-11-16)

The parts P15 left out of S-23, S-68 and S-69, and the first-day-of-week setting (DECISIONS P16-J1 to J13).

| Item | State |
|---|---|
| S-23 Year heatmap | built: focus minutes as a metric (never mixed with completions), period picker (this year, last 12 whole months, a chosen year); labelled squares, readout, keyboard and month table kept |
| S-69 Finance trends | built: savings rate, projected month-end spend (rounded, with its basis), top payees (by description; there is no payee column), weekday pattern, month comparison, category drill-down into Transactions, CSV export through the export framework; uncategorised spending has no drill-down |
| S-68 Statements | built: as corrected or as recorded at the month end (recorded instant from v7 ids), the month against the month before, PDF print layout with the basis and the comparison |
| D20 First day of the week | built: Settings, Language and region; Follow the language (default), Monday, Sunday, Saturday; Calendar week and month, dashboard month, year heatmap and weekday chart read one provider |

## P16 lane K (Today, capture, settings, blocker, voice; 2026-11-16)

No item changes status; these close leftovers named in P12-K1, P13-D1, P13-D2, P15-F6 and P15-F9. Decisions P16-K1 to P16-K7.

| Item | Screen | Now |
|---|---|---|
| P16-K1 | S-01 Today schedule | the now line moves each minute (not under reduced motion); planned blocks are the planned focus sessions (Focus button), the running session is on the timeline; no schema change |
| P16-K2 | S-01 Today mini calendar | a day opens in Calendar by pointer, keyboard and screen reader |
| P16-K3 | S-02 Quick capture | opened from Today: due today; from a project page: in that project |
| P16-K4 | S-25 Projects, S-34 templates | three more built-in project templates, offered on the empty Projects screen and in the new-project form |
| P16-K5 | S-84 Settings | rarely used rows under More settings; search and routes unchanged |
| P16-K6 | S-50 / F-10 Blocker | also on a weekly schedule without a session (Android, device-bound) |
| P16-K7 | ST-12 / F-09 Voice | speech models for Chinese, Spanish and Arabic; Urdu has no streaming model and the page says so (device-bound) |
