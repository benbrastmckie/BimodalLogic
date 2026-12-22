#!/usr/bin/env bash
#
# HELP-BEGIN
# Reproduce every figure in docs/development/proof-mode-adequacy-perpetuity.md, by one command.
#
# WHAT THIS RUNS.  One `lake env lean` elaboration of each proof-mode entry module under
# `BimodalLib/ProofMode/`, plus one of the sweep's own probe at
# `specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean`.  The entry modules carry the
# `#reprove_record` and `#compare_record` lines, so re-elaborating them emits the gate's whole
# dataset: one REPROVE record and one COMPARE record per script, for every run-A entry and every
# run-B variant.  The records are collected into `data/proof-mode-adequacy-sweep.jsonl` with a
# `*_metadata.json` sidecar, matching the dataset idiom the other members of `data/` already use.
#
# WHY IT ELABORATES THE ENTRY MODULES RATHER THAN A MIRRORED PROBE.  `scripts/proof-mode-cost-
# baseline.sh`, which this script is modelled on, points one `lake env lean` at one probe holding
# mirrored copies of what it measures, and its probe says why: a heartbeat count can only be taken
# of an elaboration the counter performs itself, so a probe cannot read already-elaborated
# declarations out of an import.  That obstruction is real and applies here too -- `tactic_count`
# and `script_length` are derived from the enclosed command's SYNTAX, which no import carries.
# What does NOT apply here is the mirroring: the scripts this gate measures are themselves library
# modules, and they already carry their own emitters.  Mirroring them into a probe would put the
# gate's verdict on a second copy that can drift from the scripts the verdict is about -- the exact
# defect class this gate exists to rule out.  So the elaboration unit is the entry module, and the
# probe holds only what is an assertion rather than a figure.  The cost is one `lake env lean` per
# entry module instead of one in total; the benefit is that no figure in the report is measured
# against anything but the script the report names.
#
# WHY A PLAIN `lake build` IS NOT THIS COMMAND.  The emitters are `logInfo`, so their output
# appears only when the module carrying them is itself elaborated.  A cached build reports nothing,
# which makes a green sweep indistinguishable from a skipped one.  This script always re-elaborates.
#
# STALENESS IS THE FIRST THING CHECKED, NOT THE LAST.  A figure measured against different code is
# worse than no figure, because it looks like a measurement.  Each gate's report pins the commit of the
# MEASURED SURFACE -- the proof mode's elaborators and rules, the views tier, the diagnostics
# library, the pairing command, the entry modules, and the probe -- and this script's first action
# compares that pin against the surface's current head.  On a mismatch it reports a stale sweep and
# exits 3 without measuring anything.  The surface deliberately excludes this script, the report,
# and the collected dataset: a change to how the figures are REPORTED does not invalidate them,
# while a change to what is MEASURED does.  The pin is read from the SET of provenance documents --
# gate one's report and gate two's -- and two present documents that disagree are a refusal: one
# command measures both gates at one surface commit, so two reports cannot drift into quoting
# figures taken against different code.
#
# RUN A AND RUN B ARE SEPARATED BY SOURCE ORDER, NOT BY A FIELD.  The gate's ruling is that the
# verdict rests on run A alone, with run B reported beside it.  A run-B variant proves the SAME
# registered statement as its run-A entry, so the two records agree on `statement` and `stage`, and
# the record schema has no field naming the script -- adding one would diverge from
# `docs/reference/diagnostics.md`, which is checked in both directions below.  The separation is
# therefore positional: records are collected in (module order, source order), and within a
# `(stage, statement)` group the first is run A and the second run B.  That is sound because a
# run-B variant is written after its run-A entry, in the `RunB` namespace at the end of the entry
# module, and the script refuses a group of more than two rather than guessing.
#
# DETERMINISM CONTRACT.  Two `--json` runs from the same commit produce byte-identical output.
# `--json` zeroes the stamp fields and the two timing fields, which are the only parts of a record
# that are not a function of the commit and the toolchain.  `cmp` on two runs is the contract
# itself rather than a restatement of it.
#
# NEVER BARE `lake`.  The build goes through `.claude/scripts/lake-build-guard.sh` when it is
# present, and the probe runs hold the same `.lake/build-guard.lock` the guard uses, taken once and
# held to exit, so no concurrent build competes for cores while a wall-clock figure is taken.
#
# Usage:
#   scripts/proof-mode-adequacy-sweep.sh                        # measure, write the dataset
#   scripts/proof-mode-adequacy-sweep.sh --json                 # build-free, zeroed, to stdout
#   scripts/proof-mode-adequacy-sweep.sh --pin <sha>            # set the pin (first run only)
#   scripts/proof-mode-adequacy-sweep.sh --stamp-commit <sha> --stamp-date <YYYY-MM-DD>
#   scripts/proof-mode-adequacy-sweep.sh --check-fields         # doc/sidecar field agreement only
#   scripts/proof-mode-adequacy-sweep.sh --update-baseline      # rewrite the coverage baseline
#
# TWO GATES, ONE COMMAND, THREE AGGREGATES.  The modules this script measures belong to two
# gates, and their figures are NOT comparable: gate one measured the perpetuity selection and
# gate two the linear-time one.  Each module's gate, fragment and committed coverage figures are
# read from `scripts/proof-mode-adequacy-baseline.json` -- the per-module table lives there, not
# here, so there is one place to look and one place to update.  Gate one is reported with its own
# run-A/run-B pair exactly as before.  Gate two is reported as TWO aggregates, tier I and tier II,
# because a tier-II entry is an ancestor of a rule its own script invokes and so measures how well
# the mode PACKAGES a derivation the library already has; folding it into a brevity figure would
# report the library's own factoring as the mode's reach.  The tier column is a MEASUREMENT: it is
# cross-checked on every run against `report_reference_descent`'s output from
# `BimodalLib/ProofMode/Complete.lean`, and a disagreement is a refusal.
#
# COVERAGE IS A RATCHET.  For every module present in the baseline, a fall in its landed entry
# count, or in `closed_by_rules + closed_with_leaf_automation`, exits 4 naming the module, the
# baseline figure and the measured one.  The comparison is landed against landed.  `entries_planned`
# is REPORTED and never compared: a planned entry that cannot land is a measured fact about the
# rule set, not a regression in it.  An ordinary run never writes the baseline; enlarging it is
# `--update-baseline` and nothing else.
#
# `not_closed` IS STRUCTURALLY ALWAYS 0, AND THE COLUMN IS KEPT ANYWAY.  An entry that does not
# close is not a declaration: `reprove X as Y := t` elaborates `t` against the registered
# statement's type and rejects an unresolved metavariable, so such an entry has no pairing row and
# emits no record at all.  The outcome exists in the record schema and is unreachable from an entry
# module.  The column stays because the schema is asserted against docs/reference/diagnostics.md in
# both directions, and every run says so in its own output -- a reader who sees `not_closed: 0`
# must not read it as "every selected entry closed".  The planned-against-landed line is the only
# place an excluded entry appears in the measurement at all.
#
# WHERE THE VERDICT GOES UNDER `--json`.  `--json` keeps stdout a pure JSONL stream, because the
# determinism contract is `cmp` over two runs' stdout.  The three aggregates and every check still
# run, and their output goes to stderr instead.
# HELP-END
#
# Exit status: 0 ok, 1 usage or internal error, 2 field-set divergence, 3 stale sweep,
#              4 coverage regression against the committed baseline,
#              5 the baseline's tier column disagrees with the computed descent.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

