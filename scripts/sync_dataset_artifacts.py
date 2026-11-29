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
import hashlib
import json
import os
import re
import subprocess
import sys
from collections import Counter
from dataclasses import dataclass, field
from datetime import date as _date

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


#: The four cross-logic transfer slices, ported verbatim (name set and order) from
#: `data/scripts/generate_splits.py` (Decision 6) -- never re-derived or reordered independently.
SPLIT_NAMES = ("propositional-only", "modal-only", "temporal-only", "bimodal")


def classify_split(record: dict) -> str:
    """Ported verbatim from `data/scripts/generate_splits.py`'s `classify_record`: the
    `pattern_key`-based four-slice classifier, with the documented `metrics` fallback when
    `pattern_key` is absent. Not re-derived independently -- this IS the untracked script's own
    logic, now living in the tracked owner (Decision 6)."""
    pattern_key = record.get("pattern_key")
    if pattern_key is None:
        metrics = record.get("metrics") or {}
        modal_depth = metrics.get("modalDepth", 0) or 0
        temporal_depth = metrics.get("temporalDepth", 0) or 0
    else:
        modal_depth = pattern_key.get("modalDepth", 0) or 0
        temporal_depth = pattern_key.get("temporalDepth", 0) or 0

    if modal_depth == 0 and temporal_depth == 0:
        return "propositional-only"
    elif modal_depth > 0 and temporal_depth == 0:
        return "modal-only"
    elif modal_depth == 0 and temporal_depth > 0:
        return "temporal-only"
    else:
        return "bimodal"


@dataclass
class SplitsAccumulator:
    """Per-slice record ids, valid/invalid counts and tier histograms -- bounded by the
    benchmark's own size (777 records today), the same exception class as `formula_set` above,
    never collected for a training tier."""

    record_ids: dict = field(default_factory=lambda: {name: [] for name in SPLIT_NAMES})
    valid_counts: Counter = field(default_factory=Counter)
    invalid_counts: Counter = field(default_factory=Counter)
    tier_counts: dict = field(default_factory=lambda: {name: Counter() for name in SPLIT_NAMES})


@dataclass
class ScanResult:
    """Everything a derived-artifact writer needs from one forward scan of one dataset."""

    name: str
    non_empty_lines: int = 0
    raw_byte_count: int = 0  # decompressed/raw bytes read, a free byproduct of the one pass already made
    label_histogram: Counter = field(default_factory=Counter)
    key_set_union: set = field(default_factory=set)
    findings: BoundedFindingBuffer = field(default_factory=BoundedFindingBuffer)
    rule_histogram: Counter = field(default_factory=Counter)
    difficulty_tier_histogram: Counter = field(default_factory=Counter)
    category_histogram: Counter = field(default_factory=Counter)  # keyed by benchmark_category
    nl_paraphrase_method_histogram: Counter = field(default_factory=Counter)  # keyed by nl_paraphrase_method
    theorem_step_counts: Counter = field(default_factory=Counter)  # keyed by theorem_name
    overlap_count: int = 0
    overlap_checked: bool = False
    formula_set: set | None = None  # populated only when scan() is asked to collect it
    splits: "SplitsAccumulator | None" = None  # populated only when scan() is asked to collect it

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
    collect_splits: bool = False,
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
    if collect_splits:
        result.splits = SplitsAccumulator()
    field_first_type: dict[str, type] = {}
    jsonl_path = os.path.join(REPO_ROOT, entry.jsonl_path)

    with open_dataset(jsonl_path) as handle:
        for line_no, raw_line in enumerate(handle, start=1):
            stripped = raw_line.strip()
            if not stripped:
                continue
            result.raw_byte_count += len(raw_line.encode("utf-8"))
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

            category = record.get("benchmark_category")
            if category is not None:
                result.category_histogram[category] += 1

            nl_method = record.get("nl_paraphrase_method")
            if nl_method is not None:
                result.nl_paraphrase_method_histogram[nl_method] += 1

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

            if collect_splits:
                slice_name = classify_split(record)
                result.splits.record_ids[slice_name].append(record.get("id", "<no-id>"))
                if label == "valid":
                    result.splits.valid_counts[slice_name] += 1
                elif label == "invalid":
                    result.splits.invalid_counts[slice_name] += 1
                split_tier = tier or ((record.get("metrics") or {}).get("difficultyTier", "unknown"))
                result.splits.tier_counts[slice_name][str(split_tier)] += 1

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
# Sidecar writer.
#
# For each PRESENT registry entry, rewrite the sidecar's OWNED keys from the scan result and
# leave every other key exactly as `json.load` parsed it -- there is no separate "preserve"
# step because unowned keys are simply never touched. The owned-key set differs per
# `schema_name`, matching Phase 3's task list literally: training tiers get
# total_records/valid_count/invalid_count/timeout_count plus a pruned `representations` list;
# the benchmark additionally gets valid_ratio/tier_distribution/category_distribution and its
# flat `fields` list; proof steps gets theorem_count/rule_distribution/step_statistics and its
# typed `fields` list. `decision_method_distribution` (training) and `contamination_analysis`
# (benchmark) are deliberately NEVER written here, even though the scanner could compute
# comparable figures -- the plan names them as preserved, not owned.
#
# SERIALIZATION.  `json.dumps(updated, indent=2, ensure_ascii=False) + "\n"` is the one fixed,
# stable serialization this writer ever produces. The FIRST run against a hand-formatted sidecar
# (compact nested dicts on one line) therefore always reports a change -- canonicalizing the
# format is itself a real diff, not a bug -- but every run AFTER that one re-reads a file already
# in this canonical form, so an unchanged scan result serializes back to byte-identical text and
# `ChangeAccumulator.add` (which drops a no-op `old == new`) records nothing. That is what makes
# idempotence (Phase 6) hold.
# ---------------------------------------------------------------------------------------------


def _prune_representations(representations: list, key_set_union: set) -> list:
    """Drop any `representations` entry whose `field` no longer appears in the corpus; never ADD
    an entry for a newly-discovered field, because this writer has no way to know that field's
    format/description -- `representations` is a curated subset of the schema, not the whole
    key-set union (unlike `fields` below). Returns the SAME list object, unmodified, when nothing
    needs pruning, so a no-drift run never produces a spurious diff from list reconstruction."""
    kept = [r for r in representations if r.get("field") in key_set_union]
    if len(kept) == len(representations):
        return representations
    return kept


def _update_flat_fields_list(existing_fields: list, key_set_union: set) -> list:
    """The benchmark's `fields` list is a flat list of field-name strings. Returns the SAME list
    object unchanged when its value set already equals `key_set_union` (avoids reordering a
    hand-curated, meaningfully-grouped list into alphabetical order on every run for zero reason);
    otherwise appends newly discovered fields at the end and drops ones no longer present, while
    preserving the relative order of the fields that survive."""
    existing_set = set(existing_fields)
    if existing_set == key_set_union:
        return existing_fields
    survivors = [f for f in existing_fields if f in key_set_union]
    additions = sorted(key_set_union - existing_set)
    return survivors + additions


def _update_typed_fields_list(existing_fields: list, key_set_union: set) -> list:
    """Proof steps' `fields` list is a list of `{field, type, description}` dicts. Preserves the
    curated `type`/`description` for every field that still exists, drops entries for fields no
    longer present, and appends a clearly-flagged placeholder entry for a newly discovered field
    (this is exactly the `goalFoldedJson` case: present on every record, absent from the sidecar's
    own schema list). Returns the SAME list object unchanged when the field set already matches."""
    existing_set = {entry.get("field") for entry in existing_fields}
    if existing_set == key_set_union:
        return existing_fields
    survivors = [entry for entry in existing_fields if entry.get("field") in key_set_union]
    for new_field in sorted(key_set_union - existing_set):
        survivors.append({
            "field": new_field,
            "type": "unknown",
            "description": "auto-detected field not present in the original schema; "
                            "description not yet curated",
        })
    return survivors


