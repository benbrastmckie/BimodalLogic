#!/usr/bin/env bash
# Run production dataset generation for BMLogic training data.
#
# Usage:
#   ./scripts/run_dataset_generation.sh c4          # Complexity 4, exhaustive, ~500 formulas
#   ./scripts/run_dataset_generation.sh c5          # Complexity 5, exhaustive, ~1.5K formulas
#   ./scripts/run_dataset_generation.sh c6          # Complexity 6, exhaustive, ~5K formulas
#   ./scripts/run_dataset_generation.sh c7          # Complexity 7, exhaustive, ~14K formulas
#   ./scripts/run_dataset_generation.sh c8          # Complexity 8, exhaustive -- NOT CURRENTLY RUNNABLE
#                                                   # (~65 GiB RSS to enumerate; see run_c8)
#   ./scripts/run_dataset_generation.sh c9          # Complexity 9, stratified, ~30K formulas (2-5 min)
#   ./scripts/run_dataset_generation.sh c11         # Complexity 11, stratified, ~500K-2M formulas (1-4h)
#   ./scripts/run_dataset_generation.sh c12         # Complexity 12, stratified, ~500K-2M formulas (2-6h)
#   ./scripts/run_dataset_generation.sh smoke       # Quick validation run (20 formulas)
#   ./scripts/run_dataset_generation.sh all         # All tiers: c4-c9, c11, c12
#   ./scripts/run_dataset_generation.sh --dry-run c5  # Print commands without executing
#
# Resume support:
#   If a previous run was interrupted, partial output files are preserved. On the
#   next run, the script detects partial output and prompts to resume or restart.
#   Resume loads the formula list from a checkpoint file to ensure deterministic
#   ordering, then skips already-labeled formulas and appends new results.
#
#   ./scripts/run_dataset_generation.sh --resume c9    # Always resume (no prompt)
#   ./scripts/run_dataset_generation.sh --no-resume c9 # Always restart fresh (no prompt)
#
# Progress output:
#   The generator emits periodic progress lines to stdout with [tag] prefixes:
#     [gen]   - Overall generation phase start/end timing
#     [enum]  - Per-complexity-level enumeration progress (count, rate, elapsed)
#     [valid] - Axiom seeding (every 10%) and Nec/MP closure round stats
#     [label] - Labeling progress every 1000 formulas (rate, ETA, valid/timeout %)
#   Use grep to filter: ./scripts/run_dataset_generation.sh c5 2>&1 | grep '^\[label\]'
#
# Prerequisites:
#   lake build dataset_generator
#
# Shared `.lake` lock:
#   Before generating, the script rebuilds dataset_generator under the shared
#   build lock (`.lake/build-guard.lock`), inside a subshell, and releases the
#   lock when that subshell exits. It does not hold the lock for the run: a tier
#   lasts hours and a held lock would starve every guarded build. The `lake exe`
#   calls run outside the lock by design. See `locked_prebuild`.
#
# Output:
#   data/bmlogic-c4.jsonl  + data/bmlogic-c4_metadata.json   (complexity-4, exhaustive)
#   data/bmlogic-c5.jsonl  + data/bmlogic-c5_metadata.json   (complexity-5, exhaustive)
#   data/bmlogic-c6.jsonl  + data/bmlogic-c6_metadata.json   (complexity-6, exhaustive)
#   data/bmlogic-c7.jsonl  + data/bmlogic-c7_metadata.json   (complexity-7, exhaustive)
#   data/bmlogic-c8.jsonl  + data/bmlogic-c8_metadata.json   (complexity-8, exhaustive)
#   data/bmlogic-c9.jsonl  + data/bmlogic-c9_metadata.json   (complexity-9, stratified)
#   data/bmlogic-c11.jsonl + data/bmlogic-c11_metadata.json  (complexity-11, stratified)
#   data/bmlogic-c12.jsonl + data/bmlogic-c12_metadata.json  (complexity-12, stratified)
#
# Feasibility gates (per run):
#   - Timeout rate < 20%
#   - Valid fraction >= 15%
#   - At least 3 distinct GoalCategory types

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

DRY_RUN=false
# Resume mode: "auto" (prompt), "always" (--resume), "never" (--no-resume)
RESUME_MODE="auto"
SKIP_DEDUP=false
# Track partial output files for cleanup on interruption
PARTIAL_FILES=()