PROBE="specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean"
# The provenance documents. Each gate's report carries its own `- **Measured surface commit**:`
# line, and the pin is read from the set rather than from one file: two reports quoting figures
# taken against different code is exactly the drift the staleness probe exists to prevent, so a
# disagreement between two present documents is a refusal, not a silent first-wins.
DOCS=(
  "docs/development/proof-mode-adequacy-perpetuity.md"
  "docs/development/proof-mode-adequacy-temporal.md"
)
REF="docs/reference/diagnostics.md"
DATASET="data/proof-mode-adequacy-sweep.jsonl"
SIDECAR="data/proof-mode-adequacy-sweep_metadata.json"
LOCK=".lake/build-guard.lock"
# The committed per-module table: each module's gate, fragment, planned and landed entry counts,
# outcome counts and measured tier column. Read on every run; written only by --update-baseline.
BASELINE="scripts/proof-mode-adequacy-baseline.json"
# The aggregator whose `report_reference_descent` output the tier column is cross-checked against.
COMPLETE="BimodalLib/ProofMode/Complete.lean"

# The entry modules, in the order `BimodalLib/ProofMode/Complete.lean` imports them. The order is
# fixed here rather than globbed, because it is half of the run-A/run-B separation above.
MEASURED=(
  "BimodalLib/ProofMode/Boolean/Base.lean"
  "BimodalLib/ProofMode/Boolean/Linearity.lean"
  "BimodalLib/ProofMode/ModalBoolean/Base.lean"
  "BimodalLib/ProofMode/ModalTemporalBoolean/Base.lean"
  "BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean"
  "BimodalLib/ProofMode/TemporalBoolean/Base.lean"
  "BimodalLib/ProofMode/TemporalBoolean/Connect.lean"
  "BimodalLib/ProofMode/TemporalBoolean/Perpetuity.lean"
  "BimodalLib/ProofMode/TemporalBoolean/ZTime.lean"
)

# The measured surface: everything whose change could move a figure. Deliberately excludes this
# script, the provenance documents and $DATASET.
SURFACE=(
  "FormalSystem/Automation/ProofMode"
  "FormalSystem/Theorems/ProofMode"
  "FormalSystem/Tactic"
  "BimodalLib/Diagnostics"
  "BimodalLib/ProofMode"
  "BimodalLib/Pairing.lean"
  "$PROBE"
)

JSON_MODE=0
CHECK_FIELDS_ONLY=0
UPDATE_BASELINE=0
PIN_OVERRIDE=""
STAMP_COMMIT=""
STAMP_DATE=""

while [ $# -gt 0 ]; do
  case "$1" in
    --json) JSON_MODE=1; shift ;;
    --check-fields) CHECK_FIELDS_ONLY=1; shift ;;
    --update-baseline) UPDATE_BASELINE=1; shift ;;
    --pin) PIN_OVERRIDE="${2:-}"; shift 2 ;;
    --stamp-commit) STAMP_COMMIT="${2:-}"; shift 2 ;;
    --stamp-date) STAMP_DATE="${2:-}"; shift 2 ;;
    -h|--help) awk '/^# HELP-BEGIN$/{f=1;next} /^# HELP-END$/{f=0} f' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "proof-mode-adequacy-sweep.sh: unknown argument '$1'" >&2; exit 1 ;;
  esac
