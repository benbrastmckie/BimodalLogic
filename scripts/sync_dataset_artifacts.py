#!/usr/bin/env python3
"""sync_dataset_artifacts.py -- re-derive every dataset-dependent artifact from the datasets
themselves, in one streaming pass per file, so a regeneration can no longer leave metadata
sidecars, `data/README.md`, `data/dataset-card.md`, `data/croissant.json` and
`data/bmlogic-bench-splits.json` describing a corpus that no longer exists.

SITING RATIONALE.  This script lives under tracked `scripts/`, not gitignored `data/scripts/`.
`data/` is wholly gitignored (`/data` at the project-root `.gitignore`; `git ls-files data/`
returns zero tracked files), so a script living there would be unreachable from a fresh clone or
CI -- defeating this script's own `--commit`/exit-code CI contract and the pipeline
documentation that is supposed to point at it. The ARTIFACTS this script writes stay under
`data/` exactly as every consumer expects; only the script's own home moved.

STREAMING IS MANDATORY, NOT PREFERRED.  Every dataset read goes through `scripts/lib/dataset_io`
(`open_dataset`/`resolve_dataset_path`/`dataset_exists`), never a second path resolver and never
a decompress-to-temp helper. `data/bmlogic-c7.jsonl` is 16.1 GiB raw against roughly 19 GB free
disk and is held only as `data/bmlogic-c7.jsonl.zst` (152 MiB); a decompress-to-temp helper would
be a disk-full failure dressed up as a convenience. The `records = [...]` accumulation shape used
by `scripts/curate_very_hard_plus.py`, `scripts/finalize_benchmark.py` and
`scripts/validate_c5_dataset.py` is explicitly NOT used anywhere in this module -- that shape was
measured at ~132 GiB extrapolated peak RSS on full c7 against ~30 GB of RAM on this machine.

EXIT-CODE CONTRACT.  `0` clean (no staleness, no validation error). `1` staleness detected (a
sidecar, a markdown field, or a derived JSON artifact disagrees with the corpus; an orphaned
sidecar; an unregistered dataset sidecar found on disk). `2` validation error (an unreadable or
corrupted dataset, a malformed record, a missing anchor in a markdown generated-block/field
rule). `2` always dominates `1` when both are present in the same run -- see
`resolve_exit_code`.

NO SILENT SKIP.  A missing, unreadable or orphaned input is always an error or an explicitly
printed notice that affects the exit code, never a silent pass. This is the specific failure mode
this script exists to prevent: `scripts/verify_benchmark.py`'s contamination check once silently
compared against 4,789 training formulas instead of 1,317,101 because a path-existence branch
was False, and `validate_benchmark.py`'s label-consistency block was never reached. Every
classification and every field rule below has exactly the outcomes this docstring enumerates and
no silent fourth branch.
"""

from __future__ import annotations

import argparse
import difflib
import json
import os
import sys
from collections import Counter
from dataclasses import dataclass, field

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "lib"))

from dataset_io import dataset_exists, open_dataset, resolve_dataset_path  # noqa: E402

REPO_ROOT = os.path.dirname(HERE)
DATA_DIR = os.path.join(REPO_ROOT, "data")

# ---------------------------------------------------------------------------------------------
# Declared schemas.
#
# These are the CURRENT, measured field sets (verified against a live first record of each file
# at implementation time), not a hand-maintained guess. The three training-tier sidecars'
# "representations" lists and the stale `validate_datasets.py` TRAINING_FIELDS/BENCHMARK_FIELDS/
# PROOF_STEPS_FIELDS constants (16/13/8 fields) undercount the real schema (27-28/20/9 fields);
# this module's own declared sets are the corrected baseline, derived by actually reading a
# record rather than carrying a number forward.
# ---------------------------------------------------------------------------------------------

# Common to every `bmlogic-c*`/`bmlogic`/`exhaustive_c4` training-tier record. `generation_mode`
# is present on c4, c7 and bmlogic but absent on c5, c6 and exhaustive_c4 -- a real, benign
# per-file difference, not drift -- so it is tracked as OPTIONAL rather than folded into the
# required set (which would flag every c5/c6/exhaustive_c4 record as "missing a field" forever).
TRAINING_REQUIRED_FIELDS = frozenset({
    "augmentation", "countermodel", "countermodel_consistent", "decision_method",
    "enriched_countermodel", "formula_ast", "formula_folded_json", "formula_folded_sexpr",
    "formula_folded_str", "formula_sexpr", "formula_str", "formula_tokens", "frame_class", "id",
    "interestingness_score", "interestingness_tier", "label", "max_modal_depth",
    "max_temporal_depth", "metrics", "pattern_features", "pattern_key",
    "proof_reconstruction_method", "proof_trace", "rule_profile", "semantic_countermodel",
    "split",
})
TRAINING_OPTIONAL_FIELDS = frozenset({"generation_mode"})

