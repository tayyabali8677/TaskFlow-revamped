# Owner checklist

Things only the owner can verify or do, with exact steps. Tick a box when done and
write the result next to it. Sections are appended by each task; other tasks may
add their own sections below.

Nothing here has been run by an agent: the build container has no Android SDK, no
phone and no Windows machine. Every result below is genuinely unknown.

---

## CI: app job (P0-T29)

Where: GitHub, the repository's Actions tab, workflow "CI", job "App (taskflow)".

- [ ] The job passes on the first run of the branch. If it fails, copy the failing
      step name and its last 30 log lines to the agent. The least-tested steps are
      the last three: `flutter build apk --debug`, "Verify no Google Play Services
      or Firebase" (`tool/check_no_gms.sh`) and the artifact upload.
- [ ] The run page lists an artifact `taskflow-debug-apk` (kept 14 days).
- [ ] In the "Verify no Google Play Services or Firebase" step log, both lines say
      `clean` ("Dart layer clean", "Gradle layer clean"). Anything else is a bug.
- [ ] Debug-signed APKs from different CI runs cannot update each other (decision
      D2). When installing a newer CI APK over an older one, uninstall the old app
      first. This costs local data on the phone until backup/restore exists.

---

## Spike: Android reminders (P0-T27)

Needs: an Android phone (Android 8 or newer; note the version), the
`taskflow-debug-apk` artifact from CI. Write down: phone make/model and Android
version: `______________`.

Prerequisite: the desktop and Android navigation shells (P0-T13, P0-T14) must be
merged. In the scaffold this change was built on, the shells are stubs with no
navigation UI, so Settings cannot be reached by tapping; the steps below that say
"Tap Settings" assume T14 is in. If you test before that, tell the agent and it
will add a temporary launch route.

Install:

1. Download the artifact zip on a computer, unzip to `app-debug.apk`.
2. Copy it to the phone (USB, or a chat app to yourself) and open it. Allow
   "install unknown apps" for the app you opened it from when asked.
3. Open TaskFlow.

Open the hidden check screen:

4. Tap **Settings** (bottom bar: **More** if it is not visible, then Settings).
5. At the bottom of the Settings page find **About** and the line **Version 0.1.0**.
6. **Long-press** the Version line for about a second. The page "Notification
   check" opens.

Run the checks. After each, write pass/fail and what you saw.

7. Tap **Request permission**. Android shows an "Allow TaskFlow to send you
   notifications?" dialog (Android 13 and newer only). Tap **Allow**. The screen
   says `Permission: granted`. On Android 12 or older it says `notRequired` or
   `granted` without a dialog: that is fine.
   Result: `______________`
8. **Foreground check.** Tap **Remind me in 10 seconds** and leave the app open.
   Within about 10 seconds a notification "TaskFlow test reminder" with buttons
   **Open** and **Done** appears. Result: `______________`
9. **Swiped-away check (the one that matters).** Tap **Remind me in 2 minutes**.
   The screen says `Scheduled for HH:MM`. Press Home, open the recent-apps screen
   and **swipe TaskFlow away** so it is closed. Wait. The notification should
   appear at about the stated time. Note how late it was: `______________`
   Result: `______________`
10. **Tap check.** Tap the notification body. TaskFlow opens and shows "Page not
    found" with `There is no page at /tasks/spike-9002.` This is the correct result
    for now (task detail does not exist yet); it proves the link arrived.
    Result: `______________`
11. **Button check.** Repeat step 9, but tap the **Done** button instead of the
    body. TaskFlow opens. Go back to the Notification check page
    (Settings, long-press Version again) and read the last line: it should say
    `action: done`. Result: `______________`
12. **Cancel check.** Tap **Remind me in 2 minutes**, then **Cancel scheduled
    reminders** (`Pending: 0`), swipe the app away, wait 3 minutes. Nothing should
    appear. Result: `______________`
13. **Reboot check.** Schedule **Remind me in 2 minutes** then restart the phone
    within 1 minute and wait. A notification arriving after the reboot means
    the boot receiver works. (If it does not arrive, note it; the phone may need
    to open TaskFlow once after boot on some ROMs.) Result: `______________`

If step 9 fails but step 8 passes, the phone's battery manager is killing the
alarm (common on Xiaomi, Huawei, OPPO, vivo). Try, one at a time, retesting step 9
after each, and record which one fixed it:

- [ ] Settings > Apps > TaskFlow > Battery: **No restrictions** (or Unrestricted).
- [ ] Autostart / "Start in background": **on** for TaskFlow.
- [ ] Android 14 and newer: Settings > Apps > Special access > **Alarms &
      reminders**: allow TaskFlow. (Without it reminders can be a few minutes late.)
- [ ] Lock TaskFlow in the recent-apps list so "clear all" keeps it.

Report back: pass/fail for steps 7 to 13, the phone model, and which battery setting
(if any) was needed.

---

## MSIX: build and install (P0-T30)

Where: GitHub Actions, workflow "CI", job "Windows MSIX". Never run on Windows by
an agent: the whole job is unverified.

- [ ] The job passes. If not, send the failing step name and its last 30 lines.
      Likeliest failures: the "Create MSIX" step (msix tool, logo, manifest), or
      the certificate step (PowerShell quoting).
- [ ] The run page lists two artifacts: `taskflow-test-msix` (`taskflow.msix`) and
      `taskflow-test-cert` (`taskflow-test.cer`, public key only).

Install (every CI run makes a NEW certificate, so repeat steps 2 to 4 per run):

1. Download both artifacts from the run page and unzip them.
2. If an older TaskFlow test build is installed: Settings > Apps > Installed apps >
   TaskFlow > Uninstall. (Local data is lost until backup/restore is wired.)
3. Trust the certificate: open PowerShell **as Administrator** in the folder with
   the `.cer` and run
   `Import-Certificate -FilePath .\taskflow-test.cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople`
   (or double-click the `.cer`, Install Certificate, Local Machine, Place all
   certificates in the following store, Trusted People). Expected: no error.
4. Double-click `taskflow.msix`, **Install**. Expected: no "publisher could not be
   verified" block. If Windows says the package is not trusted, step 3 did not
   take effect.
5. Launch TaskFlow from Start. Expected: window titled "TaskFlow", desktop shell.
   Result: `______________`
6. Optional identity check, PowerShell: `Get-AppxPackage TayyabAli.TaskFlow`.
   Expected: one row, Publisher `CN=TaskFlowDev`. Result: `______________`

When finished, remove the test certificate (`certlm.msc` as admin, Trusted People,
delete "TaskFlowDev"). Never trust it for anything else.

Owner decisions that touch this: D1 (identity `TayyabAli.TaskFlow`, rename before
the first sideload) and D3 (publisher `CN=TaskFlowDev`; a real certificate is an
owner action, and the publisher string must change together with it).

---

## Spike: Windows toast while the app is closed (P0-T28)

Depends on the MSIX from the next section above (P0-T30).

Write down: Windows version (Win+R, `winver`): `______________`.

Install the test package by following "MSIX: build and install" above, then:

Open the check screen (same as Android steps 4 to 6): Settings, long-press **Version
0.1.0** at the bottom.

