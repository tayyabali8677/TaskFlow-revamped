# Spanish (es) review notes

**Status: machine, unreviewed.** Written by an AI session (no external translation API), 5,968 of 5,968 messages. Decision D-02: a native reviewer chosen by the owner must read it before "done" for P9. Glossary: `docs/i18n/glossary-es.md`.

Checks that pass without a reader: `dart tool/l10n_check.dart` (0 errors, 0 warnings: same keys, placeholders, plural and select structure, plural categories valid for Spanish), `flutter gen-l10n`, `flutter analyze`, `test/l10n_es_test.dart` (plural forms for 0, 1, 2, 3, 11, 100; typed words; select cases).
Not checked by any tool: grammar, gender and number agreement, tone, register, whether a phrase is what a Spanish speaker would say.

## 1. Flagged copy (read these first)

These carry money, data loss, safety, health, privacy or legal meaning. A wrong word here can mislead. Key prefixes (every key starting with them):

### Data loss, restore, reset, destructive confirmations
`restoreDialog*`, `restoreConfirmWord`, `backupReject*`, `backupRestore*`, `noticeRestore*`, `noticeSafetyFailed`, `noticeFileTooLarge`, `importOverride*`, `importBlocked*`, `importErr*`, `reconStatus*`, `sysstCorrupt*`, `sysstFresh*`, `sysstFull*`, `sysstRecover*`, `dbhCheck*`, `dbhCompact*`, `syncOff*`, `syncForget*`, `syncClock*`, `syncParked*`, `rprogReset*`, `tasklistDelete*`, `rruleDelete*`, `rstop*`, `autoLoop*`, `*DeleteMessage`, `*DeleteBody`, `tagsMerge*` ("A merge cannot be undone" = "Una combinación no se puede deshacer").
Typed words: `restoreConfirmWord` = restaurar, `rprogResetPhrase` = reiniciar (see glossary).

