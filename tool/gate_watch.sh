#!/usr/bin/env bash
# Live watcher for a gate log. Prints one line per NEW failing test the moment
# it appears (checked every 60 s), a progress line every 10 minutes, and a
# final DONE line. usage: tool/gate_watch.sh <logfile>
log="$1"; seen="$log.seen"; : > "$seen"; n=0
while ! grep -q '^GATE_RC=' "$log" 2>/dev/null; do
  grep -E '\[E\]$|Failed to load|Some tests failed|^FAILED|Analyzing.*issues? found|error •' "$log" 2>/dev/null \
    | sed -E 's/^[0-9]+:[0-9]+ \+[0-9]+( ~[0-9]+)?( -[0-9]+)?: //; s/ \[E\]$//' | cut -c1-200 | sort -u \
    | while IFS= read -r t; do grep -qxF -- "$t" "$seen" || { echo "FAIL: $t"; echo "$t" >> "$seen"; }; done
  n=$((n+1))
  if [ $((n % 10)) -eq 0 ]; then
    last=$(grep -E '^[0-9]+:[0-9]+ \+[0-9]+' "$log" | tail -1 | grep -oE '\+[0-9]+( ~[0-9]+)?( -[0-9]+)?' | head -1)
    echo "PROGRESS: $last ($(wc -l < "$seen") failing seen)"
  fi
  sleep 60
done
echo "DONE: $(grep '^GATE_RC=' "$log" | tail -1)"; grep -A12 'Failing tests' "$log" | cut -c1-200 | head -14
