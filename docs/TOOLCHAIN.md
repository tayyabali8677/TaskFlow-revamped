# Toolchain

Pinned 2026-11-01 (P0-T00). CI uses the same Flutter version via
`subosito/flutter-action` `flutter-version`, so local and CI results agree.

| Tool | Version |
|---|---|
| Flutter | 3.47.9 (stable, framework revision c197ca5199) |
| Dart | 3.13.7 |
| DevTools | 2.60.0 |

Dart-only packages (`tf_domain`, `tf_data`) use `dart-lang/setup-dart` with
`sdk: stable`; the Flutter-bundled Dart above is the reference.

## Baseline (before P0 Group B)

| Package | Result |
|---|---|
| `tf_domain` (`dart test`) | 289 passed |
| `tf_data` (`dart test`) | 102 passed |
| `tf_ui` (`flutter test`, `flutter analyze --fatal-infos`) | 35 passed, analyzer clean |

## Android SDK

`ANDROID_HOME` is not set in the headless build container and no Android SDK is
installed, so `flutter build apk` cannot run there. APK success is verified only
in CI.