# --- Signal handling and cleanup ---

cleanup() {
    local exit_code=$?
    if [ ${#PARTIAL_FILES[@]} -gt 0 ] && [ $exit_code -ne 0 ]; then
        echo ""
        echo "=== Interrupted (exit code $exit_code) ==="
        for f in "${PARTIAL_FILES[@]}"; do
            if [ -f "$f" ]; then
                local lines
                lines=$(wc -l < "$f" 2>/dev/null || echo "0")
                echo "  Partial output: $f ($lines lines)"
                local checkpoint="${f%.jsonl}.checkpoint"
                if [ -f "$checkpoint" ]; then
                    echo "  Checkpoint file: $checkpoint (for deterministic resume)"
                fi
            fi
        done
        echo "  Re-run the same command to resume from where it left off."
        echo "  Use --no-resume to start fresh instead."
    fi
}

trap cleanup EXIT INT TERM

# --- Prerequisite checking ---

check_prereqs() {
    local generator="$PROJECT_ROOT/.lake/build/bin/dataset_generator"
    if [ ! -x "$generator" ]; then
        echo "ERROR: dataset_generator binary not found at $generator"
        echo "Run 'lake build dataset_generator' first."
        exit 1
    fi
}

# --- Resume detection ---

# Validate the last line of a JSONL file is valid JSON.
# If invalid, truncate the last line and return the adjusted line count.
# Args: $1 = jsonl file path
# Sets: VALIDATED_LINES = line count after validation/truncation
validate_last_line() {
    local jsonl_file="$1"
    local lines
    lines=$(wc -l < "$jsonl_file" 2>/dev/null || echo "0")

    if [ "$lines" -eq 0 ]; then
        VALIDATED_LINES=0
        return
    fi

    # Check if last line is valid JSON
    if tail -1 "$jsonl_file" | python3 -m json.tool > /dev/null 2>&1; then
        VALIDATED_LINES="$lines"
    else
        echo "  WARNING: Last line of $jsonl_file is not valid JSON (likely interrupted mid-write)"
        if [ "$DRY_RUN" = true ]; then
            echo "  [dry-run] Would truncate last line for clean resume"
            VALIDATED_LINES=$((lines - 1))
        else
            echo "  Truncating last line for clean resume..."
            # Remove the last line (corrupt partial write)
            head -n $((lines - 1)) "$jsonl_file" > "${jsonl_file}.tmp"
            mv "${jsonl_file}.tmp" "$jsonl_file"
            VALIDATED_LINES=$((lines - 1))
            echo "  Truncated to $VALIDATED_LINES valid lines"
        fi
    fi
}

# Detect partial output and determine resume parameters.
# Args: $1 = output jsonl file path
# Sets: RESUME_FROM = number of lines to skip (0 = fresh start)
#        RESUME_FLAGS = extra flags to pass to the generator
detect_resume() {
    local output_file="$1"
    local checkpoint_file="${output_file%.jsonl}.checkpoint"
    RESUME_FROM=0
    RESUME_FLAGS=""

    # No partial file = fresh start
    if [ ! -f "$output_file" ] || [ ! -s "$output_file" ]; then
        return
    fi

    # Validate and get line count
    validate_last_line "$output_file"
    local line_count="$VALIDATED_LINES"

    if [ "$line_count" -eq 0 ]; then
        # Empty or fully truncated -- treat as fresh start
        if [ "$DRY_RUN" = false ]; then
            rm -f "$output_file"
        fi
        return
    fi

    # We have partial output -- decide what to do based on RESUME_MODE
    case "$RESUME_MODE" in
        always)
            echo "  Resuming from line $line_count (--resume mode)"
            RESUME_FROM="$line_count"
            ;;
        never)
            if [ "$DRY_RUN" = true ]; then
                echo "  [dry-run] Would remove partial output and start fresh (--no-resume mode)"
            else
                echo "  Removing partial output and starting fresh (--no-resume mode)"
                rm -f "$output_file" "$checkpoint_file"
            fi
            return
            ;;
        auto)
            echo ""
            echo "  Found partial output: $output_file ($line_count lines)"
            if [ -f "$checkpoint_file" ]; then
                echo "  Checkpoint file found: $checkpoint_file (deterministic resume available)"
            else
                echo "  WARNING: No checkpoint file found -- resume will re-enumerate formulas"
            fi
            # In dry-run mode or non-interactive, default to resume
            if [ "$DRY_RUN" = true ]; then
                echo "  [dry-run] Would prompt to resume from line $line_count"
                RESUME_FROM="$line_count"
            elif [ -t 0 ]; then
                echo ""
                read -r -p "  Resume from line $line_count? [Y/n/restart] " response
                case "${response,,}" in
                    n|no|restart)
                        echo "  Starting fresh..."
                        if [ "$DRY_RUN" = false ]; then
                            rm -f "$output_file" "$checkpoint_file"
                        fi
                        return
                        ;;
                    *)
                        echo "  Resuming from line $line_count"
                        RESUME_FROM="$line_count"
                        ;;
                esac
            else
                # Non-interactive: default to resume
                echo "  Non-interactive mode: resuming from line $line_count (use --no-resume to start fresh)"
                RESUME_FROM="$line_count"
            fi
            ;;
    esac

    # Build resume flags
    RESUME_FLAGS="--resume-from $RESUME_FROM"
    if [ -f "$checkpoint_file" ]; then
        RESUME_FLAGS="$RESUME_FLAGS --use-checkpoint --checkpoint-file $checkpoint_file"
    fi
}

