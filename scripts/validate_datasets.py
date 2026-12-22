#!/usr/bin/env python3
"""
Dataset Schema Validation

Validates that all final datasets have consistent field schemas matching the
documented specifications. Checks first and last record of each JSONL file,
cross-checks metadata record counts against actual JSONL line counts, and
reports any schema inconsistencies.

Usage:
    python scripts/validate_datasets.py

Exit codes:
    0 - All validations passed
    1 - One or more validation errors found

STORAGE POSTURE (do not re-litigate this from the gate).  Datasets under `data/` are gitignored
and are NOT committed: Hugging Face Hub is the canonical remote, and the local store holds each
tier as either `.jsonl` or `.jsonl.zst`, with `.zst` canonical for the large tiers.
`data/bmlogic-c7.jsonl` is 16.1 GiB raw against roughly 19 GB free, so it exists on disk only as
`data/bmlogic-c7.jsonl.zst` (152 MiB).  Two consequences this script now encodes rather than
fights: a final dataset BEING gitignored is correct and a dataset that is not ignored is the
finding, and there is no Git LFS layer at all (no `.gitattributes` exists in this repository --
the migration to Hub storage is what removed it).  Every dataset read goes through
`scripts/lib/dataset_io.py`, which resolves `.jsonl` to its `.zst` sibling and streams it; the
small `data/*_metadata.json` reads are plain `open()` because they are never compressed.
"""

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "lib"))

from dataset_io import dataset_exists, open_dataset, resolve_dataset_path  # noqa: E402


# ============================================================================
# Expected schemas
# ============================================================================

# Training datasets: bmlogic-c5.jsonl, bmlogic-c7.jsonl, bmlogic-c9.jsonl, bmlogic-c11.jsonl
TRAINING_FIELDS = {
    "id", "split", "formula_str", "formula_ast", "formula_sexpr",
    "formula_tokens", "frame_class", "label", "proof_trace", "countermodel",
    "pattern_key", "pattern_features", "metrics", "augmentation",
    "max_modal_depth", "max_temporal_depth"
}

# Benchmark: bmlogic-bench.jsonl
BENCHMARK_FIELDS = {
    "id", "split", "formula_str", "formula_ast", "frame_class", "label",
    "proof_trace", "countermodel", "pattern_key", "metrics", "source",
    "difficulty_tier", "benchmark_category"
}

# Proof steps: proof_steps.jsonl
PROOF_STEPS_FIELDS = {
    "theorem_name", "step_index", "context", "goal", "rule",
    "axiom_name", "subgoals", "frame_class"
}

DATASETS = [
    {
        "path": "data/bmlogic-c5.jsonl",
        "metadata_path": "data/bmlogic-c5_metadata.json",
        "expected_fields": TRAINING_FIELDS,
        "schema_name": "training-16-field",
        "metadata_count_field": "total_records",
    },
    {
        "path": "data/bmlogic-c7.jsonl",
        "metadata_path": "data/bmlogic-c7_metadata.json",
        "expected_fields": TRAINING_FIELDS,
        "schema_name": "training-16-field",
        "metadata_count_field": "total_records",
    },
    {
        "path": "data/bmlogic-c9.jsonl",
        "metadata_path": "data/bmlogic-c9_metadata.json",
        "expected_fields": TRAINING_FIELDS,
        "schema_name": "training-16-field",
        "metadata_count_field": "total_records",
    },
    {
        "path": "data/bmlogic-c11.jsonl",
        "metadata_path": "data/bmlogic-c11_metadata.json",
        "expected_fields": TRAINING_FIELDS,
        "schema_name": "training-16-field",
        "metadata_count_field": "total_records",
    },
    {
        "path": "data/bmlogic-bench.jsonl",
        "metadata_path": "data/bmlogic-bench_metadata.json",
        "expected_fields": BENCHMARK_FIELDS,
        "schema_name": "benchmark-13-field",
        "metadata_count_field": "total_records",
    },
    {
        "path": "data/proof_steps.jsonl",
        "metadata_path": "data/proof_steps_metadata.json",
        "expected_fields": PROOF_STEPS_FIELDS,
        "schema_name": "proof-steps-8-field",
        "metadata_count_field": "total_records",
    },
]


# ============================================================================
# Helpers
# ============================================================================