done

die()   { echo "proof-mode-adequacy-sweep.sh: $*" >&2; exit 1; }
note()  { echo "proof-mode-adequacy-sweep.sh: $*" >&2; }

[ -f "$PROBE" ] || die "probe not found at $PROBE"
[ -f "$BASELINE" ] || die "coverage baseline not found at $BASELINE; the per-module gate, \
fragment and coverage table is read from it, and a run without it would have nothing to compare \
against"
[ -f "$COMPLETE" ] || die "aggregator not found at $COMPLETE; the tier cross-check reads its \
report_reference_descent output"
[ -f "$REF" ]   || die "reference page not found at $REF; the sidecar's fields are parsed from it"
for m in "${MEASURED[@]}"; do
  [ -f "$m" ] || die "entry module not found at $m"
done

# ---------------------------------------------------------------------------
# Field-set agreement: the sidecar's `fields` array is parsed out of the reference page's own
# tables, so the page is the single source and the two cannot drift. The emitted records are then
# checked against that key set in BOTH directions.
# ---------------------------------------------------------------------------

parse_fields() {
  python3 - "$REF" <<'PY'
import json, re, sys
ref = open(sys.argv[1]).read()
sections = re.split(r'^#### +', ref, flags=re.M)[1:]
want = ["shared head", "reprove", "compare"]
fields, seen = [], set()
for sec in sections:
    name = sec.split('\n', 1)[0].strip()
    if name not in want:
        continue
    started = False
    for line in sec.split('\n'):
        if re.match(r'^\|\s*field\s*\|', line):
            started = True
            continue
        if not started:
            continue
        if re.match(r'^\|-+', line):
            continue
        m = re.match(r'^\|\s*`([a-z_]+)`\s*\|\s*([^|]+?)\s*\|\s*(.+?)\s*\|\s*$', line)
        if not m:
            if not line.strip().startswith('|'):
                break
            continue
        f, t, desc = m.group(1), m.group(2), m.group(3)
        if f in seen:
            continue
        seen.add(f)
        fields.append({"field": f, "type": t, "description": desc})
if not fields:
    print("NO_FIELDS_PARSED", file=sys.stderr)
    sys.exit(1)
json.dump(fields, sys.stdout)
PY
}

if [ "$CHECK_FIELDS_ONLY" -eq 1 ]; then
  parse_fields > /dev/null \
    && note "field tables parse cleanly ($(parse_fields | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))') fields)"
  exit 0
fi

# ---------------------------------------------------------------------------
# Stage 1 -- the staleness re-probe, before anything is measured.
# ---------------------------------------------------------------------------

surface_head() {
  git -C "$REPO_ROOT" log -1 --format=%H -- "${SURFACE[@]}" 2>/dev/null || true
}

# Parse the pin out of one provenance document. Empty when the file is absent -- a gate whose
# report does not exist yet is not an error.
read_pin_from_one() {
  [ -f "$1" ] || return 0
  sed -n 's/^- \*\*Measured surface commit\*\*: `\([0-9a-f]\{7,40\}\)`.*/\1/p' "$1" | head -1
}

# Parse a pin from every present provenance document and return the single distinct value. Refuses
# when two present documents disagree, naming both paths and both pins: one command measures both
# gates at one surface commit, so two reports cannot drift into quoting different code.
read_pin_from_docs() {
  local d pin
  local -a found_docs=() found_pins=()
  for d in "${DOCS[@]}"; do
    pin="$(read_pin_from_one "$d")"
    [ -n "$pin" ] || continue
    found_docs+=("$d")
    found_pins+=("$pin")
  done
  [ "${#found_pins[@]}" -gt 0 ] || return 0
  local i first="${found_pins[0]}"
  for i in "${!found_pins[@]}"; do
    if [ "${found_pins[$i]}" != "$first" ]; then
      die "provenance documents disagree on the measured-surface pin:
  ${found_docs[0]} pins ${found_pins[0]}
  ${found_docs[$i]} pins ${found_pins[$i]}
Both gates are measured at one surface commit. Re-pin both reports to the same head before
measuring; a figure in one report taken against code the other report does not describe is the
drift the staleness probe exists to prevent."
    fi
  done
  printf '%s\n' "$first"
}

HEAD_SURFACE="$(surface_head)"
[ -n "$HEAD_SURFACE" ] || die "could not determine the measured surface's head commit"

PIN="$PIN_OVERRIDE"
if [ -z "$PIN" ]; then
  PIN="$(read_pin_from_docs)"
fi

if [ -z "$PIN" ]; then
  present=""
  for d in "${DOCS[@]}"; do
    [ -f "$d" ] && present="${present:+$present, }$d"
  done
  if [ -n "$present" ]; then
    die "no 'Measured surface commit' pin found in any present provenance document ($present); \
pass --pin <sha> to set one"
  fi
  note "no provenance document yet and no --pin given; taking the surface head as the pin for this first run"
  PIN="$HEAD_SURFACE"
fi

if [ "${PIN:0:${#PIN}}" != "${HEAD_SURFACE:0:${#PIN}}" ]; then
  cat >&2 <<EOF
proof-mode-adequacy-sweep.sh: STALE SWEEP

  pinned measured-surface commit : $PIN
  current measured-surface head  : $HEAD_SURFACE