def compute_sidecar_updates(entry: DatasetEntry, result: ScanResult, existing: dict) -> dict:
    """A NEW dict: `existing` with this entry's owned keys replaced from `result`. Never mutates
    `existing` in place. Keys outside the owned set for this `schema_name` are left exactly as
    `existing` had them -- there is nothing further to do for them, which IS the preservation."""
    updated = dict(existing)
    updated["total_records"] = result.non_empty_lines

    if entry.schema_name == "training-27-field":
        updated["valid_count"] = result.label_histogram.get("valid", 0)
        updated["invalid_count"] = result.label_histogram.get("invalid", 0)
        updated["timeout_count"] = result.label_histogram.get("timeout", 0)
        if isinstance(updated.get("representations"), list):
            updated["representations"] = _prune_representations(
                updated["representations"], result.key_set_union
            )

    elif entry.schema_name == "benchmark-20-field":
        valid = result.label_histogram.get("valid", 0)
        invalid = result.label_histogram.get("invalid", 0)
        total = result.non_empty_lines
        updated["valid_count"] = valid
        updated["invalid_count"] = invalid
        updated["valid_ratio"] = round(valid / total, 4) if total else 0.0
        updated["tier_distribution"] = {
            tier: {"count": count, "percentage": round(count * 100 / total, 1) if total else 0.0}
            for tier, count in result.difficulty_tier_histogram.items()
        }
        updated["category_distribution"] = dict(result.category_histogram)
        if isinstance(updated.get("fields"), list):
            updated["fields"] = _update_flat_fields_list(updated["fields"], result.key_set_union)

    elif entry.schema_name == "proof-steps-9-field":
        updated["theorem_count"] = result.theorem_count()
        updated["rule_distribution"] = dict(result.rule_histogram)
        updated["step_statistics"] = result.step_statistics()
        if isinstance(updated.get("fields"), list):
            updated["fields"] = _update_typed_fields_list(updated["fields"], result.key_set_union)

    return updated


def write_sidecar(entry: DatasetEntry, result: ScanResult, accumulator: ChangeAccumulator) -> None:
    """Record a pending sidecar rewrite in `accumulator` (never writes to disk itself -- `run()`
    applies or renders every accumulated change uniformly). A missing or unparseable sidecar is
    reported as a notice, not a crash: Phase 1's registry only ever seeds entries whose sidecar
    resolves today, but a sidecar can still be deleted or corrupted between runs."""
    metadata_path = os.path.join(REPO_ROOT, entry.metadata_path)
    if not os.path.exists(metadata_path):
        print(f"SIDECAR MISSING: {entry.metadata_path} (dataset is PRESENT; sidecar is not)")
        return
    with open(metadata_path, encoding="utf-8") as handle:
        old_text = handle.read()
    try:
        existing = json.loads(old_text)
    except json.JSONDecodeError as exc:
        print(f"SIDECAR UNREADABLE: {entry.metadata_path}: {exc}")
        return
    updated = compute_sidecar_updates(entry, result, existing)
    new_text = json.dumps(updated, indent=2, ensure_ascii=False) + "\n"
    accumulator.add(entry.metadata_path, "sidecar", old_text, new_text)


# ---------------------------------------------------------------------------------------------
# Item (1)(h): metadata key consistency (`total_records`, never `total_count`).
#
# Two halves, exactly as the plan names them: (i) no sidecar this script owns ever carries
# `total_count` (this writer only ever WRITES `total_records`, so a stray `total_count` can only
# be a pre-existing dead key this writer has not been asked to delete -- reported, not silently
# dropped, since deleting an unrecognized key is not something this writer does anywhere else
# either); (ii) no tracked `scripts/*.py` consumer reads `total_count` as an actual dict-key
# string literal (`"total_count"`/`'total_count'`) -- this deliberately does NOT match a bare
# prose mention of the word inside a comment (such as this module's own pinning comment in
# `scripts/verify_benchmark.py`, which names the wrong spelling precisely so nobody reintroduces
# it), only a real quoted-key access.
# ---------------------------------------------------------------------------------------------


def check_total_count_key_consistency(scripts_dir: str = HERE) -> list[str]:
    """Notices for item (1)(h); never raises on a missing/unreadable sidecar or script -- that
    is `write_sidecar`'s and the caller's job to have already reported. `scripts_dir` names the
    module global explicitly in its default (rather than hardcoding `scripts/` or relying on a
    default bound at def time) so a test can pass a fixture directory instead of scanning this
    repository's real `scripts/`."""
    notices: list[str] = []

    for entry in REGISTRY:
        metadata_path = os.path.join(REPO_ROOT, entry.metadata_path)
        if not os.path.exists(metadata_path):
            continue
        try:
            with open(metadata_path, encoding="utf-8") as handle:
                data = json.load(handle)
        except (OSError, json.JSONDecodeError):
            continue
        if isinstance(data, dict) and "total_count" in data:
            notices.append(
                f"KEY CONSISTENCY: {entry.metadata_path} carries a stray 'total_count' key "
                f"(this script only ever writes 'total_records')"
            )

    # This tool's own module is excluded: its source contains the quoted strings
    # `"total_count"`/`'total_count'` as the very literals this check matches against, which
    # would otherwise make the check find itself on every run.
    # Skip this tool's own module (see above) and every test file: `test-*.py`/`test_*.py`
    # fixtures legitimately contain the literal string `"total_count"` as test DATA (a
    # deliberately-wrong-key fixture, a fake consumer source file written into a tempdir) rather
    # than as a real production consumer reading the key -- item (1)(h)-ii is about the latter.
    self_basename = os.path.basename(__file__)
    if os.path.isdir(scripts_dir):
        for name in sorted(os.listdir(scripts_dir)):
            if not name.endswith(".py") or name == self_basename:
                continue
            if name.startswith("test-") or name.startswith("test_"):
                continue
            path = os.path.join(scripts_dir, name)
            try:
                with open(path, encoding="utf-8") as handle:
                    lines = handle.readlines()
            except OSError:
                continue
            for line_no, line in enumerate(lines, start=1):
                if '"total_count"' not in line and "'total_count'" not in line:
                    continue  # a bare prose mention (e.g. a pinning comment) is not a live read
                notices.append(f"KEY CONSISTENCY: scripts/{name}:{line_no}: reads 'total_count' as a key")

    return notices


# ---------------------------------------------------------------------------------------------
# Croissant writer (item (1)(d)).
#
# `data/croissant.json`'s five `cr:distribution` FileObjects get recomputed `sc:sha256`/
# `contentSize` over the RESOLVED stored artifact (so c7 hashes the `.zst` that exists, never the
# `.jsonl` that does not -- `resolve_dataset_path`), a freshly-TEMPLATED `description` (never a
# regex edit of the old prose: the old prose's numbers are not reliably identifiable by pattern,
# and a wrong in-place substitution would be worse than a clean rewrite), and the matching
# `cr:recordSet`'s `cr:field` list pruned/appended exactly like the sidecar `fields` lists above.
# `@id`/`name`/`contentUrl`/`encodingFormat` are never touched -- that is the published Croissant
# identity, and changing it is explicitly a separate decision this task does not make.
# ---------------------------------------------------------------------------------------------


def _human_size(num_bytes: int) -> str:
    for unit, divisor in (("GB", 1_000_000_000), ("MB", 1_000_000), ("KB", 1_000)):
        if num_bytes >= divisor:
            return f"{num_bytes / divisor:.1f} {unit}"
    return f"{num_bytes} B"


