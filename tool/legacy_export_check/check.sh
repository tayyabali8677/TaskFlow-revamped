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
node "$root/tool/legacy_export_check/run_import.js" "$work/export.taskflow" >/dev/null

# The old app's REAL import.ts, compiled from a scratch copy against stubs.
echo "--- the old app's own importAppData (copied, compiled, Dexie stubbed) ---"
rm -rf "$work/src" "$work/out"
mkdir -p "$work/src/lib/sync" "$work/src/lib/db" "$work/src/lib/utils" "$work/src/types"
cp /home/user/taskflow/src/lib/sync/import.ts "$work/src/lib/sync/import.ts"
cp /home/user/taskflow/src/types/index.ts "$work/src/types/index.ts"
echo "export const db: any = (globalThis as any).__db" > "$work/src/lib/db/schema.ts"
echo "export function writeSettings(_s: unknown): void { (globalThis as any).__settingsWritten++ }" > "$work/src/lib/db/settings.ts"
echo "export const generateId = (): string => 'id'" > "$work/src/lib/utils/ids.ts"
cat > "$work/tsconfig.json" <<'J'
{"compilerOptions":{"target":"es2020","module":"commonjs","skipLibCheck":true,"strict":false,"outDir":"out","rootDir":"src","baseUrl":".","paths":{"@/*":["src/*"]}},"files":["src/lib/sync/import.ts"]}
J
(cd "$work" && tsc -p . 2>&1 | head -5 || true)
(cd "$work/out" && find . -name '*.js' -exec sed -i -E 's#require\("@/#require("/#; ' {} + )
sed -i -E "s#require\(\"/#require(\"$work/out/#" "$work/out/lib/sync/import.js"
node "$root/tool/legacy_export_check/run_real_import.js" "$work"