# --- Post-run validation ---

validate_output() {
    local jsonl_file="$1"
    local meta_file="${jsonl_file%.jsonl}_metadata.json"

    if [ ! -f "$jsonl_file" ]; then
        echo "  WARNING: Output file $jsonl_file does not exist"
        return 1
    fi

    local lines
    lines=$(wc -l < "$jsonl_file")
    if [ "$lines" -eq 0 ]; then
        echo "  WARNING: Output file $jsonl_file is empty"
        return 1
    fi

    # Check first line is valid JSON
    if ! head -1 "$jsonl_file" | python3 -m json.tool > /dev/null 2>&1; then
        echo "  WARNING: First line of $jsonl_file is not valid JSON"
        return 1
    fi

    # Check last line is valid JSON
    if ! tail -1 "$jsonl_file" | python3 -m json.tool > /dev/null 2>&1; then
        echo "  WARNING: Last line of $jsonl_file is not valid JSON"
        return 1
    fi

    if [ -f "$meta_file" ]; then
        if ! python3 -m json.tool < "$meta_file" > /dev/null 2>&1; then
            echo "  WARNING: Metadata file $meta_file is not valid JSON"
            return 1
        fi
    fi

    echo "  Validation passed: $lines lines, first/last lines are valid JSON"
    return 0
}

# Clean up checkpoint file after successful completion
cleanup_checkpoint() {
    local output_file="$1"
    local checkpoint_file="${output_file%.jsonl}.checkpoint"
    if [ -f "$checkpoint_file" ]; then
        rm -f "$checkpoint_file"
        echo "  Cleaned up checkpoint file: $checkpoint_file"
    fi
}

# --- Dry-run wrapper ---

run_cmd() {
    if [ "$DRY_RUN" = true ]; then
        echo "[dry-run] $*"
    else
        "$@"
    fi
}

# --- Run functions ---

# Ensure data directory exists
mkdir -p data

run_smoke() {
    echo "=== Smoke Test (complexity 3, 20 formulas) ==="
    PARTIAL_FILES+=("data/smoke-test.jsonl")
    run_cmd lake exe dataset_generator -- \
        --max-complexity 3 \
        --output data/smoke-test.jsonl
    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo "Smoke test output:"
        wc -l data/smoke-test.jsonl
        cat data/smoke-test_metadata.json
        echo ""
        validate_output data/smoke-test.jsonl
        # Clean up
        rm -f data/smoke-test.jsonl data/smoke-test_metadata.json data/smoke-test.checkpoint
        echo "Smoke test files cleaned up."
    fi
    PARTIAL_FILES=("${PARTIAL_FILES[@]/data\/smoke-test.jsonl/}")
}