def _chunked_sha256(path: str) -> str:
    """Streamed, fixed-chunk hashing -- never `f.read()` the whole file, which for c7's 152 MiB
    `.zst` is fine either way but is the wrong habit to model in a module whose other reads are
    streamed specifically because the plain form would be 16.1 GiB."""
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _update_record_set_fields(existing_fields: list, key_set_union: set) -> list:
    """Prune a `cr:Field` whose `name` no longer appears in the corpus; append a placeholder
    `cr:Field` for a newly discovered one (never inventing a real description for a field this
    writer cannot curate). Returns the SAME list object unchanged when the name sets already
    match, so a no-drift run produces no diff. Mirrors `_update_typed_fields_list` above, in the
    `cr:Field` shape croissant.json uses instead of the sidecars' `{field, type, description}`
    shape."""
    existing_names = {f.get("name") for f in existing_fields}
    if existing_names == key_set_union:
        return existing_fields
    survivors = [f for f in existing_fields if f.get("name") in key_set_union]
    if not survivors:
        return survivors  # nothing to derive an @id prefix or source fileObject from
    prefix = survivors[0]["@id"].rsplit("/", 1)[0]
    fileobject_id = survivors[0]["source"]["fileObject"]["@id"]
    for new_name in sorted(key_set_union - existing_names):
        survivors.append({
            "@type": "cr:Field",
            "@id": f"{prefix}/{new_name}",
            "name": new_name,
            "description": "Auto-detected field not present in the original schema; "
                            "description not yet curated.",
            "dataType": "sc:Text",
            "source": {"fileObject": {"@id": fileobject_id}, "extract": {"jsonPath": f"$.{new_name}"}},
        })
    return survivors


def _croissant_distribution_description(file_id: str, result: ScanResult, extra: dict) -> str:
    """One freshly-templated description per FileObject `@id`, built from `result` and whatever
    `extra` context that FileObject's template needs (e.g. the benchmark's existing, untouched
    contamination figures). Never retains an old Git-LFS claim -- this repository has no LFS
    layer at all (`scripts/validate_datasets.py`'s own docstring), so none of these templates
    mention it."""
    n = result.non_empty_lines
    n_fields = len(result.key_set_union)
    if file_id == "bmlogic-c5-jsonl":
        return (
            f"Exhaustive training dataset for bimodal logic TM at formula complexity 5. "
            f"Contains {n:,} records with verified labels (valid/invalid/timeout), proof traces "
            f"for valid formulas, countermodels for invalid formulas, and multiple formula "
            f"representations per record. Schema: {n_fields} fields."
        )
    if file_id == "bmlogic-c7-jsonl":
        return (
            f"Exhaustive training dataset for bimodal logic TM at formula complexity 7. The "
            f"primary training corpus with {n:,} records covering all bimodal formulas up to "
            f"complexity 7. Includes verified labels, proof traces, countermodels, and multiple "
            f"formula representations. Schema: {n_fields} fields."
        )
    if file_id == "bmlogic-bench-jsonl":
        contamination = extra.get("contamination_analysis") or {}
        overlap = contamination.get("overlap_count")
        held_out = contamination.get("held_out_count")
        overlap_pct = contamination.get("overlap_percentage")
        if overlap is not None and held_out is not None and overlap_pct is not None:
            contamination_sentence = (
                f"contamination_flag field indicates whether the formula appears in the c7 "
                f"training set ({overlap}/{n} = {overlap_pct}% contaminated, {held_out}/{n} = "
                f"{round(100 - overlap_pct, 1)}% held-out)."
            )
        else:
            contamination_sentence = (
                "contamination_flag field indicates whether the formula appears in the c7 "
                "training set (composition not available from the current sidecar)."
            )
        return (
            f"Stratified evaluation benchmark with {n:,} records for measuring model accuracy. "
            f"Includes difficulty tiers (easy/medium/hard/very_hard), axiom anchor instances for "
            f"semantic coverage, and balanced valid/invalid distribution. {contamination_sentence} "
            f"Schema: {n_fields} fields."
        )
    if file_id == "proof-steps-jsonl":
        top_rules = ", ".join(f"{rule} ({count})" for rule, count in result.rule_histogram.most_common(3))
        return (
            f"Proof step supervision dataset with {n:,} steps from {result.theorem_count()} "
            f"unique theorems in bimodal logic TM. Provides goal-state and next-rule pairs for "
            f"training proof-step prediction models. Top rules: {top_rules}. "
            f"Schema: {n_fields} fields."
        )
    if file_id == "bmlogic-bench-splits-json":
        splits = extra.get("splits")
        counts = {name: len(splits.record_ids[name]) for name in SPLIT_NAMES} if splits else {}
        counts_text = ", ".join(f"{name} ({counts.get(name, 0)})" for name in SPLIT_NAMES)
        return (
            f"Cross-logic transfer split metadata for bmlogic-bench. Defines four sub-slices by "
            f"logic fragment: {counts_text}. Includes record IDs, valid rates, and tier "
            f"distributions per slice."
        )
    raise KeyError(f"no description template registered for croissant FileObject {file_id!r}")


def compute_croissant_updates(
    croissant: dict,
    results_by_fileobject_id: dict,
    extra_by_fileobject_id: dict,
) -> dict:
    """A NEW dict: `croissant` with every `cr:distribution` entry named in
    `results_by_fileobject_id` recomputed, and every `cr:recordSet` whose `cr:field` list cites
    one of those same FileObjects pruned/appended from that result's `key_set_union`. Every
    FileObject/recordSet NOT named in `results_by_fileobject_id` (there are none today, but a
    future partial `--only` run can produce this) is left exactly as `croissant` had it."""
    updated = dict(croissant)
    updated["cr:distribution"] = [dict(fo) for fo in croissant.get("cr:distribution", [])]
    updated["cr:recordSet"] = [dict(rs) for rs in croissant.get("cr:recordSet", [])]

    for file_object in updated["cr:distribution"]:
        file_id = file_object.get("@id")
        if file_id not in results_by_fileobject_id:
            continue
        result = results_by_fileobject_id[file_id]
        if "_inline_bytes" in file_object:
            # The splits FileObject's bytes, computed by `write_splits` in THIS SAME run but not
            # yet applied to disk -- hashing these directly (rather than re-reading the file,
            # which would still show yesterday's content) is what keeps this hash from lagging
            # the splits file's own content by one run. See `write_splits`'s docstring.
            data = file_object["_inline_bytes"]
            del file_object["_inline_bytes"]
            file_object["sc:sha256"] = hashlib.sha256(data).hexdigest()
            file_object["contentSize"] = _human_size(len(data))
            if "cr:hashedStoredForm" in file_object:
                del file_object["cr:hashedStoredForm"]  # never a compressed form
        elif "_resolved_abs_path" in file_object:
            # `_resolved_abs_path` is the actual gate here, not merely
            # `file_id in results_by_fileobject_id` -- the caller (`write_croissant`) still
            # passes a result for a FileObject whose path it could not resolve, specifically so
            # this function can tell "no data for this id at all" apart from "data exists but
            # this FileObject's own path did not resolve".
            resolved_path = file_object["_resolved_abs_path"]
            del file_object["_resolved_abs_path"]
            file_object["sc:sha256"] = _chunked_sha256(resolved_path)
            file_object["contentSize"] = _human_size(os.path.getsize(resolved_path))
            resolved_basename = os.path.basename(resolved_path)
            if resolved_basename != file_object.get("name"):
                file_object["cr:hashedStoredForm"] = resolved_basename
            elif "cr:hashedStoredForm" in file_object:
                del file_object["cr:hashedStoredForm"]
        else:
            continue
        file_object["description"] = _croissant_distribution_description(
            file_id, result, extra_by_fileobject_id.get(file_id, {})
        )

    for record_set in updated["cr:recordSet"]:
        fields = record_set.get("cr:field", [])
        if not fields:
            continue
        referenced_ids = {f.get("source", {}).get("fileObject", {}).get("@id") for f in fields}
        matching = referenced_ids & set(results_by_fileobject_id)
        if not matching:
            continue
        # A recordSet cites exactly one FileObject family in this corpus today (training/bench/
        # steps are never mixed); use whichever matching result is found first.
        result = results_by_fileobject_id[next(iter(matching))]
        record_set["cr:field"] = _update_record_set_fields(fields, result.key_set_union)

    return updated


