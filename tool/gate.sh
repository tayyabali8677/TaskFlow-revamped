#!/usr/bin/env bash
# The merge gate: format, analyze and test every package. Exits non-zero on the
# first failure, so `tool/gate.sh && git push` can never push a red tree.
#
# Usage: tool/gate.sh [--tz ZONE]   (default zone: Asia/Karachi)
# Needs Flutter on PATH (export PATH=/root/flutter/bin:$PATH in the cloud box).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
zone="Asia/Karachi"
if [[ "${1:-}" == "--tz" ]]; then zone="${2:?zone}"; fi

step() { printf '\n== %s\n' "$*"; }

step "design tokens"
python3 "$root/tool/verify_tokens.py" >/dev/null

for pkg in tf_domain tf_sync tf_data tf_import; do
  step "$pkg"
  cd "$root/packages/$pkg"
  # pub get first: the formatter's style depends on the package language version.
  dart pub get >/dev/null
  dart format --output=none --set-exit-if-changed .
  dart analyze --fatal-infos
  TZ="$zone" dart test
done

step "l10n translations"; dart "$root/tool/l10n_check.dart"

step "tf_ui"
cd "$root/packages/tf_ui"
flutter pub get >/dev/null
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test

step "apps/taskflow"
cd "$root/apps/taskflow"
flutter pub get >/dev/null
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
TZ="$zone" flutter test

printf '\nGATE PASSED (TZ=%s)\n' "$zone"