The proof mode, the views tier, the diagnostics library, the pairing command, an entry module or
the probe has changed since the figures in the provenance documents (${DOCS[*]}) were taken. Re-run with
--pin $HEAD_SURFACE to re-measure and then update the report's provenance line, or check out the
pinned commit to reproduce the recorded figures.

Nothing was measured. A figure taken against different code is worse than no figure.
EOF
  exit 3
fi

note "measured-surface pin $PIN matches the current head"

# ---------------------------------------------------------------------------
# Stage 2 -- build the library to completion, so no timing figure includes compilation.
# `--json` is build-free by contract and assumes an already-built tree.
# ---------------------------------------------------------------------------

if [ "$JSON_MODE" -eq 0 ]; then
  if [ -x ".claude/scripts/lake-build-guard.sh" ]; then
    note "building BimodalLib through the build guard"
    bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib >&2
  else
    note "build guard not present in this checkout; skipping the pre-build"
    note "the entry modules will fail below if the tree is not already built, which is honest"
  fi
fi

# ---------------------------------------------------------------------------
# Stage 3 -- run the elaborations under the shared lock, taken once and held to exit.
# ---------------------------------------------------------------------------

mkdir -p "$(dirname "$LOCK")"
exec 9>"$LOCK"
if ! flock -w 1800 9; then
  die "timed out waiting for $LOCK; another build or probe is holding it"
fi

if [ "$JSON_MODE" -eq 1 ]; then
  OPT_COMMIT=""
  OPT_DATE=""
  OPT_CMD=""
  OPT_ZERO="-Ddiagnostics.zeroTimings=true"
else
  OPT_COMMIT="-Ddiagnostics.commit=${STAMP_COMMIT:-$(git rev-parse --short HEAD)}"
  OPT_DATE="-Ddiagnostics.date=${STAMP_DATE:-$(date -u +%Y-%m-%d)}"
  OPT_CMD="-Ddiagnostics.command=bash scripts/proof-mode-adequacy-sweep.sh"
  OPT_ZERO=""
fi

RAW="$(mktemp)"
ORDERED="$(mktemp)"
RECORDS="$(mktemp)"
FIELDS_JSON="$(mktemp)"
trap 'rm -f "$RAW" "$ORDERED" "$RECORDS" "$RECORDS.runs" "$FIELDS_JSON" "${DESCENT:-}"' EXIT

: > "$ORDERED"
MODULE_INDEX=0
for m in "${MEASURED[@]}"; do
  note "elaborating $m"
  # shellcheck disable=SC2086
  lake env lean $OPT_COMMIT $OPT_DATE ${OPT_CMD:+"$OPT_CMD"} $OPT_ZERO "$m" > "$RAW" 2>&1 || {
    grep -n 'error' "$RAW" >&2 || true
    die "$m did not elaborate cleanly; no dataset written"
  }
  # The emitter prints one compressed JSON object per record, as a Lean `info:` message. Pull out
  # exactly those lines, in source order, and prefix each with its module index and its ordinal
  # within the module: that pair is the collection order the run-A/run-B separation reads.
  grep -o '{"[a-z_]*":.*}$' "$RAW" | awk -v mi="$MODULE_INDEX" '{printf "%d\t%d\t%s\n", mi, NR, $0}' \
    >> "$ORDERED"
  MODULE_INDEX=$((MODULE_INDEX + 1))
done

# The probe is elaborated too, so the sweep's own acceptance checks are part of the one command
# rather than a separate thing somebody has to remember. It emits no records.
note "elaborating $PROBE (acceptance checks; emits no record)"
# shellcheck disable=SC2086
lake env lean $OPT_COMMIT $OPT_DATE ${OPT_CMD:+"$OPT_CMD"} $OPT_ZERO "$PROBE" > "$RAW" 2>&1 || {
  grep -n 'error' "$RAW" >&2 || true
  die "the sweep probe did not elaborate cleanly; the \`lstart\` no-op or the core-\`ltemporal_intro\` acceptance check has drifted"
}

# The descent map, from the aggregator's own `report_reference_descent` output. The tier column in
# $BASELINE is cross-checked against this below, which is what keeps it a measurement rather than a
# maintained opinion: a hand-written tier that drifted from the computed descent would turn a
# packaging row into an adequacy result silently.
DESCENT="$(mktemp)"
note "elaborating $COMPLETE (descent map for the tier cross-check)"
# shellcheck disable=SC2086
lake env lean $OPT_COMMIT $OPT_DATE ${OPT_CMD:+"$OPT_CMD"} $OPT_ZERO "$COMPLETE" > "$RAW" 2>&1 || {
  grep -n 'error' "$RAW" >&2 || true
  die "$COMPLETE did not elaborate cleanly; the citation or descent invariant has failed, so no \
tier column can be cross-checked"
}
sed -n 's/.*descent \(ancestor\|independent\|exhausted\) *\([^ ]*\) -> \([^ ]*\).*/\1\t\2\t\3/p' \
  "$RAW" > "$DESCENT"
[ -s "$DESCENT" ] || die "$COMPLETE emitted no descent lines; the tier cross-check has nothing to \
read, which is a silent-pass hazard rather than a pass"
note "parsed $(wc -l < "$DESCENT" | tr -d ' ') descent line(s) from $COMPLETE"

[ -s "$ORDERED" ] || die "the entry modules emitted no records; refusing to write an empty dataset"

