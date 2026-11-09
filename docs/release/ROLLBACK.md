# Rollback notes

TaskFlow keeps its data in one SQLite file. A newer build may migrate that file to a newer
schema, and an older build **refuses** to open a file from a newer schema (so it cannot
corrupt it). That shapes every rollback.

## Rules

1. **Never delete old release assets.** Keep every `TaskFlow-*.apk` and `.msix` of earlier tags.
   The release workflows only add files (`--clobber` replaces same-named files of the same tag).
2. **Do not re-tag.** A broken `vX.Y.Z` is fixed by `vX.Y.(Z+1)`. Android's version code only
   goes up, so a lower code cannot be installed over a higher one. Delete the bad release's
   *notes* (edit them to say "withdrawn, use vX.Y.Z+1"), not its tag.
3. Withdrawing a release: edit its GitHub release to "pre-release" and repoint
   `TaskFlow.appinstaller` (and the mirror, if any) to the previous good MSIX **with a version
   number greater than the broken one is not needed**: App Installer only moves forward, so
   the fix is a new higher version, not a pointer to an older package.

## If the release did not change the schema

Install the previous APK/MSIX over the current one:

- Android: Android refuses a lower versionCode, so uninstall is required, which **deletes the
  app's data**. Export a backup first (Settings, Data and backup, then copy it off the phone), uninstall,
  install the old APK, restore. Prefer shipping a fixed higher version instead.
- Windows: `Remove-AppxPackage` the new one, `Add-AppxPackage` the old one (same publisher
  required). Data survives an uninstall only if the user chose to keep it; take a backup first.

## If the release changed the schema (a "Data" entry in the changelog)

The old build will not open the migrated file. Two ways back:

1. **Restore the app's own backup** taken before the update (Settings, Data and backup, the
   automatic daily copy, or a manual one) into the old build. Backups carry their schema
   version, and an older app refuses a newer backup, so the backup must predate the update.
2. **Use the pre-update copy**: close the app, find `pre-update-backups/taskflow-vN-to-vM-<UTC time>.sqlite`
   (and its `-wal` if present) in the app's support folder, and copy it over `taskflow.sqlite`
   (delete the stale `taskflow.sqlite-wal` and `-shm` next to it first). Then start the old build.
   Anything written after the update is lost; that is the cost of a downgrade.
   After restoring, delete `schema_version.marker` as well, so the app re-evaluates on its next launch.

Prefer fixing forward unless the new build loses or corrupts data.

## Signing key problems

- Lost Android keystore: installed phones cannot be updated by a new key. The only route is
  uninstall and reinstall (after an in-app backup). Hence the offsite backup in `CHECKLIST.md`.
- Windows publisher/certificate changed: same, the package identity no longer matches. Users
  uninstall the old package and install the new one.