def scan_dataset(path) -> tuple[dict | None, dict | None, int]:
    """Return (first record, last record, non-empty line count) in ONE streamed pass.

    This was two functions (`count_lines`, then `read_first_last`), each opening the file
    separately.  That cost two full passes, which is 32 GiB of decompression for c7 where one
    pass is 16.1 GiB and already takes ~11 s.  Folding them is not a micro-optimisation: it
    halves the cost of the only expensive thing this gate does.

    A `json.JSONDecodeError` anywhere yields `(None, None, count)`, preserving the earlier
    readers' signal that the caller reports as an unparseable record.
    """
    first = None
    last = None
    count = 0
    with open_dataset(path) as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            count += 1
            try:
                record = json.loads(line)
            except json.JSONDecodeError:
                return None, None, count
            if first is None:
                first = record
            last = record
    return first, last, count


def check_fields(record: dict, expected: set, record_desc: str) -> list[str]:
    """Check that a record has the expected fields. Returns list of error messages."""
    errors = []
    actual = set(record.keys())
    missing = expected - actual
    extra = actual - expected

    if missing:
        errors.append(f"  {record_desc}: Missing fields: {sorted(missing)}")
    if extra:
        # Extra fields are warnings, not errors (schema may be extended)
        print(f"  NOTE {record_desc}: Extra fields (not in spec): {sorted(extra)}")

    return errors


# ============================================================================
# Main validation
# ============================================================================

def validate_dataset(dataset: dict) -> list[str]:
    """Validate a single dataset. Returns list of error messages (empty = pass)."""
    path = dataset["path"]
    metadata_path = dataset["metadata_path"]
    expected_fields = dataset["expected_fields"]
    schema_name = dataset["schema_name"]
    metadata_count_field = dataset["metadata_count_field"]

    errors = []

    print(f"\n--- {path} ({schema_name}) ---")

    # Check file exists (either the plain path or its .zst sibling)
    if not dataset_exists(path):
        errors.append(f"  FAIL: File not found: {path}")
        return errors

    # Count records and read the first and last, in one streamed pass
    first, last, actual_count = scan_dataset(path)
    print(f"  Record count: {actual_count}")
    if first is None:
        errors.append(f"  FAIL: Could not parse first record (JSON error)")
        return errors
    if last is None:
        errors.append(f"  FAIL: Could not parse last record (JSON error)")
        return errors

    # Check fields in first record
    field_errors = check_fields(first, expected_fields, "first record")
    errors.extend(field_errors)

    # Check fields in last record
    field_errors = check_fields(last, expected_fields, "last record")
    errors.extend(field_errors)

    if not errors:
        print(f"  Schema check: PASS (first and last records have correct fields)")

    # Check metadata count
    if os.path.exists(metadata_path):
        with open(metadata_path) as f:
            metadata = json.load(f)
        meta_count = metadata.get(metadata_count_field)
        if meta_count is not None:
            if meta_count == actual_count:
                print(f"  Metadata count: PASS ({meta_count} == {actual_count})")
            else:
                errors.append(
                    f"  FAIL: Metadata count mismatch: {metadata_path} says "
                    f"{meta_count}, actual JSONL has {actual_count} records"
                )
        else:
            print(f"  NOTE: Metadata does not have '{metadata_count_field}' field, skipping count check")
    else:
        print(f"  NOTE: Metadata file not found: {metadata_path}")

    # Check metadata is valid JSON
    if os.path.exists(metadata_path):
        try:
            with open(metadata_path) as f:
                json.load(f)
            print(f"  Metadata JSON: PASS ({metadata_path})")
        except json.JSONDecodeError as e:
            errors.append(f"  FAIL: Invalid JSON in {metadata_path}: {e}")

    return errors


