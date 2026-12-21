#!/usr/bin/env bash
# Log analysis with classic Linux tools (grep, awk, sort, uniq, tail).
# Usage: ./scripts/analyze-logs.sh [logfile]
# Default: logs/railops.log if the app has written it, otherwise the sample log in docs/.
set -euo pipefail
cd "$(dirname "$0")/.."

log="${1:-logs/railops.log}"
if [[ ! -s "$log" ]]; then
    log="docs/sample-logs/railops-sample.log"
fi
echo "Analyzing $log ($(wc -l < "$log") lines)"

echo
echo "== Lines per level =="
awk '{ print $3 }' "$log" | sort | uniq -c | sort -rn

echo
echo "== Top 5 trains by total delay (minutes) =="
# "... - DELAY ICE 597 +12min"  -> train = the two fields after DELAY, minutes = last field
grep -E ' DELAY ' "$log" \
    | awk '{ train = $7 " " $8; gsub(/[^0-9]/, "", $9); total[train] += $9; count[train]++ }
           END { for (t in total) printf "%5d min  %3d delays  %s\n", total[t], count[t], t }' \
    | sort -rn | head -n 5

echo
echo "== Cancellations per train =="
grep -E ' CANCEL ' "$log" | awk '{ print $7, $8 }' | sort | uniq -c | sort -rn

echo
echo "== Delays per hour of day =="
grep -E ' DELAY ' "$log" | cut -c12-13 | sort | uniq -c \
    | awk '{ bar = ""; for (i = 0; i < $1; i++) bar = bar "#"; printf "%s:00 %3d %s\n", $2, $1, bar }'

echo
echo "== Last 5 errors (SEVERE) =="
grep ' SEVERE ' "$log" | tail -n 5 || echo "(none)"