run_c4() {
    local output_file="data/bmlogic-c4.jsonl"
    echo "=== C4 Production Run (complexity 4, exhaustive, ~500 formulas) ==="
    echo "Started at: $(date -Iseconds)"

    detect_resume "$output_file"
    PARTIAL_FILES+=("$output_file")

    # shellcheck disable=SC2086
    run_cmd time lake exe dataset_generator -- \
        --max-complexity 4 \
        --max-modal-depth 2 \
        --max-temporal-depth 2 \
        --valid-seed-count 1000 \
        --output "$output_file" \
        --mode exhaustive \
        --include-duals \
        $EXTRA_FLAGS \
        $RESUME_FLAGS
    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo "Completed at: $(date -Iseconds)"
        echo "Output:"
        wc -l "$output_file"
        cat data/bmlogic-c4_metadata.json
        echo ""
        validate_output "$output_file"
        cleanup_checkpoint "$output_file"
    fi
    PARTIAL_FILES=("${PARTIAL_FILES[@]/data\/bmlogic-c4.jsonl/}")
}

run_c5() {
    local output_file="data/bmlogic-c5.jsonl"
    echo "=== C5 Production Run (complexity 5, exhaustive, ~1.5K formulas) ==="
    echo "Started at: $(date -Iseconds)"

    # Check for resume
    detect_resume "$output_file"
    PARTIAL_FILES+=("$output_file")

    # Exhaustive enumeration of all complexity-5 bimodal formulas with duals.
    # shellcheck disable=SC2086
    run_cmd time lake exe dataset_generator -- \
        --max-complexity 5 \
        --max-modal-depth 2 \
        --max-temporal-depth 2 \
        --valid-seed-count 2000 \
        --output "$output_file" \
        --mode exhaustive \
        --include-duals \
        $EXTRA_FLAGS \
        $RESUME_FLAGS
    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo "Completed at: $(date -Iseconds)"
        echo "Output:"
        wc -l "$output_file"
        cat data/bmlogic-c5_metadata.json
        echo ""
        validate_output "$output_file"
        cleanup_checkpoint "$output_file"
    fi
    PARTIAL_FILES=("${PARTIAL_FILES[@]/data\/bmlogic-c5.jsonl/}")
}

run_c6() {
    local output_file="data/bmlogic-c6.jsonl"
    echo "=== C6 Production Run (complexity 6, exhaustive, ~5K formulas) ==="
    echo "Started at: $(date -Iseconds)"

    detect_resume "$output_file"
    PARTIAL_FILES+=("$output_file")

    # shellcheck disable=SC2086
    run_cmd time lake exe dataset_generator -- \
        --max-complexity 6 \
        --max-modal-depth 2 \
        --max-temporal-depth 2 \
        --valid-seed-count 3000 \
        --output "$output_file" \
        --mode exhaustive \
        --include-duals \
        $EXTRA_FLAGS \
        $RESUME_FLAGS
    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo "Completed at: $(date -Iseconds)"
        echo "Output:"
        wc -l "$output_file"
        cat data/bmlogic-c6_metadata.json
        echo ""
        validate_output "$output_file"
        cleanup_checkpoint "$output_file"
    fi
    PARTIAL_FILES=("${PARTIAL_FILES[@]/data\/bmlogic-c6.jsonl/}")
}

run_c7() {
    local output_file="data/bmlogic-c7.jsonl"
    echo "=== C7 Production Run (complexity 7, exhaustive, ~50K formulas) ==="
    echo "Started at: $(date -Iseconds)"

    # Check for resume
    detect_resume "$output_file"
    PARTIAL_FILES+=("$output_file")

    # Exhaustive enumeration of all complexity-7 bimodal formulas with duals.
    # shellcheck disable=SC2086
    run_cmd time lake exe dataset_generator -- \
        --max-complexity 7 \
        --max-modal-depth 2 \
        --max-temporal-depth 2 \
        --valid-seed-count 5000 \
        --output "$output_file" \
        --mode exhaustive \
        --include-duals \
        $EXTRA_FLAGS \
        $RESUME_FLAGS
    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo "Completed at: $(date -Iseconds)"
        echo "Output:"
        wc -l "$output_file"
        cat data/bmlogic-c7_metadata.json
        echo ""
        validate_output "$output_file"
        cleanup_checkpoint "$output_file"
    fi
    PARTIAL_FILES=("${PARTIAL_FILES[@]/data\/bmlogic-c7.jsonl/}")
}

