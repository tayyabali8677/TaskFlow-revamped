# Spanish (es) glossary

Status: **machine, unreviewed** (D-02). Written for P9-T03 against `apps/taskflow/lib/l10n/app_en.arb` (5,968 messages).
A native reviewer chosen by the owner should confirm or change these choices; a change is a find-and-replace across `app_es.arb`, then `dart tool/l10n_check.dart`.

## Voice and variety

* Neutral Latin American Spanish (es-419): no vosotros, no Spain-only words.
* Informal "tu" (tú) form for every instruction and question: "Elige una fecha", "¿Quieres...?", "Inténtalo de nuevo".
* Everyday words over formal ones. Sentence case for every label, title and button (the old app wrote "Nueva Tarea"; the new app does not capitalise each word, in any language).
* "Agregar" (not "añadir") for add, and "ícono", "computadora", "teléfono", "audífonos", "renta", "boleto" style words where the two varieties differ.
* Inverted question and exclamation marks always (¿ ¡).
* Quotation marks: ASCII `"..."` where the English uses them (typed words, names); curly “...” where the English uses curly ones.
* Decimal and thousands formats come from `TfLocaleFormat`/`intl`, never from the translation (es: `1250,00` and `12.500,00` per decision P9-L4). Message text never contains an amount.

## Seed from the old app (`src/lib/i18n.ts`, Spanish block)

| English | Old app (es) | New app (es) | Note |
|---|---|---|---|
| Tasks | Tareas | Tareas | same |
| Focus | Enfoque | Enfoque | same |
| Habits | Hábitos | Hábitos | same |
| Analytics | Análisis | Análisis | same |
| Goals | Metas | Metas | same; "key results" are "resultados clave" |
| Notes | Notas | Notas | same |
| Projects | Proyectos | Proyectos | same |
| Sprints | Sprints | Sprints | same, kept as the loan word |
| Achievements | Logros | Logros | same |
| Settings | Ajustes | Ajustes | same |
| New task | Nueva Tarea | Nueva tarea | sentence case |
| Completed / done | Completado | Completada / Completado / Hecho | gender follows the noun (task: completada) |
| Pending | Pendiente | Pendiente | same |
| Good morning / afternoon / evening | Buenos días / Buenas tardes / Buenas noches | not used in the Flutter ARB | no key exists |

## Domain terms

