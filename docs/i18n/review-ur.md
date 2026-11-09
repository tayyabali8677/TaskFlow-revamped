# Urdu translation review notes (P9-T03a)

**Status: machine, unreviewed.** Every one of the 5,968 messages in
`apps/taskflow/lib/l10n/app_ur.arb` was written by a model in this session, in
chunks by key prefix, from `app_en.arb`. No external translation service was
used. Nothing here has been seen by a native speaker. D-02: the owner reviews
Urdu, and that review is a blocker for "done". Until then the language is an
interim, labelled as machine translation wherever it is offered.

Mechanical checks done: `dart tool/l10n_check.dart` (same keys, placeholders,
plural and select structure, Urdu plural branches `one` and `other`) reports 0
errors and 0 warnings; `flutter gen-l10n` is current; the `l10n_conventions`,
`l10n`, `locale_support` and new `l10n_ur_plural` tests pass. Those prove the
structure, not that the Urdu reads well.

## 1. Legal, safety and data-loss copy (flag: do not ship unreviewed)

The plan says no machine-translated legal or safety copy without a flag. There
is no legal text (terms, privacy statement) in the ARB yet. The following carry
consequences or health meaning and need a careful native read first.

* **Destructive confirmations and data safety**: `restoreDialog*`,
  `backupReject*`, `noticeSafetyFailed`, `noticeRestoreFailed`, `importBlocked*`,
  `importOverride*`, `sysstCorrupt*`, `sysstFresh*`, `sysstFull*`, `dbhCheck*`,
  `dbhCompact*`, `syncOff*`, `syncForget*`, `syncClock*`, `syncParked*`,
  `legacyExportMergeWarning`, `legacyExportConfirmBody`, `legacyExportLimits`,
  every `*DeleteMessage` / `*DeleteBody` / `*VoidBody` key, `rprogReset*`,
  `rpgHardOn*`.
* **Money**: `finRule*`, `ftxVoid*`, `ftxReverse*`, `fxferReverse*`, `fsavReverse*`,
  `fdebtReverse*`, `fdebtSettle*`, `facctBlocked*`, `facctReconcile*`,
  `fdebtOverpay*`. Accounting wording (void, reverse, refund, correction) has no
  settled everyday Urdu; see section 2.
* **Health and wellbeing**: `wbrAdvice*`, `wbrBurnout*`, `wbrLevel*`,
  `wbrDetail*`, `fsoundBinauralIntro`, `fsoundNote*`, `fsoundPreset*` (the English
  says binaural tones are "not a medical treatment"; a reviewer should check the
  Urdu keeps that meaning), `sleep*`, `mood*`, `wellGoals*`.