run_c8() {
    local output_file="data/bmlogic-c8.jsonl"
    echo "=== C8 Production Run (complexity 8, exhaustive) ==="
    echo "WARNING: exhaustive c8 is not currently runnable on a workstation --"
    echo "         ~62M formulas pre-dedup, needing ~65 GiB resident to enumerate"
    echo "         (30 GiB machine), then ~150-250 GiB of JSONL and hours of labeling."
    echo "         See the measurement in run_c9's NOTE before launching this."
    echo "Started at: $(date -Iseconds)"

    detect_resume "$output_file"
    PARTIAL_FILES+=("$output_file")

    # Exhaustive enumeration of all complexity-8 bimodal formulas with duals.
    # No cap (default is unlimited).
    #
    # The "~1.7M formulas at level 8, 60-90 min" figure this tier was written
    # against is wrong by more than an order of magnitude. Measured 2026-11-28,
    # level 7 alone enumerates 6,115,038 formulas and the per-level growth ratio
    # is ~8.96x, so level 8 projects to ~55M pre-dedup. Enumeration accumulates
    # every level before any dedup step runs and costs ~1.1 KiB resident per
    # formula, so c8 needs ~65 GiB on a 30 GiB machine: this tier cannot finish
    # here. The full measurement and its three walls -- memory, disk, labeling
    # time -- are recorded in run_c9's NOTE.
    # shellcheck disable=SC2086
    run_cmd time lake exe dataset_generator -- \
        --max-complexity 8 \
        --max-modal-depth 2 \
        --max-temporal-depth 2 \
        --valid-seed-count 5000 \
        --output "$output_file" \
        --mode exhaustive \
        --include-duals \
        $EXTRA_FLAGS \
        $RESUME_FLAGS
    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo "Completed at: $(date -Iseconds)"
        echo "Output:"
        wc -l "$output_file"
        cat data/bmlogic-c8_metadata.json
        echo ""
        validate_output "$output_file"
        cleanup_checkpoint "$output_file"
    fi
    PARTIAL_FILES=("${PARTIAL_FILES[@]/data\/bmlogic-c8.jsonl/}")
}

run_c9() {
    local output_file="data/bmlogic-c9.jsonl"
    echo "=== C9 Production Run (complexity 9, stratified, ~30K formulas, est. 2-5 min) ==="
    echo "Started at: $(date -Iseconds)"

    # Check for resume
    detect_resume "$output_file"
    PARTIAL_FILES+=("$output_file")

    # Stratified: exhaustive up to c7, sampled at c8/c9.
    #
    # NOTE: exhaustive c9 is infeasible on this hardware, and so is exhaustive
    # c8. This replaces an earlier "~11M formulas, >12h" estimate. Everything
    # below was measured on 2026-11-28 with this tier's own flags (3 atoms,
    # modal <= 2, temporal <= 2, --include-duals) by running the generator and
    # reading its own progress output.
    #
    # Enumerated population per exact level (pre-dedup, what [enum] reports):
    #
    #   level 3:       684    level 6:     682,504
    #   level 4:     7,852    level 7:   6,115,038
    #   level 5:    75,851    cumulative through level 7: 6,881,929
    #
    # The per-level growth ratio is a tight 8.96-9.00x across 5->6->7, so level 8
    # projects to ~55M and level 9 to ~490M: ~62M enumerated for c8, ~552M for c9.
    #
    # The pipeline then shrinks that, measured end to end at c5:
    #   84,387 enumerated -> 80,245 after structural dedup -> 99,068 after dual
    #   enrichment -> 32,160 after atom-permutation canonicalization (a measured
    #   3.0x cut) -> labeled. Net multiplier 0.38 labeled records per enumerated
    #   formula at c5; the shipped c7 dataset's 1,646,512 records imply ~0.24 at
    #   c7, so the multiplier falls as complexity rises.
    #
    # Three walls follow, any one disqualifying:
    #   memory: BINDING, and dedup cannot relieve it, because enumeration
    #           accumulates every level into one array before any dedup step is
    #           reached. Measured 1.1 KiB resident per enumerated formula: the
    #           probe hit 7.1 GiB RSS at level 7 in 13 seconds and was killed by
    #           its own cap. Level 8 needs ~65 GiB and level 9 ~580 GiB, on a
    #           30 GiB machine. Exhaustive c8 cannot finish enumerating here.
    #   disk:   the checkpoint is written before canonical dedup, at a measured
    #           207 bytes/formula: ~14 GiB for c8 and ~125 GiB for c9, before any
    #           JSONL exists. Free space on this volume is ~19 GiB. The JSONL on
    #           top, at the shipped c7 density of 10,497 bytes/record, is
    #           ~150-250 GiB for c8 and ~2 TiB for c9.
    #   time:   ~10 hours for c8 and ~3.7 days for c9 at the optimistic
    #           ~663 formulas/sec labeling rate. A single-threaded rate measured
    #           the same day was ~54 formulas/sec at complexity <= 5, which puts
    #           c8 at ~5 days and c9 at ~45 days.
    #
    # Stratified is therefore c9's settled choice, not a placeholder pending a
    # probe. The probe has been run.
    # shellcheck disable=SC2086
    run_cmd time lake exe dataset_generator -- \
        --max-complexity 9 \
        --max-modal-depth 2 \
        --max-temporal-depth 2 \
        --max-formulas 100000 \
        --valid-seed-count 5000 \
        --output "$output_file" \
        --mode stratified \
        --stratified-quotas "8:30000,9:70000" \
        --include-duals \
        $EXTRA_FLAGS \
        $RESUME_FLAGS
    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo "Completed at: $(date -Iseconds)"
        echo "Output:"
        wc -l "$output_file"
        cat data/bmlogic-c9_metadata.json
        echo ""
        validate_output "$output_file"
        cleanup_checkpoint "$output_file"
    fi
    PARTIAL_FILES=("${PARTIAL_FILES[@]/data\/bmlogic-c9.jsonl/}")
}

