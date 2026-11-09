# Changelog

All notable changes to TaskFlow. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versions are `X.Y.Z` (minor and patch below 100), tags are `vX.Y.Z`.

Write notes under `[Unreleased]` as you merge. `dart tool/release.dart bump ...`
moves them under the new version heading and refuses to run if that section is
empty. The release workflows publish the section for the tag as the release notes.

Headings to use: Added, Changed, Fixed, Removed, Security, and **Data** for
anything that changes the database schema (these releases make a pre-update
copy of the database on first launch; say so).

## [Unreleased]

## [0.1.0] - 2026-11-09

### Added
- First release candidate of the rebuilt TaskFlow for Windows (MSIX) and Android (APK).
- Release pipelines: tag-triggered MSIX and APK builds with checksums, an
  App Installer update path for Windows, and gates for Google Play Services,
  Android permissions and MSIX identity.

### Data
- Before the first launch after an update that changes the database schema, the
  app copies the database to `pre-update-backups/` in its support folder
  (newest 3 kept).
