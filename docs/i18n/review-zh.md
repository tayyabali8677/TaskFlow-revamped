# Review notes: Chinese (Simplified, zh-Hans)

**Status: machine, unreviewed** (D-02). Every one of the 5,968 messages in
`apps/taskflow/lib/l10n/app_zh.arb` is a first-pass translation by Claude and
has not been read by a native speaker. Owner review is the blocker for calling
zh "done". `dart tool/l10n_check.dart` is green (same keys, placeholders,
plural and select structure; Chinese plurals use `other` only); that proves
structure, not wording. Terms are in `glossary-zh.md`.

## How to review

Read the app in zh on a Windows PC and the Android phone, screen by screen
(Today, Tasks, Task detail, Calendar, Habits, Focus, Finance, Settings, Backup,
Import). Fix wording in `app_zh.arb` directly (one message per line), then run
`dart tool/l10n_check.dart` and `flutter gen-l10n` in `apps/taskflow`.

## 1. Legal, safety and data-loss copy (flag: do not ship unreviewed)

These must be read by the owner. A wrong tone or a wrong verb here can lead to
data loss or a false sense of safety.

| Keys | Why |
|---|---|
| `restoreDialog*`, `restoreConfirmWord` (typed word is now 恢复), `noticeRestore*`, `noticeSafetyFailed`, `backupReject*` | Restore replaces all data. The typed confirmation word is a Chinese word entered with an IME; check it is easy to type. |
| `importOverride*`, `importBlocked*`, `importErr*`, `recon*` | Import with mismatched balances; wording about "recorded that you chose this". |
| `legacyExport*` | "Choose Merge, never Replace" must match what the old web app really shows (the old app's UI language for those buttons is English or its own zh: check the exact words). |
| `sysstCorrupt*`, `sysstFresh*`, `sysstFull*`, `dbhCheck*`, `dbhCompact*` | Damaged or full database, compacting. |
| `syncOff*`, `syncForget*`, `syncSetupWarnCode`, `syncCodeBody`, `syncAttn*Why`, `syncStatus*Body` | Pairing code secrecy and sync failure explanations. |
| `rprogReset*` (confirm word 重置), `rpgHardOn*` | Irreversible reset and XP loss. |
| `ftxVoid*`, `ftxReverse*`, `fxferVoid*`, `fxferReverse*`, `fsavVoid*`, `fsavReverse*`, `fdebtVoid*`, `fdebtReverse*`, `fdebtSettle*`, `facctBlocked*`, `fform*` correction banners | Accounting verbs: 作废 (void), 冲销 (reverse), 更正 (correct), 退款 (refund). A bookkeeper should confirm these match mainland usage. |
| `wbrAdvice*`, `wbrBurnout*`, `wbrLevel*` | Burnout and wellbeing advice (health-adjacent). The English is a light heuristic; check the Chinese does not read as medical advice. |
| `fsoundBinauralIntro`, `fsoundPreset*`, `fsoundNote*` | "Not a medical treatment" disclaimer; brain-wave claims. |
| `notifsRationaleBody`, `helpTopicLocalBody`, `syncSetupIntro`, `exportIntro` | Privacy statements ("nothing leaves your device"). They must stay true when the privacy statement (P9-T12) is written. |
| `aboutCredits`, `aboutLicences*` | Font licence name (SIL 开放字体许可证 1.1). Check the official Chinese name. |
| `blockerStrictHelp`, `blockerCap*`, `blockerPerm*` | Promises about what blocking can and cannot do. |

## 2. Low-confidence wording

Lower confidence than the rest (idiom, term of art, or a sentence glued from
fragments in Dart).

* **Sentences assembled from pieces**: `autoSumRule`, `autoSumRuleIf`,
  `autoAndJoin`, `autoJoinLast`, `autoSum*`, `autoCond*`, `autoAct*`,
  `autoTest*`, `autoDaysList`. The English joins fragments with ", " and
  " and "; the Chinese uses "，则" and "，并". With three or more actions the
  Dart-side comma list is ASCII and the result may read oddly. Needs a look
  with real rules.
* **Fragments next to a number/caption**: `dashwCountdownDays` (天后),
  `dashwCountdownPast` (天前), `dashwFocusMinutes`, `dashwFocusOfGoal`,
  `sprintUnitPoints` (点), `sprintUnitTasks` (个任务), `sprintChart*`,
  `fdebtLeft`, `cfieldClock*`.
* **Terms of art**: 将来 for "Someday"; 搁置 for "On hold"; 待办池 for sprint
  "backlog"; 精力时段 for "Energy zones"; 例程 vs 习惯; 速率 for "Velocity";
  倦怠风险 for "Burnout risk"; 净头寸 for "Net position"; 应收款 for "Owed to
  you"; 绩点 for GPA (the UI says 绩点 everywhere; the English "GPA" is not
  kept).
* **Game wording**: `rpg*`, `rcard*`, `rbadge*`, `rseason*`, `rprog*` (66 天重置,
  困难模式, 赛季, 段位, 连击). Fine for a first pass; the tone may be too
  "game-like" or not enough for the owner.
* **Android and Windows setting names** that the user must find in the OS:
  `blockerPermUsageAccess` (使用情况访问权限), `blockerPermAccessibility`
  (无障碍), `blockerPermDrawOverApps` (显示在其他应用上层),
  `notifsManualAndroid*`, `notifsManualWindows`, `notifsFocus*`,
  `notifsBattery*`, `notifsExact*`. OEM skins (MIUI/HyperOS, EMUI/HarmonyOS,
  ColorOS, OriginOS) name these differently. Verify on the owner's phone.