run_c11() {
    local output_file="data/bmlogic-c11.jsonl"
    echo "=== C11 Production Run (complexity 11, stratified, ~500K-2M formulas, est. 1-4h) ==="
    echo "Started at: $(date -Iseconds)"

    # Check for resume
    detect_resume "$output_file"
    PARTIAL_FILES+=("$output_file")

    # Stratified enumeration: exhaustive up to c9, sampled at c10/c11.
    # Quotas: c10 = 100K samples, c11 = 300K samples (0 = exhaustive for c1-c9).
    # NOTE: generateValidBatch was optimized from O(n^2) to O(n) MP closure.
    # 10000 seeds is now feasible with HashMap-based implication index; provides
    # strong valid enrichment for the larger c11 formula pool.
    # shellcheck disable=SC2086
    run_cmd time lake exe dataset_generator -- \
        --max-complexity 11 \
        --max-modal-depth 2 \
        --max-temporal-depth 2 \
        --max-formulas 2000000 \
        --valid-seed-count 10000 \
        --output "$output_file" \
        --mode stratified \
        --stratified-quotas "10:100000,11:300000" \
        --include-duals \
        $EXTRA_FLAGS \
        $RESUME_FLAGS
    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo "Completed at: $(date -Iseconds)"
        echo "Output:"
        wc -l "$output_file"
        cat data/bmlogic-c11_metadata.json
        echo ""
        validate_output "$output_file"
        cleanup_checkpoint "$output_file"
    fi
    PARTIAL_FILES=("${PARTIAL_FILES[@]/data\/bmlogic-c11.jsonl/}")
}

run_c12() {
    local output_file="data/bmlogic-c12.jsonl"
    echo "=== C12 Production Run (complexity 12, stratified, ~500K-2M formulas, est. 2-6h) ==="
    echo "Started at: $(date -Iseconds)"

    detect_resume "$output_file"
    PARTIAL_FILES+=("$output_file")

    # Stratified enumeration: exhaustive up to c8, sampled at c9-c12.
    # shellcheck disable=SC2086
    run_cmd time lake exe dataset_generator -- \
        --max-complexity 12 \
        --max-modal-depth 2 \
        --max-temporal-depth 2 \
        --max-formulas 2000000 \
        --valid-seed-count 10000 \
        --output "$output_file" \
        --mode stratified \
        --stratified-quotas "9:50000,10:100000,11:300000,12:500000" \
        --include-duals \
        $EXTRA_FLAGS \
        $RESUME_FLAGS
    if [ "$DRY_RUN" = false ]; then
        echo ""
        echo "Completed at: $(date -Iseconds)"
        echo "Output:"
        wc -l "$output_file"
        cat data/bmlogic-c12_metadata.json
        echo ""
        validate_output "$output_file"
        cleanup_checkpoint "$output_file"
    fi
    PARTIAL_FILES=("${PARTIAL_FILES[@]/data\/bmlogic-c12.jsonl/}")
}