BENCHMARK_REQUIRED_FIELDS = frozenset({
    "axiom_name", "benchmark_category", "contamination_flag", "countermodel", "difficulty_tier",
    "formula_ast", "formula_sexpr", "formula_str", "formula_tokens", "frame_class", "id", "label",
    "metrics", "nl_paraphrase", "nl_paraphrase_method", "pattern_features", "pattern_key",
    "proof_trace", "source", "split",
})
BENCHMARK_OPTIONAL_FIELDS: frozenset[str] = frozenset()

# `goalFoldedJson` is present on every live record but absent from the sidecar's own `fields`
# list today -- that drift is exactly what this script's sidecar writer (a later phase) corrects.
# It is declared here as required because it IS present on every record measured.
PROOF_STEPS_REQUIRED_FIELDS = frozenset({
    "axiom_name", "context", "frame_class", "goal", "goalFoldedJson", "rule", "step_index",
    "subgoals", "theorem_name",
})
PROOF_STEPS_OPTIONAL_FIELDS: frozenset[str] = frozenset()


@dataclass(frozen=True)
class DatasetEntry:
    """One dataset this script owns: where its bytes live, where its sidecar lives, and the
    schema a scan validates records against.

    `derived_artifacts` is informational (which other tracked files cite this dataset's figures),
    not load-bearing for classification -- later phases drive writers for those paths directly
    rather than discovering them from this tuple.
    """

    name: str
    jsonl_path: str
    metadata_path: str
    schema_name: str
    required_fields: frozenset
    optional_fields: frozenset
    derived_artifacts: tuple = ()


# The eight datasets that have both a resolvable file and a sidecar today (verified at
# implementation time: `bmlogic-c7.jsonl` resolves via its `.jsonl.zst` sibling; every other path
# below resolves as a plain file). `bmlogic.jsonl` and `exhaustive_c4.jsonl` are dev/internal
# corpora with no row in `data/README.md`'s JSONL inventory table and no mention in
# `data/dataset-card.md` today, so their `derived_artifacts` tuple is empty -- that is a fact
# about today's documentation, not an omission in this registry.
REGISTRY: tuple[DatasetEntry, ...] = (
    DatasetEntry(
        name="bmlogic-c4",
        jsonl_path="data/bmlogic-c4.jsonl",
        metadata_path="data/bmlogic-c4_metadata.json",
        schema_name="training-27-field",
        required_fields=TRAINING_REQUIRED_FIELDS,
        optional_fields=TRAINING_OPTIONAL_FIELDS,
        derived_artifacts=("data/README.md#jsonl-datasets",),
    ),
    DatasetEntry(
        name="bmlogic-c5",
        jsonl_path="data/bmlogic-c5.jsonl",
        metadata_path="data/bmlogic-c5_metadata.json",
        schema_name="training-27-field",
        required_fields=TRAINING_REQUIRED_FIELDS,
        optional_fields=TRAINING_OPTIONAL_FIELDS,
        derived_artifacts=(
            "data/README.md#jsonl-datasets",
            "data/croissant.json#bmlogic-c5-jsonl",
            "data/dataset-card.md",
            "data/hf-dataset/validate.py#EXPECTED_COUNTS",
        ),
    ),
    DatasetEntry(
        name="bmlogic-c6",
        jsonl_path="data/bmlogic-c6.jsonl",
        metadata_path="data/bmlogic-c6_metadata.json",
        schema_name="training-27-field",
        required_fields=TRAINING_REQUIRED_FIELDS,
        optional_fields=TRAINING_OPTIONAL_FIELDS,
        derived_artifacts=(
            "data/README.md#jsonl-datasets",
            "data/hf-dataset/validate.py#EXPECTED_COUNTS",
        ),
    ),
    DatasetEntry(
        name="bmlogic-c7",
        jsonl_path="data/bmlogic-c7.jsonl",
        metadata_path="data/bmlogic-c7_metadata.json",
        schema_name="training-27-field",
        required_fields=TRAINING_REQUIRED_FIELDS,
        optional_fields=TRAINING_OPTIONAL_FIELDS,
        derived_artifacts=(
            "data/README.md#jsonl-datasets",
            "data/croissant.json#bmlogic-c7-jsonl",
            "data/dataset-card.md",
        ),
    ),
    DatasetEntry(
        name="bmlogic",
        jsonl_path="data/bmlogic.jsonl",
        metadata_path="data/bmlogic_metadata.json",
        schema_name="training-27-field",
        required_fields=TRAINING_REQUIRED_FIELDS,
        optional_fields=TRAINING_OPTIONAL_FIELDS,
        derived_artifacts=(),
    ),
    DatasetEntry(
        name="exhaustive_c4",
        jsonl_path="data/exhaustive_c4.jsonl",
        metadata_path="data/exhaustive_c4_metadata.json",
        schema_name="training-27-field",
        required_fields=TRAINING_REQUIRED_FIELDS,
        optional_fields=TRAINING_OPTIONAL_FIELDS,
        derived_artifacts=(),
    ),
    DatasetEntry(
        name="bmlogic-bench",
        jsonl_path="data/bmlogic-bench.jsonl",
        metadata_path="data/bmlogic-bench_metadata.json",
        schema_name="benchmark-20-field",
        required_fields=BENCHMARK_REQUIRED_FIELDS,
        optional_fields=BENCHMARK_OPTIONAL_FIELDS,
        derived_artifacts=(
            "data/README.md#jsonl-datasets",
            "data/croissant.json#bmlogic-bench-jsonl",
            "data/bmlogic-bench-splits.json",
            "data/dataset-card.md",
            "data/hf-dataset/validate.py#EXPECTED_COUNTS",
        ),
    ),
    DatasetEntry(
        name="proof_steps",
        jsonl_path="data/proof_steps.jsonl",
        metadata_path="data/proof_steps_metadata.json",
        schema_name="proof-steps-9-field",
        required_fields=PROOF_STEPS_REQUIRED_FIELDS,
        optional_fields=PROOF_STEPS_OPTIONAL_FIELDS,
        derived_artifacts=(
            "data/README.md#jsonl-datasets",
            "data/croissant.json#proof-steps-jsonl",
            "data/dataset-card.md",
            "data/hf-dataset/validate.py#EXPECTED_COUNTS",
        ),
    ),
)