### Money (finance)
`fin*`, `facct*`, `fform*`, `ftx*`, `fxfer*`, `fbud*`, `fsav*`, `fdebt*`, `frcpt*`, `fdash*`, plus `recon*` and `fdebtReminderText`.
Terms to confirm with an accountant or banking-literate reviewer: *void* = "anular" / "eliminada (anulada)"; *reverse (refund)* = "revertir (reembolso)"; *reversal / bounced* = "reversión / rebotada"; *reconcile* = "conciliar"; *opening balance* = "saldo inicial"; *net worth* = "patrimonio neto"; *you owe / owed to you* = "Debes / Te deben"; *settled* = "saldada". The sentence "Delete voids it: it stops counting..." was rendered as "Eliminar la anula: deja de contar..." (feminine "la" refers to "transacción"; the same English is used for records, goals' contributions and payments, where gender differs: `ftxVoidBody` fem., `fsavVoidBody` masc. "lo", `fdebtVoidBody` masc. "lo", `fxferVoidBody` fem.).
Amounts are placeholders and never appear in the text. "Cents" appears once (`importBlockedHelp`: "fracciones de centavo"); "centavo" is correct for MXN/COP/ARS, not for every country.

### Health and wellbeing
`wbrAdvice*`, `wbrLevel*`, `wbrBurnout*`, `wbrBalance`, `wbrDetail*`, `wbrScore*` (burnout risk and advice, e.g. "Descansa, habla con alguien de confianza y reduce tus compromisos"), `fsoundBinauralIntro` ("es opcional y no es un tratamiento médico"), `fsoundNote*` and `fsoundPreset*` (brain-wave claims "Ondas beta 14 Hz. Pensamiento activo."; English claims are the old app's, flagged for the owner whatever the language), `fsoundHeadphones`, `sleep*`, `mood*`, `well*`, `rpgHard*` (loses XP, not health). The words *Fatal / Mal / Regular / Bien / Excelente* for mood levels (`moodLevel*`) are my choice for Awful / Bad / Okay / Good / Great.

### Privacy, permissions, legal
`helpTopicLocalBody` ("nada se envía a ningún lado a menos que actives la sincronización"), `syncSetupIntro`, `syncSetupWarnCode`, `syncCodeBody`, `notifsRationale*`, `notifsPermDenied*`, `notifsManual*`, `notifsExact*`, `notifsBattery*`, `notifsFocus*`, `blockerPerm*`, `voiceDenied*`, `voiceAsking*`, `aboutLicences*`, `aboutCredits` ("licencia SIL Open Font License 1.1": the licence name stays in English), `aboutDiag*` ("no contiene ninguna de tus tareas, notas ni montos"), `exportJson*`, `exportCsvIntro`, `printFontNote`, `printScript*`.
The OS setting names are the Spanish (es-419) names as I remember them and **must be checked on a real Spanish Android and Windows**: "Ajustes de Android, luego Aplicaciones, TaskFlow, Notificaciones", "Batería ... Sin restricciones", "Configuración de Windows, luego Sistema, Notificaciones", "Concentración / No molestar", "Acceso al uso", "Accesibilidad", "Mostrar sobre otras apps".

### Old-app interoperability
`legacyExport*`: the English text tells the user to choose **Merge, never Replace** in the old web app. The old app's own Spanish UI only translates a handful of nav words (see its `i18n.ts`), so the buttons the user must press are still labelled "Merge" and "Replace" there. The Spanish says "Combinar" and "Reemplazar" and the file name still contains `MERGE-ONLY`. **A reviewer should decide whether to write "Merge (Combinar)" and "Replace (Reemplazar)" so the user can find the English buttons.**

### Natural-language capture (D-15)
`capparseTeach`: "Escribe con naturalidad (por ahora solo se entiende inglés): tomorrow at 4pm, p1 a p5, +proyecto, @etiqueta, #categoría, ~30m, every weekday." The example tokens stay English because capture parsing is English-first. Structured tokens (`p1`, `@`, `#`, `~30m`) work in any language; `+proyecto` in the example is a placeholder name, not a keyword. If localized relative words are added later, update this one string.
`cateditEmpty` uses `#trabajo` as the example tag (it is only an example).

## 2. Low-confidence wording (decide a variant)

* **Agregar vs añadir**: I used *Agregar* (es-419 software convention). Spain would say *Añadir*.
* **Tone of confirmation and error text**: "Tus datos están a salvo", "Algo salió mal" (kept friendly, literal from English).
* **Kanban/agile terms**: *backlog*, *burndown*, *sprint*, *standup* kept as loan words; *hoja de ruta* (roadmap), *cronograma* (timeline), *tablero* (board).
* **Gamification** (`rpg*`, `rcard*`, `rbadge*`, `rseason*`, `rprog*`): *carta* for card, *insignia* for badge, *racha* for streak, *escudo* for shield, *combo*, *Reinicio de 66 días*, *Récords*, *Modo difícil*. Pure taste.
* **Student mode** (`student*`): *Modo estudiante*, *materia* (subject, MX/CO; Spain says *asignatura*), *trabajo* (assignment), *Prueba corta* (quiz), *Nota* (score), *Calificación final* (final grade). **GPA** is rendered "promedio" with no acronym: a reviewer may prefer "promedio general (GPA)" since scales differ by country (D-10: 4.0 scale).
* **Calendar**: week starts Monday in es-ES but the app's week start comes from `TfLocaleFormat` (es default Monday, region overrides `es-MX`). Labels say "Semana" with no day names.
* **Mood / energy**: *Ánimo* for mood (some prefer *estado de ánimo*, longer), *Energía máxima / Buena energía / Poca energía*.
* **Accent and colour names** (`projectsColour*`, `appearAccent*`, `wbTone*`): *Cobre, Pizarra, Oliva, Ámbar, Azul marino, Morado* (not *Violeta*).
* **Technical**: *Grafo* (graph), *Vista previa*, *Disparador* (trigger), *Burndown*, *Cuenta regresiva* (countdown), *Entrada de voz*, *Ruido marrón / blanco*.
* **Terse compositions** where English builds a sentence from fragments, so grammar can be off: `autoSum*`, `autoCond*`, `autoAct*`, `autoJoinLast` ("y", should be "e" before a word starting with i/hi), `autoAndJoin`, `autoTest*`, `dashwFocusOfGoal`, `dashwCountdownDays/Past` (the number is shown elsewhere), `cfieldClockAhead/Behind`, `wbrUp/Down` ("{value} más que la semana pasada"), `anlScore*`/`anlDelta*` ("los {days} días anteriores"), `habitdBest*`, `syncFieldNotes/Description/Other` ("las notas", "la descripción", "el texto" inserted in `syncConflictBody`), `taskdetailCreated/Edited/Completed` (fem. "Creada {when}" is right for tasks only), `tasklistSelectedCount` ("{count} seleccionadas", feminine), `projectsCount*` ("{count} abiertas": tasks), `importCount*` ("{count} nuevos": records, masculine), `fbudSpent*`.
* **Gender of "Hecho/Hecha"** for mixed items (`habitsStateDone`, `routineCheckLabel`, `studentStandingDone`) is masculine by default.
* **Lists with a separator** `habitsSummarySeparator` and `goalsListSeparator` are ", " (the English has a trailing space; kept).
* **Search keywords** (`shubKeywords*`, `helpKeywords`, `dbhKeywords`, `aboutKeywords`, `cateditKeywords`, `kbdKeywords`, `cfieldKeywords`, `peopleKeywords`) are Spanish words only; the English keywords were not appended, so a bilingual user typing "backup" will not find "copia de seguridad". Decide whether to include both.
* **Placeholders that are English words at runtime** (not in the ARB): priority names, status names and tab names come from other keys, so they are translated; but any enum label printed straight by Dart (e.g. `{kind}`, `{status}`, `{state}` values) is only as good as the key that feeds it.
* **A few strings are identical to English on purpose**: `appName`, `tasklistSortManual` ("Manual"), `sprintTitle/Link`, `actlogTypeSprint`, `sprintBurndownTitle`, `aboutOs*`, `kbdKeyCtrl`, `tfilesKindAudio/Video`, `printLblStandup`, `frcptSizeBytes`, `templatesEditorEmoji`, `fsavFieldEmoji`, `peopleAvatarLabel`, `onboardFocusPersonal` ("Personal"), `ftxHistoryOriginal`/`fdebtFigureOriginal` ("Original"), `blockerListAppsHeading` ("Apps"), `rrecShareName`.

## 3. Long-string risk (Spanish is about +15% overall and +24% on short strings)

Measured on this ARB: whole file **+15%** characters against English; strings of 24 characters or fewer **+24%**. The worst are short English words that need a phrase. Known problem surfaces (P9-T06 pseudo-locale sweep must cover them; none has been rendered in this task):

| Surface | Keys | English -> Spanish |
|---|---|---|
| Sidebar/bottom nav and tab bars | `destInbox`, `tasklistTabInbox`, `inboxTitle` | Inbox -> Bandeja de entrada (3.6x) |
| Dense table headers | `tasktableColDue`, `ftxCol*`, `fxferCol*`, `fdebtColLeft`, `habitsCol*`, `autoCol*` | Due -> Vence; Running net -> Neto acumulado; Left after -> Resta después; Last run -> Última ejecución; Health -> Estado |
| Chips and filter buttons | `tasklistFilter*`, `tasklistTab*`, `tasklistBulk*`, `fdebtFilter*`, `readingFilter*`, `anlPeriod*` (7 d / 30 d / 90 d / 1 a) | Add tag -> Agregar etiqueta; Remove tag -> Quitar etiqueta; Budgeted -> Presupuestado |
| Settings rows | `settingsDataRowTitle` ("Copias de seguridad e importación"), `modulesRowBody`, `shubAppearanceRowTitle` | |
| Task row and detail | `taskFormFieldDueDate` (Due date -> Fecha de vencimiento 2.5x), `taskFormReminderAtDue`, `taskdetailResize`, `tasklistActionDue`, `taskFormDeleteTags` (Tag links -> Vínculos de etiquetas) | |
| Buttons | `modulesSetupButton` ("Volver a ejecutar la configuración"), `onboardSkip*`, `blockerOverride*`, `legacyExportButton`, `importOverrideButton` | |
| Titles that wrap | `dbhBackupTitle` (Backup -> Copia de seguridad), `backupSectionTitle`, `autoTabLogs` (Run log -> Registro de ejecuciones), `fsoundTimerTitle` | |
| Accessible labels and keyboard help | `kbdDesc*`, `*Resize` (Resize the X panel -> Cambiar tamaño del panel de X) | long but not visible |

Suggested shortenings if a surface overflows (reviewer to choose): Bandeja de entrada -> Bandeja; Fecha de vencimiento -> Vence / Fecha límite; Copia de seguridad -> Copia; Registro de ejecuciones -> Ejecuciones; Vínculos de etiquetas -> Etiquetas; Volver a ejecutar la configuración -> Repetir configuración. A shortening that the layout needs should be made in the ARB with the English key's meaning unchanged.

Accented capitals and ¿ ¡ ñ must render in every surface that embeds a font: the app fonts (Inter, Tinos) and the PDF fonts (Helvetica/WinAnsi) cover Latin-1, so Spanish prints correctly in PDFs (`printLbl*`).

## 4. Left undone / not verified

* No native review (D-02, blocker for "done").
* No on-screen check at four widths with the pseudo-run of every screen (P9-T03 AT, depends on the P9-T06 sweep and a pseudo-locale harness that does not exist yet); only the checker, the generated class and the unit tests ran.
* Spanish `many` plural category (1,000,000+) not provided.
* Help content (`helpTopic*`) and onboarding (`onboard*`) are translated like all other keys, in the same session and style; both are user-facing first-run text and deserve the first review pass.
