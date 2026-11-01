# Spike P0-T27: Android local notification

Status: **code written, compiled and unit-tested; not run on a device.** The
authoring container has no Android SDK and no phone. Everything under "Unverified"
below is a claim from plugin source and Android documentation, to be confirmed by
the owner script in `docs/handoff/OWNER-CHECKLIST.md`.

## Decision

Use `flutter_local_notifications` **22.3.3** (exact pin) behind the
`NotificationScheduler` interface (`apps/taskflow/lib/src/notifications/`).
Reminders are one-shot alarms held by Android's `AlarmManager`; there is no push
service, no FCM and no Google Play Services (ROADMAP section 4, China).

| Question | Answer | Basis |
|---|---|---|
| Does it need Play Services or Firebase? | No. Native deps are `androidx.core`, `androidx.media`, `gson`, `desugar_jdk_libs` only. | Plugin's `android/build.gradle`, read from the pub archive. `tool/check_no_gms.sh` checks the resolved Dart lock now and the Gradle graph in CI. |
| Fires while the app is swiped away? | Yes, expected: the alarm belongs to the OS, the receiver (`ScheduledNotificationReceiver`) is declared in the manifest. | Plugin design. **Unverified on device.** |
| Survives reboot? | Yes, expected: `ScheduledNotificationBootReceiver` reschedules on `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED` and the OEM quick-boot actions. | Manifest entries added. **Unverified.** |
| Time zone handling | One-shot reminders are passed as UTC instants (`TZDateTime.from(when, tz.UTC)`), so no timezone database and no device-zone lookup is involved. Test proves `Asia/Shanghai` (+8) and `Asia/Karachi` (+5) resolve and that the instant is preserved. | `notification_scheduler_test.dart` |

### Deviation from the plan: no `flutter_timezone`

The plan asked to confirm a local-zone package. A one-shot alarm is an absolute
instant, so the device zone is irrelevant and the extra native plugin is not
needed. It is needed when P1 adds recurring reminders ("every day at 08:00 local"),
which use `matchDateTimeComponents`. Add `flutter_timezone` (5.1.1 is current) in
that task and call `tz.setLocalLocation`.

## Exact alarms (Android 12+)

Choice: declare **`SCHEDULE_EXACT_ALARM`**, request it through
`requestExactAlarmsPermission()`, and **fall back to
`AndroidScheduleMode.inexactAllowWhileIdle`** when it is not granted.

* `USE_EXACT_ALARM` was rejected. It is granted automatically and cannot be
  revoked, but Google Play policy restricts it to alarm-clock and calendar apps.
  P0 is sideloaded so the policy does not bite today, but a task reminder app
  would be a stretch to defend if the app ever goes to a store.
* On Android 14+ `SCHEDULE_EXACT_ALARM` is **denied by default** for new installs.
  Until the owner grants it ("Alarms & reminders" in system settings) reminders
  still fire but may be late by minutes. The spike screen does not show which mode
  was used; the owner script asks the owner to observe lateness. A visible
  "exact / approximate" indicator belongs in the real reminder settings (P1).
* `exactAllowWhileIdle` is used when granted so reminders fire in Doze.

## API-level matrix (from documentation, unverified)

| Android | Runtime notification permission | Exact alarms | Notes |
|---|---|---|---|
| 8-12 (API 26-32) | none | allowed | Channel required (created at init). |
| 13 (API 33) | `POST_NOTIFICATIONS` dialog | `SCHEDULE_EXACT_ALARM` granted by default | Dialog appears on first `requestPermission`. |
| 14+ (API 34+) | same | denied by default, user must allow | Fallback to inexact applies. |
| 7 (API 24-25) | none | allowed | No channels; plugin `minSdk` is 24. The app's `minSdk` is Flutter's default; check the built APK's manifest. |

## Chinese OEM ROMs (the primary user is in China)

Xiaomi (MIUI/HyperOS), Huawei (EMUI/HarmonyOS), OPPO/Realme (ColorOS), vivo
(OriginOS) and OnePlus (OxygenOS) kill background apps and may cancel pending
alarms when the user swipes the app away or the battery manager "optimises" it.
This is outside our control. Expected required user steps, to be recorded by the
owner for the real device:

1. Allow notifications for TaskFlow (the system dialog).
2. Allow "Alarms & reminders" (Android 14+).
3. Battery: set TaskFlow to "No restrictions" / "Allow background activity".
4. Autostart: enable (Xiaomi, Huawei, OPPO, vivo).
5. Lock the app in the recents list on ROMs that clear everything on swipe.

If reminders fail with the app swiped away on the owner's phone but work with it
in the background, that is this class of problem and the checklist asks the owner
to say which of steps 3 to 5 fixed it. It is an Android-wide limitation, not a
reason to add a push service (none works from inside China anyway).

## What was built

* `notification_scheduler.dart`: `NotificationScheduler` (initialize,
  requestPermission, scheduleOnce, cancel, pendingIds, launchActivation,
  activations), `NotificationActivation`, `ReminderAction`, shared validation.
* `fake_notification_scheduler.dart`: in-memory fake with a controllable clock.
* `android_notification_scheduler.dart`: the plugin implementation, one channel
  `reminders` (importance high, category reminder), optional action buttons.
* `notification_link.dart`: `taskflow://task/<id>[?action=...]` to a router
  location, shared with Windows.
* `notification_activation_listener.dart`: initialises at every launch and routes
  taps (cold-start tap and tap while running) with `go_router`.
* Hidden screen `Settings > About > long-press the version row`, with: request
  permission, remind in 10 s, remind in 2 min, cancel, and a line showing the last
  activation.
* Manifest: `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`,
  the three plugin receivers. Gradle: core library desugaring (`desugar_jdk_libs`
  2.1.4), required by the plugin.

## Unverified (needs CI and a phone)

* The APK builds at all. The manifest receivers, the AGP 9.1 `isCoreLibraryDesugaringEnabled`
  property under `android.newDsl=false`, and the plugin's own `compileSdk 36`
  against the app are untested. First CI `app` job run is the check.
* A notification appears with the app swiped away, with buttons, and a tap opens
  the app on the linked location.
* The deep link target `/tasks/<id>` has no route yet (task detail is P1), so the
  tap lands on the router's "Page not found" screen showing the location. That is
  the expected spike result.
* Reminders after reboot; behaviour on the owner's OEM ROM.
* Whether `@mipmap/ic_launcher` renders acceptably as the small status-bar icon
  (Android wants a monochrome glyph; the launcher icon may show as a grey square).
  A proper `ic_stat_taskflow` drawable is a polish item.

## P1 follow-ups

* Reschedule on `AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED`.
  When the user grants or revokes "Alarms & reminders", alarms set in the other
  mode keep their old precision. Add a receiver that re-plans all pending
  reminders (inexact to exact on grant; the system drops exact alarms on revoke).
* Spike-only ids 9001 and 9002 (and payloads `taskflow://task/spike-<id>`) are
  reserved for the notification check. Real reminder ids must avoid that range.