REGISTRY_BY_NAME = {entry.name: entry for entry in REGISTRY}
assert len(REGISTRY_BY_NAME) == len(REGISTRY), "duplicate dataset name in REGISTRY"


@dataclass(frozen=True)
class ExcludedSidecar:
    """A sidecar this script deliberately never writes, with the reason on record so a future
    reader cannot mistake the absence for an oversight (see the plan's `## Goals & Non-Goals`)."""

    metadata_path: str
    reason: str


EXCLUDED_SIDECARS: tuple[ExcludedSidecar, ...] = (
    ExcludedSidecar(
        "data/proof-mode-diagnostics_metadata.json",
        "owned by scripts/proof-mode-cost-baseline.sh; its `fields` array is parsed from "
        "docs/reference/diagnostics.md, and a second writer would clobber that pin",
    ),
    ExcludedSidecar(
        "data/proof-mode-adequacy-sweep_metadata.json",
        "owned by the same proof-mode cost-baseline pipeline as proof-mode-diagnostics, for the "
        "same docs/reference/diagnostics.md pinning reason",
    ),
    ExcludedSidecar(
        "data/theorem-library-pipeline_metadata.json",
        "owned by the theorem-library pipeline generator, from its own pinned source",
    ),
    ExcludedSidecar(
        "data/theorem-library-countermodels_metadata.json",
        "owned by the theorem-library countermodels generator, from its own pinned source",
    ),
)
EXCLUDED_SIDECAR_PATHS = frozenset(e.metadata_path for e in EXCLUDED_SIDECARS)

# ---------------------------------------------------------------------------------------------
# Input classification.
#
# Exactly three outcomes per registry entry, no fourth, and no silent-skip branch:
#   PRESENT         -- the dataset file resolves (`dataset_exists()` True).
#   MISSING DATASET -- the sidecar exists but `dataset_exists()` is False for the jsonl path.
#                       Printed as "ORPHANED SIDECAR: <path>" and contributes to exit 1.
#   UNREADABLE      -- the path resolves but opening/reading it raises. Contributes to exit 2.
#
# REVISION (this phase): `classify_entry` itself now only ever returns PRESENT or MISSING --
# UNREADABLE moved to `scan()` (below), detected when `open_dataset` or JSON parsing actually
# fails during the real scan. Phase 1 had `classify_entry` open-and-read-one-line as its own
# UNREADABLE probe, which was a second `open_dataset` call for any PRESENT entry once this
# phase's `scan()` is wired into `run()` -- a real cost, not a style nit: for `.zst` tiers that
# starts a second `zstd` child process and a second decompression stream for no new information.
# Relocating the check keeps "one `open_dataset` call per dataset per invocation" literally true
# instead of merely true for datasets that happen not to be scanned yet.
#
# A fourth, SUPPLEMENTARY check runs over every `data/*_metadata.json` file that is neither in
# REGISTRY nor in EXCLUDED_SIDECARS: an "UNREGISTERED DATASET" sidecar whose backing file DOES
# exist is reported (and contributes to exit 1) so a corpus that grows a new tier can never
# silently bypass this script's ownership; one with no backing file at all is reported as the
# same "ORPHANED SIDECAR" notice the registry path uses. This is the mechanism that lets a
# dynamic discrepancy against the plan's own "seven orphaned sidecars" scope hypothesis surface
# as a finding instead of silently passing.
# ---------------------------------------------------------------------------------------------