# --- Scoped locked prebuild ---
#
# `lake exe` rebuilds its target implicitly whenever a source is stale, and that
# rebuild WRITES `.lake` with no lock: a scoped build of this kind is what leaves
# an import-closure olean removed-and-not-yet-rewritten under a concurrent
# reader, which then fails with `object file '...' of module ... does not exist`.
# So the rebuild is done here, explicitly, under the shared build lock, and the
# `lake exe` calls that follow find their targets fresh.
#
# The lock is `$PROJECT_ROOT/.lake/build-guard.lock`, the path
# `.claude/scripts/lake-build-guard.sh` publishes, taken exclusively in the same
# acquisition shape as scripts/check-evidence-probes.sh's `SHARED .lake LOCK`
# block and scripts/check-module-invariants.sh's `C1: build` block (non-blocking
# try, announced bounded wait, audible unserialized run when `flock` is absent);
# the alternatives those blocks reject are recorded at `C1: build`.
#
# SUBSHELL-SCOPED, NOT HELD TO EXIT. Those two scripts hold the lock until the
# process exits. This script must not: a generation run lasts hours, and a lock
# held that long would starve every guarded build on the tree. The lock fd is
# therefore opened INSIDE the subshell and closes when the subshell exits; there
# is no `flock -u`. The `lake exe` calls are deliberately left outside the lock:
# with the targets just built they have nothing to rebuild, and a build that
# changes the sources mid-run is outside what an advisory lock can cover.
#
# LEAF-ONLY. The lock is taken here and by no caller of this script: a parent
# that held it would exclude this subshell for the whole bound.
#
# `DATASET_LOCK_WAIT_S` overrides the bounded wait (default 600 s). It exists so
# the timeout branch can be exercised deliberately; it is a test affordance.
#
# Exit status: 1 on lock timeout (an ENVIRONMENT failure) and 1 on a failed
# prebuild, each with its own message.

locked_prebuild() {
    # $@ = lake targets to build
    local lock_wait="${DATASET_LOCK_WAIT_S:-600}"
    local lock_file="$PROJECT_ROOT/.lake/build-guard.lock"
    local rc=0
    (
        mkdir -p "$PROJECT_ROOT/.lake"
        if command -v flock >/dev/null 2>&1; then
            exec {PREBUILD_LOCK_FD}<>"$lock_file"
            if ! flock -n "$PREBUILD_LOCK_FD"; then
                echo "run_dataset_generation.sh: waiting on the shared build lock ($lock_file, up to ${lock_wait}s)" >&2
                if ! flock -w "$lock_wait" "$PREBUILD_LOCK_FD"; then
                    exit 75
                fi
            fi
        else
            echo "run_dataset_generation.sh: flock not found on PATH; prebuilding unserialized" >&2
        fi
        lake build "$@" || exit 1
        exit 0
    ) || rc=$?
    case "$rc" in
        0) ;;
        75)
            echo "ERROR (environment): timed out after ${lock_wait}s waiting for the shared build lock" >&2
            echo "  $lock_file" >&2
            echo "  Nothing was built or generated. Re-run once the concurrent build has finished." >&2
            exit 1
            ;;
        *)
            echo "ERROR: prebuild failed: lake build $*" >&2
            exit 1
            ;;
    esac
}

# --- Argument parsing ---

# Parse flags before the command
while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --resume)
            RESUME_MODE="always"
            shift
            ;;
        --no-resume)
            RESUME_MODE="never"
            shift
            ;;
        --skip-dedup)
            SKIP_DEDUP=true
            shift
            ;;
        *)
            break
            ;;
    esac
done

# Build extra generator flags
EXTRA_FLAGS=""
if [ "$SKIP_DEDUP" = true ]; then
    EXTRA_FLAGS="$EXTRA_FLAGS --skip-dedup"
fi