def write_croissant(
    croissant_path: str,
    entries_and_results: dict,
    extra_by_fileobject_id: dict,
    accumulator: ChangeAccumulator,
    inline_bytes_by_fileobject_id: dict | None = None,
) -> None:
    """Record a pending `croissant.json` rewrite in `accumulator`. `entries_and_results` maps a
    `cr:distribution` `@id` to `(DatasetEntry, ScanResult)` -- the entry's OWN `jsonl_path` is
    what gets resolved (via `resolve_dataset_path`, so c7 resolves to its `.zst` sibling), never
    a path reconstructed from the FileObject's own `name` field under an assumed `data/`
    directory, which would silently diverge if a FileObject's `name` and the registry's
    `jsonl_path` basename ever disagree.

    `inline_bytes_by_fileobject_id`, when given, hashes/sizes that `@id` from the SUPPLIED bytes
    instead of resolving and reading a path at all -- this is how the splits FileObject's hash
    avoids lagging `write_splits`'s own output by one run (its bytes are known in-memory before
    they are ever written to disk this same invocation; see `write_splits`'s docstring).
    """
    inline_bytes_by_fileobject_id = inline_bytes_by_fileobject_id or {}
    abs_path = os.path.join(REPO_ROOT, croissant_path)
    if not os.path.exists(abs_path):
        print(f"CROISSANT MISSING: {croissant_path}")
        return
    with open(abs_path, encoding="utf-8") as handle:
        old_text = handle.read()
    try:
        croissant = json.loads(old_text)
    except json.JSONDecodeError as exc:
        print(f"CROISSANT UNREADABLE: {croissant_path}: {exc}")
        return

    for file_object in croissant.get("cr:distribution", []):
        file_id = file_object.get("@id")
        if file_id not in entries_and_results:
            continue
        if file_id in inline_bytes_by_fileobject_id:
            file_object["_inline_bytes"] = inline_bytes_by_fileobject_id[file_id]
            continue
        entry, _result = entries_and_results[file_id]
        # The splits FileObject describes a DERIVED json file, not a raw dataset: there is no
        # registry entry for it, so `entry` is `None` here (by convention, see `run()`). This
        # path-based branch is now only reached when the caller did NOT supply inline bytes for
        # it (e.g. the splits scan itself failed) -- the fallback still reads whatever is on
        # disk, which is better than nothing even though it can lag by one run.
        source_path = SPLITS_PATH if entry is None else entry.jsonl_path
        resolved = resolve_dataset_path(os.path.join(REPO_ROOT, source_path))
        if not os.path.exists(resolved):
            print(f"CROISSANT FILEOBJECT UNRESOLVED: {file_id} ({source_path})")
            continue
        file_object["_resolved_abs_path"] = resolved

    results_by_fileobject_id = {fid: pair[1] for fid, pair in entries_and_results.items()}
    updated = compute_croissant_updates(croissant, results_by_fileobject_id, extra_by_fileobject_id)
    new_text = json.dumps(updated, indent=2, ensure_ascii=False) + "\n"
    accumulator.add(croissant_path, "croissant", old_text, new_text)


# ---------------------------------------------------------------------------------------------
# Cross-logic transfer splits writer (item (1)(e), Decision 6).
#
# Ports `data/scripts/generate_splits.py`'s classifier and output shape into this tracked script,
# fed by the SAME benchmark scan that already runs for the sidecar writer (via `collect_splits`
# on that one `scan()` call) -- never a second read of `bmlogic-bench.jsonl`.
# ---------------------------------------------------------------------------------------------


def build_splits_output(result: ScanResult, source_file: str, generated_by: str) -> dict:
    if result.splits is None:
        raise ValueError("build_splits_output requires a ScanResult produced with collect_splits=True")
    splits = result.splits
    split_stats = {}
    for name in SPLIT_NAMES:
        ids = splits.record_ids[name]
        n = len(ids)
        valid = splits.valid_counts.get(name, 0)
        invalid = splits.invalid_counts.get(name, 0)
        split_stats[name] = {
            "record_count": n,
            "valid_count": valid,
            "invalid_count": invalid,
            "valid_rate": round(valid / n, 4) if n > 0 else None,
            "tier_distribution": dict(splits.tier_counts[name]),
        }
    return {
        "dataset": "bmlogic-bench",
        "source_file": source_file,
        "generated_by": generated_by,
        "generation_date": _date.today().isoformat(),
        "total_records": result.non_empty_lines,
        "split_definitions": {
            "propositional-only": "pattern_key.modalDepth == 0 AND pattern_key.temporalDepth == 0",
            "modal-only": "pattern_key.modalDepth > 0 AND pattern_key.temporalDepth == 0",
            "temporal-only": "pattern_key.modalDepth == 0 AND pattern_key.temporalDepth > 0",
            "bimodal": "pattern_key.modalDepth > 0 AND pattern_key.temporalDepth > 0",
        },
        "split_stats": split_stats,
        "record_ids": {name: splits.record_ids[name] for name in SPLIT_NAMES},
        "notes": (
            "Cross-logic transfer splits enable sub-benchmark evaluation of models on logic "
            "fragments in isolation. propositional-only is comparable to FOLIO/ProofWriter "
            "propositional reasoning; temporal-only is comparable to LTLBench. "
            "bimodal is unique to this dataset."
        ),
    }


def write_splits(splits_path: str, result: ScanResult, accumulator: ChangeAccumulator) -> bytes:
    """Returns the UTF-8 bytes of whatever text is now the correct splits content (the fresh
    rewrite, or the untouched original when nothing but `generation_date` differs) -- the
    caller (`run()`) threads this into `write_croissant`'s `inline_bytes_by_fileobject_id` so
    the splits FileObject's hash is computed from these SAME bytes rather than re-reading the
    file from disk before this write has actually been applied. This is what eliminates the
    one-run croissant/splits hash lag Phase 4 originally accepted (see that phase's progress
    notes) -- the fix landing here, once this phase's own full-corpus run exposed it as a real
    verification conflict, not merely a cosmetic one.
    """
    abs_path = os.path.join(REPO_ROOT, splits_path)
    old_text = None
    if os.path.exists(abs_path):
        with open(abs_path, encoding="utf-8") as handle:
            old_text = handle.read()
    output = build_splits_output(
        result,
        source_file="data/bmlogic-bench.jsonl",
        generated_by="scripts/sync_dataset_artifacts.py",
    )
    new_text = json.dumps(output, indent=2, ensure_ascii=False) + "\n"
    if old_text is not None:
        # A byte-for-byte no-op must stay a no-op even though `generation_date` legitimately
        # changes every calendar day: compare everything EXCEPT that one field before deciding
        # whether this is a real change, but still write the fresh date whenever something else
        # changed (date drift alone is never worth a commit).
        try:
            old_parsed = json.loads(old_text)
        except json.JSONDecodeError:
            old_parsed = None
        if old_parsed is not None:
            old_sans_date = dict(old_parsed)
            old_sans_date.pop("generation_date", None)
            new_sans_date = dict(output)
            new_sans_date.pop("generation_date", None)
            if old_sans_date == new_sans_date:
                accumulator.add(splits_path, "splits", old_text, old_text)
                return old_text.encode("utf-8")
    accumulator.add(splits_path, "splits", old_text, new_text)
    return new_text.encode("utf-8")


# ---------------------------------------------------------------------------------------------
# `data/hf-dataset/validate.py`'s `EXPECTED_COUNTS` mirror (Decision 7).
#
# A line-level rewrite of ONLY the `EXPECTED_COUNTS = { ... }` dict LITERAL's own
# `"key": NUMBER,` lines -- never a full-file parse/rewrite. This is deliberately the same
# discipline Phase 5's markdown anchored-field rules use: touch exactly the bytes that are owned,
# leave every comment (including the one narrating the c7 figure's own history) and the
# conditionally-added `bmlogic-c8` arm untouched.
# ---------------------------------------------------------------------------------------------