PRESENT = "PRESENT"
MISSING = "MISSING"
UNREADABLE = "UNREADABLE"


def classify_entry(entry: DatasetEntry) -> tuple[str, str | None]:
    """Classify one registry entry by existence alone (no open, no read): PRESENT or MISSING.
    UNREADABLE is detected later, by `scan()`'s own single `open_dataset` call -- see the
    REVISION note above this function."""
    jsonl_path = os.path.join(REPO_ROOT, entry.jsonl_path)
    if not dataset_exists(jsonl_path):
        return MISSING, f"ORPHANED SIDECAR: {entry.metadata_path} (no backing dataset at {entry.jsonl_path})"
    return PRESENT, None


def discover_unmanaged_sidecars(data_dir: str = DATA_DIR) -> list[str]:
    """Notices for every `*_metadata.json` in `data_dir` that this script neither owns
    (REGISTRY) nor explicitly excludes (EXCLUDED_SIDECARS). Returns printable notice strings;
    each one contributes to exit 1 in the caller.
    """
    if not os.path.isdir(data_dir):
        return []

    known_basenames = {os.path.basename(e.metadata_path) for e in REGISTRY}
    known_basenames |= {os.path.basename(p) for p in EXCLUDED_SIDECAR_PATHS}

    notices = []
    for name in sorted(os.listdir(data_dir)):
        if not name.endswith("_metadata.json") or name in known_basenames:
            continue
        metadata_path = os.path.join(data_dir, name)
        stem = name[: -len("_metadata.json")]
        jsonl_path = os.path.join(data_dir, stem + ".jsonl")
        display_metadata = _display_path(metadata_path)
        display_jsonl = _display_path(jsonl_path)
        if dataset_exists(jsonl_path):
            notices.append(
                f"UNREGISTERED DATASET: {display_metadata} has a backing dataset at "
                f"{display_jsonl} that is not in this script's REGISTRY -- add it or add it to "
                f"EXCLUDED_SIDECARS with a reason"
            )
        else:
            notices.append(
                f"ORPHANED SIDECAR: {display_metadata} (no backing dataset at {display_jsonl})"
            )
    return notices


def _display_path(abs_path: str) -> str:
    """`abs_path` relative to `REPO_ROOT` when it is actually under it (the real `data/` case);
    otherwise `abs_path` unchanged (a test fixture living elsewhere, e.g. in a tempdir)."""
    try:
        rel = os.path.relpath(abs_path, REPO_ROOT)
    except ValueError:
        return abs_path
    return abs_path if rel.startswith("..") else rel


# ---------------------------------------------------------------------------------------------
# Fused single-pass scanner.
#
# ONE forward scan per dataset yields every aggregate a derived artifact needs: non-empty line
# count, label histogram, the union of record key sets (the schema field list), per-record
# field-presence/type/null-pattern findings against the registry's declared schema, the `rule`
# histogram (proof steps), the `difficulty_tier` histogram (benchmark), per-`theorem_name` record
# counts (proof steps' steps-per-theorem), and -- when `bench_formulas` is non-empty -- a
# membership counter for the train/benchmark overlap check (item (1)(g)).
#
# MEMORY DISCIPLINE.  Every accumulator above is a fixed-size counter bounded by SCHEMA or
# THEOREM-LIBRARY cardinality, never by record count -- with two honestly-documented exceptions:
# `key_set_union` (bounded by distinct field names, which is schema size) and
# `theorem_step_counts` (bounded by distinct theorem names, which is theorem-library size,
# ~487 today). Neither grows with the number of records scanned. This module NEVER adopts the
# `records = [...]` accumulation shape used by `scripts/curate_very_hard_plus.py`,
# `scripts/finalize_benchmark.py` and `scripts/validate_c5_dataset.py` -- that shape was measured
# at ~132 GiB extrapolated peak RSS on the full c7 tier (1,646,512 records, 16.1 GiB raw) against
# ~30 GB of RAM on this machine. `scan()` never retains a reference to a parsed record once its
# counters have been updated from it.
#
# ONE OPEN PER DATASET.  `scan()` is the only place in this module's production `run()` path that
# calls `open_dataset` for a given entry (see the REVISION note on `classify_entry` above). A
# `.zst` tier is therefore decompressed exactly once per invocation, never twice for "classify,
# then scan".
# ---------------------------------------------------------------------------------------------