* **Natural-language capture hint** `capparseTeach`: the parser stays
  English-first (D-15), so the examples are kept English (`tomorrow at 4pm`,
  `every weekday`) with Chinese around them. A Chinese person typing 明天下午四点
  will not get a date chip until the "localized relative words" enhancement.
  `voiceParsed` and `capparse*` describe chips for the English words.
* **Search keywords** (`shubKeywords*`, `kbdKeywords`, `helpKeywords`,
  `dbhKeywords`, `aboutKeywords`, `cfieldKeywords`, `peopleKeywords`,
  `cateditKeywords`) are Chinese words followed by the English words, so both
  spellings find the row. Add the Chinese synonyms you actually type.
* **`restoreConfirmWord` (恢复) and `rprogResetPhrase` (重置)** are typed by the
  user. The dialog text and the expected word come from the same ARB so they
  cannot drift, but check that the IME flow (pinyin candidates) is acceptable
  or switch to a short English word.
* **Quoting**: names use “ ” . Where English wraps a placeholder in ASCII
  quotes the Chinese uses the curly pair (`projectsDeleteTitle`, `tagsErrorTaken`,
  ...). Check they read well beside user text that itself contains quotes.
* **Student mode**: `studentTypeHomework` (课后作业) vs assignments (作业);
  `studentFieldGrade` (期末成绩); mainland grading is often 百分制 and the app
  uses a 4.0 GPA (D-10). Confirm the labels fit how the owner thinks of grades.
* **Finance on-screen speech** (`*Spoken`, `*Semantics`): written for screen
  readers, not yet tried with a Chinese TalkBack/Narrator voice.

## 3. Strings intentionally left in English

| Keys | Reason |
|---|---|
| `printLbl*` (all 26 including `printLblDoneMark`) | These labels are drawn into PDFs and the standup text. `pdf` 3.13.1 with Helvetica cannot draw Chinese (P9-F4: CJK shows as "?"; `printFontNote` says so). Translating them would produce a PDF full of "?". Revisit when a CJK font is embedded into `PdfFontSet`. |
| `appName`, `kbdKey*`, `aboutOs*`, `frcptPdf`, `frcptSize*`, `sizeKilobytes`, `sizeMegabytes` | Product name, keycaps, OS and unit names. |
| `frcptExportFileName`, `rrecShareName`, `mmapImageName`, `wbImageName`, `autoLogsExportName` | File names; kept ASCII so they are safe on every file system. |
| `syncAddressHint`/`syncCodeHidden`/`appearAccentCustomHint` and date/time pass-through keys (`calTime`, `ftxHeadingDay`, ...) | Pure placeholders or examples. |

103 messages equal their English text for these reasons (the script that
found them matched any Latin run of three letters or more).

## 4. Long-string and layout risks

Chinese is shorter in characters but each glyph is a full em wide (about 1.8x a
Latin lowercase letter), so fixed-width labels can be wider than English even
when they have fewer characters. There are no word breaks: text wraps at any
character, so wrapping is safe; ellipsis and fixed-width chips are the risk.
Widest short strings (width estimate, Chinese against English):

* Analytics period chips `anlPeriod7d/30d/90d/1y` ("7 天", "30 天", "90 天",
  "1 年"): ~1.6 to 1.9 times the English ("7D"). Check the segmented control at
  Compact width.
* Table and column headers: `tasktableCol*` (截止, 预计), `habitsCol*` (连续天数,
  完成率), `routineCol*`, `fxferCol*` (手续费, 转入), `autoCol*` (运行次数),
  `ftxCol*`. Dense surfaces named in the plan: S-07 task table, S-21, S-77.
* Chips and badges: `habitsAtRisk` (有中断风险), `syncRowBodyOn` (已开启),
  `tasklistPinned`, `capparseState*` ("保留为文字", "需要你选择").
* Menu items that grew: `tasklistActionUnpin` (取消置顶), `*MenuReopen`
  (重新打开), `taskFormConflictReload`.
* Long sentences are mostly shorter than English. The longest Chinese messages
  are the help topics (`helpTopic*Body`), `rprog*`, `autoLoop*` and the
  accounting explanations; they wrap.
* CJK font: not bundled (P9-F2). Every screen needs one look on Windows
  (Microsoft YaHei) and on the Android phone for tofu or clipped glyphs, with
  the line-height floor from P9-F3.
* **Not yet done** (plan acceptance for P9-T03): pseudo-run of every screen in
  zh at four widths with no overflow. That needs the route sweep of P9-T06 and
  a CJK font in the test environment (the test font draws boxes). The checker
  and plural-form tests are done; the overflow sweep is left to T06.

## 5. Behaviour change to know about

`MaterialApp.supportedLocales` is the generated list, so with `app_zh.arb`
present a device whose system language is Chinese now starts the app in
Chinese. There is no language selector or stored preference yet (P9-L3), so
that is the only way to see zh today. English devices are unchanged.

## 6. Owner checklist

- [ ] Read section 1 and approve or correct every flagged group.
- [ ] Confirm the glossary (`glossary-zh.md`), especially 将来, 搁置, 冲销/作废,
      分析, 例程.
- [ ] Walk the app on the PC and the phone in zh (section 4).
- [ ] Decide whether PDF/standup labels should stay English (section 3).
- [ ] Sign off in `docs/handoff/OWNER-CHECKLIST.md` when done; remove
      "machine, unreviewed" from this file and from the glossary.
