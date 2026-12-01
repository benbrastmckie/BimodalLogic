#!/usr/bin/env bash
# run.sh LABEL [fast] -- build and check the scratch tree as CI would; one result line per step in logs/LABEL/results.tsv
set -uo pipefail
B=${BROOT:-/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/66cd2da3-32c1-4599-bdcf-f1da2fc54e78/scratchpad/b}
W=/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/66cd2da3-32c1-4599-bdcf-f1da2fc54e78/scratchpad/w
label="$1"; mode="${2:-full}"; L="$B/logs/$label"; mkdir -p "$L"; : > "$L/results.tsv"
cd "$B/tree" || exit 9
step(){ # name timeout cmd...
  local n="$1" t="$2"; shift 2; local s=$SECONDS
  timeout --foreground "$t" "$@" > "$L/$n.log" 2>&1; local rc=$?
  printf '%s\t%s\t%ss\n' "$n" "$([ $rc = 0 ] && echo pass || echo "FAIL($rc)")" "$((SECONDS-s))" >> "$L/results.tsv"; return $rc
}
skip(){ printf '%s\t%s\t-\n' "$1" "$2" >> "$L/results.tsv"; }
lean_changed=1; grep -qE '\.lean$|^lakefile|^lake-manifest|^lean-toolchain' "$L/changed.txt" 2>/dev/null || lean_changed=0
[ "$mode" = full ] && [ -s "$L/changed.txt" ] && [ $lean_changed = 0 ] && mode=reuse
if [ "$mode" = reuse ]; then for n in build test lint exe-roots BimodalTools BimodalToolsTest BimodalLib BimodalLibTest; do skip $n "reused(no Lean or lake input changed since previous prefix)"; done
elif [ "$mode" = checksonly ]; then for n in build test lint exe-roots BimodalTools BimodalToolsTest BimodalLib BimodalLibTest; do skip $n "not-run"; done
elif step build 5400 lake build --wfail; then
  step test 3600 lake test
  if [ "$mode" = full ]; then step lint 2400 lake lint; else skip lint "not-run"; fi
  step exe-roots 2400 bash -c 'set -euo pipefail; roots=$(python3 scripts/lake_targets.py exe-roots); test -n "$roots"; for r in $roots; do lake build "$r"; done'
  step BimodalTools 1800 lake build BimodalTools --wfail
  step BimodalToolsTest 1800 lake build BimodalToolsTest --wfail
  step BimodalLib 2400 lake build BimodalLib --wfail
  step BimodalLibTest 1800 lake build BimodalLibTest --wfail
  if [ -s "$L/extra-modules.txt" ]; then step unrooted-modules 2400 lake build $(cat "$L/extra-modules.txt"); fi
else
  for n in test lint exe-roots BimodalTools BimodalToolsTest BimodalLib BimodalLibTest; do skip $n "skipped(build failed)"; done
fi
if [ "$mode" != buildonly ]; then
  present="$(python3 "$W/steps.py" .github/workflows/ci.yml "$L/steps")"
  for id in library-index evidence-probes module-invariants copyright-headers header-attribution readme-lint metalogic-cycles typst-sync paper-definitions proof-mode-error-coverage mk-all-check lint-style; do
    if [ "$id" = evidence-probes ] && [ "$mode" = checksonly ]; then skip "check:$id" "not-run"; continue; fi
    if [ "$id" = evidence-probes ] && [ "$mode" = reuse ] && ! grep -q '^scripts/check-evidence-probes.sh$' "$L/changed.txt"; then skip "check:$id" "reused(no Lean input or probe script changed since previous prefix)"; continue; fi
    if [ -f "$L/steps/$id.sh" ]; then step "check:$id" 2400 bash "$L/steps/$id.sh"; else skip "check:$id" "absent-from-workflow"; fi
  done
fi
echo done > "$L/DONE"