class DatasetCorruptError(RuntimeError):
    """Raised by `scan()` when a record fails to parse as JSON. Carries the path and the
    1-based line number so the caller's message names both, per this phase's own mandate: a
    malformed record is a validation error (exit 2), never a silent skip."""

    def __init__(self, path: str, line_no: int, cause: Exception) -> None:
        super().__init__(f"{path}: malformed record at line {line_no}: {cause}")
        self.path = path
        self.line_no = line_no


class BoundedFindingBuffer:
    """The first N distinct violation messages per dataset, plus a total count per violation
    class. Bounded by construction: `class_counts` has at most one key per (violation kind, field
    name) pair -- schema-sized, not record-sized -- and `messages` is capped at `limit` entries
    regardless of how many records violate. A dataset where every record violates the same rule
    grows `class_counts[that_class]` numerically but never grows the buffer's own memory
    footprint beyond `limit` retained messages plus one counter entry per class.
    """

    def __init__(self, limit: int = 20) -> None:
        self.limit = limit
        self.messages: list[str] = []
        self.class_counts: Counter = Counter()
        self._seen: set[str] = set()

    def record(self, violation_class: str, message: str) -> None:
        self.class_counts[violation_class] += 1
        if message not in self._seen and len(self.messages) < self.limit:
            self._seen.add(message)
            self.messages.append(message)

    def is_empty(self) -> bool:
        return not self.class_counts

    def total(self) -> int:
        return sum(self.class_counts.values())


@dataclass
class ScanResult:
    """Everything a derived-artifact writer needs from one forward scan of one dataset."""

    name: str
    non_empty_lines: int = 0
    label_histogram: Counter = field(default_factory=Counter)
    key_set_union: set = field(default_factory=set)
    findings: BoundedFindingBuffer = field(default_factory=BoundedFindingBuffer)
    rule_histogram: Counter = field(default_factory=Counter)
    difficulty_tier_histogram: Counter = field(default_factory=Counter)
    theorem_step_counts: Counter = field(default_factory=Counter)  # keyed by theorem_name
    overlap_count: int = 0
    overlap_checked: bool = False
    formula_set: set | None = None  # populated only when scan() is asked to collect it

    def theorem_count(self) -> int:
        return len(self.theorem_step_counts)

    def step_statistics(self) -> dict:
        values = list(self.theorem_step_counts.values())
        if not values:
            return {"avg_steps_per_theorem": 0, "max_steps_per_theorem": 0, "min_steps_per_theorem": 0}
        return {
            "avg_steps_per_theorem": round(sum(values) / len(values), 1),
            "max_steps_per_theorem": max(values),
            "min_steps_per_theorem": min(values),
        }


def scan(
    entry: DatasetEntry,
    bench_formulas: frozenset = frozenset(),
    collect_formula_set: bool = False,
) -> ScanResult:
    """One forward scan of `entry`'s dataset. Raises `DatasetCorruptError` on the first
    unparseable line (naming the file and the 1-based record index) and lets any `open_dataset`
    failure (a bad `.zst` stream) propagate unchanged -- both are this function's own
    `open_dataset` call failing, which is exactly the one call `run()` attributes to UNREADABLE.

    `collect_formula_set` additionally accumulates every distinct `formula_str` into
    `result.formula_set`. This is NEVER passed for a training tier (it would reintroduce an
    O(record count) structure this module's memory discipline explicitly forbids) -- only for
    the benchmark, whose `formula_set` is bounded by the benchmark's own small size (777 records
    today) and becomes the `bench_formulas` argument of a later call against a training tier, so
    the benchmark is still opened exactly once even though its formula set feeds another scan.
    """
    result = ScanResult(name=entry.name)
    if collect_formula_set:
        result.formula_set = set()
    field_first_type: dict[str, type] = {}
    jsonl_path = os.path.join(REPO_ROOT, entry.jsonl_path)

    with open_dataset(jsonl_path) as handle:
        for line_no, raw_line in enumerate(handle, start=1):
            stripped = raw_line.strip()
            if not stripped:
                continue
            try:
                record = json.loads(stripped)
            except json.JSONDecodeError as exc:
                raise DatasetCorruptError(entry.jsonl_path, line_no, exc) from exc

            result.non_empty_lines += 1
            result.key_set_union.update(record.keys())

            label = record.get("label")
            if label is not None:
                result.label_histogram[label] += 1

            rule = record.get("rule")
            if rule is not None:
                result.rule_histogram[rule] += 1

            tier = record.get("difficulty_tier")
            if tier is not None:
                result.difficulty_tier_histogram[tier] += 1

            theorem_name = record.get("theorem_name")
            if theorem_name is not None:
                result.theorem_step_counts[theorem_name] += 1

            for missing_field in entry.required_fields - record.keys():
                result.findings.record(
                    f"missing_field:{missing_field}",
                    f"{entry.name}: record {line_no} missing required field {missing_field!r}",
                )

            for field_name, value in record.items():
                if value is None:
                    result.findings.record(
                        f"null:{field_name}",
                        f"{entry.name}: record {line_no} field {field_name!r} is null",
                    )
                    continue
                value_type = type(value)
                seen_type = field_first_type.get(field_name)
                if seen_type is None:
                    field_first_type[field_name] = value_type
                elif seen_type is not value_type:
                    result.findings.record(
                        f"type_drift:{field_name}",
                        f"{entry.name}: record {line_no} field {field_name!r} has type "
                        f"{value_type.__name__}, first seen as {seen_type.__name__}",
                    )

            formula = record.get("formula_str")
            if collect_formula_set and formula is not None:
                result.formula_set.add(formula)

            if bench_formulas:
                result.overlap_checked = True
                if formula is not None and formula in bench_formulas:
                    result.overlap_count += 1

    return result


