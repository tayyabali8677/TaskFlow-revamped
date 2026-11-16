# TaskFlow user guide

A short guide to what the app does today. Everything here is built and tested headless; anything that needs a real device to confirm is marked. What is not built is listed at the end.

All data stays on your device. There is no account and no server. Sync (below) is optional and goes only between your own devices.

## Getting around

- **Windows:** a sidebar with twelve destinations: Today, Inbox, Tasks, Calendar, Projects, Habits, Focus, Notes, Finance, Analytics, Automations, Settings. It can be collapsed.
- **Android:** a bottom bar with Today, Tasks, Calendar, Focus and More. More opens a sheet with the other destinations.
- **Search and commands:** Ctrl+K opens the command palette on Windows. On Android use the search route from the app.
- **Guided tour:** after setup, a small card offers a one-minute tour of the sidebar or bottom bar, quick capture, search and Focus. It never blocks the app: taps go through, Skip or Escape end it at any step, and a hidden module's step is left out. Take it again from Settings, Help ("Take the guided tour") or the command palette.

## First run

Setup has four steps and can be skipped at any time: what you will use TaskFlow for (Work, Personal, Study), a look (one theme per character, applied the moment you pick it; every theme is in Settings, Appearance), which modules to show, and an optional sample project. The bar at the top counts the choices you have really made ("1 of 3 choices made"), not the steps you walked past; a theme or module choice already stored on the device, and a language you picked, count as made.

## Themes and appearance

Settings, Appearance changes how the app looks on this device. Every change shows at once, with no restart.

- **Colour theme:** eight themes, each with its own light and dark colours and its own fonts. Grove is the default (evergreen on warm paper, with one tangerine mark for today). The others are grouped by character: Calm (Alpine Ledger: slate and glacier blue; Velvet Graphite: graphite and plum-grey), Warm (Ember Moss: moss green with a copper ember; Kiln: terracotta clay on sand), Minimal (Etch: warm graphite and ink, close to black and white, with one ember accent) and Previous looks (Tidewater, the teal look the app had before, and Classic, the first navy and copper look). Each card shows a small Today in light and dark. On a wide window the cards sit two to a row.
- **Light, dark or System** (follow the device) is a separate choice and works with every theme.
- **Accent colour:** "Theme default" keeps the theme's own colour. You can pick another accent or type a hex colour; it is adjusted when needed so text on it stays readable.
- **Density** (row spacing on a computer; phones keep full-size touch targets), **Text size** (on top of the device's own size), and **Today layout** (Simple, Balanced, Full dashboard or Custom, see Today).
- A **Preview** shows the result. **Reset to defaults** puts density, text size, accent and light or dark back; it does not change the colour theme or the language.

Each theme has a signal colour (Grove's tangerine, Etch's ember) used only for a few marks: the today label, the line for now, a task in progress, high priority and one bright moment per screen. Buttons and links never use it. Every text and control colour of all eight themes, light and dark, is checked against the WCAG contrast rules, and the screens are tested in every theme at 360 px width with 2x text. The themes have not yet been looked at on a real phone or a Windows PC by a person.

## Capture

Quick capture adds a task in one line. Press Ctrl+N on Windows, or use the add button on Android. Opened from Today, the task starts due today; opened from a project's page, it starts in that project. Both show as chips you can change, and a date you type or pick wins. The line is read as you type and shown as chips you can correct:

- `#category`, `@tag`, `+project`, `!priority` or `p1` to `p5`, dates (including ISO dates), durations like `30m`, and English words such as "tomorrow" or "friday".
- Capture parsing is English first. Words like "mañana" or "明天" are not understood as dates and stay in the title. The structured symbols work next to text in any language.
- **Voice input (Android):** off until you turn it on in Settings, More settings, Voice input. It needs a speech model that is downloaded once, when you press Download and agree; the question names the language, the size and the host (huggingface.co, or its mirror hf-mirror.com). After that it works offline: press Speak in quick capture, talk, check the text, then use it; the task is saved only when you press Add. Each language has its own model: English (about 42 MB), Chinese (about 24 MB), Spanish (about 149 MB) and Arabic (about 323 MB; it also understands English, Chinese, Indonesian, Japanese, Russian, Thai and Vietnamese). **Language you speak** follows the app's language unless you choose one. There is no Urdu model: the offline engine TaskFlow uses has none yet, so in Urdu English is used unless you choose another language, and the page says so. Audio stays on the phone and is never saved; the microphone is asked for only when you first press Speak. You can delete the model from the same page. On Windows voice input is not available in this build. Recognition has not yet been checked on a real phone.

The full task form starts a new task from the project and priority you used last (for this app session), unless the place you opened it from already chose them, such as a project page.

New tasks without a project go to the **Inbox**, where you triage them (assign, schedule, or delete).

## Today

Today shows what is due or planned for today, overdue items, habits and the routine card, and a dashboard of widgets you can configure. Student mode, if enabled in onboarding or settings, adds subjects, assignments and exams.

At the top is one lead card: the number of tasks left today inside a ring with one segment per item (filled as you finish them), the next timed item, and a few quiet counts (overdue, done, focus minutes, planned). Around the task list sit panels: today's schedule (tasks with a due time, planned time blocks and focus sessions, with a line for now), a focus timer you can start and pause from Today (the same session as on the Focus screen), the month with a mark on each day that has something due, today's habits with their last seven days as dots, projects with a progress bar each, and this month's money (net, income, spending, and what was spent against the month's budget, for example "Rs 500.00 of Rs 4,000.00 budgeted, 12% used"; only while the Money module is on). Panels of a module you hide disappear with it.