_EXPECTED_COUNTS_KEY_RE = re.compile(r'^(\s*"([a-zA-Z0-9_-]+)":\s*)(\d+)(,?\s*\n?)$')

#: EXPECTED_COUNTS' own key spelling differs from the registry's by exactly one entry
#: ("proof-steps" vs. "proof_steps") -- named here once rather than special-cased inline.
_EXPECTED_COUNTS_KEY_TO_REGISTRY_NAME = {
    "bmlogic-bench": "bmlogic-bench",
    "bmlogic-c5": "bmlogic-c5",
    "bmlogic-c6": "bmlogic-c6",
    "bmlogic-c7": "bmlogic-c7",
    "proof-steps": "proof_steps",
}


def compute_expected_counts_text(old_text: str, scanned_counts: dict) -> str:
    lines = old_text.splitlines(keepends=True)
    new_lines: list[str] = []
    in_block = False
    for line in lines:
        if not in_block and line.strip() == "EXPECTED_COUNTS = {":
            in_block = True
            new_lines.append(line)
            continue
        if in_block and line.strip() == "}":
            in_block = False
            new_lines.append(line)
            continue
        if in_block:
            match = _EXPECTED_COUNTS_KEY_RE.match(line)
            if match:
                prefix, file_key, _old_number, suffix = match.groups()
                registry_name = _EXPECTED_COUNTS_KEY_TO_REGISTRY_NAME.get(file_key)
                if registry_name in scanned_counts:
                    new_lines.append(f"{prefix}{scanned_counts[registry_name]}{suffix}")
                    continue
            new_lines.append(line)  # a comment line inside the block, passed through unchanged
            continue
        new_lines.append(line)
    return "".join(new_lines)


def write_expected_counts(validate_py_path: str, scanned_counts: dict, accumulator: ChangeAccumulator) -> None:
    abs_path = os.path.join(REPO_ROOT, validate_py_path)
    if not os.path.exists(abs_path):
        print(f"EXPECTED_COUNTS TARGET MISSING: {validate_py_path}")
        return
    with open(abs_path, encoding="utf-8") as handle:
        old_text = handle.read()
    new_text = compute_expected_counts_text(old_text, scanned_counts)
    accumulator.add(validate_py_path, "EXPECTED_COUNTS", old_text, new_text)


# ---------------------------------------------------------------------------------------------
# Markdown generated-block and anchored-field-rule mechanisms (items (1)(b)/(1)(c)).
#
# Every rule asserts EXACTLY ONE match: zero or more than one is a validation error (exit 2)
# naming the rule and the file. There is no skip branch -- this is, per the plan, the single
# most important property in this phase, because a rule that silently matches nothing is how a
# stale figure survives a green run.
#
# SITING CORRECTION (recorded here, not silently): the plan's own task list named
# `proof-steps-stats` and `cross-logic-splits` as `data/README.md` blocks. Neither section
# exists in `data/README.md` -- both are actually in `data/dataset-card.md` (as `card-proof-steps`
# and `card-cross-logic-splits` below). Per the plan's own Scope Hypothesis instruction ("a
# document section this plan named no longer exists ... is an exit-2 anchor failure to
# investigate, not a rule to drop quietly"), this was investigated and the block is implemented
# where the content actually lives, not invented in the file the plan named.
# ---------------------------------------------------------------------------------------------


class MarkdownRuleError(RuntimeError):
    """A generated-block or anchored-field rule matched zero or more than one span."""

    def __init__(self, rule_name: str, file_path: str, match_count: int) -> None:
        super().__init__(
            f"{file_path}: rule {rule_name!r} matched {match_count} time(s) (expected exactly 1)"
        )
        self.rule_name = rule_name
        self.file_path = file_path
        self.match_count = match_count


def apply_generated_block(text: str, block_id: str, new_body: str, file_path: str) -> str:
    """Replace the content between `<!-- BEGIN SYNC: <block_id> -->` and
    `<!-- END SYNC: <block_id> -->` (exclusive of the marker lines) with `new_body`."""
    begin = f"<!-- BEGIN SYNC: {block_id} -->"
    end = f"<!-- END SYNC: {block_id} -->"
    begin_count = text.count(begin)
    end_count = text.count(end)
    if begin_count != 1 or end_count != 1:
        raise MarkdownRuleError(block_id, file_path, max(begin_count, end_count))
    begin_idx = text.index(begin) + len(begin)
    end_idx = text.index(end)
    if end_idx < begin_idx:
        raise MarkdownRuleError(block_id, file_path, 0)
    return text[:begin_idx] + "\n" + new_body.strip("\n") + "\n" + text[end_idx:]


def apply_anchored_rule(text: str, rule_name: str, pattern: "re.Pattern", new_value: str, file_path: str) -> str:
    """`pattern` must have exactly one capture group (the span to replace)."""
    matches = list(pattern.finditer(text))
    if len(matches) != 1:
        raise MarkdownRuleError(rule_name, file_path, len(matches))
    start, end = matches[0].span(1)
    return text[:start] + str(new_value) + text[end:]


def _human_size_binary(num_bytes: int) -> str:
    for unit, divisor in (("GiB", 1024 ** 3), ("MiB", 1024 ** 2), ("KiB", 1024)):
        if num_bytes >= divisor:
            return f"{num_bytes / divisor:.1f} {unit}"
    return f"{num_bytes} B"


def _size_cell_for_entry(entry: DatasetEntry, result: ScanResult) -> str | None:
    """A size string for the dataset-inventory table: `{compressed} compressed / {raw} raw` for
    a `.zst`-resolved tier (the raw figure is a free byproduct of the scan that already read
    every byte -- `result.raw_byte_count` -- never a second decompression just to measure it),
    plain decimal size otherwise."""
    resolved = resolve_dataset_path(os.path.join(REPO_ROOT, entry.jsonl_path))
    if not os.path.exists(resolved):
        return None
    compressed_size = os.path.getsize(resolved)
    if resolved.endswith(".zst"):
        raw_human = _human_size_binary(result.raw_byte_count) if result.raw_byte_count else "unknown"
        return f"{_human_size_binary(compressed_size)} compressed / {raw_human} raw"
    return _human_size(compressed_size)


def compute_dataset_inventory_body(old_body: str, results_by_name: dict) -> str:
    """Rewrite only the Records/Size cells of rows whose first (filename) cell matches a
    scanned registry entry's `jsonl_path` basename (with or without a `.zst` suffix, since the
    table displays whichever form is actually resolved). Every other row -- header, separator,
    and any tier this run did not scan (c8, c9, c11, c12, proof-mode-diagnostics) -- passes
    through byte-for-byte unchanged."""
    basename_to_name: dict[str, str] = {}
    for name in results_by_name:
        entry = REGISTRY_BY_NAME[name]
        base = os.path.basename(entry.jsonl_path)
        basename_to_name[base] = name
        basename_to_name[base + ".zst"] = name

    new_lines = []
    for line in old_body.splitlines():
        stripped = line.strip()
        if not stripped.startswith("|") or set(stripped) <= set("|- "):
            new_lines.append(line)
            continue
        cells = [c.strip() for c in stripped.strip("|").split("|")]
        if len(cells) < 3:
            new_lines.append(line)
            continue
        filename = cells[0].strip("`")
        name = basename_to_name.get(filename)
        if name is None:
            new_lines.append(line)
            continue
        entry = REGISTRY_BY_NAME[name]
        result = results_by_name[name]
        cells[1] = f"{result.non_empty_lines:,}"
        size_cell = _size_cell_for_entry(entry, result)
        if size_cell is not None:
            cells[2] = size_cell
        new_lines.append("| " + " | ".join(cells) + " |")
    return "\n".join(new_lines)


