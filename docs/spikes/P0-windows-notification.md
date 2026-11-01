# Spike P0-T28: Windows toast while the app is closed

Status: **code written, compiled on Linux and unit-tested for the Dart parts; never
run on Windows.** No Windows host or MSIX tooling exists in the authoring
container. The decision below is made from the plugin's source (read in full for
`flutter_local_notifications_windows` 3.1.1) and Microsoft documentation. The
three behaviours the plan requires proof of are **claims until the owner runs the
checklist**: scheduled toast fires with the app closed, action buttons, deep link
back into the app.

## Decision

Use **`flutter_local_notifications` 22.3.3**, which pulls in
`flutter_local_notifications_windows` 3.1.1, behind the same
`NotificationScheduler` interface as Android
(`windows_notification_scheduler.dart`). No native wrapper in P0.

Why this can work while the app is closed: the Windows plugin's native layer calls
`ToastNotifier.AddToSchedule(ScheduledToastNotification)` (`src/ffi_api.cpp`). The
toast is then held by the Windows shell, not by our process. Buttons are real
toast `<action>` elements. Activation uses a COM class registered in the registry
under the configured GUID (`src/plugin.cpp`); when the user clicks a toast and the
app is not running, Windows starts the executable through that COM registration
and the plugin delivers the click as launch details.

### Decision table

| Option | Scheduled while closed | Action buttons | Activation / deep link | Package identity needed | Cost | Verdict |
|---|---|---|---|---|---|---|
| **`flutter_local_notifications` Windows 3.1.1 (chosen)** | Yes, `zonedSchedule` uses `ScheduledToastNotification` | Yes, `WindowsAction` (max 5) | Yes, COM activator, payload / button arguments in `NotificationResponse`; `getNotificationAppLaunchDetails` for cold start | No for schedule/show (registers an AUMID in the registry). **Yes for `cancel` and `getActiveNotifications`**: README states `cancel` does nothing unpackaged. | Already a dependency of the Android path; one code path | Chosen. Package with MSIX (T30) for cancel to work. |
| `local_notifier` 0.1.6 | No scheduling API (shows immediately only); last release April 2024 | Limited | Limited | No | Would need our own timer, which dies with the process | Rejected: cannot fire while closed. |
| WinRT through `win32` / raw FFI | Possible | Possible | Possible | Same constraints | Re-implements what the plugin already wraps, plus COM activation server | Rejected for P0: duplicates a maintained plugin. Fallback if it proves unreliable. |
| Own native MSIX wrapper (C++/WinRT plugin, or background task) | Possible | Possible | Possible | Yes | Highest: native build, signing, testing on Windows only | Not needed unless the owner test fails; then a **P1 task**, not a P0 patch. |

### Limitations recorded from the plugin README and source

* `periodicallyShow` throws `UnsupportedError`: Windows has no repeating toasts.
  Recurring reminders must be scheduled as a rolling window of one-shots (the app
  re-plans on launch and daily). Matters for P1; the abstraction already only
  exposes `scheduleOnce`.
* `cancel` and `pendingNotificationRequests` need package identity. Unpackaged
  (`flutter run -d windows`): scheduled toasts appear, `cancel` is a no-op, so the
  spike's Cancel button will not stop one. Test cancel only from the installed MSIX.
* Scheduling in the past throws `ArgumentError`; `validateSchedule` rejects it
  first, identically on both platforms.
* A button press and a body tap both return their string in
  `NotificationResponse.payload`; `actionId` is the same string, not a short id.
  `WindowsNotificationScheduler.activationFromResponse` therefore encodes the
  action in the arguments: the reminder link plus `?action=<id>`. Unit tested.

## Deep link

Payload and button arguments are `taskflow://task/<id>` (and `?action=done`).
`NotificationLink.tryParse` maps them to `/tasks/<id>`, and
`NotificationActivationListener` calls `GoRouter.go`. Unit and widget tested with
the fake. `/tasks/<id>` has no route yet (task detail is P1), so the visible result
is the "Page not found" screen naming `/tasks/spike-9001`, which proves the link
arrived. Link parsing is in Dart, so it cannot be affected by the Windows layer.

## Package identity, AUMID and registration

* **Installed MSIX (target):** the app has identity from its manifest; toasts are
  attributed to the package. Identity name per D1: `TayyabAli.TaskFlow`. The MSIX is
  produced by P0-T30: `msix_config` in `apps/taskflow/pubspec.yaml` (with a
  `toast_activator` entry using the same CLSID as the code) and the `windows-msix`
  CI job. Never built on Windows yet; the first CI run verifies it.
* **Unpackaged (`flutter run`, a loose release folder):** works for schedule and
  show only. The plugin writes
  `HKCU\Software\Classes\AppUserModelId\TayyabAli.TaskFlow` and a COM class under
  `HKCU` for the GUID `b3d1c7a4-6f0e-4c52-9a1b-7e5d2f8a4c10` the first time it
  initialises, so the shell can attribute and launch the app. Delete those keys to
  reset. The toast header shows the registered name and icon only after that
  initial run.
* The GUID is fixed in code. Changing it orphans toasts already scheduled by an
  earlier build.

## Unverified (everything that matters)

1. A scheduled toast appears with the process fully closed (Task Manager shows no
   `taskflow.exe`).
2. Buttons render, and pressing one launches the app (cold) with the arguments.
3. Cold-start click is delivered via `getNotificationAppLaunchDetails`, and a click
   while running via the callback. The listener handles both; the plugin sets
   `_details` only on the callback, so a cold start relies on the callback firing
   after `initialize`. If it does not, the handler needs the launch arguments from
   the process command line, a native change.
4. Do Focus Assist / Do Not Disturb suppress it (expected: yes, then it lands in
   Action Center).
5. `cancel` from an installed MSIX.
6. Windows 10 vs 11 differences. Test on the owner's machine only.

If 1 or 3 fails, the record must be amended with "plugin cannot do this" and the
native wrapper proposed as a P1 task. Do not work around it in Dart.