# ---------------------------------------------------------------------------
# Stage 4 -- classify by run, check completeness, and sort stably for output.
# ---------------------------------------------------------------------------

python3 - "$ORDERED" "$RECORDS" "${MEASURED[@]}" <<'PY' || exit 1
import json, sys
from collections import defaultdict

MODULES = sys.argv[3:]

rows = []
for line in open(sys.argv[1]):
    mi, ordinal, payload = line.rstrip('\n').split('\t', 2)
    rows.append((int(mi), int(ordinal), json.loads(payload)))
rows.sort(key=lambda r: (r[0], r[1]))

# Within a (stage, statement) group, collection order IS run order: a run-B variant is written
# after its run-A entry, in the `RunB` namespace at the end of the entry module.
groups = defaultdict(list)
for mi, ordinal, rec in rows:
    groups[(rec.get("stage"), rec.get("statement"))].append((mi, ordinal, rec))

bad = [k for k, v in groups.items() if len(v) > 2]
if bad:
    print("proof-mode-adequacy-sweep.sh: %d (stage, statement) group(s) carry more than two "
          "records, so run membership cannot be read off source order: %s"
          % (len(bad), ", ".join("%s/%s" % k for k in bad)), file=sys.stderr)
    sys.exit(1)

run_of = {}
for k, v in groups.items():
    for i, (mi, ordinal, rec) in enumerate(v):
        run_of[(mi, ordinal)] = "A" if i == 0 else "B"

# Completeness, in both directions: every reprove record has the compare record of the same
# statement and run, and the other way round. A half-measured sweep is refused, not reported.
have = defaultdict(set)
for mi, ordinal, rec in rows:
    have[(rec.get("statement"), run_of[(mi, ordinal)])].add(rec.get("stage"))
incomplete = sorted(k for k, v in have.items() if v != {"reprove", "compare"})
if incomplete:
    for stmt, run in incomplete:
        print("proof-mode-adequacy-sweep.sh: %s (run %s) has only the %s record(s); every entry "
              "needs both a reprove and a compare record"
              % (stmt, run, ", ".join(sorted(have[(stmt, run)]))), file=sys.stderr)
    sys.exit(1)

# Output order: stable sort by (stage, statement), which keeps run A ahead of run B inside a pair.
with open(sys.argv[2], "w") as fh:
    for mi, ordinal, rec in sorted(rows, key=lambda r: (r[2].get("stage", ""),
                                                        r[2].get("statement", ""))):
        fh.write(json.dumps(rec, sort_keys=True, separators=(",", ":")) + "\n")

# The run map, written beside the records so the verdict stage reads the same classification.
# The module path travels with it: $RECORDS is sorted by (stage, statement) and so loses module
# identity, and every per-module and per-gate figure below needs it back.
with open(sys.argv[2] + ".runs", "w") as fh:
    for mi, ordinal, rec in rows:
        fh.write("%s\t%s\t%s\t%s\n" % (run_of[(mi, ordinal)], rec.get("stage"),
                                          rec.get("statement"), MODULES[mi]))
PY

COUNT="$(wc -l < "$RECORDS" | tr -d ' ')"
note "collected $COUNT record(s) from ${#MEASURED[@]} entry module(s)"

parse_fields > "$FIELDS_JSON" || die "could not parse the field tables out of $REF"

if ! python3 - "$FIELDS_JSON" "$RECORDS" <<'PY'
import json, sys
fields = json.load(open(sys.argv[1]))
documented = {f["field"] for f in fields}
present = set()
for line in open(sys.argv[2]):
    present |= set(json.loads(line).keys())
missing = sorted(present - documented)
extra   = sorted(documented - present)
ok = True
if missing:
    print("FIELD DIVERGENCE: emitted but not documented in the reference page: %s"
          % ", ".join(missing), file=sys.stderr)
    ok = False
if extra:
    print("FIELD DIVERGENCE: documented for an implemented stage but never emitted: %s"
          % ", ".join(extra), file=sys.stderr)
    ok = False
sys.exit(0 if ok else 1)
PY
then
  echo "proof-mode-adequacy-sweep.sh: the reference page and the emitted records disagree." >&2
  echo "  Fix $REF or the emitters; the sidecar is parsed from the page, so it cannot paper over this." >&2
  exit 2
fi
note "field sets agree between $REF and the emitted records"

# ---------------------------------------------------------------------------
# Stage 5 -- emit, or write the dataset, its sidecar, and the verdict the dataset supports.
# ---------------------------------------------------------------------------

if [ "$JSON_MODE" -eq 1 ]; then
  cat "$RECORDS"
else
  cp "$RECORDS" "$DATASET"
fi

if [ "$JSON_MODE" -eq 0 ]; then
python3 - "$FIELDS_JSON" "$DATASET" "$SIDECAR" "${STAMP_DATE:-$(date -u +%Y-%m-%d)}" <<'SIDECAR_PY'
import json, sys
fields = json.load(open(sys.argv[1]))
rows = [json.loads(l) for l in open(sys.argv[2])]
by_stage = {}
for r in rows:
    by_stage[r["stage"]] = by_stage.get(r["stage"], 0) + 1
