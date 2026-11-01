#!/usr/bin/env bash
# Out-of-band check of a Flutter export against the OLD app's real types and
# importAppData control flow. Needs node + tsc (/opt/node22/bin) and the old
# app checkout at /home/user/taskflow (read only; nothing there is edited).
#   tool/legacy_export_check/check.sh [scratch-dir]
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
work="${1:-$(mktemp -d)}"
export PATH=/opt/node22/bin:/root/flutter/bin:$PATH
mkdir -p "$work"
(cd "$root/packages/tf_import" && TF_EXPORT_OUT="$work/export.taskflow" \
  dart test test/export --plain-name "optional: write" >/dev/null)
cp /home/user/taskflow/src/types/index.ts "$work/types.ts"
node -e '
const fs=require("fs");const d=JSON.parse(fs.readFileSync(process.argv[1]+"/export.taskflow","utf8"));
for(const k of ["exportedBy","mergeOnly","omittedTables","notice"])delete d[k];
d.settings={};
fs.writeFileSync(process.argv[1]+"/check.ts","import type { AppData } from \"./types\"\nexport const d: AppData = "+JSON.stringify(d)+";\n");' "$work"
echo "tsc (the only expected error is the stubbed settings, which the export omits on purpose):"
(cd "$work" && tsc --noEmit --strict --target es2020 --moduleResolution bundler --module esnext --skipLibCheck check.ts || true)
node "$root/tool/legacy_export_check/run_import.js" "$work/export.taskflow"
