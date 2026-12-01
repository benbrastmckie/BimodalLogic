#!/usr/bin/env bash
# go.sh PLAN.tsv SLICE_ID LABEL [mode] -- sync the scratch tree to the prefix ending at SLICE_ID and run it
set -euo pipefail
W=/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/66cd2da3-32c1-4599-bdcf-f1da2fc54e78/scratchpad/w
B=${BROOT:-/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/66cd2da3-32c1-4599-bdcf-f1da2fc54e78/scratchpad/b}
tree="$(awk -F'\t' -v s="$2" '$1==s{print $2}' "$1")"; [ -n "$tree" ] || { echo "no slice $2" >&2; exit 2; }
mkdir -p "$B/logs/$3"
prev="$(awk -F'\t' -v s="$2" '$1==s{print p; exit} {p=$2}' "$1")"; [ -n "$prev" ] || prev="$(git -C /home/benjamin/Projects/BimodalLogic rev-parse 'origin/main^{tree}')"
git -C /home/benjamin/Projects/BimodalLogic diff --name-only "$prev" "$tree" > "$B/logs/$3/changed.txt"
bash "$W/sync.sh" "$tree" "$3" > "$B/logs/$3/sync.log" 2>&1
( cd "$B/tree" && python3 "$W/unrooted.py" > "$B/logs/$3/extra-modules.txt" 2> "$B/logs/$3/unresolved.txt" ) || true
bash "$W/run.sh" "$3" "${4:-full}"