def compute_nl_paraphrase_stats_body(bench_result: ScanResult) -> str:
    """The NL-paraphrase method-assignment bullets: counts and percentages recomputed from the
    benchmark's own `nl_paraphrase_method` field, read in the SAME pass that produces every
    other benchmark aggregate (a dedicated histogram here, not a second scan)."""
    counts = bench_result.nl_paraphrase_method_histogram
    total = sum(counts.values())
    lines = []
    descriptions = {
        "rule_based": "`modalDepth + temporalDepth <= 2`; recursive AST-walker with derived-operator detection",
        "rule_based_complex": "`modalDepth + temporalDepth >= 3`; same AST-walker applied to deeper nesting",
    }
    for method in ("rule_based", "rule_based_complex"):
        count = counts.get(method, 0)
        pct = round(count * 100 / total, 1) if total else 0.0
        lines.append(f"- `{method}` ({count:,} records, {pct}%): {descriptions[method]}")
    return "\n".join(lines)


def sync_readme(readme_path: str, results_by_name: dict, bench_result: "ScanResult | None", accumulator: ChangeAccumulator) -> None:
    abs_path = os.path.join(REPO_ROOT, readme_path)
    if not os.path.exists(abs_path):
        print(f"README MISSING: {readme_path}")
        return
    with open(abs_path, encoding="utf-8") as handle:
        old_text = handle.read()
    text = old_text
    try:
        if results_by_name:
            text = apply_generated_block(
                text, "dataset-inventory",
                compute_dataset_inventory_body(
                    _extract_block_body(text, "dataset-inventory", readme_path), results_by_name,
                ),
                readme_path,
            )
        if bench_result is not None:
            text = apply_generated_block(
                text, "nl-paraphrase-stats", compute_nl_paraphrase_stats_body(bench_result), readme_path,
            )
    except MarkdownRuleError as exc:
        print(f"MARKDOWN RULE ERROR: {exc}")
        raise
    accumulator.add(readme_path, "markdown", old_text, text)


def _extract_block_body(text: str, block_id: str, file_path: str) -> str:
    begin = f"<!-- BEGIN SYNC: {block_id} -->"
    end = f"<!-- END SYNC: {block_id} -->"
    if text.count(begin) != 1 or text.count(end) != 1:
        raise MarkdownRuleError(block_id, file_path, max(text.count(begin), text.count(end)))
    start = text.index(begin) + len(begin)
    stop = text.index(end)
    if stop < start:
        raise MarkdownRuleError(block_id, file_path, 0)
    return text[start:stop]


# ---------------------------------------------------------------------------------------------
# data/dataset-card.md block and anchored-rule builders.
# ---------------------------------------------------------------------------------------------

#: Registry names whose records share the training-tier schema -- used to pick ANY one scanned
#: training result as the representative for the card's "Training Record Schema" field count
#: (every training tier shares the same schema family; see TRAINING_REQUIRED_FIELDS).
TRAINING_REGISTRY_NAMES = ("bmlogic-c7", "bmlogic-c5", "bmlogic-c6", "bmlogic-c4", "bmlogic", "exhaustive_c4")


def compute_training_counts_body(old_body: str, result: ScanResult) -> str:
    """Rewrite the `**Records**` and `**Valid/Invalid**` bullets from the training tier's own
    label histogram; every other bullet (Split/Schema version/Coverage) passes through
    unchanged."""
    total = result.non_empty_lines
    valid = result.label_histogram.get("valid", 0)
    invalid = result.label_histogram.get("invalid", 0)
    timeout = result.label_histogram.get("timeout", 0)
    pct = (lambda n: round(n * 100 / total, 1) if total else 0.0)
    lines = []
    for line in old_body.splitlines():
        stripped = line.strip()
        if stripped.startswith("- **Records**"):
            lines.append(f"- **Records**: {total:,}")
        elif stripped.startswith("- **Valid/Invalid**"):
            lines.append(
                f"- **Valid/Invalid**: {valid:,} valid ({pct(valid)}%), {invalid:,} invalid "
                f"({pct(invalid)}%), {timeout:,} timeout ({pct(timeout)}%)"
            )
        else:
            lines.append(line)
    return "\n".join(lines)


def compute_bench_counts_body(old_body: str, result: ScanResult) -> str:
    total = result.non_empty_lines
    valid = result.label_histogram.get("valid", 0)
    invalid = result.label_histogram.get("invalid", 0)
    pct = (lambda n: round(n * 100 / total, 1) if total else 0.0)
    tier_order = ("easy", "medium", "hard", "very_hard")
    tier_text = ", ".join(f"{t} {pct(result.difficulty_tier_histogram.get(t, 0))}%" for t in tier_order)
    lines = []
    for line in old_body.splitlines():
        stripped = line.strip()
        if stripped.startswith("- **Records**"):
            lines.append(f"- **Records**: {total:,}")
        elif stripped.startswith("- **Valid/Invalid**"):
            lines.append(f"- **Valid/Invalid**: {valid:,} valid ({pct(valid)}%), {invalid:,} invalid ({pct(invalid)}%)")
        elif stripped.startswith("- **Tier distribution**"):
            lines.append(f"- **Tier distribution**: {tier_text}")
        else:
            lines.append(line)
    return "\n".join(lines)


def compute_card_proof_steps_body(old_body: str, result: ScanResult) -> str:
    lines = []
    for line in old_body.splitlines():
        stripped = line.strip()
        if stripped.startswith("- **Records**"):
            lines.append(f"- **Records**: {result.non_empty_lines:,}")
        elif stripped.startswith("- **Theorems**"):
            lines.append(f"- **Theorems**: {result.theorem_count()} unique theorems")
        elif stripped.startswith("- **Rule distribution**"):
            top = ", ".join(f"{rule} ({count})" for rule, count in result.rule_histogram.most_common())
            lines.append(f"- **Rule distribution**: {top}")
        elif stripped.startswith("- **Steps per theorem**"):
            stats = result.step_statistics()
            lines.append(
                f"- **Steps per theorem**: min {stats['min_steps_per_theorem']}, "
                f"max {stats['max_steps_per_theorem']}, avg {stats['avg_steps_per_theorem']}"
            )
        else:
            lines.append(line)
    return "\n".join(lines)


def compute_cross_logic_splits_body(old_body: str, result: ScanResult) -> str:
    splits = result.splits
    total = result.non_empty_lines
    counts: dict = {}
    lines = []
    for line in old_body.splitlines():
        stripped = line.strip()
        matched_slice = None
        if stripped.startswith("|"):
            for name in SPLIT_NAMES:
                if f"`{name}`" in stripped:
                    matched_slice = name
                    break
        if matched_slice is not None:
            n = len(splits.record_ids[matched_slice])
            valid = splits.valid_counts.get(matched_slice, 0)
            valid_rate = round(valid * 100 / n, 1) if n else 0.0
            counts[matched_slice] = n
            cells = [c.strip() for c in stripped.strip("|").split("|")]
            if len(cells) >= 4:
                cells[2] = str(n)
                cells[3] = f"{valid_rate}%"
            lines.append("| " + " | ".join(cells) + " |")
        elif stripped.startswith("All ") and "benchmark records are assigned" in stripped:
            ordered = [counts.get(name, 0) for name in SPLIT_NAMES]
            sum_text = " + ".join(str(n) for n in ordered)
            lines.append(f"All {total} benchmark records are assigned to exactly one slice ({sum_text} = {total}).")
        else:
            lines.append(line)
    return "\n".join(lines)


