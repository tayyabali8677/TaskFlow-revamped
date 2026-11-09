# Arabic review notes (ar)

**Status: machine, unreviewed.** Every one of the 5,968 messages in
`apps/taskflow/lib/l10n/app_ar.arb` was written by Claude (no external
translation service), checked mechanically by `dart tool/l10n_check.dart`
(keys, placeholders, plural and select structure, plural branches) and not
read by a native speaker. D-02: an owner-chosen reviewer must sign off before
this counts as done. A native speaker should read the whole file; the lists
below say where to look first.

What is verified by tooling: same keys as English, same placeholder names and
types, same plural and select variables, select cases identical to English,
`one/two/few/many/other` present in every Arabic plural, ICU text parses, and
the generated `AppLocalizationsAr` returns the six forms for counts 0, 1, 2, 3,
11 and 100 (`test/l10n_ar_test.dart`). What is not verified: wording, register,
grammar of the generated sentences, fit on screen.

## Legal, privacy and licence copy (flag: do not ship unreviewed)

* `aboutLicencesTitle`, `aboutLicencesBody`, `aboutLicencesOpen`, `aboutCredits`
  (the licence name stays `SIL Open Font License 1.1`; the credit names Inter
  and Tinos only, not the bundled Naskh font, which the English also omits).
* `helpTopicLocalBody` (where your data lives, no network unless sync is on),
  `rationale`/permission copy: `notifsRationaleBody`, `voiceDeniedBody`,
  `voiceDeniedBlockedBody`, `blockerPerm*`, `syncSetupIntro`,
  `syncSetupWarnCode`, `syncCodeBody`.
* Diagnostics text sent when asking for help: `aboutDiagBody`, `aboutDiagText`.

## Money copy (wording must be exact; flag)

Corrections, voids, reversals ("refund", "bounced"), overpayment, reconciliation
and debts use terms with a precise meaning. Terms chosen: تصحيح (correction),
إبطال / مُبطل (void), عكس (reversal), استرداد (refund), مطابقة (reconcile),
تسوية (adjustment), مسدَّد (settled). A native accountant should confirm them.

* Keys: all `fin*`, `facct*`, `fform*`, `ftx*`, `fxfer*`, `fbud*`, `fsav*`,
  `fdebt*`, `frcpt*`, `fdash*`, `fcom*`; and the import money messages
  `importBlocked*`, `importOverride*`, `recon*`.
* Highest risk: `finRule*`, `ftxReverseBody`, `ftxVoidBody*`, `fxferReverseBody`,
  `fxferVoidBody`, `fsavReverseBody*`, `fdebtReverseBody`, `fdebtSettleBody`,
  `fdebtOverpay*`, `fbudCopyBody`, `facctBlockedBody`, `facctReconcile*`,
  `importOverrideBody`, `reconStatus*`.
* Amount placeholders (`{amount}`, `{balance}`, `{limit}`, `{left}`, `{saved}`,
  `{target}` and so on) are untouched; their text arrives already formatted.
* `finAmountTooManyDecimals` and `finAmountBadGrouping` mention "decimal
  places" and "commas"; the app's number parser reads Latin digits and a
  Latin comma/period, check these still match what the keypad accepts for an
  Arabic-locale user (P9-L4 formats Arabic with Arabic-Indic digits).

## Health, wellbeing and safety copy (flag)

