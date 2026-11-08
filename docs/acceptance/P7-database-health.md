# Acceptance: Database health, About and system states (P7-T43, S-95, S-96, ST-04, ST-05, ST-07)

Fifteen minutes. Automated parts are in `packages/tf_data/test/database_health_test.dart` and `apps/taskflow/test/features/settings/{health,about}/`, `test/bootstrap/` and `test/core/errors/`.

## Database health

1. Settings, Database health. Expect the database version, the file size, and a list of groups with item counts (never table names). A deleted item that is still kept for sync is counted on its own line. (Automated.)
2. Press Run the check. A bar shows "Checking, step n of N" moving forward; the result is "No problems were found." (Automated with a fake runner; the timing on a large database is manual.)
3. Before any check, "Compact now" is disabled and says "Run the check first." After a clean check it asks for confirmation, compacts and says so. It is disabled while a backup, import or restore is running, and after a check that found problems. (Automated.)
4. Back up now makes a backup and shows a toast; the date line updates. (Automated.)
5. Make the counts fail (the automated test overrides the provider): only that block shows a plain message with Try again; the rest of the page works. (Automated.)

## About

6. Settings, About TaskFlow shows version, build, platform and database version. Updates says how updates arrive on this platform and the check button is disabled with a reason. View licences opens the licence page. Copy diagnostics puts four lines on the clipboard. (Automated, clipboard faked.)
7. Long-press the About row in the hub: the notification check opens (decision D16). (Manual.)

## System states

8. ST-04: start the app with a database that needs migrating (an older backup file in place). A screen says "Preparing your data" with a moving bar. It has no step count: opening a file reports none. (Automated: the screen and the gate; the real migration is manual.)
9. ST-05: with the app closed, replace `taskflow.sqlite` in the app-support folder with any non-database file and start it. The recovery screen says the file cannot be read, counts the backups it found, and offers Restore from a backup, Start with an empty database (both ask first and set the damaged file aside as `taskflow.sqlite.damaged-<time>`; nothing is deleted) and Try again. No SQLite text is shown. (Automated with a real damaged file; the click-through on a device is manual.)
10. ST-07: fill the device's storage, then make any change. A notice "Changes cannot be saved" appears at the top of every screen with Check again and Database health. After freeing space, Check again makes a real write and the notice goes. (Automated with a faked store; filling a real disk is manual.)
11. ST-06 (notification permission denied) was already built with Notification settings and is covered by its own tests.
