# Acceptance: Notification settings and Energy zones reached from Settings (P7-T37, S-87, S-88)

Both screens were built earlier (`settings/notifications`, `plan/energy`); this task only checks that the Settings hub links to them. Nothing new was built, and ST-06 (notification permission denied) is shown by the existing permission banners on Notification settings.

1. Settings, Notifications, Notification settings opens S-87. (Automated: `test/features/settings/settings_hub_test.dart`.)
2. Settings, Notifications, Reminders opens the reminders list. (Automated.)
3. Settings, Planning, Energy zones opens the energy editor at `/plan/energy`. (Automated.)
4. In the hub's search box, "quiet hours" leaves the two Notifications rows; "energy" leaves Energy zones. (Automated for the first; the second is by hand.)
5. Delivery states (permission denied, exact alarms off, Focus Assist) need a real device and are listed in the P1 device checklist.
