#!/usr/bin/env bash
# Proves the Android app has no dependency on Google Play Services or Firebase
# (docs/ROADMAP.md section 4: the primary user is in China, all reminders are
# local notifications).
#
# Two layers:
#   1. Dart layer (runs anywhere `flutter pub get` has run): no package in the
#      resolved lock file is a Firebase / Play Services / FCM plugin.
#   2. Gradle layer (needs the Android SDK, so CI only): the resolved Android
#      dependency graph of the app contains no com.google.android.gms,
#      com.google.firebase or com.google.android.play artifact.
#      `flutter build apk --debug` must have run first so that android/gradlew
#      exists (flutter generates the wrapper on first build).
#
# Usage: tool/check_no_gms.sh [path/to/apps/taskflow]
#   SKIP_GRADLE=1  run only the Dart layer (local, no Android SDK).
set -euo pipefail

app="${1:-apps/taskflow}"
fail=0

lock="$app/pubspec.lock"
if [[ ! -f "$lock" ]]; then
  echo "check_no_gms: $lock missing; run 'flutter pub get' first" >&2
  exit 2
fi
if grep -nE '^  (firebase[a-z_]*|google_mobile_ads|google_sign_in[a-z_]*|google_api_availability|push|huawei_[a-z_]+|in_app_update|in_app_review):' "$lock"; then
  echo "check_no_gms: forbidden Dart package in $lock" >&2
  fail=1
else
  echo "check_no_gms: Dart layer clean ($lock)"
fi

if [[ "${SKIP_GRADLE:-0}" == "1" ]]; then
  echo "check_no_gms: Gradle layer skipped (SKIP_GRADLE=1); NOT verified"
  exit "$fail"
fi

gradlew="$app/android/gradlew"
if [[ ! -x "$gradlew" ]]; then
  echo "check_no_gms: $gradlew missing; run 'flutter build apk --debug' first" >&2
  exit 2
fi

out="$(mktemp)"
trap 'rm -f "$out"' EXIT
cd "$app/android"
for cfg in debugRuntimeClasspath releaseRuntimeClasspath; do
  ./gradlew --no-daemon --console=plain :app:dependencies --configuration "$cfg" >>"$out"
done

if grep -nE 'com\.google\.android\.gms|com\.google\.firebase|com\.google\.android\.play|play-services|firebase-' "$out"; then
  echo "check_no_gms: Play Services / Firebase artifact in the Android dependency graph" >&2
  fail=1
else
  echo "check_no_gms: Gradle layer clean ($(wc -l <"$out") output lines inspected)"
fi
exit "$fail"