| English | Spanish | Note |
|---|---|---|
| task / subtask | tarea / subtarea | feminine; participles agree (completada, atrasada) |
| project, area | proyecto, área | "Sin área" for no area |
| tag | etiqueta | "Vínculos de etiquetas" for tag links |
| category | categoría | |
| inbox | bandeja de entrada | long (3.6x "Inbox"); see review-es.md long-string list |
| today / upcoming / anytime / someday | Hoy / Próximas / Cuando sea / Algún día | "Someday" is a named list, always capitalised |
| overdue | atrasada(s) | a few strings say "vencida(s)" (`wbDetailOverdue`); reviewer to unify |
| due date | fecha de vencimiento | "Vence el {date}" for "Due {date}" |
| priority (very high ... very low) | prioridad (muy alta ... muy baja) | |
| status (not started / in progress / pending / on hold / completed / cancelled) | estado (sin empezar / en curso / pendiente / en pausa / completada / cancelada) | |
| repeat, recurring task | repetir, tarea repetitiva | "repetición" for one occurrence |
| reminder | recordatorio | |
| snooze | posponer | |
| pin / unpin | fijar / desfijar | |
| archive | archivar | |
| undo / redo | deshacer / rehacer | |
| habit, streak, shield | hábito, racha, escudo | "escudo de racha" |
| challenge | reto | |
| routine | rutina | |
| ritual (morning, evening, weekly) | ritual (de la mañana, de la noche, semanal) | |
| weekly review | revisión semanal | |
| quick capture | captura rápida | |
| focus session, timer, break | sesión de enfoque, temporizador, descanso | |
| goal, key result, quarter | meta, resultado clave, trimestre (T1 ... T4) | |
| milestone | hito | |
| sprint, burndown, velocity, backlog, story points | sprint, burndown, velocidad, backlog, puntos de historia | burndown and backlog kept as loan words |
| roadmap, timeline | hoja de ruta, cronograma | |
| dependency graph, critical path | grafo de dependencias, ruta crítica | |
| Kanban board | tablero | |
| whiteboard | pizarra | |
| mind map, knowledge graph | mapa mental, grafo de conocimiento | |
| notes, folder, version history | notas, carpeta, historial de versiones | |
| reading list | lista de lectura | |
| template | plantilla | |
| finance | finanzas | |
| account, transaction, transfer | cuenta, transacción, transferencia | |
| balance, opening balance | saldo, saldo inicial | |
| net worth | patrimonio neto | |
| budget, limit | presupuesto, límite | |
| savings goal | meta de ahorro | |
| debt (borrowed / lent) | deuda (pedí prestado / presté) | "Te deben" / "Debes" for owed to you / you owe |
| receipt | comprobante | |
| refund, reversal, void | reembolso, reversión, anular (eliminada (anulada)) | see money flags in review-es.md |
| reconcile | conciliar | |
| correction | corrección | "Guardada como corrección. El original se conserva en el historial." |
| mood, sleep, gratitude, water, steps | ánimo, sueño, gratitud, agua, pasos | wellness = bienestar |
| burnout risk | riesgo de agotamiento | |
| backup, restore, export, import | copia de seguridad (copia), restaurar, exportar, importar | "copia" as the short form in chips and buttons |
| sync, pairing code, device | sincronización, código de emparejamiento, dispositivo | |
| notification, permission | notificación, permiso | |
| quiet hours | horas de silencio | |
| appearance, theme, accent colour, density | apariencia, tema, color de acento, densidad | |
| keyboard shortcut | atajo de teclado | key names: Ctrl, Cmd, Mayús, Alt, Intro, Esc, Supr, Retroceso, Inicio, Fin, Espacio |
| command palette | búsqueda y comandos | |
| automation, rule, trigger, action, condition | automatización, regla, disparador, acción, condición | |
| custom field | campo personalizado | |
| people / assignee | personas / responsable ("Asignada a") | |
| Eisenhower matrix | matriz de Eisenhower | quadrants: Hacer ahora / Programar / Delegar / Eliminar |
| student mode, subject, assignment, exam, GPA | Modo estudiante, materia, trabajo, examen, promedio | GPA is "promedio" (no acronym) |
| level, XP, attribute, badge, card, season, rank | nivel, XP, atributo, insignia, carta, temporada, rango | "XP" kept; rarities Común/Rara/Épica/Legendaria; tiers Bronce/Plata/Oro/Diamante |
| 66-Day Reset | Reinicio de 66 días | the confirmation word is "reiniciar" |
| hard mode | modo difícil | |
| distraction blocker, blocklist | bloqueador de distracciones, lista de bloqueo | |
| voice input | entrada de voz | |
| database health | estado de la base de datos | |
| custom accent names | Cobre, Azul marino, Azul, Verde, Morado, Pizarra | "Copper" is a product colour name: Cobre |

## Kept as is

* `TaskFlow` (product name), `Syncthing`, `OneDrive`, `Excel`, `Windows`, `Android`, `macOS`, `Linux`, `JSON`, `PDF`, `CSV`/`.csv`, `GB/MB/KB`, `XP`, `Ctrl`, `Cmd`, `Alt`, `Esc`, `Standup`, `Emoji`, `Avatar`.
* File names that the app writes (`taskflow-{year}.png`) keep the product name; others are translated (`comprobantes-{date}.zip`, `mapa-mental.png`, `pizarra.png`, `registro-automatizaciones.csv`).
* `MERGE-ONLY` (a literal inside the file name the app writes for the old app's import).
* Amounts, currency codes, dates, times and percentages are placeholders; no number is typed in a translation except units such as "1 día" inside plural branches.

## Plurals

Spanish has `one` and `other` in the checker (`many` is allowed but not used). Every `=1{...}` in the English template became `one{...}`; an explicit `=0{...}` was kept where the English had it (text like "Aún no hay" reads better than "0 ..."). 0 is `other` ("0 tareas"). Large round numbers (1,000,000, 2,000,000 ...) are the CLDR `many` category in Spanish; none of the messages show such counts, so `many` is not provided.

## Typed confirmation words

`restoreConfirmWord` = `restaurar`, `rprogResetPhrase` = `reiniciar`. The dialogs compare the trimmed, lower-cased input with the word (`ConfirmDialog._ready`), so any case works. Both are plain lower-case letters on a Spanish keyboard; their prompts (`restoreDialogTypePrompt`, `rprogResetField`) quote the same word. They are not the English words, so a Spanish user is not asked to type English. (No docs/i18n notes for other languages existed on this branch when this was written; if another lane keeps the English words typeable instead, only these two values would change.)