meta = {
  "dataset_name": "proof-mode-adequacy-sweep",
  "version": "1.0.0",
  "schema_version": "1.0",
  "description": (
    "Adequacy records for the derivation proof mode, for BOTH gates: one REPROVE record and one "
    "COMPARE record per proof-mode script under BimodalLib/ProofMode/, for every run-A entry of "
    "either gate's selection and every run-B variant. Each module's gate membership, fragment, "
    "planned and landed entry counts and measured tier column live in "
    "scripts/proof-mode-adequacy-baseline.json; the two gates' figures are NOT comparable and "
    "are never aggregated together. The record schema is the one that covers every stage of the "
    "library pipeline (BimodalLib/Diagnostics/Record.lean); only the reprove and compare stages "
    "are present. A run-B variant proves the same registered statement as its run-A entry, so "
    "the two records agree on `statement` and `stage` and are separated by collection order, not "
    "by a field: within a (stage, statement) pair the first record is run A. The `not_closed` "
    "outcome never appears, and that is structural rather than a result: an entry that does not "
    "close is not a declaration, has no pairing row, and emits no record, so coverage read off "
    "this dataset alone counts only the entries that closed. Generated by "
    "scripts/proof-mode-adequacy-sweep.sh; every field is documented at "
    "docs/reference/diagnostics.md, from which this fields array is parsed. This dataset is "
    "deliberately separate from data/proof-mode-diagnostics.jsonl, whose collector asserts its "
    "own key set in both directions and would fail on foreign records."
  ),
  "generation_date": sys.argv[4],
  "total_records": len(rows),
  "records_by_stage": dict(sorted(by_stage.items())),
  "fields": fields,
}
with open(sys.argv[3], "w") as fh:
    json.dump(meta, fh, indent=2)
    fh.write("\n")
SIDECAR_PY
  note "wrote $DATASET ($COUNT records) and $SIDECAR"
fi

# ---------------------------------------------------------------------------
# Stage 6 -- the three aggregates, the per-module table, the tier cross-check and the coverage
# ratchet. Re-derived from the records rather than from either report's prose. The two length
# clauses are computed from `script_length` against `hand_proof_length` DIRECTLY, never from
# `length_ratio`, so a zero-denominator row counts as the loss it is instead of dropping out.
#
# Under --json this whole stage writes to stderr: stdout stays a pure JSONL stream, because the
# determinism contract is `cmp` over two runs' stdout.
# ---------------------------------------------------------------------------