def check_sidecar_staleness(entry: DatasetEntry, scan_result: ScanResult) -> str | None:
    """A read-only staleness notice when the existing sidecar's own `total_records` disagrees
    with the scan's count -- surfaced here (Phase 2) so staleness is never silently invisible
    before the sidecar WRITER (a later phase) exists. Returns None when the sidecar is absent,
    unreadable as JSON, or already agrees."""
    metadata_path = os.path.join(REPO_ROOT, entry.metadata_path)
    if not os.path.exists(metadata_path):
        return None
    try:
        with open(metadata_path, encoding="utf-8") as handle:
            metadata = json.load(handle)
    except (OSError, json.JSONDecodeError):
        return None
    declared = metadata.get("total_records")
    if declared is None or declared == scan_result.non_empty_lines:
        return None
    return (
        f"STALE: {entry.metadata_path}: total_records={declared}, "
        f"actual={scan_result.non_empty_lines}"
    )


# ---------------------------------------------------------------------------------------------
# Change accumulator.
#
# Every proposed write anywhere in this script -- a sidecar field, a croissant hash, a markdown
# generated block or anchored rule -- is recorded here as one `Change` before it is either
# rendered as a diff (`--dry-run`) or applied (default mode). This is the single place that
# knows what changed, which is what lets `--commit` stage exactly the changed paths and what lets
# idempotence be asserted as "the accumulator is empty on the second run" rather than re-derived
# ad hoc per artifact.
# ---------------------------------------------------------------------------------------------


@dataclass
class Change:
    artifact_path: str
    item_id: str
    old_value: object
    new_value: object


class ChangeAccumulator:
    def __init__(self) -> None:
        self.changes: list[Change] = []

    def add(self, artifact_path: str, item_id: str, old_value: object, new_value: object) -> None:
        """Record a proposed change. A no-op (old == new) is never recorded -- this is what
        makes `is_empty()` after a write run the idempotence check."""
        if old_value == new_value:
            return
        self.changes.append(Change(artifact_path, item_id, old_value, new_value))

    def is_empty(self) -> bool:
        return not self.changes

    def paths(self) -> list[str]:
        """Distinct artifact paths touched, in first-seen order."""
        seen: list[str] = []
        for change in self.changes:
            if change.artifact_path not in seen:
                seen.append(change.artifact_path)
        return seen

    def render_diff(self) -> str:
        """A unified-diff-shaped report of every pending change, grouped by artifact path."""
        lines: list[str] = []
        for artifact_path in self.paths():
            lines.append(f"--- {artifact_path}")
            for change in self.changes:
                if change.artifact_path != artifact_path:
                    continue
                old_text = _render_value(change.old_value)
                new_text = _render_value(change.new_value)
                diff = difflib.unified_diff(
                    old_text.splitlines(keepends=True),
                    new_text.splitlines(keepends=True),
                    fromfile=f"{change.item_id} (old)",
                    tofile=f"{change.item_id} (new)",
                    lineterm="",
                )
                lines.append(f"  [{change.item_id}]")
                for diff_line in diff:
                    lines.append("  " + diff_line.rstrip("\n"))
        return "\n".join(lines)


def _render_value(value: object) -> str:
    if value is None:
        return "(absent)"
    return str(value)


# ---------------------------------------------------------------------------------------------
# Exit-code resolution: one function, one precedence rule.
# ---------------------------------------------------------------------------------------------


def resolve_exit_code(has_validation_error: bool, has_staleness: bool) -> int:
    """`2` (validation error) dominates `1` (staleness) dominates `0` (clean). Asserted in
    tests: a run with both conditions true must return 2, never 1."""
    if has_validation_error:
        return 2
    if has_staleness:
        return 1
    return 0


# ---------------------------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------------------------