def compute_primary_gaps_body(results_by_name: dict, bench_result: ScanResult) -> str:
    """Derived per the plan: the scale clause names the largest scanned tier; the "no NL
    paraphrase layer" clause is emitted ONLY when benchmark `nl_paraphrase` coverage is below
    100% (it is 100% today, so that clause is correctly DROPPED -- it was stale prose asserting
    an absence that no longer holds). The LLM-baseline clause stays static, flagged as such."""
    largest_name, largest_result = max(
        results_by_name.items(), key=lambda kv: kv[1].non_empty_lines, default=(None, None)
    )
    if largest_result is None:
        scale_clause = "smaller scale than ProofWriter (500K) or LeanDojo (122K+)"
    elif largest_result.non_empty_lines < 500_000:
        scale_clause = (
            f"smaller scale than ProofWriter (500K) or LeanDojo (122K+) -- the largest tier "
            f"scanned this run, {largest_name}, has {largest_result.non_empty_lines:,} records"
        )
    else:
        scale_clause = (
            f"at {largest_result.non_empty_lines:,} records ({largest_name}), comparable to or "
            f"exceeding ProofWriter (500K)"
        )

    total = bench_result.non_empty_lines
    nl_covered = sum(bench_result.nl_paraphrase_method_histogram.values())
    coverage_pct = (nl_covered * 100 / total) if total else 0.0
    clauses = [scale_clause]
    if coverage_pct < 99.95:
        clauses.append(
            f"no natural-language paraphrase layer for {round(100 - coverage_pct, 1)}% of "
            f"benchmark records"
        )
    clauses.append("no published LLM baseline accuracy figures (not mechanically derivable from the corpus)")
    return "**Primary gaps relative to competitors**: " + "; ".join(clauses) + "."


def sync_dataset_card(
    dataset_card_path: str,
    results_by_name: dict,
    bench_result: "ScanResult | None",
    accumulator: ChangeAccumulator,
) -> None:
    abs_path = os.path.join(REPO_ROOT, dataset_card_path)
    if not os.path.exists(abs_path):
        print(f"DATASET CARD MISSING: {dataset_card_path}")
        return
    with open(abs_path, encoding="utf-8") as handle:
        old_text = handle.read()
    text = old_text
    try:
        if results_by_name:
            text = apply_generated_block(
                text, "card-overview",
                compute_dataset_inventory_body(
                    _extract_block_body(text, "card-overview", dataset_card_path), results_by_name,
                ),
                dataset_card_path,
            )
        if "bmlogic-c5" in results_by_name:
            text = apply_generated_block(
                text, "card-training-counts-c5",
                compute_training_counts_body(
                    _extract_block_body(text, "card-training-counts-c5", dataset_card_path),
                    results_by_name["bmlogic-c5"],
                ),
                dataset_card_path,
            )
        if "bmlogic-c7" in results_by_name:
            text = apply_generated_block(
                text, "card-training-counts-c7",
                compute_training_counts_body(
                    _extract_block_body(text, "card-training-counts-c7", dataset_card_path),
                    results_by_name["bmlogic-c7"],
                ),
                dataset_card_path,
            )
        if bench_result is not None:
            text = apply_generated_block(
                text, "card-bench-counts",
                compute_bench_counts_body(
                    _extract_block_body(text, "card-bench-counts", dataset_card_path), bench_result,
                ),
                dataset_card_path,
            )
        if "proof_steps" in results_by_name:
            text = apply_generated_block(
                text, "card-proof-steps",
                compute_card_proof_steps_body(
                    _extract_block_body(text, "card-proof-steps", dataset_card_path),
                    results_by_name["proof_steps"],
                ),
                dataset_card_path,
            )
        if bench_result is not None and bench_result.splits is not None:
            text = apply_generated_block(
                text, "card-cross-logic-splits",
                compute_cross_logic_splits_body(
                    _extract_block_body(text, "card-cross-logic-splits", dataset_card_path), bench_result,
                ),
                dataset_card_path,
            )
        if bench_result is not None:
            text = apply_generated_block(
                text, "card-primary-gaps",
                compute_primary_gaps_body(results_by_name, bench_result),
                dataset_card_path,
            )

        training_result = next(
            (results_by_name[n] for n in TRAINING_REGISTRY_NAMES if n in results_by_name), None
        )
        if training_result is not None:
            text = apply_anchored_rule(
                text, "training-schema-field-count",
                re.compile(r"### Training Record Schema \((\d+) fields\)"),
                str(len(training_result.key_set_union)), dataset_card_path,
            )
        if bench_result is not None:
            text = apply_anchored_rule(
                text, "benchmark-schema-field-count",
                re.compile(r"### Benchmark Record Schema \((\d+) fields\)"),
                str(len(bench_result.key_set_union)), dataset_card_path,
            )
        if "proof_steps" in results_by_name:
            text = apply_anchored_rule(
                text, "proof-steps-schema-field-count",
                re.compile(r"### Proof Steps Record Schema \((\d+) fields\)"),
                str(len(results_by_name["proof_steps"].key_set_union)), dataset_card_path,
            )
    except MarkdownRuleError as exc:
        print(f"MARKDOWN RULE ERROR: {exc}")
        raise
    accumulator.add(dataset_card_path, "markdown", old_text, text)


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

# Phase 4 artifact paths and the registry-name -> croissant-FileObject-@id map. Not every
# registry entry has a croissant FileObject (bmlogic-c4/c6/bmlogic/exhaustive_c4 are dev/internal
# corpora with no row in croissant.json today -- see DatasetEntry.derived_artifacts).
CROISSANT_PATH = "data/croissant.json"
SPLITS_PATH = "data/bmlogic-bench-splits.json"
HF_VALIDATE_PATH = "data/hf-dataset/validate.py"
README_PATH = "data/README.md"
DATASET_CARD_PATH = "data/dataset-card.md"
CROISSANT_FILEOBJECT_BY_REGISTRY_NAME = {
    "bmlogic-c5": "bmlogic-c5-jsonl",
    "bmlogic-c7": "bmlogic-c7-jsonl",
    "bmlogic-bench": "bmlogic-bench-jsonl",
    "proof_steps": "proof-steps-jsonl",
}


def _print_scan_summary(entry: DatasetEntry, result: ScanResult, verbose: bool) -> None:
    print(f"SCAN {entry.name}: {result.non_empty_lines} records")
    if result.label_histogram:
        print(f"  label_histogram: {dict(result.label_histogram)}")
    if result.rule_histogram:
        print(f"  rule_histogram: {dict(result.rule_histogram)}")
    if result.difficulty_tier_histogram:
        print(f"  difficulty_tier_histogram: {dict(result.difficulty_tier_histogram)}")
    if result.category_histogram:
        print(f"  category_histogram: {dict(result.category_histogram)}")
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