verdict() {
python3 - "$RECORDS" "$RECORDS.runs" "$BASELINE" "$DESCENT" "$UPDATE_BASELINE" <<'VERDICT_PY'
import json, sys
from collections import defaultdict

records_path, runs_path, baseline_path, descent_path, update_flag = sys.argv[1:6]
UPDATE = update_flag == "1"

baseline = json.load(open(baseline_path))
bmods = baseline["modules"]

# ---- re-pair the sorted records with the run/module map ------------------------------------
pending = defaultdict(list)
for line in open(runs_path):
    run, stage, stmt, mod = line.rstrip("\n").split("\t")
    pending[(stage, stmt)].append((run, mod))

rows, seen = [], defaultdict(int)
for line in open(records_path):
    rec = json.loads(line)
    k = (rec.get("stage"), rec.get("statement"))
    run, mod = pending[k][seen[k]]
    seen[k] += 1
    rows.append((run, mod, rec))

modules = sorted({mod for _, mod, _ in rows})

# ---- the computed descent map, and the tier cross-check ------------------------------------
# `independent` -> I, `ancestor` -> II. `exhausted` is NEITHER: a walk that ran out of fuel has
# measured nothing, and silently calling it independent is the exact misreading
# report_reference_descent's third outcome exists to prevent.
computed = {}
exhausted = []
for line in open(descent_path):
    kind, script, stmt = line.rstrip("\n").split("\t")
    if kind == "exhausted":
        exhausted.append(stmt)
        continue
    computed[stmt] = "I" if kind == "independent" else "II"

disagree = []
for mod in modules:
    for stmt, tier in (bmods.get(mod, {}).get("tiers") or {}).items():
        got = computed.get(stmt)
        if got is None or got != tier:
            disagree.append((mod, stmt, tier, got or "not reported"))

# ---- per-module measurement -----------------------------------------------------------------
# The four values of the record's `outcome` field, as docs/reference/diagnostics.md lists them and
# BimodalLib/Diagnostics/Record.lean emits them. A value spelled differently here counts nothing.
OUTCOMES = ["closed_by_rules", "closed_with_leaf_automation", "closed_with_term_escape",
            "not_closed"]
measured = {}
for mod in modules:
    repro_a = [r for rn, m, r in rows
               if m == mod and rn == "A" and r.get("stage") == "reprove"]
    repro_b = [r for rn, m, r in rows
               if m == mod and rn == "B" and r.get("stage") == "reprove"]
    counts = {o: sum(1 for r in repro_a if r.get("outcome") == o) for o in OUTCOMES}
    measured[mod] = {
      "entries": len(repro_a),
      "run_b_variants": len(repro_b),
      "escapes": sum(1 for r in repro_a if (r.get("escape_size") or 0) > 0),
      **counts,
    }

# ---- --update-baseline ----------------------------------------------------------------------
if UPDATE:
    added = []
    for mod in modules:
        row = bmods.get(mod)
        frag = next((r.get("fragment") for rn, m, r in rows if m == mod), "unknown")
        if row is None:
            row = {"gate": "two", "fragment": frag,
                   "entries_planned": measured[mod]["entries"]}
            bmods[mod] = row
            added.append(mod)
        row["fragment"] = frag
        row.setdefault("entries_planned", measured[mod]["entries"])
        row["entries"] = measured[mod]["entries"]
        row["closed_by_rules"] = measured[mod]["closed_by_rules"]
        row["closed_with_leaf_automation"] = measured[mod]["closed_with_leaf_automation"]
        row["term_mode_escapes"] = measured[mod]["closed_with_term_escape"]
        row["not_closed"] = measured[mod]["not_closed"]
        row["tiers"] = {stmt: computed[stmt]
                        for rn, m, r in rows if m == mod and rn == "A"
                        for stmt in [r.get("statement")] if stmt in computed}
    with open(baseline_path, "w") as fh:
        json.dump(baseline, fh, indent=2)
        fh.write("\n")
    print("--update-baseline: rewrote %s from this run's measurement" % baseline_path)
    for mod in added:
        print("  ADDED %s with gate=two and entries_planned=%d -- confirm the gate and the"
              " planned count by hand; neither is measurable"
              % (mod, bmods[mod]["entries_planned"]))
    print("")

# ---- the aggregates -------------------------------------------------------------------------
escape_of = {(rn, r["statement"]): (r.get("escape_size") or 0)
             for rn, _, r in rows if r.get("stage") == "reprove"}

def brevity(comp):
    script = sum(r["script_length"] for r in comp)
    hand = sum(r["hand_proof_length"] for r in comp)
    wins = sum(1 for r in comp if r["script_length"] < r["hand_proof_length"])
    ties = sum(1 for r in comp if r["script_length"] == r["hand_proof_length"])
    losses = sum(1 for r in comp if r["script_length"] > r["hand_proof_length"])
    zeros = sum(1 for r in comp if r["hand_proof_length"] == 0)
    return script, hand, wins, ties, losses, zeros

def planned_landed(mods):
    planned = sum((bmods.get(m, {}).get("entries_planned") or 0) for m in mods)
    landed = sum(measured[m]["entries"] for m in mods)
    return planned, landed

def gate_modules(gate):
    return [m for m in modules if bmods.get(m, {}).get("gate") == gate]

unknown = [m for m in modules if m not in bmods]
g1 = gate_modules("one")
g2 = gate_modules("two")

# -- gate one, with its own run-A/run-B pair, unchanged in substance -------------------------
if g1:
    compare_A = [r for rn, m, r in rows
                 if m in g1 and rn == "A" and r.get("stage") == "compare"]
    compare_B = {r["statement"]: r for rn, m, r in rows
                 if m in g1 and rn == "B" and r.get("stage") == "compare"}
    SELECTION = {
      "A": [("A", r) for r in compare_A],
      "B": [(("B" if r["statement"] in compare_B else "A"),
             compare_B.get(r["statement"], r)) for r in compare_A],
    }
    VARIED = sorted(compare_B)
    for run in ("A", "B"):
        labelled = SELECTION[run]
        comp = [r for _, r in labelled]
        if not comp:
            continue
        erun = {r["statement"]: rn for rn, r in labelled}
        script, hand, wins, ties, losses, _ = brevity(comp)
        long_escapes = [r["statement"] for r in comp
                        if escape_of.get((erun[r["statement"]], r["statement"]), 0)
                        > r["hand_proof_length"]]
        agg = "PASS" if script < hand else "FAIL"
        maj = "PASS" if wins * 2 > len(comp) else "FAIL"
        esc = "FAIL" if long_escapes else "PASS"
        print("GATE ONE run %s: %d entries, script %d against hand %d"
              % (run, len(comp), script, hand))
        print("  aggregate shorter                     : %s" % agg)
        print("  shorter for a clear majority          : %s (%d win, %d tie, %d loss)"
              % (maj, wins, ties, losses))
        print("  no escape longer than its original    : %s%s"
              % (esc, "" if esc == "PASS" else " (" + ", ".join(long_escapes) + ")"))
        if run == "A":
            print("  VERDICT (run A alone)                 : %s"
                  % ("GO" if agg == maj == esc == "PASS" else "RE-PLAN"))
    planned, landed = planned_landed(g1)
    print("  planned %d, landed %d, difference %d" % (planned, landed, planned - landed))
    print("  run B varies %d of the %d entries (%s); the rest are run A's own scripts, so the two"
          % (len(VARIED), len(compare_A), ", ".join(VARIED) or "none"))
    print("  aggregates are over the same selection. The verdict rests on run A alone; run B is")
    print("  reported beside it and counts toward nothing.")
    print("")

# -- gate two, two tiers, reported apart ------------------------------------------------------
if g2:
    comp2 = [r for rn, m, r in rows
             if m in g2 and rn == "A" and r.get("stage") == "compare"]
    untiered = [r["statement"] for r in comp2 if r["statement"] not in computed]
    for tier, label, note_line in (
        ("I", "TIER I (independent -- adequacy)",
         "These rows carry the brevity conclusion: the script's closure does not reach the"
         " statement it is measured against."),
        ("II", "TIER II (ancestor -- packaging)",
         "EXCLUDED FROM EVERY BREVITY CLAUSE: each script invokes a rule that descends from the"
         " statement it is measured against, so the figure measures packaging, not reach."),
    ):
        comp = [r for r in comp2 if computed.get(r["statement"]) == tier]
        if not comp:
            continue
        script, hand, wins, ties, losses, zeros = brevity(comp)
        print("GATE TWO %s: %d entries, script %d against hand %d"
              % (label, len(comp), script, hand))
        print("  wins/ties/losses                      : %d win, %d tie, %d loss"
              % (wins, ties, losses))
        print("  zero-denominator rows                 : %d of %d (%.1f%%) -- a term reference"
              " proof, so hand_proof_length is 0 and the row is an automatic loss"
              % (zeros, len(comp), 100.0 * zeros / len(comp)))
        print("  %s" % note_line)
        print("")
    planned, landed = planned_landed(g2)
    print("GATE TWO coverage: planned %d, landed %d, difference %d"
          % (planned, landed, planned - landed))
    print("  The difference is the only place an excluded entry appears in the measurement at"
          " all.")
    print("  An entry that does not close emits no record, so a coverage figure read off the")
    print("  dataset alone counts only what closed.")
    if untiered:
        print("  %d compare row(s) have no computed tier and are in NEITHER aggregate: %s"
              % (len(untiered), ", ".join(sorted(untiered))))
    print("")

# -- the per-module table ---------------------------------------------------------------------
print("PER-MODULE OUTCOMES (run A only; run-B variants counted separately)")
print("  %-52s %5s %5s %4s %4s %4s %5s %4s %4s"
      % ("module", "gate", "tier", "pln", "lnd", "rul", "leaf", "esc", "n/c"))
for mod in modules:
    row = bmods.get(mod, {})
    m = measured[mod]
    tiers = {computed.get(r.get("statement")) for rn, mm, r in rows
             if mm == mod and rn == "A" and r.get("stage") == "reprove"}
    tiers.discard(None)
    tiercol = "/".join(sorted(tiers)) or "-"
    print("  %-52s %5s %5s %4s %4d %4d %5d %4d %4d"
          % (mod.replace("BimodalLib/ProofMode/", ""), row.get("gate", "?"), tiercol,
             row.get("entries_planned", "?"), m["entries"], m["closed_by_rules"],
             m["closed_with_leaf_automation"], m["escapes"], m["not_closed"]))
print("")
print("`n/c` (not_closed) is STRUCTURALLY ALWAYS 0 and is not evidence that every selected entry")
print("closed. An entry that does not close is not a declaration -- `reprove X as Y := t`")
print("elaborates `t` against the registered statement's type and rejects an unresolved")
print("metavariable -- so it has no pairing row and emits no record. The outcome exists in the")
print("record schema and is unreachable from an entry module. Read the planned-against-landed")
print("lines above for what did not land.")
print("")

# ---- refusals, last, so the figures are printed before the exit -----------------------------
rc = 0
if exhausted:
    print("DESCENT FUEL EXHAUSTED for %d script(s): %s"
          % (len(exhausted), ", ".join(sorted(exhausted))), file=sys.stderr)
    print("An exhausted walk has measured nothing. Those rows are in neither tier aggregate.",
          file=sys.stderr)

if unknown:
    print("", file=sys.stderr)
    print("MODULE(S) MISSING FROM %s: %s" % (baseline_path, ", ".join(unknown)), file=sys.stderr)
    print("Gate membership and the planned entry count are editorial facts, not measurements, so"
          " they cannot be inferred. Run --update-baseline to add the row, then confirm its"
          " `gate` and `entries_planned` by hand.", file=sys.stderr)
    rc = max(rc, 4)

if disagree:
    print("", file=sys.stderr)
    print("TIER COLUMN DISAGREES WITH THE COMPUTED DESCENT:", file=sys.stderr)
    for mod, stmt, want, got in disagree:
        print("  %s: %s -- baseline says tier %s, report_reference_descent computes %s"
              % (mod, stmt, want, got), file=sys.stderr)
    print("The tier column is a measurement, not a maintained opinion. Either the descent moved"
          " (re-run --update-baseline and say so in the report) or the column was edited by hand"
          " (don't).", file=sys.stderr)
    rc = max(rc, 5)

regressions = []
for mod in modules:
    row = bmods.get(mod)
    if row is None:
        continue
    m = measured[mod]
    was_e = row.get("entries")
    if was_e is not None and m["entries"] < was_e:
        regressions.append((mod, "landed entries", was_e, m["entries"]))
    was_c = (row.get("closed_by_rules") or 0) + (row.get("closed_with_leaf_automation") or 0)
    now_c = m["closed_by_rules"] + m["closed_with_leaf_automation"]
    if row.get("closed_by_rules") is not None and now_c < was_c:
        regressions.append((mod, "closed entries (by rules + leaf automation)", was_c, now_c))
if regressions:
    print("", file=sys.stderr)
    print("COVERAGE REGRESSION against %s:" % baseline_path, file=sys.stderr)
    for mod, what, was, now in regressions:
        print("  %s: %s fell from %d to %d" % (mod, what, was, now), file=sys.stderr)
    print("A fragment already swept may not lose coverage silently. Fix the rule set or the"
          " scripts; if the fall is deliberate, say so in the report and run --update-baseline.",
          file=sys.stderr)
    rc = max(rc, 4)

sys.exit(rc)
VERDICT_PY
}

VERDICT_RC=0
if [ "$JSON_MODE" -eq 1 ]; then
  verdict >&2 || VERDICT_RC=$?
else
  verdict || VERDICT_RC=$?
fi
if [ "$VERDICT_RC" -ne 0 ]; then
  exit "$VERDICT_RC"
fi

note "measured-surface commit: $HEAD_SURFACE"