def parse_only(raw: str | None) -> list[str] | None:
    if raw is None:
        return None
    names = [n.strip() for n in raw.split(",") if n.strip()]
    unknown = [n for n in names if n not in REGISTRY_BY_NAME]
    if unknown:
        raise SystemExit(
            f"--only names unknown dataset(s): {', '.join(unknown)}. "
            f"Known names: {', '.join(sorted(REGISTRY_BY_NAME))}"
        )
    return names


def select_scope(only: list[str] | None) -> tuple[list[DatasetEntry], list[str]]:
    """(entries in scope, names excluded by --only)."""
    if only is None:
        return list(REGISTRY), []
    only_set = set(only)
    in_scope = [e for e in REGISTRY if e.name in only_set]
    excluded = [e.name for e in REGISTRY if e.name not in only_set]
    return in_scope, excluded


def scope_line(in_scope: list[DatasetEntry], excluded_names: list[str]) -> str:
    total = len(REGISTRY)
    if not excluded_names:
        return f"SCOPE: {len(in_scope)} of {total} datasets scanned (excluded by --only: none)"
    return (
        f"SCOPE: {len(in_scope)} of {total} datasets scanned "
        f"(excluded by --only: {', '.join(excluded_names)})"
    )


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Re-derive every dataset-dependent artifact from the datasets themselves.",
    )
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument(
        "--dry-run", action="store_true",
        help="report what would change (as a diff) without writing anything",
    )
    mode.add_argument(
        "--commit", action="store_true",
        help="after writing, stage the non-ignored changed paths and create a structured commit",
    )
    parser.add_argument(
        "--only", metavar="NAME[,NAME...]", default=None,
        help="restrict the run to these dataset names (comma-separated); see REGISTRY for names",
    )
    parser.add_argument(
        "--verbose", action="store_true",
        help="print a line for every PRESENT dataset, not only staleness/error notices",
    )
    return parser


# The two registry names the train/benchmark contamination check (item (1)(g)) compares. Named
# as module constants, not inline literals, because `run()` references them twice (once while
# deciding whether to thread `bench_formulas` into a scan, once while deciding whether the
# contamination check was skippable) and a typo in one copy silently desyncing from the other is
# exactly the class of bug this script exists to prevent elsewhere.
CONTAMINATION_BENCH_NAME = "bmlogic-bench"
CONTAMINATION_TRAINING_NAME = "bmlogic-c7"


def _print_scan_summary(entry: DatasetEntry, result: ScanResult, verbose: bool) -> None:
    print(f"SCAN {entry.name}: {result.non_empty_lines} records")
    if result.label_histogram:
        print(f"  label_histogram: {dict(result.label_histogram)}")
    if result.rule_histogram:
        print(f"  rule_histogram: {dict(result.rule_histogram)}")
    if result.difficulty_tier_histogram:
        print(f"  difficulty_tier_histogram: {dict(result.difficulty_tier_histogram)}")
    if result.theorem_step_counts:
        print(f"  theorem_count: {result.theorem_count()}, step_statistics: {result.step_statistics()}")
    if result.overlap_checked:
        pct = (result.overlap_count * 100 / result.non_empty_lines) if result.non_empty_lines else 0.0
        held_out = result.non_empty_lines - result.overlap_count
        print(
            f"  overlap: {result.overlap_count} of {result.non_empty_lines} ({pct:.1f}%) also "
            f"appear in the benchmark; {held_out} held out"
        )
    if not result.findings.is_empty():
        print(
            f"  findings: {result.findings.total()} total across "
            f"{len(result.findings.class_counts)} class(es)"
        )
        if verbose:
            for message in result.findings.messages:
                print(f"    - {message}")


def _scan_one(entry: DatasetEntry, bench_formulas: frozenset, collect_formula_set: bool):
    """(result, error_notice). Exactly one of the two is None. Never raises: every
    `open_dataset`/JSON failure is converted into the UNREADABLE notice text here, once, so
    `run()`'s loop does not duplicate this try/except per call site."""
    try:
        return scan(entry, bench_formulas=bench_formulas, collect_formula_set=collect_formula_set), None
    except DatasetCorruptError as exc:
        return None, f"VALIDATION ERROR: {exc}"
    except Exception as exc:  # noqa: BLE001 -- any open/read failure here is UNREADABLE
        return None, f"UNREADABLE DATASET: {entry.jsonl_path}: {exc}"