def _scan_one(entry: DatasetEntry, bench_formulas: frozenset, collect_formula_set: bool, collect_splits: bool = False):
    """(result, error_notice). Exactly one of the two is None. Never raises: every
    `open_dataset`/JSON failure is converted into the UNREADABLE notice text here, once, so
    `run()`'s loop does not duplicate this try/except per call site."""
    try:
        return scan(
            entry, bench_formulas=bench_formulas, collect_formula_set=collect_formula_set,
            collect_splits=collect_splits,
        ), None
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
    bench_result = None
    scanned_names: set[str] = set()  # successfully scanned
    results_by_name: dict[str, ScanResult] = {}
    attempted_names: set[str] = set()  # scan was attempted, success or failure -- never retry
    if CONTAMINATION_BENCH_NAME in present_names:
        bench_entry = REGISTRY_BY_NAME[CONTAMINATION_BENCH_NAME]
        attempted_names.add(bench_entry.name)
        bench_result, error_notice = _scan_one(
            bench_entry, frozenset(), collect_formula_set=True, collect_splits=True
        )
        if error_notice is not None:
            print(error_notice)
            has_validation_error = True
            bench_result = None
        else:
            scanned_names.add(bench_entry.name)
            results_by_name[bench_entry.name] = bench_result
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
            write_sidecar(bench_entry, bench_result, accumulator)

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
        results_by_name[entry.name] = result
        _print_scan_summary(entry, result, args.verbose)
        stale_notice = check_sidecar_staleness(entry, result)
        if stale_notice is not None:
            print(stale_notice)
            has_staleness = True
        write_sidecar(entry, result, accumulator)

    # Item (1)(g) is never a silent 0%: if the benchmark resolved but its declared contamination
    # comparison tier did not (orphaned, excluded by `--only`, or itself unreadable), say so
    # explicitly rather than reporting an empty-comparison 0% -- the exact failure already
    # observed in scripts/verify_benchmark.py and validate_benchmark.py.
    if CONTAMINATION_BENCH_NAME in scanned_names and CONTAMINATION_TRAINING_NAME not in scanned_names:
        training_entry = REGISTRY_BY_NAME.get(CONTAMINATION_TRAINING_NAME)
        path = training_entry.jsonl_path if training_entry else CONTAMINATION_TRAINING_NAME
        print(f"CONTAMINATION CHECK SKIPPED: {path} did not resolve")
        has_staleness = True

    # Phase 4: croissant.json, the splits file, and EXPECTED_COUNTS -- all re-derived from the
    # SAME scan results gathered above, never a second read of any dataset. `write_croissant`
    # resolves each FileObject's bytes from its OWN registry entry's `jsonl_path`, never from a
    # path reconstructed out of the FileObject's `name`; the splits FileObject has no registry
    # entry at all (it describes a derived file, not a raw dataset), so its slot carries `None`
    # and `write_croissant` resolves that one against `SPLITS_PATH` instead (see its docstring).
    croissant_fileobjects = {
        CROISSANT_FILEOBJECT_BY_REGISTRY_NAME[name]: (REGISTRY_BY_NAME[name], result)
        for name, result in results_by_name.items()
        if name in CROISSANT_FILEOBJECT_BY_REGISTRY_NAME
    }
    if bench_result is not None:
        croissant_fileobjects.setdefault("bmlogic-bench-splits-json", (None, bench_result))

    # `write_splits` runs BEFORE `write_croissant` and its returned bytes are threaded into the
    # latter's `inline_bytes_by_fileobject_id` -- this is what lets the splits FileObject's hash
    # reflect the bytes `write_splits` just computed, rather than whatever is still on disk at
    # `SPLITS_PATH` (which, on a run that also regenerates that file, is this run's OWN
    # pre-image). Without this, the hash lags the splits file's own content by exactly one run;
    # this ordering closes that gap instead of accepting it.
    splits_bytes = None
    if bench_result is not None and bench_result.splits is not None:
        splits_bytes = write_splits(SPLITS_PATH, bench_result, accumulator)

    if croissant_fileobjects:
        extra_by_fileobject_id: dict = {}
        if "bmlogic-bench-jsonl" in croissant_fileobjects:
            bench_entry_for_extra = REGISTRY_BY_NAME.get(CONTAMINATION_BENCH_NAME)
            contamination = None
            if bench_entry_for_extra is not None:
                bench_metadata_path = os.path.join(REPO_ROOT, bench_entry_for_extra.metadata_path)
                if os.path.exists(bench_metadata_path):
                    try:
                        with open(bench_metadata_path, encoding="utf-8") as handle:
                            contamination = json.load(handle).get("contamination_analysis")
                    except (OSError, json.JSONDecodeError):
                        contamination = None
            extra_by_fileobject_id["bmlogic-bench-jsonl"] = {"contamination_analysis": contamination}
        if "bmlogic-bench-splits-json" in croissant_fileobjects and bench_result is not None:
            extra_by_fileobject_id["bmlogic-bench-splits-json"] = {"splits": bench_result.splits}
        inline_bytes_by_fileobject_id = {}
        if splits_bytes is not None:
            inline_bytes_by_fileobject_id["bmlogic-bench-splits-json"] = splits_bytes
        write_croissant(
            CROISSANT_PATH, croissant_fileobjects, extra_by_fileobject_id, accumulator,
            inline_bytes_by_fileobject_id=inline_bytes_by_fileobject_id,
        )

    expected_counts_input = {
        name: result.non_empty_lines for name, result in results_by_name.items()
        if name in _EXPECTED_COUNTS_KEY_TO_REGISTRY_NAME.values()
    }
    if expected_counts_input:
        write_expected_counts(HF_VALIDATE_PATH, expected_counts_input, accumulator)

    # Phase 5: data/README.md and data/dataset-card.md. A MarkdownRuleError (zero or multiple
    # matches for a generated block or anchored rule) is a validation error (exit 2), never a
    # silent skip -- the one property this phase exists to guarantee.
    try:
        if results_by_name or bench_result is not None:
            sync_readme(README_PATH, results_by_name, bench_result, accumulator)
        if results_by_name or bench_result is not None:
            sync_dataset_card(DATASET_CARD_PATH, results_by_name, bench_result, accumulator)
    except MarkdownRuleError:
        has_validation_error = True

    # The unmanaged-sidecar sweep runs over the full `data/` directory regardless of `--only`:
    # it is a registry-completeness check, not a per-dataset scan, so narrowing `--only` must
    # not narrow it away. `data_dir=DATA_DIR` names the module global explicitly (rather than
    # relying on the function's own default parameter, which is bound once at def time) so a
    # test can monkeypatch `DATA_DIR` and have this call see it.
    for notice in discover_unmanaged_sidecars(data_dir=DATA_DIR):
        print(notice)
        has_staleness = True

    # Item (1)(h): a stray `total_count` key is a dead-key finding; this check runs over the
    # full REGISTRY and scripts/*.py regardless of `--only`, for the same reason the unmanaged-
    # sidecar sweep does -- it is a corpus/codebase-wide consistency check, not a per-dataset one.
    for notice in check_total_count_key_consistency(scripts_dir=HERE):
        print(notice)
        has_staleness = True

    # Later phases (croissant, splits, markdown) populate `accumulator` further; this phase's
    # own sidecar writer already does, so an empty accumulator from here on is no longer the
    # default expectation it was through Phase 2.
    if not accumulator.is_empty():
        has_staleness = True
        if args.dry_run:
            print(accumulator.render_diff())
        else:
            _apply_changes(accumulator)
            if args.commit:
                _commit_changes(accumulator)

    return resolve_exit_code(has_validation_error, has_staleness)


def _apply_changes(accumulator: ChangeAccumulator) -> None:
    """Write every accumulated change's `new_value` (the full replacement text) to its
    `artifact_path`. Every writer in this module (the sidecar writer here; croissant/splits/
    markdown writers in later phases) accumulates a Change whose `new_value` IS the complete new
    file content, so applying is uniform regardless of which writer produced it."""
    for change in accumulator.changes:
        full_path = os.path.join(REPO_ROOT, change.artifact_path)
        parent = os.path.dirname(full_path)
        if parent:
            os.makedirs(parent, exist_ok=True)
        with open(full_path, "w", encoding="utf-8") as handle:
            handle.write(str(change.new_value))


def _commit_changes(accumulator: ChangeAccumulator) -> None:
    """Stage the explicitly enumerated non-ignored changed paths -- NEVER `git add -A`/`.`, a
    directory pathspec, a glob, or `git commit -am` -- and create one structured commit. Every
    artifact this script writes lives under gitignored `data/`, so the committable subset is
    routinely empty; that is Decision 3's documented, expected outcome, not a failure, and
    `--commit`'s own exit code still comes from the staleness/validation result, never from this
    being a no-op."""
    paths = accumulator.paths()
    if not paths:
        return

    committable = []
    for path in paths:
        probe = subprocess.run(
            ["git", "-C", REPO_ROOT, "check-ignore", "-q", "--", path],
            capture_output=True,
        )
        # check-ignore: exit 0 = ignored, exit 1 = NOT ignored (committable), exit >=128 = error
        # (e.g. not a git repo) -- treated conservatively as not committable, never guessed at.
        if probe.returncode == 1:
            committable.append(path)

    if not committable:
        print(
            f"no committable changes: all {len(paths)} changed artifacts are gitignored "
            f"(data/ is untracked by design)"
        )
        return

    subprocess.run(["git", "-C", REPO_ROOT, "add", "--", *committable], check=True)
    summary = ", ".join(committable)
    message = f"sync: {len(committable)} dataset artifact(s) synced ({summary})"
    subprocess.run(["git", "-C", REPO_ROOT, "commit", "-m", message], check=True)


def main(argv: list[str] | None = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)
    return run(args)


if __name__ == "__main__":
    sys.exit(main())