4. Tap **Remind me in 2 minutes**. The screen says `Scheduled for HH:MM`.
5. **Close TaskFlow completely**: close the window, then open Task Manager
   (Ctrl+Shift+Esc), Details tab, confirm no `taskflow.exe` remains (End task if
   one does).
6. Wait. A Windows toast "TaskFlow test reminder" with buttons **Open** and **Done**
   should appear at the stated time. (If nothing appears: Settings > System >
   Notifications, make sure notifications and TaskFlow are on and Focus assist /
   Do not disturb is off; the toast also lands in the notification centre,
   Win+N.) Result: `______________`
7. **Button and deep link check.** Click **Done** (or **Open**). TaskFlow should
   start (it was closed) and show "Page not found" with
   `There is no page at /tasks/spike-9002.` Open the check screen again: the last
   line says `action: done` (or `open`). Result: `______________`
   Run it once more clicking the **toast body** instead of a button. Result:
   `______________`
8. **While running:** schedule again, leave TaskFlow open, click the toast when it
   appears. The same page opens. Result: `______________`
9. **Cancel check (MSIX only):** schedule 2 minutes, press **Cancel scheduled
   reminders**, close the app, wait. Nothing should appear. Result:
   `______________`

If step 6 or 7 fails, do not try to fix it. Report which step and what you saw. The
plan says the correct response is to record "plugin cannot do this" and decide on
a native wrapper (P1), not to patch it blindly.

Optional, no MSIX needed: build `flutter build windows --release` on a Windows
machine with Flutter, run `build\windows\x64\runner\Release\taskflow.exe` and try
steps 4 to 8. Expect steps 4 to 6 to work and step 9 to do nothing (known plugin
limit without package identity).

---

## Import, backup and restore (P0-T24, P0-T26)

Nothing here has been run on a device or on Windows: the native file dialogs
(`file_picker` 13.2.0) and the Android Storage Access Framework are unverified.
Widget tests cover the whole flow with fake dialogs; these steps cover what they
cannot. Write pass/fail and what you saw next to each step.

Needs: the old app's export (`.taskflow` or `.taskflow.gz`), the Windows build and
an Android phone.

Windows:

1. Settings > Backups and import. Press **Back up now**. Result: a "Backup saved."
   line, one row in "Backups on this device" with a date, a size and **Verified**.
   The folder path is printed above the buttons: open it in Explorer and confirm
   the `.tfbackup` file is there. Result: `______________`
2. **Export to file**: a Windows Save dialog opens. Save to the Desktop. Result:
   file exists, "Backup exported." shown. Cancel the dialog once: nothing is
   shown. Result: `______________`
3. **Choose file** (Import): a Windows Open dialog opens. Pick the old app's
   export. Result: "Ready to import" with the file name, size, export date and
   per-table counts. Result: `______________`
4. Press **Import**, confirm. Progress bar moves, then "Import finished", with the
   account list. If an account says "Does not match the old app", read its detail
   line and **do not** use "Import anyway" unless you understand the difference;
   report it instead. Result: `______________`
5. **Save report (JSON)** and **Save report (text)**: both save dialogs work and
   the files open. The JSON must not contain the names of your tasks. Result:
   `______________`
6. Choose the same export again. Result: "Everything is already imported" and no
   Import button. Result: `______________`
7. Restore: press **Restore** on the backup row. The warning dialog must say it
   replaces all data on this device. The red button stays disabled until you type
   `restore`. Press **Cancel** the first time (nothing changes). Then add one
   task, press Restore again, type `restore`, confirm. The added task is gone,
   the list now has one more backup (the automatic safety copy). Result:
   `______________`
8. **Restore from file** with the Desktop export: same dialog. Then try a random
   text file renamed to `.tfbackup`: it must say "This file is damaged" and not
   open the warning dialog. Result: `______________`
9. Auto-backup: leave the toggle on. Close the app, set the Windows date forward 8
   days, open the app, wait about 5 seconds, open Backups and import. A new backup
   with the new date should be listed. Set the date back afterwards. Result:
   `______________`

Android:

10. Repeat steps 1, 3 to 6 with the phone's picker. The picker must let you choose
    a file from Downloads or a drive without a "no apps can perform this action"
    error. If the old export is greyed out in the picker, tell the agent (the
    picker is not filtering by type, so this would be a device quirk). Result:
    `______________`
11. **Export to file** opens the system "Save as" screen. Save to Downloads, then
    **Restore from file** with that file. Result: `______________`
12. Put the app in the background for a minute and bring it back: nothing should
    visibly happen (a backup runs only when 7 days have passed). Result:
    `______________`
13. At 2x system font size (Settings > Display), open Backups and import: no text
    is cut off and every button is reachable by scrolling. Result: `______________`

If a dialog does not open or the app crashes when pressing a file button, record the
exact step and any message. Do not retry repeatedly on the same file.

---

## How to run the end-to-end data test (no device needed)

Headless, real zone, a real file database on a background isolate (the same
connection the app opens), temp folders for the database and the backup vault:

```
export PATH=/root/flutter/bin:$PATH   # or wherever Flutter is
cd apps/taskflow
flutter test test/e2e/data_lifecycle_test.dart
```

