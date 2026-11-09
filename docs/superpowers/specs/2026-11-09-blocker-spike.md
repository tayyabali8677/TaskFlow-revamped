# Distraction blocker feasibility (P7-T02)

Status: agent-approved (owner absent), review on return.
Date: 2026-11-09. Kind: desk study. No device was available, so nothing below
was run on a phone or a PC; every "works" is what the platform documents, every
"unproven" is what the owner checks with `docs/handoff/OWNER-CHECKLIST.md`
section S. The throwaway harness the plan asks for (`spikes/blocker/`) was not
built: without a device it would prove only that it compiles. The decision
below does not depend on it.

References: `01-SCREEN-INVENTORY.md` S-50, `00-STAGE-A-DECISIONS.md` 2.1.2
item 1, `RM` section 4 (China: no Google services, a user VPN is likely).

## Decision

1. **What ships now, on every platform: the focus lock.** This is the old app's
   whole feature (a `beforeunload` warning while a session runs) and needs no
   permission. While a focus session runs, Android back and a window-close
   request ask "stay or leave anyway". It is real and testable headless.
2. **A blocklist and the screen around it ship, behind a platform interface.**
   The interface reports what the build can enforce. This build ships the
   `Unavailable` implementation: it enforces nothing, and the screen says so in
   words ("Blocking apps is not available in this build") instead of showing a
   switch that does nothing. The blocklist can still be edited and is kept, so
   the day an enforcing implementation is added the person's list is already
   there.
3. **No claim of blocking is made anywhere** until a device run proves a row of
   the matrices below. Strict mode is app-internal only: it locks the
   blocklist's edit controls during a session, and the screen says exactly that.
4. **Websites are never promised.** No platform below blocks a website
   reliably from this app. Site patterns are stored and matched (so a future
   enforcing build can use them), and the screen says "cannot block websites".

## Android (sideloaded APK, no Play policy, no Google services)

| Approach | What it can do | Needs | Problems | Verdict |
|---|---|---|---|---|
| A. `UsageStatsManager` foreground polling | Learns which app is in front, about once a second | Usage access (special permission, a Settings page the person must open); a foreground service so the poll survives | OEM ROMs (MIUI, ColorOS, Funtouch) kill background work; polling lags a second or two, so the blocked app flashes first; it can only *detect*, something else has to cover it | Detection half of a working design |
| B. `AccessibilityService` | Window-change events the moment an app opens; can send the user home (`GLOBAL_ACTION_HOME`) or show a block screen | Accessibility permission (a Settings page with a scary warning) | Works sideloaded. Reading a URL from a browser address bar is per-browser and breaks on each browser update, so websites stay unproven. Play would reject it; a sideloaded APK may use it | Best single mechanism for apps; device run needed |
| C. `SYSTEM_ALERT_WINDOW` overlay | Draws a "return to focus" screen over the blocked app | Draw-over-apps permission | Android 10+ blocks starting an activity from the background, so the overlay (or B) is the usual way to show anything | Presentation half; pair with A or B |
| D. Local `VpnService` DNS sinkhole | Blocks websites system-wide | VPN consent dialog | **Conflicts with the user's own VPN** (likely in China): Android allows one VPN at a time, so blocking would switch the person's VPN off | **Rejected by default** |
| E. Device owner / lock-task | Hard kiosk | Factory-reset provisioning | Not a consumer feature | Rejected |

Permission flow an enforcing build needs: Usage access (A), Accessibility (B),
Draw over apps (C), each opened through a deep link to the system page and
re-checked when the app resumes, because the person leaves the app to grant it.
Recommended future combination: **B + C** (instant detect and a block screen),
with A as the fallback when the person refuses accessibility.

What a device run must show (owner, checklist section S1): which of A, B, C the
phone's ROM allows, whether the service survives the screen turning off for ten
minutes, and the delay before a blocked app is covered.

## Windows (MSIX-packaged build, not `flutter run`)

| Approach | What it can do | Problems | Verdict |
|---|---|---|---|
| Poll `GetForegroundWindow` + `QueryFullProcessImageNameW` through `package:win32` FFI, then minimise (`ShowWindow(SW_MINIMIZE)`) | Detects and covers a blocked program, same user | Must be run inside the MSIX container (the package declares `runFullTrust`, so desktop APIs should work; confirm on an install); a minimised window is one click from coming back | Plausible; device run needed |
| `TerminateProcess` on the blocked program | Hard stop | Destroys unsaved work in someone else's program; too aggressive to be a default | Rejected as default; maybe an opt-in later |
| Websites through the hosts file | Would block sites | Needs elevation, and under MSIX file-system virtualisation the write lands in a private copy that the system resolver never reads | **Not feasible** |
| Browser tab title match on the foreground window, then minimise | Crude site blocking while the browser is in front | Title text only; false matches; localised titles | Best effort at most; not promised |

## What the interface reports

`BlockerCapabilities` (pure Dart, `tf_domain`): `appBlocking`, `websiteBlocking`,
`strictMode`, `needsPermission` (a list of Usage access, Accessibility, Draw
over apps), and a `reason` code for the screen. The shipped build returns all
false and reason `notInThisBuild`. The screen derives every sentence from these
fields, so a future enforcing implementation changes the words by changing the
values, not the screen.

## Open items for the owner

- Run section S1 of the checklist on the real phone and PC and record which
  rows pass. Until then this spike stays "done pending device".
- Decide whether an enforcing implementation is wanted at all, given that it
  needs two scary permissions on Android. The focus lock alone matches what the
  old app did.