def main():
    import argparse
    parser = argparse.ArgumentParser(description="Validate dataset schemas")
    parser.add_argument("--skip-missing", action="store_true",
                        help="Skip missing JSONL files instead of reporting errors")
    cli_args = parser.parse_args()

    print("Dataset Schema Validation")
    print("=" * 50)

    all_errors = []
    skipped = []

    for dataset in DATASETS:
        if cli_args.skip_missing and not dataset_exists(dataset["path"]):
            print(f"\n--- {dataset['path']} ({dataset['schema_name']}) ---")
            print(f"  SKIP: File not found (--skip-missing enabled)")
            skipped.append(dataset["path"])
            continue
        errors = validate_dataset(dataset)
        all_errors.extend(errors)

    # Check .gitignore behavior
    print("\n--- Git ignore checks ---")
    import subprocess

    final_datasets = [
        "data/bmlogic-bench.jsonl",
        "data/bmlogic-c5.jsonl",
        "data/bmlogic-c7.jsonl",
        "data/bmlogic-c9.jsonl",
        "data/bmlogic-c11.jsonl",
        "data/proof_steps.jsonl",
    ]
    # The sense of this assertion is inverted from what it once was, and deliberately so: a
    # final dataset BEING gitignored is the correct post-migration posture (Hugging Face Hub is
    # the canonical remote; these are multi-GiB local artifacts), so a dataset that is NOT
    # ignored is the finding.  See this module's docstring for the full posture.
    for path in final_datasets:
        result = subprocess.run(
            ["git", "check-ignore", "-v", path],
            capture_output=True, text=True
        )
        if result.returncode == 0:
            print(f"  PASS: {path} is ignored by git (correct): {result.stdout.strip()}")
        else:
            all_errors.append(
                f"  FAIL: {path} is NOT ignored by git -- a multi-GiB local dataset must not "
                f"be committable"
            )

    intermediate_files = [
        "data/axiom-instances.jsonl",
        "data/bmlogic-bench-candidates.jsonl",
        "data/bmlogic-bench-validated.jsonl",
        "data/test.jsonl",
        "data/test_c4.jsonl",
    ]
    for path in intermediate_files:
        result = subprocess.run(
            ["git", "check-ignore", "-v", path],
            capture_output=True, text=True
        )
        if result.returncode != 0:
            print(f"  NOTE: {path} does not exist and is not tested (expected after cleanup)")
        else:
            print(f"  PASS: {path} is correctly ignored by git")

    # There is no Git LFS block here any more, and its absence is the finding rather than an
    # omission: this repository has no `.gitattributes` at all and Git LFS reports none of these
    # paths as tracked, so the four assertions it once made failed unconditionally and said
    # nothing about dataset health.  The migration to Hub storage removed the LFS layer.

    # Check data/ directory structure
    print("\n--- Data directory structure ---")
    expected_files = {
        "bmlogic-bench.jsonl",
        "bmlogic-bench_metadata.json",
        "bmlogic-c5.jsonl",
        "bmlogic-c5_metadata.json",
        "bmlogic-c7.jsonl",
        "bmlogic-c7_metadata.json",
        "bmlogic-c9.jsonl",
        "bmlogic-c9_metadata.json",
        "bmlogic-c11.jsonl",
        "bmlogic-c11_metadata.json",
        "proof_steps.jsonl",
        "proof_steps_metadata.json",
        "README.md",
        ".gitignore",
    }
    actual_files = set(os.listdir("data"))

    # A required `bmlogic-cN.jsonl` is satisfied by `bmlogic-cN.jsonl.zst`: the compressed
    # sibling IS the dataset on this volume.  `resolve_dataset_path` is reused rather than
    # open-coding the suffix test, so the inventory check and every reader agree about which
    # file holds a given logical path.
    missing = set()
    satisfied_by_zst = set()
    for name in expected_files - actual_files:
        resolved = os.path.basename(resolve_dataset_path(os.path.join("data", name)))
        if resolved != name and resolved in actual_files:
            satisfied_by_zst.add(resolved)
        else:
            missing.add(name)

    unexpected = actual_files - expected_files - satisfied_by_zst

    if missing:
        for f in sorted(missing):
            if cli_args.skip_missing:
                print(f"  SKIP: Expected file missing from data/: {f}")
            else:
                all_errors.append(f"  FAIL: Expected file missing from data/: {f}")
    if unexpected:
        for f in sorted(unexpected):
            print(f"  NOTE: Unexpected file in data/ (may be regenerable artifact): {f}")

    if not missing and not unexpected:
        print(f"  PASS: data/ directory contains exactly the expected files")
    elif not missing:
        print(f"  PASS: All expected files present (some unexpected files noted above)")

    # Final report
    print("\n" + "=" * 50)
    if skipped:
        print(f"SKIPPED: {len(skipped)} dataset(s) not yet generated: {', '.join(skipped)}")
    if all_errors:
        print(f"VALIDATION FAILED: {len(all_errors)} error(s) found:")
        for err in all_errors:
            print(err)
        return 1
    else:
        print("VALIDATION PASSED: All checks passed")
        return 0


if __name__ == "__main__":
    sys.exit(main())
