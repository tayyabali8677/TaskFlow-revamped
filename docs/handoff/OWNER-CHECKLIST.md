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

## Notes

- The CI `flutter build apk --debug` step, the Gradle half of `check_no_gms.sh` and
  the APK upload have never run anywhere. Treat a first failure there as expected
  and send the log.
- Notification ids 9001 and 9002 belong to the spike screen; real reminders must
  not reuse them.