**Schedule and month.** The line for now moves on by itself each minute (with reduced motion turned on in the system it stays where it was drawn until Today is opened again). A planned time block is your plan for a focus session: until the block has ended it has a **Focus** button that starts a session on its task, and the running session shows on the schedule until it is due to end. In the month, tap or click a day to open it in Calendar; with a keyboard, Tab to the month, choose a day with the arrow keys (Home and End for the first and last day) and press Enter; a screen reader hears the chosen day and can step it and open it.

**Layouts.** Choose how much Today shows with **Layout** at the top of Today, or in Settings, Appearance, Today layout:

- **Simple**: the lead number, quick add and your tasks. Nothing else.
- **Balanced** (the default): tasks plus schedule, focus and habits on the side.
- **Full dashboard**: every panel, including projects, the month and money.
- **Custom**: your own arrangement from **Customise** (move, hide, size and add widgets, including the optional Level and XP card, which no preset shows).

**Backup notice.** When the last backup is a week old or more (or there has been none since setup a week ago), Today says so plainly: "Last backup 12 days ago. Your data is only on this device." (the second sentence only when sync is not set up), with **Back up now** and **Not now**. Not now hides it for a week. There is no countdown and no warning colour.

The choice is kept on this device only. Trying a preset never changes your Custom arrangement: while a preset shows, Today says your custom layout is kept and offers **Back to Custom**. Changing anything in Customise switches Today to Custom. If you arranged Today before layouts existed, it opens on Custom. On a wide window the panels sit in a column on the right; on a phone they follow the tasks in one column.

## Projects, areas and tags

Projects group tasks and can belong to an area (a long-running part of life such as Health or Work). Your first project can start from a template: the empty Projects screen lists the built-in project templates (Product Launch, Event Planning, Moving Home, Course or Exam, Job Search), and the new-project form has **Start from a template instead** until you type. **Use** shows the milestones and tasks it would create and asks for a name and a start date; nothing is created until you press Create. Tags cut across both. Each has its own list screen. Deleting offers an undo that refuses to run if anything changed since, so it cannot restore something into a deleted parent.

## Tasks and their views

The Tasks screen has smart views (such as Inbox, Today, Upcoming, Someday), filters, grouping, sorting and bulk actions. It can be shown as:

- List, Board (columns by status), Table, Gallery, Files, Timeline (Gantt), and Mind map.

The last view, smart view and sort are remembered per device. A task has subtasks, tags, priority, status, dates, estimates, reminders, recurrence, dependencies on other tasks, custom fields, people and votes, and attached files. Related screens: Eisenhower matrix, Sprints, Dependencies, Roadmap, Knowledge graph and Whiteboard.

Recurrence and reminders: repeating tasks show their occurrences in lists. Tasks with a due date but no time remind at 09:00 by default. Quiet hours and a test notification are in Settings, Notifications. Whether a reminder fires with the app closed on Windows and Android has **not been verified on devices**.

Logbook, Schedule and Saved views are reached from the Tasks screen (the three-dot menu in the header) and from the command palette (Ctrl+K):

- **Logbook** lists the tasks you completed, newest first, grouped by the day you finished them (your local day). Archived and deleted tasks are not listed. Older tasks load a page at a time.
- **Schedule** shows what your repeating tasks put on each of the next 30 days. You can complete, skip or move a single occurrence there, with Undo. Paused and finished repeating tasks are not listed.
- **Saved views** keep the view mode, smart view, sort, grouping and filters (search text, project, tag, priority, status) under a name, up to 20 per device. Save from the Filters sheet or the menu, tap a view to apply it, and use its menu to rename or delete it (delete can be undone). If a saved view names a project or tag you have since deleted, it applies without that part and says so. Saved views stay on the device that made them: they are not backed up or synced.

Calendar has week and month views. Daily plan lets you place tasks into time blocks, and Energy zones mark when you work best.

