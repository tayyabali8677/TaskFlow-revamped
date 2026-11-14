#!/usr/bin/env bash
# The merge gate: format, analyze and test every package. Exits non-zero on the
# first failure, so `tool/gate.sh && git push` can never push a red tree.
#
# Usage: tool/gate.sh [--tz ZONE] [--large] [--sweep]   (default zone: Asia/Karachi)
#   --large  also run the tests tagged `large` (the ST-11 database and the
#            large v1 migration, about a minute; packages/tf_data/dart_test.yaml).
#   --sweep  also run the full overflow matrix (tag `sweep`, P9-T06: 7 languages
#            x 3 text scales x 2 widths over every route, about 15 minutes;
#            apps/taskflow/dart_test.yaml, docs/i18n/truncations.md).
# Needs Flutter on PATH (export PATH=/root/flutter/bin:$PATH in the cloud box).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
zone="Asia/Karachi"
large=0
sweep=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --tz) zone="${2:?zone}"; shift 2 ;;
    --large) large=1; shift ;;
    --sweep) sweep=1; shift ;;
    *) echo "unknown option: $1" >&2; exit 64 ;;
  esac
done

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
  if [[ "$pkg" == "tf_data" && "$large" == 0 ]]; then
    TZ="$zone" dart test -x large
  else
    TZ="$zone" dart test
  fi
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
if [[ "$sweep" == 0 ]]; then
  TZ="$zone" flutter test -x sweep
else
  TZ="$zone" flutter test
fi

printf '\nGATE PASSED (TZ=%s)\n' "$zone"
