# Release checklist

For every tagged release (`vX.Y.Z`). Tick in the release PR description, not in this file.
Pipelines: `.github/workflows/release-windows.yml` (MSIX) and `release-android.yml` (APK).

## 0. One-time owner setup (blocks any real release, D-19)

Without these the workflows still run, but only produce **unsigned or test-signed
artifacts that are never published**.

- [ ] Android upload/release keystore created by the owner (not by an agent, not committed).
      **Back it up offsite (two places).** Losing it means installed phones can never update.
- [ ] Repository (or Environment) secrets, named exactly:
      `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`
      (`base64 -w0 upload-keystore.jks`).
- [ ] Windows code-signing certificate (PFX) or a trusted-signing service, and secrets
      `MSIX_PFX_BASE64`, `MSIX_PFX_PASSWORD`, `MSIX_PUBLISHER`.
      `MSIX_PUBLISHER` must equal the certificate Subject exactly (the workflow compares them).
      Changing the publisher later makes Windows treat the app as a different app: users must
      uninstall first and the local data stays in the old package's folder. Decide it once.
- [ ] Where updates are hosted (D-18). Default is GitHub Releases. If it is too slow from China,
      set the repository variable `RELEASE_BASE_URL` to a mirror directory URL and copy the
      three Windows files and `version.json` there after each release.
- [ ] Without a paid certificate, the owner's own PCs can trust a self-signed certificate once
      (add the `.cer` to Trusted People). Public distribution needs a real certificate or the Store (D-13).

## 1. Before tagging

- [ ] `main` is green: CI workflow, including goldens approved by the owner and enforced, and the accessibility checklist.
- [ ] Migration verification report (P8-T06) was dropped with P8 (old app retired). If this release
      changes the schema, instead run the backup and restore round trip on a copy of real data
      (Settings, Data and backup) and confirm the pre-update copy appears (see 4).
- [ ] `CHANGELOG.md` `[Unreleased]` describes the release; schema changes are under **Data**.
- [ ] `dart tool/release.dart bump patch|minor|major` (or an explicit `X.Y.Z`). It rewrites the
      pubspec `version: X.Y.Z+CODE`, `msix_version: X.Y.Z.0` and the changelog together. Review the diff.
- [ ] Commit the bump on `main` through the normal review.
- [ ] Owner secrets present (section 0). A missing secret does not fail the build, it silently
      downgrades it to unsigned: check the run log for the `UNSIGNED` warning.

## 2. Tag

- [ ] `dart tool/release.dart tag` creates the local annotated tag (clean tree, versions consistent).
- [ ] `git push origin vX.Y.Z` (the tag push starts both workflows). Tag only after the bump commit is on `main`.

## 3. After the workflows finish

- [ ] Both workflow runs green; the "GMS-free gate", "Permission audit" and "Check signing identity" steps passed
      (a new permission fails until it is added to `tool/android_permissions_allowed.txt` in a reviewed change).
- [ ] The release page lists: per-ABI APKs, universal APK, Android symbols zip, `SHA256SUMS-android.txt`,
      `TaskFlow-X.Y.Z.0-x64.msix`, `TaskFlow.appinstaller`, `SHA256SUMS-windows.txt`. No file name contains `UNSIGNED` or `SELFSIGNED`.
- [ ] Verify one checksum by hand: `sha256sum -c SHA256SUMS-android.txt --ignore-missing`.
- [ ] Emulator smoke job: screenshot artifact shows the app past the splash.
- [ ] Real devices (owner): install over the previous release on a phone and on a PC; the app opens,
      data is intact, reminders still fire. OEM install prompts, battery optimisation and the focus
      foreground service on the target phone are device-only checks.
- [ ] Windows update path: with the previous version installed from the `.appinstaller`, publish the
      new one and confirm App Installer offers the update on next launch.

## 4. Update safety (what the app does)

On the first launch after an update that raises the database schema version, the app copies the
database (and its write-ahead log) to `pre-update-backups/` inside its support folder before
migrating. The newest 3 copies are kept. A failed copy never blocks start-up.
Windows (MSIX): `%LOCALAPPDATA%\Packages\<package family>\LocalCache\Roaming\...` or the
virtualised app-support folder; Android: the app's private files folder (not reachable without
the in-app export or `adb run-as` on a debug build). The in-app backup (Settings, Data and
backup) remains the user-facing copy; the pre-update copy is the safety net behind it.

## 5. Rollback

See `ROLLBACK.md`. Short version: keep the previous release assets, never delete them; a downgrade
needs a restore because the app refuses a database from a newer schema.

## 6. Not automated yet

- Third-party licence bundle generation (`flutter pub` licence registry is shown in-app by Flutter's
  licence page; a generated bundle file is not built).
- In-app "check for updates" (S-96) and `version.json`: the `.appinstaller` covers Windows; Android
  needs the in-app checker, which is a separate task.
- Play Store (P9-T13) stays off unless D-13 flips.