## Focus

The Focus hub runs a timer tied to a task. It has history and statistics, a floating bar that stays visible, ambient sound, and a distraction blocker. On Android a running session uses a foreground service, which has never run on a device.

**Distraction blocker (Android).** Off until you turn it on. Choose apps from the list of apps on your phone (or type a package name), then allow two things in the system settings when the screen asks: Usage access (to see which app is open) and Display over other apps (to cover it). While a focus session runs, TaskFlow looks about once a second at the app in front; if it is on your list, a notice covers it with a button back to TaskFlow. What it cannot do, said on the screen too: a blocked app may show for a moment first; it only works while TaskFlow is running (the focus timer keeps it running); websites are not blocked; it is a nudge, so you can always end the session, use an override (5 or 15 minutes, or once) or take the permissions away. Strict mode locks the list and the overrides during a session. **Block on a schedule** (off until you turn it on) blocks the same apps on the days and hours you choose, without a focus session, for example weekdays 9:00 to 17:00; an end before the start runs past midnight. It needs the blocker switched on, and it has the same limit, said plainly on the screen: it only works while TaskFlow is running, and outside a focus session nothing keeps TaskFlow running, so Android may close it and then nothing is blocked until you open TaskFlow again. Strict mode also holds the list and the schedule while a scheduled window blocks. On Windows nothing is blocked and the screen says so; the focus lock (asking before you leave a session) works everywhere. App blocking has not yet been checked on a real phone.

## Habits, routine and wellness

Habits track completions with streaks, challenges, skip days and backfill, and a year heatmap per habit. A streak is counted as a day number from Day 1 ("Streak: Day 3, best 5 days"); a streak that ended reads "Ready for day 1" and keeps the best run, never "0 days". When a habit with a run going is due today and not done yet, the Habits screen says what checking it off does ("Read is due today. Checking it off makes it day 3 of its streak."); **Hide for today** hides that line. The habit form shows the name, the days and the reminder first; description, colour, icon, start date, shields and "Do this after" are under **More options** (open by itself when you edit a habit that uses them). The goal form likewise shows the title and the quarter first. Routine is a list of daily steps. Wellness has mood, sleep, gratitude, water and steps, and a weekly report. Goals have key results, Milestones mark dates, and the Daily ritual and Weekly review are guided flows.

## Notes

Today has a quiet "Today's note" link (and a palette command). It opens the note titled with today's date, like 2026-11-15, in a folder called Daily, and creates both the first time; asking again opens the same note. The link is hidden if you hide the Notes module. Notes have a rich-text editor, folders, tags, version history, links between notes and tasks, and full-text search that works across the five languages (accents and Arabic marks are ignored when matching). The Reading list and Templates live alongside. Not yet checked on a device: the Android keyboard in the editor, Windows editor shortcuts, and search on both platforms.

## Money

Accounts, transactions, transfers, budgets, savings goals, debts and receipts, with a dashboard. Amounts are stored as whole minor units (cents, paisa), never as decimals. A new transaction starts from the account and category you used last (for this app session), as long as they still exist; a form opened from an account, or as a copy, keeps its own. You do not edit a posted transaction: you correct it, reverse it or void it, and the history stays visible. Currencies include USD, PKR and CNY.

## Year heatmap, statements and trends