def run(args: argparse.Namespace) -> int:
    only = parse_only(args.only)
    in_scope, excluded_names = select_scope(only)
    print(scope_line(in_scope, excluded_names))

    has_validation_error = False
    has_staleness = False
    accumulator = ChangeAccumulator()

    present_names: set[str] = set()
    for entry in in_scope:
        status, notice = classify_entry(entry)
        if status == MISSING:
            print(notice)
            has_staleness = True
        else:
            present_names.add(entry.name)

    # The benchmark's formula set is loaded first (its own single scan, `collect_formula_set`)
    # and threaded into the contamination tier's scan below, so the benchmark is opened exactly
    # once even though its result feeds a second dataset's overlap count.
    bench_formulas: frozenset = frozenset()
    scanned_names: set[str] = set()  # successfully scanned
    attempted_names: set[str] = set()  # scan was attempted, success or failure -- never retry
    if CONTAMINATION_BENCH_NAME in present_names:
        bench_entry = REGISTRY_BY_NAME[CONTAMINATION_BENCH_NAME]
        attempted_names.add(bench_entry.name)
        bench_result, error_notice = _scan_one(bench_entry, frozenset(), collect_formula_set=True)
        if error_notice is not None:
            print(error_notice)
            has_validation_error = True
        else:
            scanned_names.add(bench_entry.name)
            bench_formulas = frozenset(bench_result.formula_set)
            _print_scan_summary(bench_entry, bench_result, args.verbose)
            # `findings` is diagnostic output only, not an exit-code input: most of its volume is
            # expected nullability (e.g. `axiom_name` is null on every non-axiom proof step by
            # design), and tying it to staleness would make exit 1 permanent even on an
            # idempotent second run. Staleness comes from `check_sidecar_staleness` below and
            # from the writers a later phase adds.
            stale_notice = check_sidecar_staleness(bench_entry, bench_result)
            if stale_notice is not None:
                print(stale_notice)
                has_staleness = True

    for entry in in_scope:
        if entry.name not in present_names or entry.name in attempted_names:
            continue  # MISSING (already reported above) or the benchmark (already attempted above,
            # success or failure -- retrying here would be a second `open_dataset` call for it)
        use_bench_formulas = bench_formulas if entry.name == CONTAMINATION_TRAINING_NAME else frozenset()
        result, error_notice = _scan_one(entry, use_bench_formulas, collect_formula_set=False)
        if error_notice is not None:
            print(error_notice)
            has_validation_error = True
            continue
        scanned_names.add(entry.name)
        _print_scan_summary(entry, result, args.verbose)
        stale_notice = check_sidecar_staleness(entry, result)
        if stale_notice is not None:
            print(stale_notice)
            has_staleness = True

    # Item (1)(g) is never a silent 0%: if the benchmark resolved but its declared contamination
    # comparison tier did not (orphaned, excluded by `--only`, or itself unreadable), say so
    # explicitly rather than reporting an empty-comparison 0% -- the exact failure already
    # observed in scripts/verify_benchmark.py and validate_benchmark.py.
    if CONTAMINATION_BENCH_NAME in scanned_names and CONTAMINATION_TRAINING_NAME not in scanned_names:
        training_entry = REGISTRY_BY_NAME.get(CONTAMINATION_TRAINING_NAME)
        path = training_entry.jsonl_path if training_entry else CONTAMINATION_TRAINING_NAME
        print(f"CONTAMINATION CHECK SKIPPED: {path} did not resolve")
        has_staleness = True

    # The unmanaged-sidecar sweep runs over the full `data/` directory regardless of `--only`:
    # it is a registry-completeness check, not a per-dataset scan, so narrowing `--only` must
    # not narrow it away. `data_dir=DATA_DIR` names the module global explicitly (rather than
    # relying on the function's own default parameter, which is bound once at def time) so a
    # test can monkeypatch `DATA_DIR` and have this call see it.
    for notice in discover_unmanaged_sidecars(data_dir=DATA_DIR):
        print(notice)
        has_staleness = True

    # Later phases populate `accumulator` from the per-artifact writers driven by the scans
    # above; at this phase there is nothing further to accumulate, so an empty accumulator here
    # is expected, not a bug.
    if not accumulator.is_empty():
        has_staleness = True
        if args.dry_run:
            print(accumulator.render_diff())
        else:
            _apply_changes(accumulator)
            if args.commit:
                _commit_changes(accumulator)

    return resolve_exit_code(has_validation_error, has_staleness)


def _apply_changes(accumulator: ChangeAccumulator) -> None:  # pragma: no cover (populated later)
    """Placeholder for the real per-artifact writers a later phase adds. Phase 1 never produces a
    non-empty accumulator, so this is never exercised yet; it exists so the control flow above is
    already correct for when it is."""
    raise NotImplementedError(
        "accumulator is non-empty but no writer phase has registered itself yet"
    )


def _commit_changes(accumulator: ChangeAccumulator) -> None:  # pragma: no cover (populated later)
    """Placeholder for Phase 6's `--commit` implementation (explicit non-ignored file list,
    structured message, empty-committable-subset notice)."""
    raise NotImplementedError("--commit is implemented in a later phase")


def main(argv: list[str] | None = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)
    return run(args)


if __name__ == "__main__":
    sys.exit(main())