* **Permissions and privacy statements**: `notifsPermDenied*`, `notifsRationale*`,
  `notifsExact*`, `notifsBattery*`, `voiceDenied*`, `voiceUnavailable*`,
  `blockerPerm*`, `blockerStrictHelp` (says what strict mode does not stop),
  `syncSetupIntro`, `syncSetupWarnCode`, `helpTopicLocalBody` ("nothing is sent
  anywhere"), `exportIntro`, `exportCsvIntro` (spreadsheet formula safety),
  `aboutDiagBody`, `fdebtReminderHint`.
* **Licences**: `aboutCredits` names the fonts as English does (Inter and Tinos).
  The app also ships Noto Naskh Arabic (P9-F1); the English string does not
  mention it either, so add it to both languages at once.

## 2. Low-confidence terms and keys

Choices a native reader may well want to change. Each is one term, so a change is
a search and replace.

* **Someday** (کسی دن): `tasklistTabSomeday`, `tasklistGroup*`, `tasklistAction*Someday`,
  `tasklist*Someday*`, `taskFormSomeday*`, `inboxSomeday`, `kbdDescInboxSomeday`.
  Reads slightly odd in "کسی دن میں ڈالیں". Alternatives: "کبھی بعد میں", "مؤخر".
* **Milestone** سنگ میل (`miles*`, `templates*`), **key result** کلیدی نتیجہ
  (`goals*`, `goalsKr*`): literal, formal. Many Urdu users say "مائل اسٹون" and "KR".
* **Streak** سلسلہ, **shield** ڈھال, **skip** ناغہ, **missed** رہ گیا / چھوٹ گیا
  (`habits*`, `habitd*`, `chal*`, `rpg*`): ناغہ vs چھٹی, and رہ گیا vs چھوٹ گیا are used
  by context and are not unified.
* **Accounting verbs**: void کالعدم, reverse الٹائیں, refund واپسی, correction
  درستی, reconcile حساب ملائیں, audit آڈٹ (`finRule*`, `ftx*`, `fxfer*`, `fsav*`,
  `fdebt*`, `facct*`). "ناکام" in "الٹائیں (ناکام)" stands for "bounced".
* **Owed to you / you owe**: آپ کے واجبات وصول طلب / آپ پر واجب الادا
  (`fdebtTotal*`, `fdashOwedToYou`, `fdashYouOwe`). Formal; a plain "آپ کو ملنے ہیں /
  آپ کو دینے ہیں" may suit daily use better.
* **Repeat occurrence** ("بار", "دن"): `occ*`, `rrule*`, `rstop*`. English has one
  word (occurrence); Urdu has none that fits both a date and a count, so the text
  varies.
* **Automation builder sentences**: `autoSum*`, `autoCond*`, `autoAct*`,
  `autoSumRule`, `autoSumRuleIf`, `autoTest*`. The English builds sentences from
  fragments (`{trigger}, then {actions}.`); Urdu word order is verb final, so
  fragments were written as clauses ("جب ... ہو", "... لگا دیں") and joined with
  "تو". Check every combined rule reads as a sentence, with 1, 2 and 3 actions
  (`autoAndJoin`, `autoJoinLast`) and with conditions. `autoTestOnDay` and
  `autoSchedWhen` / `autoSumTime` also splice a day and a time; check the word
  order.
* **Names of days** in `autoDaysList`: the placeholder `{days}` is filled by Dart,
  not translated here.
* **XP / level / season / rank vocabulary** (`rpg*`, `rcard*`, `rbadge*`, `rseason*`,
  `rrec*`): loan words (لیول, سیزن, بیج, کومبو) and translated rarities (نایاب,
  ایپک, افسانوی). Taste, not correctness.
* **Technical loan words** left as in everyday speech: ہیٹ میپ, ہیڈ فون, کی پیڈ,
  ڈیش بورڈ, ویجٹ, کلپ بورڈ, اپاسٹروف, بائٹ آرڈر مارک.
* **Quick-capture help** (`capparseTeach`, `captureKeys`, `inboxKeysHint`): the
  syntax examples are English on purpose; the sentence around them is Urdu.
* **Keyboard descriptions** (`kbdDesc*`), including `kbdDescGanttBar`: terse
  English turned into longer Urdu. "بائیں / دائیں" is used for Left and Right
  arrow keys; in a right-to-left layout the arrow keys do not mirror (P9-T04).
* **Search keyword lists** (`*Keywords*`): Urdu words are guesses at what a person
  types; English words are appended so searching in English still works.
* **Confirmation words** `restoreConfirmWord` = `restore` and `rprogResetPhrase` =
  `reset` are deliberately Latin so they can be typed on any keyboard. If the
  owner prefers Urdu words ("بحال", "ری سیٹ"), change both the value and the
  prompt; both are plain strings.
* **Tone**: buttons use the polite imperative ("کریں", "چنیں"); address is "آپ".
  "Done" is "مکمل" everywhere, including picker buttons where "ہو گیا" may read
  better. "Save and add another" is long ("محفوظ کریں اور ایک اور شامل کریں").

Individual keys the translator was least sure of: `syncStatusCatchingUpBody`,
`syncParkedAwaitingSurvivor`, `syncAttnHeldWhy`, `syncDeviceStale`,
`dbhCheckLinks`, `ritualWeeklyExplainer`, `autoLoopCycle`, `autoLoopSelf`,
`autoSkipChain`, `anlMoodSummary`, `anlMoodRow`, `anlGoalDetail`, `rseasonRank*`,
`rprogResetNudge`, `focusReviewBody`, `fsavOverWithdraw`, `fdebtPaidLine`,
`tasklistFailAllOrNothing`, `taskFormConflictBody`, `neditConflict`,
`wbrNotEnough`, `kgrLegend`, `ganttMovedConflict`.

## 3. Long-string risk on dense surfaces

Median Urdu length is about the same as English (ratio 1.0, 90th percentile 1.4
by characters, placeholders removed). Urdu is not longer so much as taller: the
locale line height is 1.6 (P9-F3) and Naskh strokes sit lower. Check clipping of
marks above and below the line as well as width.

| Surface | Keys | Watch for |
|---|---|---|
| Task row | `tasklistDue*`, `tasklistEstimate*`, `tasklistMoreTags`, `tasklistSubtasksDone`, `tasklistPinned` | `tasklistEstimateHM` is "{hours} گھ {minutes} منٹ" (3 -> 8 chars); "{count} دن تاخیر"; "{total} میں سے {done} ذیلی کام مکمل" is long beside a title. |
| Task table headers | `tasktableCol*`, `tasktableHeaderAsc/Desc` | Headers are 2 to 8 characters and fit; the semantic label "{column}، بڑھتی ترتیب میں" is longer than English. `tasktableColSubtasks` = "ذیلی کام". |
| Smart-view tabs | `tasklistTab*` | "کسی بھی وقت" (11) and "کسی دن" (6) against "Anytime" (7) and "Someday" (7). |
| Chips | `tasklistFilter*Active`, `tasklistGroup*`, `tasklistSort*`, `capparseType*`, `capparseState*`, `habitsState*`, `projectsStatus*`, `projectsCount*`, `kanban*Label`, `moodLevel*`, `facctKind*` | "{count} تاخیر شدہ", "شروع نہیں ہوا" (13), "ہفتہ وار تعطیل", "نظر آنے والے سب منتخب کریں" (`tasklistSelectAll`, 26) are the longest. |
| Bulk bar | `tasklistBulk*`, `tasklistSelected*` | Eight buttons in a row; "ٹیگ لگائیں", "ٹیگ ہٹائیں", "کسی دن" fit but are wider than "Tag", "Someday". |
| Finance tables | `ftxCol*`, `fxferCol*`, `ftxFilter*` | "جاری خالص رقم" (`ftxColRunning`) against "Running net"; "کوئی بھی تاریخ" against "Any date". |
| Calendar | `cal*`, `calMonthCellLabel` | Spoken labels are long (screen reader); visible chips: "دہرائے جانے والے", "توجہ کے سیشن". |
| Toasts | `*Toast*`, `*Failed` | Sentences that were one line in English wrap to two in Urdu; check toast height. |
| Help and long copy | `helpTopic*Body`, `*Explainer`, `*EmptyBody`, `legacyExport*` | Paragraphs are long; no layout limit expected. |
| Date, number and mixed text | `{date}`, `{time}`, `{amount}`, `{count}` | Placeholders are inserted unmodified into right-to-left text. Digits stay ASCII in ARB text; where the formatter returns Extended Arabic-Indic digits (P9-L4) the line mixes both. Bidi isolation of user content (titles, paths, project names) is P9-T04: `{title}`, `{name}`, `{path}`, `{message}` and similar slots can place Latin text at odd positions without isolates. |

The pseudo-run of every screen at four widths (P9-T03 acceptance) was not done
here: the plan notes (P9-L2) that no widget-test harness loads a scratch
locale, and this task did not build one. Section 3 is therefore a reading of the
strings, not a render. Run it once the harness exists, using `app_ar_XB.arb`
style pseudo output or the Urdu ARB itself.

## 4. Things a reviewer will notice

* **A device set to Urdu now shows Urdu.** `MaterialApp.supportedLocales` is the
  generated list, so adding the ARB makes `ur` resolvable by system locale
  without any selector. There is no language setting yet (P9-L3), so there is no
  way to switch back from inside the app except changing the system language.
  Right-to-left mirroring beyond Flutter's own `Directionality` is P9-T04 and not
  done; directional insets and chevrons in the app are still left-to-right
  assumptions.
* **Strings the ARB does not cover**: PDFs (headings come from `print*`, but
  Urdu in a PDF is joined by presentation forms without OpenType shaping, P9-F4),
  and anything built outside `context.l10n`.
* **Plural categories**: Urdu `one` is "exactly 1". `=1` in English became `one`;
  explicit `=0` is kept. A count such as 2 uses `other`, which for Urdu nouns is
  often the same form as singular; the Urdu text avoids plural-only endings where
  a number is in front.
* **Mixed-language terms inside sentences**: `{name}` and `{title}` can be English
  text in an Urdu sentence (a project called "Q4 plan"). Check `projectsToast*`,
  `taskFormDeleteMessage`, `tasklistCompleteLabel` for punctuation sticking to the
  wrong side.
* The English file's `@key` descriptions were not copied: a translation file only
  needs `@@locale` and the keys, and the checker reads placeholders from the
  messages.

## 5. Review procedure for the owner

1. Read sections 1 and 2 first; approve or change terms (one search and replace
   per term in `app_ur.arb`).
2. Run the app with the system language set to Urdu on a Windows PC and an
   Android phone; walk the twelve destinations and Settings.
3. After edits: `dart tool/l10n_check.dart` (must report 0 errors), then
   `flutter gen-l10n` in `apps/taskflow`, then the `l10n_ur_plural` and
   `l10n_conventions` tests.
4. When the owner signs off, replace "machine, unreviewed" above with the date
   and the reviewer's name.
