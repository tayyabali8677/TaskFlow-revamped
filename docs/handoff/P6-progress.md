# P6 progress (money screens)

Newest entries last. Data layer (schema v8, repositories, file store): see `docs/handoff/DECISIONS.md`, sections "P6 data layer" and "P6 data layer audit". Screens: this file. Decisions and deviations: `DECISIONS.md`, sections "P6 screens, part 1 deviations" and "P6 screens, part 2".

## Part 1 (accounts, transaction form, transactions, transfers)

Built earlier (P6-T08 to T12): the finance shell and overview, accounts (S-61, with reconcile), the transaction form with the amount keypad (S-60), transactions with correct, void and reverse (S-59), transfers (S-62). Foundation files: `lib/src/di/finance_providers.dart`, `lib/src/features/finance/{finance_providers,balance_view,currency_context,money_entry,money_messages,finance_shell_scaffold}.dart`. Deviations from the plan are in `DECISIONS.md` (P6-S0a to P6-S0e): tags dropped, the form is a panel, reconcile writes an adjustment, accounts with records are archived not reassigned, Undo is guarded by the clock reading.

## Part 2 (2026-11-08): dashboard, budgets, savings goals, debts, receipt vault

Branch: the worktree branch off the finance part 1 tip. One commit per task, plus one for the shared foundation, in this order: foundation, P6-T14 budgets, P6-T15 savings, P6-T16 debts, P6-T17 receipts, P6-T13 dashboard (last, because it links to the others), then this record.

Done:

| Task | Screen | Where | Tests |
|---|---|---|---|
| foundation | shared widgets and derived models | `finance/common/{finance_widgets,finance_charts,currency_switcher,record_dialogs}.dart`, `finance/planning_providers.dart`, `dashboard/dashboard_model.dart`, `savings/savings_model.dart`, `debts/debts_model.dart` | `finance_planning_model_test` |
| T14 | Budgets S-63 | `finance/budgets/` | `budgets_model_test`, `budgets_screen_test` |
| T15 | Savings goals S-64 | `finance/savings/` | `savings_model_test`, `savings_screen_test` |
| T16 | Debts S-65, Debt detail S-66 | `finance/debts/` | `debts_model_test`, `debts_screen_test` |
| T17 | Receipt vault S-67 | `finance/receipts/` | `receipts_model_test`, `receipt_vault_test` |
| T13 | Finance dashboard S-58 | `finance/finance_screen.dart`, `finance/dashboard/` | `dashboard_screen_test`, `finance_foundation_test` (updated) |

Shared test support: `test/features/finance/planning_test_support.dart` (the `_pump` loop of the transactions tests, typing into a labelled field, choosing from a select, opening a row menu, a ledger-level balance reader) and `finance_harness.dart` (a file store can be passed in).

Changed outside the new folders: `finance_providers.dart` (one function made public, `fromLedgerSnapshot`), `di/finance_providers.dart` (budget, savings, debt and file repository providers; the change signal also watches budgets, goals and files), `router/app_routes.dart` and `finance_routes.dart` (routes), `finance_shell_scaffold.dart` (sections), `l10n/app_en.arb` (six new prefixes, appended), `l10n_conventions_test.dart` (the prefixes), `finance_no_float_test.dart` (the new money files), `finance_routes_test.dart`, `finance_foundation_test.dart`.

Rules held, and how they are proven:

- **Derived, never stored.** Budget status and spent, goal progress, debt remaining, net worth, month totals and the category breakdown come from `BudgetSummary`/`BudgetResolver`, `SavingsProgress`, `DebtPosition`/`DebtTotals`, `Ledger.netWorthByCurrency` and `FinanceAnalytics`, over the one ledger snapshot. Hand-built ledgers with hand-computed expectations are in the model tests; the screens are tested against the real repositories on an in-memory database.
- **No false zero.** A ledger that fails reads "unavailable" on every card (dashboard test "a ledger that fails reads unavailable everywhere"), on budgets, savings and debts (each screen's error test), and while loading there are skeletons (each screen's loading test).
- **Integer money.** `Money.parse` for every typed amount (Urdu and Arabic digits are tested on the budget, goal, debt and repayment forms), no `double`; the scan covers every new model file. Widgets use doubles only for layout (progress fractions, arc angles).
- **A failed save keeps typed text.** Each form keeps its fields on a refusal or a failure (a bad amount, an account that vanished while the form was open) and says why; tests assert the field text is still there.
- **One record, both sides.** A contribution is one `savings_contributions` row; the test checks the account balance and the goal change from that single row, and Undo restores both. A repayment with an account moves it by exactly its amount (tests for lent and borrowed).
- **Guarded Undo.** Every write offers an Undo that checks the row's clock reading; the budget, savings and debts tests include a late Undo that must decline after a newer edit.

Test counts (run on this box, one process at a time; the files in `apps/taskflow/test/features/finance/`): `finance_planning_model_test` 11, `budgets_model_test` 15, `budgets_screen_test` 24, `savings_model_test` 6, `savings_screen_test` 28, `debts_model_test` 7, `debts_screen_test` 28, `receipts_model_test` 11, `receipt_vault_test` 23, `dashboard_screen_test` 26. With `finance_foundation_test` (16), `finance_no_float_test`, `finance_routes_test`, `l10n_conventions_test`, `no_hardcoded_text_test`, `architecture_test`, `app_router`/`app_routes` and the shell tests, all green. Analyze with `--fatal-infos` is clean and the format check is clean.

Not run: the full suites, `tool/gate.sh`, the Android build, a device. The receipt picker, the save dialog for exports and copies, and the layout on a real phone are unverified (see `OWNER-CHECKLIST.md`, section "Q. Money screens").

Not built, listed so nobody assumes them:

- S-58 export of finance data and the alert detail overlay; S-64 recurring contribution reminder; S-66 export of a debt's history; S-67 camera capture (by decision) and a thumbnail cache; the S-90 export flow the plan names for the vault's export.
- S-68 Statements and S-69 Analytics (tasks T18 and T19, not in this lane). The finance sections list stops at Receipts.
- Moving a receipt to another transaction (the repository has `attachExisting`; there is no screen for it).
- Phase gate items that need an importer, oracle or the owner's export (T07, T21 owner step): out of scope by the 2026-11-02 decision.

Risks:

- **Memory on the receipt screens.** A previewable receipt is read whole (up to 10 MB) and decoded at 480 px; a vault with hundreds of large photos on a phone could be heavy because the grid builds every tile (no lazy grid). Export reads every file into memory (cap 256 MiB). A lazy grid and a thumbnail cache are the fix.
- **Ledger rebuild cost.** Every card derives from one snapshot that is rebuilt on any finance change. That is fine at personal scale (the audit measured 20,000 rows) but each screen recomputes its own figures from it.
- **Undo of a debt or goal delete** relies on the tombstone restore pinned to the delete's clock reading; across devices a later edit makes it decline, which is the intended behaviour.
- **Owner decisions still open** are the ones listed in `DECISIONS.md` after the data layer, plus: whether an inherited budget limit should be removable from a later month (it needs a stored "no limit" row), and whether a goal marked achieved should stay in Open.
- **Tests that scroll.** The finance lists are lazy `ListView`s: a test that looks for something below the first screen must scroll (`tapAndPump` does; the foundation test's "sections on a phone" does).