- **Year heatmap** (Calendar, "Year view", or the palette): one square for every day, darker for more tasks finished and habits ticked, or for more minutes of focus. Choose tasks, habits, both, or focus minutes (minutes are never added to completions). The period is this year, the last 12 months (twelve whole months ending this month) or a year you pick and step through. Under the grid it shows the total, the current and longest streak and the best day; select a square (tap, or the arrow keys) to read its date and count, or switch to the table for the same numbers by month. The week starts on the day your language uses, and in Arabic and Urdu the year runs from right to left. On a phone the year scrolls sideways inside its box.
- **Monthly statements** (Finance, Statements, or the account's "Statement" button): pick an account and a month and read it like a bank statement, with the opening balance, every row and the balance after it, the closing balance and the money in and out. A row you corrected shows "edited"; voided or replaced rows are left out and counted in a note, with a link to the audit view. **Basis** switches between "As corrected" (every correction and void made since applied, the default) and "As recorded" (the month as it stood when it ended: rows typed in later are left out and counted, rows corrected or voided since show as they were, marked "corrected later" or "voided later"); the sentence under the choice and the heading of the balances say which one you are reading. Under the rows, "Against <last month>" sets the opening, money in, money out, closing and spending by category beside the month before. "Export PDF" (the print layout, with the basis and the comparison) and "Export CSV" write the same statement on the same basis (the CSV in whole minor units); they are also listed on the Export screen, and a cancel writes nothing. Both go away if you hide the Money module.
- **Finance trends** (Finance, Trends, or the palette): net worth at the end of each month, your savings rate (the share of income you kept), this month so far with where it is heading at the same pace (rounded, with how it was worked out), income against expenses by month, your biggest spending categories and how the top three moved, a month against the month before by category (pick the month), your top payees (by the description on each expense) and what you spend on average on each day of the week. Choose the last 3, 6 or 12 months or everything, in one currency at a time. "See ... transactions" under a category opens the Transactions list filtered to that category and period. "Export CSV" saves every figure as a spreadsheet file (amounts in whole minor units). Every chart has "Show the numbers" with the same figures as text. Nothing is drawn when there is too little data; the chart says what it needs instead.

## Sync between devices

Settings, Sync. One device starts a group and shows a **pairing code**; the others join with it. Data is encrypted with a key derived from that code.

- **Windows:** a shared folder you pick, or the same Wi-Fi network.
- **Android:** the same Wi-Fi network only.

Merging works per field, so edits to different fields of one task on two devices both survive. This is proven by simulation and by tests on real SQLite files, **not yet on real devices**; a three-device run is on the owner's list.

## Settings

Settings shows the choices most people need first: appearance and language, notifications and reminders, sync, data and backup, modules, help and About. The rest is under **More settings** at the end (energy zones, export, database health, custom fields, people, categories, keyboard shortcuts, and voice input on Android); it stays open while you use the app once you open it. The search box finds every setting, whether More settings is open or not.

## Backup and restore

Settings, Data and backup. "Back up now" writes a file you choose; the app also backs up automatically every 7 days. "Restore from file" makes a safety backup first and refuses damaged files or files from a newer version of the app. Before an app update the app also copies your data. Export has JSON, CSV and ICS formats, and print outputs as PDF (task list, weekly planner, dashboard) and a standup text. PDFs draw Latin, Arabic and Urdu; Chinese and other scripts show as `?` (the Export screen says so).

## Languages and number format

Settings, Language and number format. Choose System default, English, Urdu, Chinese (Simplified), Arabic or Spanish; the app changes at once, no restart. System default follows your device: Chinese variants map to Simplified, and a language the app does not have (for example French) uses English.

**Number format** is a separate choice: Western digits (1,234.56) or native digits. Native digits exist only for Arabic and Urdu. Resetting appearance never changes the language. Dates and money follow the language. **First day of the week** (same page) is "Follow the language" by default (Sunday in English and Urdu, Monday in Spanish, Saturday in Arabic) or a fixed Monday, Sunday or Saturday; the Calendar week and month, the year heatmap and the weekday spending chart all use it. Lists sorted by title use the language's alphabet (Spanish ñ after n, Arabic and Urdu letter order); some lists (table, board, project and tag lists) still use plain lower-case sorting.

The Urdu, Chinese, Arabic and Spanish text is machine translated and not yet reviewed by native speakers. Notification text still follows the device language rather than the chosen one.

## Accessibility

Controls are single named elements for screen readers, tap targets are 48 dp, motion can be reduced (page transitions are removed), errors without an action stay on screen until dismissed, and the layout was tested at 360 px width and 2x text. Right-to-left layout is used for Arabic and Urdu. Known gap: the whiteboard has no text alternative. TalkBack and Narrator have not been used by a person on the app yet.

## Updates

Settings, About, **Check for updates** asks the project's GitHub release page for a small file, `version.json`, and says one of: you have the newest version, a newer one is available (with its notes, download size and SHA-256 checksum), the page could not be reached, or it answered with something that is not a release file. Nothing is downloaded by the app: **Get the update** opens the file in your browser, and Windows or Android installs it after asking you. **Check for updates once a week** is off unless you turn it on; then the check runs at most once every seven days when the app opens and shows a small notice only when there is something new. The check sends nothing about you, this device or your data.

## Keyboard shortcuts

On Windows press Ctrl+/ for the full list, grouped by context (global, list, editor, timer). It is also under Settings, Help. A few: Ctrl+K palette, Ctrl+N capture, Ctrl+Z undo.

## What is not built

- Parts of the newer screens: the Logbook has no date range, category filter, export or reopen; the daily note opens today's note only (no stepping through days); saved views cannot be reordered, given an icon or pinned to the navigation, and they are not synced or backed up; the Schedule always covers the next 30 days; Finance trends cannot drill into uncategorised spending.
- The optional game-style Hero theme (planned for later).
- Voice input in Urdu (no offline model exists yet), and voice input on Windows. Website blocking, and app blocking on Windows.
- Importing the old app's data is available but the old app has no real data, and no further work goes into it.
- Custom shortcut bindings, pinyin sorting for Chinese, translated capture words, and a web version.
