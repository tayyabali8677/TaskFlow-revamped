#!/usr/bin/env bash
# Runs the full gate on a snapshot commit in a SEPARATE worktree, so the main
# working tree stays free for merging. On a green gate it pushes the snapshot
# to main when it is a fast-forward of origin/main.
# usage: tool/gate_snapshot.sh <commit-sha> <logfile>
set -u
export PATH=/root/flutter/bin:$PATH
sha="$1"; log="$2"; wt=/home/user/gate-wt
repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"
if [ ! -d "$wt" ]; then git worktree add --detach "$wt" "$sha" >/dev/null 2>&1; else git -C "$wt" checkout -q --detach "$sha"; fi
cd "$wt"
for d in packages/tf_domain packages/tf_sync packages/tf_data packages/tf_import packages/tf_ui apps/taskflow; do (cd "$d" && flutter pub get >/dev/null 2>&1); done
tool/gate.sh > "$log" 2>&1; rc=$?
echo "GATE_RC=$rc" >> "$log"
if [ "$rc" -eq 0 ]; then
  git fetch -q origin
  if git merge-base --is-ancestor origin/main "$sha"; then git push origin "$sha:main" >> "$log" 2>&1; else echo "NOT_PUSHED: snapshot is not a fast-forward of origin/main" >> "$log"; fi
fi