It takes about 15 seconds and covers: first launch (device row, WAL, foreign keys),
importing the synthetic export (preflight, dry run, run, reconciliation MATCH), Today
and the smart views, back up now, create/complete/delete, restore back to the exact
earlier rows (every table, compared row by row), the clock sorting after restored
data, corrupted / tampered / newer-schema backups refused with the data untouched, a
second import creating zero rows, and close-and-reopen keeping everything and the
device id. It also runs inside `tool/gate.sh` with the rest of the app tests. The
widget tests in `test/features/settings/data_backup/` cover the screens; why they
cannot call restore from `runAsync` is in `DECISIONS.md` ("Restore hang in widget
tests").

---

## Notes

- The CI `flutter build apk --debug` step, the Gradle half of `check_no_gms.sh` and
  the APK upload have never run anywhere. Treat a first failure there as expected
  and send the log.
- Notification ids 9001 and 9002 belong to the spike screen; real reminders must
  not reuse them.

---

## Reminders and export back (P1-T20, P1-T23)

**Reminders with the app closed.** Create a task due today with a reminder two minutes ahead, then close TaskFlow completely (swipe it away on Android, quit it on Windows).
- [ ] It appears at the right minute, with the task name and two buttons (Mark done, Snooze 10 min).
- [ ] Tapping the body opens that task. Mark done completes it; Snooze brings it back in 10 minutes.
- [ ] Android: turn the phone off and on, then check a reminder set for later still fires (boot receiver). Try Doze (screen off for 30 minutes) and, on an aggressive OEM ROM, battery optimisation on and off.
- [ ] Android 14+: with "Alarms and reminders" denied, reminders still fire (maybe a few minutes late). Allow it and check they fire on the minute.
- [ ] Android 13+: deny notifications; nothing fires, no crash. Allow again; the next launch registers them.
- [ ] Change the phone/PC time zone, then reopen: reminders fire at the same wall-clock time in the new zone.
- [ ] A daily repeating task: complete or dismiss today's reminder; tomorrow's still fires.
- [ ] Windows (installed MSIX): cancelling a reminder (complete the task) removes the scheduled toast. Unpackaged builds cannot cancel (spike doc).

**Export for the old app.** Use a THROWAWAY browser profile for the old web app first.
1. Settings > Data and backup > Export for the old app, save the `.taskflow` file.
2. In the old app (throwaway profile, with a copy of your data imported) open Settings > Import/Export, choose the file and pick **MERGE**. Never Replace: Replace clears every table first, including habits, notes and money, which this file does not contain.
- [ ] Tasks, subtasks, projects, areas and repeating tasks appear; a task edited in TaskFlow shows the new title; a task created in TaskFlow appears once (import the same file twice: no duplicates).
- [ ] A task you edited in the old app AFTER the last TaskFlow import keeps its edit.
- [ ] Habits, finance and notes in the old app are untouched.
- [ ] The `.taskflow.gz` variant opens too.
Only after that, repeat on your real profile, with the old app's own backup taken first.

---

## P1 daily-driver checks on devices (P1-T25)

Scope note (2026-11-02): the old web app has no real data, so the sections above about importing from it and "Export for the old app" are no longer needed. Skip them. Everything below is about using TaskFlow itself.

The Reminders and Notification settings screens (Settings) and the real search palette now exist. Check them as part of A and C below. See "Known gaps" at the end of this section.

Write the device and version next to each result: Windows version `______`, Android phone and version `______`.

### A. Task capture (Windows and Android)

Windows:
1. Press **Ctrl+N** anywhere. A "Quick capture" dialog opens with the cursor in the title field. Result: `______`
2. Type `Buy milk`, press **Enter**. The field clears and a toast says "Added “Buy milk”." with **Undo**. Press **Esc**. Open **Inbox** in the sidebar: the task is there. Result: `______`
3. Press Ctrl+N again, type a title, choose **Tomorrow**, pick a project and a priority, press **Ctrl+Enter** (adds and closes). Open **Tasks**, tab **Upcoming**: it is listed. Result: `______`
4. Press Ctrl+N, type a title, press **More options**: the full task form opens with your title kept. Press **Tab** through it; the order should run top to bottom and every control should show a visible focus ring. Save. Result: `______`
5. Keyboard only: in **Inbox** press Down to focus a row, then `t` (due today), `p` (project), `c` (complete). Press **Ctrl+Z**: the last change is undone. Result: `______`

Android:
6. Tap the round **+** button. A bottom sheet opens with the keyboard up and the title field focused. Add two tasks in a row (the sheet stays open). Result: `______`
7. Open **Inbox**: swipe a row right (due today) and another left (Someday). Each shows an Undo toast. Result: `______`
8. Turn on TalkBack (Settings, Accessibility). Swipe through Inbox: every row reads title and priority, every button has a spoken name (no "unlabelled button"). Result: `______`
9. Set font size and display size to the largest (Settings, Display). Open Today, Tasks, Inbox, Projects, Tags and the task form: nothing is cut off and every button is reachable by scrolling. Result: `______`

### B. Reminders with the app closed

Needs the MSIX from "MSIX: build and install" for Windows (an unpackaged build cannot cancel toasts) and the CI debug APK for Android.

Android first-time permission (known gap: the real app does not ask yet): open Settings, long-press **Version**, tap **Request permission** on the Notification check page and allow it (Android 13 and newer). Then continue.

1. Create a task: title `Reminder test`, **Due date** today, **Due time** two minutes from now (the time field is only enabled once a date is set). Under **Reminders** press **Add reminder**, set **Reminder type** to **At due time**. Save.
2. Close the app completely. Android: recent apps, swipe it away. Windows: close the window and confirm no `taskflow.exe` in Task Manager (Details tab).
3. Wait for the due time.
   - [ ] A notification with the task name appears within a minute, with **Mark done** and **Snooze 10 min**. Android: `______` Windows: `______`
4. Tap the notification body.
   - [ ] TaskFlow opens on that task (a drawer on a wide Windows window, a full page on the phone). Result: `______`
5. Repeat 1 to 3, then press **Mark done** on the notification.
   - [ ] The task is completed when you open the app and the notification is gone. Result: `______`
6. Repeat once more and press **Snooze 10 min**.
   - [ ] It comes back about 10 minutes later. Result: `______`
7. On a task due in 8 minutes add a reminder of type **Before due**, **How long before** 5 minutes.
   - [ ] It fires 5 minutes before the due time. Result: `______`
8. A task with a due date but no time reminds at 09:00 (a default taken without your OK, see `DECISIONS.md`). Create one due tomorrow with no time and a reminder.
   - [ ] Fires at 09:00 tomorrow. Result: `______`
9. Complete or delete a task before its reminder time and wait past that time.
   - [ ] Nothing fires. Windows MSIX only; unpackaged builds cannot cancel. Result: `______`
10. Android: restart the phone after scheduling a reminder for later.
    - [ ] It still fires after the restart. Result: `______`
11. Android 14 and newer: Settings, Apps, Special access, **Alarms and reminders**: deny TaskFlow, schedule a reminder, close the app.
    - [ ] It still fires, possibly a few minutes late. Allow it and repeat: it fires on the minute. Result: `______`
12. Android 13 and newer: deny notifications for TaskFlow in system settings, schedule, close.
    - [ ] Nothing fires and nothing crashes. Allow again and open TaskFlow once: the next reminder fires. Result: `______`
13. Change the system time zone, then open the app.
    - [ ] A reminder set for 15:00 still fires at 15:00 in the new zone. Result: `______`

### C. Search palette

1. Windows: press **Ctrl+K**, or click the Search field in the top bar. The palette opens. Type three letters of a task title: it is listed. **Enter** opens it, **Ctrl+Enter** completes it, **Esc** closes. Result: `______`
2. Android: tap the search button in the top bar. A full-screen search opens. Type, tap a result, it opens. The back gesture closes. Result: `______`
3. At the largest font size nothing is cut off. Result: `______`
4. Settings, Reminders and Notifications: grant the permission when asked, send the test notification, and see it arrive. Result: `______`

### D. Recurrence

1. Open **Tasks**. Tap the **Recurring tasks** link beside the page title. (Before P1-T25 there was no link anywhere; if you cannot find it, that is a bug.)
2. Press **New repeating task**: title `Water the plants`, **Every day**, start today. The "Next dates" preview shows the coming days. Save. Result: `______`
3. Open **Today**: the plants appear under a "Repeating" heading. Complete it: it leaves today and comes back tomorrow (move the system date forward one day to check, then back). Result: `______`
4. Open the menu of a repeating row: **Skip this one**, **Move to another day**, **Put back to the repeat**. Each shows an Undo toast and changes only that day. Result: `______`
5. Edit the rule to **Every week**, then delete the rule from the form. The confirm says how many changed days are affected and Undo restores them. Result: `______`
6. Give a repeating task a reminder, complete today's occurrence, close the app. Tomorrow's reminder still fires. Result: `______`
7. At the largest font size open the rule form on the phone: all fields reachable, Save visible. Result: `______`

### E. Projects, Areas, Tags, narrow window, dark mode

- [ ] **Projects**: create a project, an area (link **Areas** at the top) and a tag (link **Tags**). Delete each: the confirm shows real counts and Undo restores the same rows. Result: `______`
- [ ] **Tags**: merge two tags; the dialog says it cannot be undone. Result: `______`
- [ ] Windows: drag the window to its narrowest width. Every screen stays usable and nothing overlaps. Result: `______`
- [ ] Dark mode (Windows: Settings, Personalisation, Colours; Android: Display, Dark theme): read Today, Tasks, Inbox and the task form. Anything hard to read is a bug; note the screen and the text. Result: `______`

### F. Known gaps found while hardening

- Android notification and battery system pages cannot be opened by the app; it shows manual steps instead.
- The hidden entry to the Notification check (long-press on Version) has no keyboard route.
- Start the 14-day clock only after A to D pass, and list what you miss in the Tasks area.

## P2 sync on real devices (P2-T16, P2-T18)

Nothing here could run in the headless container. The full script, with the scripted conflict scenarios and the 7-day soak table, is `docs/runbooks/p2-sync-proof.md`. Do these in order; each box is a thing that only hardware shows.

Devices: **A** and **B** are the two Windows PCs, **C** is the phone. Same build (MSIX and APK of the same commit) on all three.

### G. Pairing and transports

1. Windows A: install the MSIX, open Settings, **Sync between devices**. Choose **Same Wi-Fi**, **Start a new group**, press **Turn on sync**. Windows asks about the firewall: allow **Private networks**.
   - [ ] The firewall prompt appeared once and the screen shows "Ready to sync". If no prompt appeared and B/C cannot connect later, open Windows Security, Firewall, Allow an app, and tick TaskFlow for Private. Result: `______`
2. Windows A: **Show** the pairing code, **Copy** it. Result: `______`
3. Windows B: Settings, Sync, **Same Wi-Fi**, **Join with a code**, **Paste** (or type) the code, **Turn on sync**.
   - [ ] Within a minute B lists A under Devices (found by the network beacon). Result: `______`
4. Android C: install the APK, Settings, Sync. **Shared folder** must be greyed out with the explanation. Choose **Same Wi-Fi**, **Join with a code**, type or paste the code, **Turn on sync**.
   - [ ] C lists A and B, or you had to use **Add a device by address** (write down which: some routers block device-to-device broadcast, and Android needs a multicast lock that this build does not take). Result: `______`
5. Make a task on A, press **Sync now** on A, then on B and C.
   - [ ] It appears on both within 10 seconds of their Sync now. Result: `______`
6. Wrong code: on a spare install (or after Turn off on C) join with a code that differs by one character.
   - [ ] It shows no devices and A's Needs a look stays empty (A rejects the requests; nothing is stored). Result: `______`
7. Folder transport, Windows only: on A and B choose **Shared folder** instead, pick the folder that Syncthing/OneDrive shares between them, same code.
   - [ ] A task made on A reaches B after the folder tool has copied the files and B presses Sync now. Open the folder: the files are unreadable (no task titles visible in a text editor). Result: `______`
8. Turn Wi-Fi off on C, make a task on C, turn Wi-Fi on, wait 3 seconds after the last edit with the app open.
   - [ ] It syncs by itself (3-second wait after a write; also on returning to the app and every 5 minutes). The status line says what happened. Result: `______`
9. Clock: set C's clock two days ahead, edit a task on C, press Sync now on A.
   - [ ] A shows **Clock problem** and the change is under Needs a look, not applied. Fix C's clock and Sync now on A: it applies. Result: `______`
10. **Forget** B on A, then **Turn off sync on this device** on B.
    - [ ] Both ask first. B returns to the set-up screen and keeps its tasks. Result: `______`
11. Largest font size on the phone: Sync screen reachable, nothing cut off, every button usable. Result: `______`

### H. Scripted conflict test and soak (exit criteria E6, E7)

- [ ] Run the four scenarios in `docs/runbooks/p2-sync-proof.md` section 2 (`dart run bin/conflict_script.dart steps` in `packages/tf_sync` prints the same list). After each, **Copy comparison data** on all three and run `verify`. Result: `______`
- [ ] Seven days of normal use on all three devices, one comparison line per day (section 3 of the runbook). Result: `______`

### I. Known limits of this build (not bugs to report)

- Sync runs only while the app is open (start, return to the app, 3 seconds after a write, every 5 minutes). Nothing syncs while the app is closed.
- The phone cannot use the shared-folder transport.
- Discovery uses a network broadcast; on Android it may not receive beacons. The typed address always works.
- The pairing code is stored on each device in the app's private database (not in backups, not synced). Anyone who can read that database or the code can read the synced data.

## Scope today: P0 to P4 only

Everything up to and including P4 (habits, wellness, goals, rituals) is built. Check P0 to P4 with sections A to O. P4 has no device-only steps beyond a normal pass through each screen on Windows and Android: log a habit, a mood, a sleep night, water and steps, set a goal with key results, add a milestone to a project, run the morning ritual and a weekly review, and confirm each survives closing and reopening the app.

P5 (notes) has its screens now; check them with section P. Later phases are not started.

## P5 notes data layer on devices (schema v7)

Nothing here can run headless. The screens and the editor are not built yet, so these are the checks the data layer needs on real builds; the editor checks are in `docs/handoff/P5-T01-editor-decision.md`.

- [ ] **Search index exists.** On the Windows build and on the Android build, after the first start on schema v7, the notes search index must have been created (FTS5 with the trigram tokenizer). Both builds use `sqlite3_flutter_libs`, which compiles FTS5 in. Check: Settings, data health (or a debug query) shows `notes_fts`. If it is missing the app still works (search scans note bodies, slower) but tell the developer. Result: `______`
- [ ] **Upgrade from v6 keeps everything.** Install the previous build with real data, start the new build once: tasks, habits and goals are all still there and nothing was re-synced from scratch. Result: `______`
- [ ] **A big notes database stays fast.** After the notes screen exists: with about 5,000 notes search answers in under half a second on the phone. (The headless test measures it on a desktop CPU.) Result: `______`
- [ ] **Two devices, one note.** Edit the same note on two paired devices while offline, sync both: one text stays, the other is in the conflict list and can be kept as a version. Result: `______`
## P3 time on devices (P3-T14, P3-T18)

Nothing here could run in the headless container: no Android SDK or device, no Windows. Use the APK and MSIX of the same commit. Write the device and version next to each result: Windows `______`, Android phone and version `______`.

Set-up: Settings, **Notifications**: allow notifications (Android 13 and later asks once). Android: Settings, Apps, TaskFlow, Battery: choose **Unrestricted** (or "Not optimised") for the checks marked (battery). Create a few tasks first: three with a due date today and an estimate of 30 or 60 minutes, one repeating.

### J. Focus timer as a foreground service (Android, P3-T14)

The service is the one that `flutter_local_notifications` ships, declared as type `specialUse` (manifest permissions `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `POST_NOTIFICATIONS`). First build it: `cd apps/taskflow && flutter build apk --debug`. A failure to build or start the app is the first result to report (nothing of this was compiled for Android here; a missing `<service>` or a wrong type crashes at the first session start).

1. Open **Focus**, pick a task, press **Start**. Pull down the notification shade.
   - [ ] An ongoing notification "Focus" with the task name, a clock counting down from 25:00 by itself, and two buttons: **Pause** and **End session**. It makes no sound and cannot be swiped away. Result: `______`
2. Press the Home button (app in the background), wait 2 minutes, pull the shade down.
   - [ ] The clock kept counting (about 23:00 left). Result: `______`
3. Lock the phone for 3 minutes (screen off), unlock, pull the shade down.
   - [ ] Still counting, still the same notification. Open the app: the digits match the notification to the second. Result: `______`
4. Tap **Pause** on the notification.
   - [ ] TaskFlow comes to the front; the timer is paused; the notification now says "Focus, paused" with the time left (for example "22:41 left") and the buttons **Resume** and **End session**; no clock ticks. Result: `______`
5. Leave it paused for 2 minutes, press **Resume** on the notification.
   - [ ] The time left is where it was paused (not 2 minutes lower) and counting again. Result: `______`
6. Swipe TaskFlow away from the recent apps while a session runs (battery).
   - [ ] The notification stays and keeps counting. Tap **Pause** on it: the app opens and shows the paused timer with the right time. Result: `______`
7. Tap the notification body.
   - [ ] The Focus hub opens. Result: `______`
8. Tap **End session** (or press **Stop** in the app).
   - [ ] The notification disappears at once. The Focus history lists the partial session. Result: `______`
9. Let a 1-minute session run out (Timer settings on the Focus hub: focus length 1, short break 1, auto-advance on). Leave the app in the background and the screen off.
   - [ ] A phase-end alert sounds at the end of the focus phase ("Time for a short break"). The ongoing notification then reads "Short break" and counts the break. After a longer absence (about 10 minutes) with the app swiped away, the chain of phases is not continued by itself: you get one alert for the phase that was running, and opening the app shows the "recovered" notice. Result: `______`
10. Force-stop the app (Settings, Apps, TaskFlow, Force stop) while a session runs, then open it.
    - [ ] No stray notification remains; the timer shows the correct remaining time or the "recovered" notice; the notification is shown again if the session is still running. Result: `______`
11. Notifications switched off for TaskFlow (system setting), start a session.
    - [ ] The timer works; there is simply no notification (Android still lists TaskFlow under "Active apps"). Result: `______`
12. Start a session with Do Not Disturb on (and, if you have one, on an Android 14 or later phone).
    - [ ] The notification is shown (silently). Result: `______`

Report as a bug: the app crashing at **Start** (a `MissingForegroundServiceTypeException` or a `SecurityException` in `adb logcat`), buttons that do nothing, a clock that stops after a few minutes, or a notification left behind after End.

Known limits: the countdown is the system's clock, so after the phase ends while the app is dead it shows a count-up past zero until you open the app; a vendor "app killer" (Xiaomi, Huawei, Samsung "sleeping apps") can still stop the service. The Pause and End buttons open the app (they need the timer), so a Pause from the shade always brings TaskFlow to the front. Google Play requires a "special use" declaration for this service type in the Play Console before a store release (subtype `focus_timer`).

### K. Focus timer on Windows (P3-T13, T16)

1. Start a 1-minute session (Timer settings on the Focus hub: focus length 1). Minimise the window and wait.
   - [ ] A toast "Time for a short break" appears at the end. Click it: the Focus hub opens. Result: `______`
2. Start a 25-minute session, close the window with the X, wait 3 minutes, start TaskFlow again.
   - [ ] The timer shows about 22 minutes left (not 25, not 0); no "recovered" notice because nothing finished. Result: `______`
3. Start a 2-minute session, close the app, wait until it is over (5 minutes), start TaskFlow.
   - [ ] The finished phase is credited in Today's sessions and the "recovered" notice says what happened; one toast was shown at the end. Result: `______`
4. Real session: run a full 25-minute session with the window minimised, and one with the window closed.
   - [ ] Both give the end-of-phase toast and a session in the history. Result: `______`
5. With a session running, move through Today, Tasks and Calendar.
   - [ ] The mini bar along the bottom shows phase, task and time on every page except the hub, covers no button, and pause and stop work from it. Result: `______`

### L. Calendar and daily plan

Windows (mouse):
1. **Calendar**, week view: drag across an empty stretch of a day to make a block; drag the block to another day and time; drag its lower edge to resize it; Shift+Down moves a focused block by 15 minutes. Each shows an Undo toast.
   - [ ] Blocks land on 15-minute steps and stay where dropped after restarting the app. Result: `______`
2. **Plan this day**: drag a task from the list onto the grid; press the Energy zones link and change a zone; come back.
   - [ ] The block takes the task's estimate as length; the capacity line (planned against 09:00 to 17:00) updates; zones show behind the grid. Result: `______`
3. Month view: select a day, press **Add task**, then drag a task from the day panel to another day.
   - [ ] The task moves; Undo restores it. Result: `______`

Android (touch):
4. Calendar: tap an empty slot to add a block, long-press a block and drag it, tap a block for the editor sheet.
   - [ ] All three work; scrolling the grid with one finger does not move a block by accident. Result: `______`
5. The calendar on a 360-dp wide phone at the largest font (Settings, Display, Font size): the page scrolls instead of squeezing the grid; nothing is cut off.
   - [ ] Result: `______`
6. Plan this day: tap **Unscheduled**, pick a task, then tap a half-hour slot (place mode).
   - [ ] The block appears at that time. Result: `______`

### M. Board, table and capture

1. Tasks, **Board**: drag a card to another column (Windows); on Android use the card menu, **Move to column**.
   - [ ] The status changes and Undo works. Result: `______`
2. Tasks, **Table** (Windows window at least 1024 dp wide): sort by clicking a header, resize a column, press Enter on a cell to edit it.
   - [ ] Sort and widths survive a restart. Result: `______`
3. Quick capture parse (Ctrl+N or the **+** button): type 20 of your real capture phrases (for example `Call Sam tomorrow at 5pm p1 #Work @urgent for 30m every week`). For each, check the chips: reject a chip with its x, confirm an ambiguous one.
   - [ ] Write down every phrase where a chip is wrong or missing: `______`
4. Tab through the capture dialog with the keyboard.
   - [ ] Focus stays inside the dialog and Esc asks before discarding typed text. Result: `______`

### N. The 14-day clock

Start it after J to M pass. Use the app for planning, focus and capture only, and log what you miss. P3 is done when two weeks pass without opening the old web app for any of it.

### O. Known gaps found while hardening P3 (not device checks)

- Tab order: in the desktop window the **New** button in the top bar is the last Tab stop of every page (Ctrl+N is the quick route). The framework also does not scroll a page back to the top when Tab wraps round from the last control to the first.
- On Android the focus notification is shown only with notifications allowed; the timer itself does not depend on it.

## P. Notes, reading list and templates on devices (P5 screens)

Nothing here could run in the headless container. The automated tests drive the editor through its controller and through a text-input simulation; they do not prove how a real keyboard, selection handles or a window feel. Use one Windows window and one phone. Write the device next to each result: Windows `______`, phone and Android version `______`, keyboard app `______`.

### P1. The note editor on Android (the part that needs the most attention)

1. Open a new note. Type a title, press the keyboard's next key, type three paragraphs with your usual keyboard (Gboard, and the Samsung keyboard if you have it). Let autocorrect and predictive text change words.
   - [ ] Nothing you typed disappears; the chip goes from "Unsaved changes" to "Saved" about a second after you stop. Result: `______`
2. Long-press a word, drag both selection handles, bold it, make the line a heading, then a checklist, tick an item.
   - [ ] Handles follow your finger, the toolbar sits directly above the keyboard, buttons are reachable. Result: `______`
3. Paste a long text from another app (several hundred words). Undo, redo.
   - [ ] Paste keeps line breaks; undo and redo step back sensibly. Result: `______`
4. Rotate the phone while typing; then put the app in the background mid-sentence and reopen it.
   - [ ] The cursor and text are where you left them; the text is saved (reopen the note from the list). Result: `______`
5. Type a sentence and press the back button at once.
   - [ ] No "not saved" question appears and the text is in the note when you return. Result: `______`
6. Open a very long note (paste about 10,000 words, or use a real one).
   - [ ] Typing, scrolling and the word count stay responsive on your phone. Result: `______`
7. Insert a link to another note and to a task from the toolbar; tap each card.
   - [ ] Each opens its target; the back button returns to the note. Result: `______`

### P2. The note editor on Windows

1. Ctrl+B, Ctrl+I, Ctrl+Z, Ctrl+Y, Ctrl+K (link), Ctrl+S (saves a version, toast "Version saved."), Tab through the toolbar and the fields, Esc closes dialogs.
   - [ ] All work and the focus ring is visible. Result: `______`
2. Use an input method (Chinese or Japanese if you have one) in the title and the text.
   - [ ] The composing text is not lost or doubled. Result: `______`
3. Move the window to a high-DPI screen and back; make it 1000 px wide and wider.
   - [ ] The folder tree, the list and the editor sit side by side and nothing overlaps. Result: `______`

### P3. Versions and conflicts

1. Edit a note for a few minutes, save a version from the menu, open Version history, pick an older one, read the changes, restore it. Open history again and restore the "Kept before a restore" entry.
   - [ ] The text comes back exactly; nothing is lost either way. Result: `______`
2. Edit the same note on two paired devices while both are offline, then sync.
   - [ ] One text stays; the editor shows a banner; Version history lists the other one under "From another device, not kept yet" and "Keep as a version" works. Result: `______`

### P4. Search

- [ ] **Search index on the real builds.** `test/features/notes/fts_app_sqlite_test.dart` proves FTS5 with the trigram tokenizer through the app's own on-disk connection on the machine the tests run on. On the Windows build and on the Android build, search a note by the middle of a word (for example "dodend" for "rhododendron") and by two Chinese or Japanese characters. If the middle-of-word search finds nothing the build lacks the tokenizer and the app is using the slower scan (it still works). Result Windows `______`, Android `______`.
- [ ] The command palette (Ctrl+K on Windows, the search button on Android) finds a note by a word in its text and opens it. Result: `______`

### P5. Reading list and templates

- [ ] Add an item with a real link; the open button opens your browser (Windows) and the default browser (Android). A link typed without `https://` still opens after the app adds it. Result: `______`
- [ ] On the phone, swipe an item right (mark read, asks for a rating) and left (drop); Undo works. Result: `______`
- [ ] Use a built-in task template and a built-in project template with real dates; tasks and milestones land on the right days (check a month end). Result: `______`
- [ ] Make your own template, use it, delete it, press Undo. Result: `______`

### P6. Known limits of this build

- The note title is one line. Markdown export of a note is not built. Template-from-tasks and template-from-project have no button yet.
- `flutter_quill` is 11.5.1 (the decision note said 11.5.0, which does not compile on the current Flutter); the app now needs Flutter 3.44 or newer.

## Q. Money screens on devices (P6 screens, part 2)

Nothing here could run in the headless container. The widget tests use a fake file picker and a memory file store; they do not prove the real dialogs, a real photo, or how the screens feel on a phone. Use a few accounts in PKR, one in another currency, and some history.

### Q1. Receipt vault (Windows and Android)

1. Finance, Receipts, Add receipt. Choose a JPEG photo, then the transaction it belongs to.
   - [ ] The system file dialog opens (Windows) or the document picker (Android); the receipt appears as a tile with the transaction's amount, date and category; no file path is shown anywhere. Result: `______`
2. Add a PDF, a HEIC photo (if you have one) and a file larger than 10 MB.
   - [ ] The PDF and HEIC show a stand-in and open the "cannot be shown here" screen with Save a copy. The big file is refused with "larger than 10 MB" before anything is stored. Result: `______`
3. Tap a photo: pinch to zoom on the phone, use the mouse wheel to zoom on Windows; Left and Right arrows step to the next receipt; Esc closes.
   - [ ] Zoom is smooth on a 5 to 10 MB photo; the arrows work. Result: `______`
4. Save a copy of a receipt from the viewer.
   - [ ] The save dialog opens, the file name is `<date> <description>.jpg`, the saved file opens in another app. Result: `______`
5. Export all receipts.
   - [ ] One `receipts-<date>.zip` is saved; it opens in the system's zip tool with the files named by date and description (repeats numbered). Result: `______`
6. After a restore from backup (files are not in the backup), open the vault.
   - [ ] Every receipt reads "File missing" with Repair and Remove; Repair with the original photo brings it back, Repair with a different photo says it is not the same file. Result: `______`
7. Open the vault with about 100 receipts on the phone.
   - [ ] Scrolling stays smooth and the app does not run out of memory (decision: the grid builds every tile; see `P6-progress.md`, Risks). Result: `______`

### Q2. Layout and keyboard (both platforms)

1. Open Dashboard, Budgets, Savings goals, Debts and Receipts on the phone in portrait and landscape, with the system font size at its largest.
   - [ ] No text is cut off, no button is out of reach, no page scrolls sideways. Result: `______`
2. On Windows, with only the keyboard: Tab to Add on each screen, fill the form, press Enter in the last field, press Esc to leave a form.
   - [ ] Every form can be filled and saved without the mouse; the focus ring is visible. Result: `______`
3. Make a contribution to a goal from an account, then open that account in Transactions.
   - [ ] The account balance and the goal progress changed by the same amount, and the toast named both sides. Result: `______`
4. Record a payment against a debt for more than what is left.
   - [ ] It is blocked with the message and the "record it anyway" checkbox; nothing is written until you tick it. Result: `______`
5. On the dashboard, switch the month back and forth and the currency (needs a second currency).
   - [ ] Every card follows; a month with no records says so; no card shows a bare zero where it could not compute. Result: `______`

## R. Dashboard, Student mode, Focus sound and Categories on devices (P7-T29, T31, T32, T36)

### R1. Focus sound (Windows and Android). Nothing here can be heard by a test.

1. Open Focus, then Sound. Choose Rain and press Play.
   - [ ] Rain is audible and loops without a click or gap. Result: `______`
2. Add Deep Focus (binaural) with stereo headphones on, then take one ear off.
   - [ ] Two steady tones, one per ear; with one ear off only one tone is heard. Result: `______`
3. Move the ambient volume slider while it plays.
   - [ ] The volume follows at once and does not jump. Result: `______`
4. Set the sleep timer to 15 minutes and let it run.
   - [ ] The sound stops by itself and the screen says the timer stopped it. Result: `______`
5. Start a sound, then switch to another app on the phone for two minutes, and play music or take a call in between.
   - [ ] Note what happens: background playback, ducking and pausing for a call are not implemented in this version (P7-V5). Result: `______`
6. Put the phone on silent.
   - [ ] Note whether the sound still plays (silent mode is not handled). Result: `______`
7. On a Windows install, play and stop several times in a row and close the app while playing.
   - [ ] No sound is left playing after the window closes. Result: `______`
8. Build the Android app and run `tool/check_no_gms.sh` without `SKIP_GRADLE`.
   - [ ] The Gradle layer is clean with `audioplayers` 6.8.1. Result: `______`

### R2. Today dashboard and Student mode (layout and keyboard)

1. On the phone at the largest system font, open Today, press Customise, add a Number, a Progress, a Countdown, a Note and a Link, then Done.
   - [ ] Nothing is cut off, no page scrolls sideways, every button can be reached. Result: `______`
2. On Windows with only the keyboard: Tab to Customise, press Enter, move a widget with the arrow buttons, hide one, add one, press Done.
   - [ ] It all works without the mouse and the focus ring is visible. Result: `______`
3. Open Student mode from Projects. Add two subjects with credits and a final grade each, an assignment due yesterday and one due next week, an exam, and log 45 minutes.
   - [ ] The GPA, credits, Overdue and Upcoming counts, exam countdown and heat map match what you entered. Result: `______`

## S. Distraction blocker and voice capture on devices (P7-T33, T34)

This build ships the focus lock for real and an honest "not available in this build" blocker and voice screen. These steps check the parts a headless run could not, and collect what a future enforcing build needs.

### S1. Distraction blocker and focus lock (Windows and Android)

Android now blocks apps with usage access and an overlay (P15-F8); none of it has run on a phone.

1. Windows: open Focus, then Distraction blocker.
   - [ ] It says "Nothing. This build cannot block apps or websites."; there is no limits panel and no Choose apps. Result: `______`
2. Android: open the blocker. The limits panel is there and the switch is off. Press Choose apps.
   - [ ] Your launcher apps are listed with their names; search works; switching two on adds them to the list. Result: `______`
3. Turn blocking on. The Permissions panel names Usage access and Display over other apps; each button opens the right system page. Grant both, come back.
   - [ ] The panel goes away (Check again if not). Result: `______`
4. Start a focus session and open a blocked app.
   - [ ] Within about a second a notice covers it ("Blocked for now") in your app language; Back to TaskFlow returns to the app. An allowed or unlisted app is not covered. Result: `______`
5. Override for 5 minutes, then Unlock once.
   - [ ] The app opens during the 5 minutes; with Unlock once it opens once and is covered again after you leave it. Result: `______`
6. End the session.
   - [ ] Blocked apps open freely. Screen off for ten minutes during a session, then open a blocked app: still covered? (Some ROMs kill background work.) Result: `______`
7. Focus lock (both platforms): start a session, press back on the Focus screen (phone) or close the window (Windows).
   - [ ] "Leave your focus session?" with Stay and Leave anyway. With the focus lock off, nothing asks. Result: `______`
8. Phone at the largest system font: the blocker screen and the app picker.
   - [ ] Nothing is cut off, every button can be reached. Result: `______`
9. Schedule-linked blocking (P16-K6): with blocking on and no focus session, turn on Block on a schedule and set today, from two minutes from now to ten minutes from now.
   - [ ] At the start time, without opening TaskFlow, a blocked app is covered within about a second; at the end time it opens freely. Result: `______`
10. Same schedule, but swipe TaskFlow away from the recent apps before the start, or leave the phone locked for an hour before it.
   - [ ] Write down whether blocking still started (the screen says it may not: nothing keeps TaskFlow running outside a session). Note the phone make and Android version. Result: `______`
11. Strict mode on, inside a scheduled window: the list, the schedule switch, its days and its times cannot be changed; an override cannot be asked for. Outside the window they can.
   - [ ] Result: `______`
12. An overnight window (22:00 to 06:00) and a window ending at midnight: blocking starts and stops at the right minutes. Change the phone's time zone during a window and reopen the blocker screen.
   - [ ] Result: `______`

### S2. Voice capture (Windows and Android)

Voice input on Android uses sherpa-onnx with a model downloaded on request (P15-F5, F6). Nothing below has run on a phone yet.

1. Android, Settings, Voice input: the switch is off. Turn it on; the page says the model is needed. Press Download the model (41.6 MB): a question names the size and Hugging Face. Agree on Wi-Fi.
   - [ ] Progress moves, Cancel works and leaves "Download cancelled. Nothing was kept."; a second download finishes with "Downloaded and checked". Result: `______`
2. With the model, open quick capture and press Speak.
   - [ ] Android asks for the microphone once. Refuse: the panel says the microphone is off and offers Ask again. Allow: Listening shows a moving level and the words as you speak. Result: `______`
3. Say ten short English tasks ("call the dentist tomorrow at 10").
   - [ ] Note how many come out right, and whether the screen stutters while listening (decoding runs on the UI thread). Result: `______`
4. A phone call or another app taking the microphone during listening; background noise; 8 seconds of silence ("Nothing heard").
   - [ ] Result: `______`
5. Airplane mode: voice input still works. Delete the model: Speak then says the model is not downloaded.
   - [ ] Result: `______`
6. Windows: press Speak in quick capture.
   - [ ] "Voice input is not available" and Type instead work; Settings has no Voice input row. Result: `______`
7. Models for other languages (P16-K7). In Settings, More settings, Voice input, choose each language under Language you speak and download it (Chinese about 24 MB, Spanish about 149 MB, Arabic about 323 MB; each question names the language, the size and huggingface.co with hf-mirror.com).
   - [ ] Each download finishes with "Downloaded and checked"; switching the language shows each model's own state; deleting one leaves the others. Result: `______`
8. Speak ten short tasks in Chinese, Spanish and Arabic with the app in that language (Same as the app).
   - [ ] Note how many come out right per language, the time to load each model, and whether the large Arabic model is slow or runs out of memory on a modest phone. The Spanish model is fp32 only: note its speed. Result: `______`
9. App in Urdu: the page says there is no Urdu model and that English is used.
   - [ ] Result: `______`
10. Decide whether to adopt the community Urdu streaming model (`mahwizzzz/Urdu-Streaming-Zipformer-20M` on Hugging Face, CC BY 4.0, published 2026-10-25, not from the sherpa-onnx project and not reviewed), or wait for an official one.
   - [ ] Decision: `______`

## T. Canvas, graph and task extensions on devices (P7 screens)

Headless tests pass at 360 px, 2x text, light and dark. These need a real device or window.

1. Whiteboard: draw with a finger, then with a pen. Toggle pen mode with a finger down. Pinch zoom. Move, resize, delete and undo elements. Try a board with a few thousand elements and watch for lag.
2. Knowledge graph: open a note linked to hundreds of notes. The neighbourhood view shows at most 400. Check it stays smooth.
3. Mind map: drag a task under a new parent, then Undo. Try to make a cycle and check it is refused.
4. Sprints: start, complete, then reopen a sprint while another is active. Reopen must be refused. Two devices can still both start a sprint (known gap, decision P7-U8).
5. Custom fields: type text in a field and leave the task without tapping elsewhere. The text must be saved.
6. Gallery and Files views: keyboard focus on Windows, TalkBack on Android.
7. The P7 census gaps (T45-a to T45-h in `P7-census.md`: Logbook, Daily note, Saved views, Schedule, Heatmap, Statements, Finance analytics, very large data) are all built since P15; check them on a device in section V.

## U. Arabic, Urdu and Chinese type, and PDF export (P9-T02)

Headless tests pin the fonts and line heights; clipping and device fonts need a real screen. The app has one language today, so a UI in another language is not reachable yet: use a debug build that forces the locale, or check the PDF.

1. Export a task PDF containing an Arabic title and an Urdu title (Export screen, Task list). Open it: letters join and the line reads right to left. Known limits (decision P9-F4): Urdu heh-goal may show in its Arabic shape, marks are not positioned, mixed Arabic and Latin lines follow a simple rule. Say if it is not good enough to print. Result: `______`
2. Same PDF with a Chinese title: it must show `?` and the Export screen must say Chinese could not be drawn. Result: `______`
3. When a non-English language ships: in Arabic and Urdu check that dots and marks above and below letters are not cut off in task rows, chips, buttons and table headers (line heights are starting values, decision P9-F3). Result: `______`
4. On a Windows and an Android device with Chinese support, check Chinese text in a task title and a note draws in a system CJK font and is not boxes. Result: `______`
---

## Release pipelines (P9-T10, P9-T11, P9-T12)

Full list: `docs/release/CHECKLIST.md` section 0. Nothing publishes until these exist.

- [ ] Create the Android keystore yourself, back it up offsite, add secrets `ANDROID_KEYSTORE_BASE64`,
      `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
- [ ] Windows certificate (or signing service) and secrets `MSIX_PFX_BASE64`, `MSIX_PFX_PASSWORD`,
      `MSIX_PUBLISHER` (equal to the certificate subject).
- [ ] Decide where updates are hosted (D-18); set repository variable `RELEASE_BASE_URL` if not GitHub Releases.
- [ ] First dry run: Actions, "Release Windows" and "Release Android", Run workflow on a branch; report any failing step.
- [ ] Review `docs/release/PRIVACY.md` and fill in contact and date.

---

## V. Themes and the P15 screens on devices (P14-T01, P15-T12)

Headless: every screen built in P12, P13 and P15 is drawn in all eight themes, light and dark, at 360 px with 2x text, with no layout error and with text contrast and labelled tap targets checked (`apps/taskflow/test/theme/`); the five key routes also pass the three accessibility guidelines and the overflow check per theme. Rendered candidates: `docs/screenshots/p14/` (Grove, Etch and Tidewater, desktop and phone). Nobody has looked at a theme on a real screen yet.

1. Settings, Appearance: pick each theme in turn (Grove, Alpine Ledger, Velvet Graphite, Ember Moss, Kiln, Etch, Tidewater, Classic), in light and in dark.
   - [ ] The change is immediate; headings use the theme's font (Newsreader, Fraunces, Sora, Tinos); nothing looks broken. Note any theme you dislike. Result: `______`
2. In each theme open Today (Balanced and Full dashboard), Tasks, Calendar, Finance and the Year heatmap.
   - [ ] Text is readable in sunlight and at night; the signal colour (Grove tangerine, Etch ember) appears only on the today label, the now line, in-progress, high priority. Result: `______`
3. Money in Rupees in Grove, Kiln and Etch (the rupee signs come from a small symbol font, `TfSymbols`).
   - [ ] No empty boxes in amounts. Result: `______`
4. Phone at the largest system font, Etch and Kiln (the widest fonts): Today, the Logbook, the Schedule, Statements, Saved views (Tasks, menu, Saved views), the onboarding look step.
   - [ ] Nothing is cut off; every button can be reached. Result: `______`
5. The guided tour (Settings, Help, Take the guided tour) on a phone and a PC in a dark theme.
   - [ ] The highlight and the bubble are easy to see; taps still reach the app. Result: `______`
6. Approve or reject the screenshot candidates in `docs/screenshots/p14/` (and P12's in `docs/screenshots/p12/`) so goldens can be made.
   - [ ] Decision: `______`

## Before v1

Owner-only items. Nothing here can be done by an agent. Evidence for the rest is in `docs/handoff/P9-ship-report.md`.

- [ ] **Native-speaker review** of Urdu, Chinese, Arabic and Spanish (all machine translated, 5,986 keys each): `docs/i18n/review-ur.md`, `review-zh.md`, `review-ar.md`, `review-es.md`, with the glossaries beside them.
- [ ] **Android keystore.** Create it yourself, back it up in two places, add secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
- [ ] **Windows certificate** (or signing service) and secrets `MSIX_PFX_BASE64`, `MSIX_PFX_PASSWORD`, `MSIX_PUBLISHER` (equal to the certificate subject; decide it once).
- [ ] **GitHub Actions billing.** Jobs fail in 2 seconds with no runner. Until it is fixed no workflow (CI, nightly sync, release) has ever run.
- [ ] **Golden test approval.** Goldens are not built: decide the approval flow, then generate and approve the candidates.
- [ ] **Narrator and TalkBack manual passes** with `docs/a11y/manual-checklist.md` (on the accessibility branch).
- [ ] **Real-device sync across 3 devices** (section on P2 sync above), including the 3 sync decisions in STATUS.
- [ ] **Install and update runs:** install the MSIX and the APK, then update over the previous release (App Installer offers the update; the pre-update backup appears).
- [ ] **Device checks still open:** reminders with the app closed, Android foreground service, Chinese fonts, Arabic and Urdu mark clipping (section U), FTS search, notes editor on Android.
- [ ] **Release dry run** (Actions, "Release Windows" and "Release Android"), then fill in `docs/release/PRIVACY.md` and decide where updates are hosted (D-18).
- [ ] **Publish `version.json` with each GitHub release** (P15-F3): an asset named exactly `version.json` with `version`, `build`, `notes`, `page`, and `android` / `windows` entries (https `url`, `sha256` from `sha256sum`, `size`). Then on a phone and a PC: About, Check for updates shows the new version; Get the update opens the file in the browser and installs over the old one; with Wi-Fi off it says the page could not be reached.
- [x] ~~Tell me which census gaps you want~~: you asked for all of them; all are built (P15, see `P7-census.md`, "State after P15").
- [ ] **Voice capture on a real Android phone** (section S2): download the model, the microphone prompt, ten spoken tasks, airplane mode. Nothing of the native engine has run anywhere yet.
- [ ] **Distraction blocker on a real Android phone** (section S1): the two permissions, a blocked app covered within a second, overrides, strict mode, screen off. The Kotlin side has not been built into an APK and run.
- [ ] **Voice models for other languages:** Chinese, Spanish and Arabic models are in the catalogue (P16-K7), pinned and checked by download here, not yet run on a phone (section S2, steps 7 to 9). Urdu has no sherpa-onnx streaming model; decide about the community one (section S2, step 10).
- [ ] **Themes on devices** (section V): each of the eight themes on a phone and a PC, light and dark.