# Initialize RESUME_FLAGS for dry-run or no-partial cases
RESUME_FLAGS=""

# Check prerequisites (unless dry-run)
if [ "$DRY_RUN" = false ]; then
    check_prereqs
fi

# Rebuild the generator under the shared build lock, after the missing-binary
# check above so that check's contract is unchanged, and only for a command
# that will actually run the generator (not for help or an unknown command).
case "${1:-help}" in
    smoke|c4|c5|c6|c7|c8|c9|c11|c12|all)
        if [ "$DRY_RUN" = true ]; then
            echo "[dry-run] lake build dataset_generator (under the shared .lake build lock, released before generation)"
        else
            locked_prebuild dataset_generator
        fi
        ;;
esac

case "${1:-help}" in
    smoke)
        run_smoke
        ;;
    c4)
        run_c4
        ;;
    c5)
        run_c5
        ;;
    c6)
        run_c6
        ;;
    c7)
        run_c7
        ;;
    c8)
        run_c8
        ;;
    c9)
        run_c9
        ;;
    c11)
        run_c11
        ;;
    c12)
        run_c12
        ;;
    all)
        run_c4
        echo ""
        run_c5
        echo ""
        run_c6
        echo ""
        run_c7
        echo ""
        run_c8
        echo ""
        run_c9
        echo ""
        run_c11
        echo ""
        run_c12
        ;;
    help|--help|-h)
        echo "Usage: $0 [--dry-run] [--resume|--no-resume] [--skip-dedup] {smoke|c4|c5|c6|c7|c8|c9|c11|c12|all}"
        echo ""
        echo "Options:"
        echo "  --dry-run    Print commands without executing"
        echo "  --resume     Always resume from partial output (no prompt)"
        echo "  --no-resume  Always start fresh, removing partial output (no prompt)"
        echo "  --skip-dedup Skip atom-permutation canonicalization (faster for large datasets)"
        echo ""
        echo "Commands:"
        echo "  smoke   Quick 20-formula validation run"
        echo "  c4      Complexity 4, exhaustive, ~500 formulas (bmlogic-c4.jsonl)"
        echo "  c5      Complexity 5, exhaustive, ~1.5K formulas (bmlogic-c5.jsonl)"
        echo "  c6      Complexity 6, exhaustive, ~5K formulas (bmlogic-c6.jsonl)"
        echo "  c7      Complexity 7, exhaustive, ~14K formulas (bmlogic-c7.jsonl)"
        echo "  c8      Complexity 8, exhaustive -- NOT CURRENTLY RUNNABLE (needs ~65 GiB RSS)"
        echo "  c9      Complexity 9, stratified, ~30K formulas (bmlogic-c9.jsonl, est. 2-5 min)"
        echo "  c11     Complexity 11, stratified, ~500K-2M formulas (bmlogic-c11.jsonl, est. 1-4h)"
        echo "  c12     Complexity 12, stratified, ~500K-2M formulas (bmlogic-c12.jsonl, est. 2-6h)"
        echo "  all     Run all tiers: c4, c5, c6, c7, c8, c9, c11, c12 sequentially"
        echo ""
        echo "Resume behavior:"
        echo "  If a run is interrupted (Ctrl+C), partial output and checkpoint files"
        echo "  are preserved. On the next run, the script detects partial output and:"
        echo "    - Validates the last JSONL line (truncates if corrupt)"
        echo "    - Prompts to resume or restart (unless --resume/--no-resume is set)"
        echo "    - Uses the checkpoint file for deterministic formula ordering"
        echo "    - Skips already-labeled formulas and appends new results"
        echo ""
        echo "Progress output:"
        echo "  The generator emits progress lines with [tag] prefixes:"
        echo "    [gen]   Overall generation phase timing"
        echo "    [enum]  Per-complexity-level enumeration (count, rate, elapsed)"
        echo "    [valid] Axiom seeding and Nec/MP closure round stats"
        echo "    [label] Labeling progress (rate, ETA, valid/timeout %)"
        exit 0
        ;;
    *)
        echo "Unknown command: $1"
        echo "Usage: $0 [--dry-run] [--resume|--no-resume] {smoke|c4|c5|c6|c7|c8|c9|c11|c12|all}"
        exit 1
        ;;
esac