* Burnout advice `wbrAdviceLow/Moderate/High/Critical` ("talk to someone you
  trust", "cut back on commitments") and `wbrLevel*`, `wbrBurnout*`.
* Sleep, mood, water, gratitude: `sleep*`, `mood*`, `well*`, `hydr*`, `grat*`.
  `sleepGoalShort` and `sleepStatConsistency` are terse and read awkwardly.
* `fsoundBinauralIntro` ("not a medical treatment") and the brain-wave notes
  `fsoundNote*` (beta, gamma, alpha, theta, delta with their Hz values).
* Destructive-action and data-loss copy: `restoreDialog*`, `backupReject*`,
  `noticeSafetyFailed`, `sysst*` (corrupt database, out of space), `dbhCheck*`,
  `dbhCompact*`, `legacyExportMergeWarning`, `legacyExportConfirmBody`,
  `importOverride*`, `rpgHardOnBody`, `rprogResetMessage`, `syncOffBody`,
  `syncForgetBody`, `syncClockBody`.

## Low-confidence keys and choices

Wording the reviewer should decide:

* **Ritual vs routine.** `ritual*` uses طقس / طقوس (ritual), `routine*` uses
  روتين. Some readers hear طقس as religious; alternatives are روتين الصباح or
  عادة. Decide once and change `ritual*`, `reviewOpenRituals`, `dashwKindRituals`.
* **Sprint.** سبرنت (loanword) replaces the old app's السباقات (races).
  Plural in text is السبرنتات.
* **66-Day Reset.** `rpgTabProgram`, `rpgSeeProgram`, `rpgKindProgramCheckIn`,
  `rcelProgram` say "إعادة الضبط 66 يومًا", which can read as a device reset.
  The English name is itself loose. `rprog*` messages use "برنامج الـ66 يومًا".
* **XP / levels / lives.** نقاط خبرة, حياة (حيوات) in hard mode, رتب المواسم
  (برونزية ... أسطورية), بطاقات نادرة / ملحمية / أسطورية. Game vocabulary,
  check tone.
* **Combo.** `rpgKindCombo5/10`, `rcelCombo`, `rpgSummaryCombo` use
  "سلسلة متتابعة", close to streak; maybe a clearer word exists.
* **Habit "at risk".** `habitsAtRisk` = معرّضة للانقطاع; `notifsTypeStreak` =
  سلسلة معرّضة للانقطاع.
* **Eisenhower quadrant names** `eisenDoNow/Schedule/Delegate/Eliminate`
  (افعل الآن، جدول، فوّض، احذف) and hints.
* **Energy zones** `energyLevelPeak/Good/Low` (طاقة في الذروة ...).
* **Capture parser help** `capparseTeach` keeps the English example tokens
  (`tomorrow at 4pm, p1 to p5, +project, @tag, #category, ~30m, every weekday`)
  because parsing is English-first (D-15); the sentence says so. Revisit when
  localized relative words are added. Estimate hints (`taskFormEstimateHint`,
  `tasktableEstimateHint`, `calEditorLengthInvalid`, `taskFormErrEstimateInvalid`)
  keep `45m` and `1h 30m` for the same reason.
* **Typed confirm words**: `restoreConfirmWord` = استعادة and
  `rprogResetPhrase` = إعادة (with `rprogResetField`, which has the word inside
  the sentence). Check that people can type them on their keyboards; the
  comparison is exact.
* **Five messages without a plural in English** (`rruleInDays`, `rruleEveryNDays`,
  `chalDefaultTitle`, `rcelStreak`, `fsoundTimerMinutes`) use the "{n} من
  الأيام / الدقائق" partitive so one string is grammatical for every count.
  A reviewer may prefer adding plurals to the English template and doing it
  properly (the checker requires the same structure in both).
* **Plural-with-ordinal phrases.** Many sentences embed counts inside longer
  clauses (`reviewCarryToastSkipped`, `exportSaved`, `frcptToastExportedSkipped`,
  `anlScore*`, `anlDelta*`). They are grammatical for each form but long;
  read them aloud.
* **Number agreement in compact labels** such as `anlPeriod7d/30d/90d/1y`
  (7 أيام، 30 يومًا، 90 يومًا، سنة) replaced "7D, 30D, 90D, 1Y".
* **Quarter labels** `goalsQuarter*` = "{year} الربع الأول" (the year first,
  as in English "2026 Q1"); `ganttQuarter` = "ر {quarter}".
* **Units**: hours and minutes are the letters س and د (`tasklistEstimateH/M`,
  `wellDuration*`, `anlHoursMinutes`, `readingMinutes`, `studentHoursShort`);
  kilobytes and megabytes are ك.ب and م.ب (`sizeKilobytes`, `sizeMegabytes`);
  `frcptSizeKb/Mb/Gb` follow (ك.ب، م.ب، غ.ب). Confirm convention.
* **Statuses of a task** in the feminine (مكتملة، ملغاة، معلّقة) agree with
  مهمة; the same words are used for habits, projects and goals where the noun
  is masculine in some views (`goalsStatus*`, `projectsStatus*` use the
  masculine). Check agreement wherever a status word follows a different noun.
* **Gender of "you".** Imperatives and addresses use masculine singular
  (أضف، اختر، حاول). A reviewer may want gender-neutral forms.
* **Spoken/accessibility strings** (`*Spoken`, `*Semantics`, `*Label` for
  charts) were translated as readable sentences; a TalkBack pass is needed.
* **Search keyword strings** (`shubKeywords*`, `kbdKeywords`, `helpKeywords`,
  `dbhKeywords`, `aboutKeywords`, `cateditKeywords`, `cfieldKeywords`,
  `peopleKeywords`) are Arabic words plus the English ones; synonyms are
  guesses.

## Long strings and dense surfaces (risk for T06)

Arabic is about the same length as English by character count (mean ratio about
1.0 over all messages), but short labels in the Arabic list below grow by more
than 1.3 times or more than 2 times, which matters in chips, tab bars, table
headers and buttons. Check at Compact width and 200% text:

* Destinations and tabs: `destInbox` (صندوق الوارد), `tasklistTabInbox`,
  `tasklistTabAnytime` (في أي وقت), `tasklistTabUpcoming`, `inboxTitle`,
  `navInboxCount`, `shellSearchHint`.
* Task row and table headers: `tasklistEstimate*`, `tasktableCol*`,
  `taskFormField*`, `tasklistDueInDays`, `tasklistDueOverdue`, `tasklistMoreTags`,
  `tasklistSubtasksDone`.
* Quick-action labels: `tasklistActionUnpin`, `notesActionUnpin`,
  `projectsMenuPause`, `rruleMenuPause`, `taskFormRepeatPaused`,
  `focusPause`, `focusPhasePaused`, `habitsAtRisk`.
* Segmented controls and chips: `anlPeriod*` (7 أيام ... سنة),
  `goalsQuarter*` (the year plus a phrase), `tasklistDateWeekend`,
  `habitsColDays`, `ritualEveningStep1` and the ritual step titles.
* Finance tables: `ftxCol*`, `fxferCol*`, `fdebtCol*`, `facctKindAndCurrency`,
  `fdebtColLeft` (المتبقي بعد ذلك).
* Long sentences in banners and dialogs: `sync*` (status bodies),
  `notifsExact*`, `notifsBattery*`, `onboard*`, `dbhCheck*`.
* Right-to-left embedding of Latin runs: `taskFormEstimateHint`,
  `capparseTeach`, `kbdDescGanttBar`, `syncAddressHint` (`192.168.1.20:47601`),
  `syncSetupCodeHint`, `appearAccentCustomHint` (`#B8735A`),
  `aboutDiagText`, and every string that puts `TaskFlow`, `Ctrl+N`, `Esc`,
  `PDF`, `JSON` or `https://` inside Arabic text. P9-T04 bidi isolation covers
  user content; these are translator-written mixed runs and need an on-screen
  look for punctuation that lands on the wrong side.

## Not touched

* No English key was added, renamed or removed. No other locale was enabled.
* The pseudo-locale `app_ar_XB.arb` (`--write-pseudo`) is separate from this
  file and untouched.
* Chinese and Urdu lanes: this branch only adds one line per locale to the
  shared tests (see `test/l10n_conventions_test.dart`, `test/l10n_test.dart`,
  `test/core/locale_support_test.dart`), no change to `tool/gate.sh`.

## Remaining acceptance for P9-T03 (Arabic)

* Native review and sign-off (owner or chosen reviewer), then remove the
  "machine, unreviewed" label.
* Pseudo-run of every screen in `ar` at four widths with no overflow (needs the
  T04/T06 sweep; no widget test renders `ar` yet).
* Help content and onboarding are included in the ARB (`help*`, `onboard*`).
