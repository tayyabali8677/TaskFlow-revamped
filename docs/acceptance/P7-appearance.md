# Acceptance: Settings hub and Appearance (P7-T35, S-84, S-85)

Ten minutes, on one device. Automated parts are in `test/features/settings/` and `test/core/appearance_test.dart`.

1. Open Settings. Expect rows under Appearance, Notifications, Planning, Sync and Data and backup, each with its current value. (Automated.)
2. Type "dark" in the search box. Only the Appearance row stays. Type "zebra": a "No setting matches" message with a button that shows all rows again. (Automated.)
3. Open Appearance. Choose Dark, then Compact, then 130%. Each applies the moment it is chosen. Restart TaskFlow: all three are still in force. (Applying is automated; the restart is manual.)
4. Pick the Blue swatch. Buttons and highlights turn blue in light and dark. Type `#FFFF00` in the custom field: a line says it was adjusted, and text on the accent stays readable. (Contrast maths automated; the look is manual.)
5. Type `#12`: an error under the field, nothing applied.
6. Press Reset to defaults. Everything returns, a toast says so, and a restart keeps the defaults. (Automated except the restart.)
7. Tab through the page with the keyboard: Back, the theme control (arrows then Enter), density, text size, every swatch, the custom field, Reset. (Automated.)
8. Phone: the same page at 360 px wide with the system text size at maximum has no clipped text and every swatch is a 48 px target. (Automated at 2x; a real device is manual.)
9. From the hub open Notification settings and Energy zones. Both open. (Automated.)
