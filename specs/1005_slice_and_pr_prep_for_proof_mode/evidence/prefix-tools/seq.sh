#!/usr/bin/env bash
# seq.sh RUNLABEL PLAN.tsv MODE id:label ... -- run several prefixes in order, detached; pid in logs/RUNLABEL/pid
W=/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/66cd2da3-32c1-4599-bdcf-f1da2fc54e78/scratchpad/w
B=${BROOT:-/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/66cd2da3-32c1-4599-bdcf-f1da2fc54e78/scratchpad/b}
run="$1"; plan="$2"; mode="$3"; shift 3; mkdir -p "$B/logs/$run"
nohup setsid bash -c 'W="$1"; B="$2"; run="$3"; plan="$4"; mode="$5"; shift 5; for x in "$@"; do id="${x%%:*}"; lab="${x##*:}"; bash "$W/go.sh" "$plan" "$id" "$lab" "$mode" > "$B/logs/$run/$lab.go.log" 2>&1; { echo "== $lab"; cat "$B/logs/$lab/results.tsv"; } >> "$B/logs/$run/results.tsv"; done; echo done > "$B/logs/$run/DONE"' _ "$W" "$B" "$run" "$plan" "$mode" "$@" > /dev/null 2>&1 &
echo $! > "$B/logs/$run/pid"; : > "$B/logs/$run/extra-modules.txt"; : > "$B/logs/$run/unresolved.txt"; echo "started $run pid=$!"
