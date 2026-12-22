#!/usr/bin/env python3
"""test-sync-dataset-artifacts.py -- fixture tests for scripts/sync_dataset_artifacts.py.

Stdlib `unittest` only. Every test builds its fixtures in a temporary directory; nothing here
ever runs against the real `data/` tree. Module globals (`REGISTRY`, `REGISTRY_BY_NAME`,
`DATA_DIR`) are monkeypatched per test and restored in `tearDown`, rather than mutated in place,
so tests never see each other's fixtures.

    python3 scripts/test-sync-dataset-artifacts.py
"""

from __future__ import annotations

import argparse
import contextlib
import importlib.util
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

SCRIPTS_DIR = os.path.dirname(os.path.abspath(__file__))
TOOL_PATH = os.path.join(SCRIPTS_DIR, "sync_dataset_artifacts.py")

# The underscore-free module name would collide with nothing, but the loader shape follows
# test-move-modules.py's precedent for a script path that argparse/import machinery cannot
# `import` directly (this one has no hyphen, but the precedent keeps every sibling test loader
# consistent with how a renamed or hyphenated tool would be loaded).
_spec = importlib.util.spec_from_file_location("sync_dataset_artifacts", TOOL_PATH)
sda = importlib.util.module_from_spec(_spec)
sys.modules["sync_dataset_artifacts"] = sda
_spec.loader.exec_module(sda)


def capture_run(**overrides) -> tuple[int, str]:
    """Run `sda.run` with every CLI flag defaulted; return (exit_code, stdout)."""
    options = {"dry_run": False, "commit": False, "only": None, "verbose": False}
    options.update(overrides)
    args = argparse.Namespace(**options)
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        rc = sda.run(args)
    return rc, out.getvalue()


class RegistryPatchMixin:
    """Swap `sda.REGISTRY`/`REGISTRY_BY_NAME`/`DATA_DIR` for the test body, restore after."""

    def patch_registry(self, entries: tuple) -> None:
        self._orig_registry = sda.REGISTRY
        self._orig_by_name = sda.REGISTRY_BY_NAME
        sda.REGISTRY = entries
        sda.REGISTRY_BY_NAME = {e.name: e for e in entries}
        self.addCleanup(self._restore_registry)

    def _restore_registry(self) -> None:
        sda.REGISTRY = self._orig_registry
        sda.REGISTRY_BY_NAME = self._orig_by_name

    def patch_data_dir(self, path: str) -> None:
        """Isolates `run()` from the ENTIRE real repository, not only `data/`: `DATA_DIR` and
        `HERE` are what `discover_unmanaged_sidecars`/`check_total_count_key_consistency` default
        to, and `REPO_ROOT` is what EVERY path join in `classify_entry`/`scan`/`write_sidecar`
        resolves a (possibly relative-looking, "data/..."-style) entry path against.

        This exists because a real incident during this task's own implementation corrupted the
        live `data/bmlogic-bench_metadata.json` and `data/bmlogic-c7_metadata.json` (both
        `total_records` clobbered to a test fixture's record count): a test used a realistic-
        looking relative `metadata_path="data/bmlogic-bench_metadata.json"` string, called
        `capture_run()` with its default `dry_run=False`, and -- because `REPO_ROOT` was not
        patched -- `write_sidecar` resolved that relative path against the REAL repository root
        and `_apply_changes` wrote to it. Patching `REPO_ROOT` here closes that hole for every
        current and future test that calls `patch_data_dir`, regardless of whether its own
        fixture paths happen to be absolute or (mistakenly) relative.
        """
        orig_data_dir = sda.DATA_DIR
        orig_here = sda.HERE
        orig_repo_root = sda.REPO_ROOT
        sda.DATA_DIR = path
        sda.HERE = path
        sda.REPO_ROOT = path

        def _restore() -> None:
            sda.DATA_DIR = orig_data_dir
            sda.HERE = orig_here
            sda.REPO_ROOT = orig_repo_root

        self.addCleanup(_restore)

    def patch_excluded(self, paths: frozenset) -> None:
        orig = sda.EXCLUDED_SIDECAR_PATHS
        sda.EXCLUDED_SIDECAR_PATHS = paths
        self.addCleanup(lambda: setattr(sda, "EXCLUDED_SIDECAR_PATHS", orig))


def write_jsonl(path: str, lines: list[str]) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        for line in lines:
            handle.write(line + "\n")


def write_truncated_zst(compressed_path: str, text: str) -> None:
    """A `.zst` file with a valid frame header but cut off mid-stream -- the real failure shape
    `zstd` reports as a non-zero exit (`Read error ... premature end`). A file that merely lacks
    zstd's magic bytes is a different failure and is not zstd's to report: the installed `zstd`
    CLI (measured: v1.5.7) passes an unrecognized-format payload through unchanged under `-f`
    (exit 0), which is `open_dataset`'s own `-f` flag (required so a symlinked dataset under
    `hf-dataset/` is still readable). `open_dataset` refuses that file itself, by its magic
    number; `test_non_zstd_bytes_under_a_zst_name_raise` covers it."""
    full = subprocess.run(
        ["zstd", "-q", "-o", compressed_path + ".full"],
        input=text, text=True, check=True,
    )
    del full
    with open(compressed_path + ".full", "rb") as handle:
        payload = handle.read()
    os.remove(compressed_path + ".full")
    with open(compressed_path, "wb") as handle:
        handle.write(payload[: max(1, len(payload) // 2)])


def make_entry(name: str, jsonl_path: str, metadata_path: str = "", **kw) -> "sda.DatasetEntry":
    return sda.DatasetEntry(
        name=name,
        jsonl_path=jsonl_path,
        metadata_path=metadata_path or (jsonl_path + "_nonexistent_metadata.json"),
        schema_name=kw.pop("schema_name", "test-schema"),
        required_fields=kw.pop("required_fields", frozenset({"id"})),
        optional_fields=kw.pop("optional_fields", frozenset()),
        derived_artifacts=kw.pop("derived_artifacts", ()),
    )


class ClassificationTest(unittest.TestCase):
    """`classify_entry`'s own two outcomes (PRESENT/MISSING, by existence alone -- no open, no
    read). UNREADABLE is a THIRD outcome of the overall pipeline, but it is detected by
    `scan()`'s own open, not by `classify_entry`; see `ScanErrorTest` and
    `RunIntegrationTest.test_unreadable_registry_entry_exits_two_even_with_staleness` below for
    where that outcome is actually exercised."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-classify-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)

    def test_present_when_file_resolves(self) -> None:
        path = os.path.join(self.tmp, "present.jsonl")
        write_jsonl(path, ['{"id": 1}'])
        entry = make_entry("present", path)
        status, notice = sda.classify_entry(entry)
        self.assertEqual(status, sda.PRESENT)
        self.assertIsNone(notice)

    def test_present_classification_never_opens_the_file(self) -> None:
        # A corrupt-but-EXISTING dataset is still PRESENT at the classify_entry layer: existence
        # is the only thing checked here now. Its unreadability surfaces later, from scan()'s
        # own open -- see the REVISION note on classify_entry in the tool module.
        logical = os.path.join(self.tmp, "corrupt.jsonl")
        write_truncated_zst(logical + ".zst", '{"id": 1}\n{"id": 2}\n{"id": 3}\n')
        entry = make_entry("corrupt", logical, metadata_path="corrupt_metadata.json")
        status, notice = sda.classify_entry(entry)
        self.assertEqual(status, sda.PRESENT)
        self.assertIsNone(notice)

    def test_missing_dataset_is_orphaned_sidecar(self) -> None:
        path = os.path.join(self.tmp, "absent.jsonl")  # never created
        entry = make_entry("absent", path, metadata_path="absent_metadata.json")
        status, notice = sda.classify_entry(entry)
        self.assertEqual(status, sda.MISSING)
        self.assertIn("ORPHANED SIDECAR:", notice)
        self.assertIn("absent_metadata.json", notice)

    def test_three_outcomes_are_exhaustive(self) -> None:
        self.assertEqual({sda.PRESENT, sda.MISSING, sda.UNREADABLE}, {"PRESENT", "MISSING", "UNREADABLE"})


class ScanErrorTest(unittest.TestCase):
    """`scan()`'s own failure modes: a corrupt `.zst` stream and a malformed JSON record."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-scanerr-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)

    def test_unreadable_zstd_stream_raises(self) -> None:
        logical = os.path.join(self.tmp, "corrupt.jsonl")
        write_truncated_zst(logical + ".zst", '{"id": 1}\n{"id": 2}\n{"id": 3}\n')
        entry = make_entry("corrupt", logical, metadata_path="corrupt_metadata.json")
        with self.assertRaises(Exception):
            sda.scan(entry)

    def test_non_zstd_bytes_under_a_zst_name_raise(self) -> None:
        # Plain text stored under a `.zst` name -- the shape of a Git LFS pointer, or of a file
        # renamed by hand. `zstd -dcf` would copy it to stdout and exit 0, and the two lines
        # would be scanned as two records; the reader must refuse it before any route runs.
        logical = os.path.join(self.tmp, "pointer.jsonl")
        with open(logical + ".zst", "w") as handle:
            handle.write('{"id": 1}\n{"id": 2}\n')
        entry = make_entry("pointer", logical, metadata_path="pointer_metadata.json")
        with self.assertRaises(RuntimeError) as ctx:
            sda.scan(entry)
        self.assertIn("does not begin with a zstd frame", str(ctx.exception))

    def test_malformed_record_raises_with_file_and_line(self) -> None:
        path = os.path.join(self.tmp, "bad.jsonl")
        write_jsonl(path, ['{"id": 1}', "not json at all", '{"id": 3}'])
        entry = make_entry("bad", path, metadata_path="bad_metadata.json")
        with self.assertRaises(sda.DatasetCorruptError) as ctx:
            sda.scan(entry)
        self.assertEqual(ctx.exception.line_no, 2)
        self.assertIn(path, str(ctx.exception))

    def test_truncated_final_line_is_silently_dropped_not_corrupt(self) -> None:
        # A truncated FINAL line with no trailing newline is standard "last write was cut off"
        # shape, not a malformed record: `line.strip()` still parses valid JSON that happens to
        # lack a trailing newline. A genuinely truncated (incomplete) JSON object on the last
        # line, by contrast, IS a parse failure and must raise -- covered by the next test.
        path = os.path.join(self.tmp, "trunc.jsonl")
        with open(path, "w", encoding="utf-8") as handle:
            handle.write('{"id": 1}\n{"id": 2}')  # no trailing newline, but complete JSON
        entry = make_entry("trunc", path, metadata_path="trunc_metadata.json")
        result = sda.scan(entry)
        self.assertEqual(result.non_empty_lines, 2)

    def test_truncated_mid_object_final_line_raises(self) -> None:
        path = os.path.join(self.tmp, "trunc2.jsonl")
        with open(path, "w", encoding="utf-8") as handle:
            handle.write('{"id": 1}\n{"id": 2, "incomple')  # cut off mid-object
        entry = make_entry("trunc2", path, metadata_path="trunc2_metadata.json")
        with self.assertRaises(sda.DatasetCorruptError) as ctx:
            sda.scan(entry)
        self.assertEqual(ctx.exception.line_no, 2)


class ScannerAggregateTest(unittest.TestCase):
    """The fused scanner's per-dataset aggregates, findings buffer, and memory discipline."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-scan-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)

    def test_label_rule_tier_histograms_and_theorem_steps(self) -> None:
        path = os.path.join(self.tmp, "mixed.jsonl")
        write_jsonl(path, [
            '{"id": 1, "label": "valid", "rule": "axiom", "difficulty_tier": "easy", '
            '"theorem_name": "t1"}',
            '{"id": 2, "label": "valid", "rule": "axiom", "difficulty_tier": "easy", '
            '"theorem_name": "t1"}',
            '{"id": 3, "label": "invalid", "rule": "modus_ponens", "difficulty_tier": "hard", '
            '"theorem_name": "t2"}',
        ])
        entry = make_entry("mixed", path, required_fields=frozenset({"id"}))
        result = sda.scan(entry)
        self.assertEqual(result.non_empty_lines, 3)
        self.assertEqual(result.label_histogram, {"valid": 2, "invalid": 1})
        self.assertEqual(result.rule_histogram, {"axiom": 2, "modus_ponens": 1})
        self.assertEqual(result.difficulty_tier_histogram, {"easy": 2, "hard": 1})
        self.assertEqual(result.theorem_count(), 2)
        stats = result.step_statistics()
        self.assertEqual(stats["max_steps_per_theorem"], 2)
        self.assertEqual(stats["min_steps_per_theorem"], 1)
        self.assertEqual(result.key_set_union, {"id", "label", "rule", "difficulty_tier", "theorem_name"})

    def test_missing_required_field_is_a_bounded_finding(self) -> None:
        path = os.path.join(self.tmp, "missing.jsonl")
        write_jsonl(path, ['{"id": 1, "other": 2}', '{"other": 3}'])
        entry = make_entry("missing", path, required_fields=frozenset({"id"}))
        result = sda.scan(entry)
        self.assertFalse(result.findings.is_empty())
        self.assertEqual(result.findings.class_counts["missing_field:id"], 1)

    def test_type_drift_is_a_bounded_finding(self) -> None:
        path = os.path.join(self.tmp, "drift.jsonl")
        write_jsonl(path, ['{"id": 1, "n": 5}', '{"id": 2, "n": "five"}'])
        entry = make_entry("drift", path, required_fields=frozenset({"id"}))
        result = sda.scan(entry)
        self.assertEqual(result.findings.class_counts["type_drift:n"], 1)

    def test_null_field_is_a_bounded_finding(self) -> None:
        path = os.path.join(self.tmp, "nulls.jsonl")
        write_jsonl(path, ['{"id": 1, "n": null}'])
        entry = make_entry("nulls", path, required_fields=frozenset({"id"}))
        result = sda.scan(entry)
        self.assertEqual(result.findings.class_counts["null:n"], 1)

    def test_findings_message_list_is_capped_even_when_every_record_violates(self) -> None:
        path = os.path.join(self.tmp, "allbad.jsonl")
        write_jsonl(path, ['{"other": %d}' % i for i in range(500)])
        entry = make_entry("allbad", path, required_fields=frozenset({"id"}))
        result = sda.scan(entry)
        self.assertLessEqual(len(result.findings.messages), result.findings.limit)
        self.assertEqual(result.findings.class_counts["missing_field:id"], 500)

    def test_overlap_membership_counts_hits_and_held_out(self) -> None:
        path = os.path.join(self.tmp, "train.jsonl")
        write_jsonl(path, [
            '{"id": 1, "formula_str": "p"}',
            '{"id": 2, "formula_str": "q"}',
            '{"id": 3, "formula_str": "r"}',
        ])
        entry = make_entry("train", path, required_fields=frozenset({"id"}))
        result = sda.scan(entry, bench_formulas=frozenset({"p", "r", "zzz"}))
        self.assertTrue(result.overlap_checked)
        self.assertEqual(result.overlap_count, 2)
        self.assertEqual(result.non_empty_lines - result.overlap_count, 1)

    def test_collect_formula_set_is_bounded_by_distinct_formulas(self) -> None:
        path = os.path.join(self.tmp, "bench.jsonl")
        write_jsonl(path, ['{"id": 1, "formula_str": "p"}', '{"id": 2, "formula_str": "q"}'])
        entry = make_entry("bench", path, required_fields=frozenset({"id"}))
        result = sda.scan(entry, collect_formula_set=True)
        self.assertEqual(result.formula_set, {"p", "q"})

    def test_formula_set_is_none_when_not_requested(self) -> None:
        path = os.path.join(self.tmp, "plain.jsonl")
        write_jsonl(path, ['{"id": 1, "formula_str": "p"}'])
        entry = make_entry("plain", path, required_fields=frozenset({"id"}))
        result = sda.scan(entry)
        self.assertIsNone(result.formula_set)

    def test_memory_does_not_grow_with_record_count(self) -> None:
        # A synthetic fixture two orders of magnitude larger than its own aggregate cardinality
        # (a handful of distinct labels/rules/theorems, 200,000 records). Peak tracemalloc must
        # stay small and, more importantly, must not scale with record count -- asserted by
        # comparing against a fixture 10x smaller and requiring a bounded ratio, not an absolute
        # number (which would be flaky across machines/allocators).
        import tracemalloc

        def make_fixture(path: str, n: int) -> None:
            with open(path, "w", encoding="utf-8") as handle:
                for i in range(n):
                    handle.write(
                        '{"id": %d, "label": "valid", "theorem_name": "t%d", '
                        '"formula_str": "f%d"}\n' % (i, i % 50, i)
                    )

        small_path = os.path.join(self.tmp, "small.jsonl")
        large_path = os.path.join(self.tmp, "large.jsonl")
        make_fixture(small_path, 20_000)
        make_fixture(large_path, 200_000)
        small_entry = make_entry("small", small_path, required_fields=frozenset({"id"}))
        large_entry = make_entry("large", large_path, required_fields=frozenset({"id"}))

        tracemalloc.start()
        sda.scan(small_entry)
        _, small_peak = tracemalloc.get_traced_memory()
        tracemalloc.stop()

        tracemalloc.start()
        result = sda.scan(large_entry)
        _, large_peak = tracemalloc.get_traced_memory()
        tracemalloc.stop()

        self.assertEqual(result.non_empty_lines, 200_000)
        # 10x the records must not mean anywhere near 10x the peak traced memory -- a generous
        # 3x ceiling comfortably separates "bounded by aggregate cardinality" from the
        # `records = [...]` shape this module explicitly forbids (which would scale ~linearly,
        # i.e. ~10x here).
        self.assertLess(large_peak, small_peak * 3)

    def test_open_dataset_called_exactly_once_per_scan(self) -> None:
        path = os.path.join(self.tmp, "once.jsonl")
        write_jsonl(path, ['{"id": 1}'])
        entry = make_entry("once", path, required_fields=frozenset({"id"}))
        calls = {"n": 0}
        original = sda.open_dataset

        def counting_open(p):
            calls["n"] += 1
            return original(p)

        sda.open_dataset = counting_open
        try:
            sda.scan(entry)
        finally:
            sda.open_dataset = original
        self.assertEqual(calls["n"], 1)


class SidecarStalenessTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-stale-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)

    def test_mismatched_total_records_is_stale(self) -> None:
        jsonl = os.path.join(self.tmp, "x.jsonl")
        write_jsonl(jsonl, ['{"id": 1}', '{"id": 2}'])
        metadata = os.path.join(self.tmp, "x_metadata.json")
        with open(metadata, "w", encoding="utf-8") as handle:
            handle.write('{"total_records": 999}')
        entry = make_entry("x", jsonl, metadata_path=metadata, required_fields=frozenset({"id"}))
        result = sda.scan(entry)
        notice = sda.check_sidecar_staleness(entry, result)
        self.assertIsNotNone(notice)
        self.assertIn("STALE:", notice)
        self.assertIn("999", notice)
        self.assertIn("2", notice)

    def test_matching_total_records_is_not_stale(self) -> None:
        jsonl = os.path.join(self.tmp, "x.jsonl")
        write_jsonl(jsonl, ['{"id": 1}', '{"id": 2}'])
        metadata = os.path.join(self.tmp, "x_metadata.json")
        with open(metadata, "w", encoding="utf-8") as handle:
            handle.write('{"total_records": 2}')
        entry = make_entry("x", jsonl, metadata_path=metadata, required_fields=frozenset({"id"}))
        result = sda.scan(entry)
        self.assertIsNone(sda.check_sidecar_staleness(entry, result))

    def test_absent_sidecar_is_not_stale(self) -> None:
        jsonl = os.path.join(self.tmp, "x.jsonl")
        write_jsonl(jsonl, ['{"id": 1}'])
        entry = make_entry("x", jsonl, metadata_path=os.path.join(self.tmp, "nope_metadata.json"),
                            required_fields=frozenset({"id"}))
        result = sda.scan(entry)
        self.assertIsNone(sda.check_sidecar_staleness(entry, result))


class SidecarWriterTest(unittest.TestCase):
    """`compute_sidecar_updates`/`write_sidecar`: owned-key rewrite, unowned-key preservation,
    byte-identical no-op on a second pass, and the typed/flat/representations field-list rules."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-writer-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)

    def _bench_fixture(self):
        jsonl = os.path.join(self.tmp, "bench.jsonl")
        write_jsonl(jsonl, [
            '{"id": 1, "label": "valid", "difficulty_tier": "easy", "benchmark_category": "sampled-valid"}',
            '{"id": 2, "label": "invalid", "difficulty_tier": "hard", "benchmark_category": "sampled-invalid"}',
            '{"id": 3, "label": "valid", "difficulty_tier": "easy", "benchmark_category": "sampled-valid"}',
        ])
        metadata = os.path.join(self.tmp, "bench_metadata.json")
        existing = {
            "benchmark_name": "Test-Bench",
            "version": "1.0",
            "total_records": 1,
            "valid_count": 0,
            "invalid_count": 0,
            "valid_ratio": 0.0,
            "tier_distribution": {},
            "category_distribution": {},
            "fields": ["id", "label", "difficulty_tier", "benchmark_category"],
            "contamination_analysis": {"narrative": "do not touch this"},
        }
        with open(metadata, "w", encoding="utf-8") as handle:
            json.dump(existing, handle)
        entry = make_entry(
            "bmlogic-bench", jsonl, metadata_path=metadata,
            schema_name="benchmark-20-field", required_fields=frozenset({"id"}),
        )
        return entry, existing

    def test_unowned_keys_survive_a_write_unchanged(self) -> None:
        entry, existing = self._bench_fixture()
        result = sda.scan(entry)
        updated = sda.compute_sidecar_updates(entry, result, existing)
        self.assertEqual(updated["benchmark_name"], "Test-Bench")
        self.assertEqual(updated["version"], "1.0")
        self.assertEqual(updated["contamination_analysis"], {"narrative": "do not touch this"})

    def test_owned_keys_are_recomputed_from_the_scan(self) -> None:
        entry, existing = self._bench_fixture()
        result = sda.scan(entry)
        updated = sda.compute_sidecar_updates(entry, result, existing)
        self.assertEqual(updated["total_records"], 3)
        self.assertEqual(updated["valid_count"], 2)
        self.assertEqual(updated["invalid_count"], 1)
        self.assertAlmostEqual(updated["valid_ratio"], round(2 / 3, 4))
        self.assertEqual(updated["tier_distribution"]["easy"]["count"], 2)
        self.assertEqual(updated["category_distribution"]["sampled-valid"], 2)

    def test_second_write_is_byte_identical(self) -> None:
        entry, _ = self._bench_fixture()
        accumulator = sda.ChangeAccumulator()
        result = sda.scan(entry)
        sda.write_sidecar(entry, result, accumulator)
        self.assertFalse(accumulator.is_empty())
        sda._apply_changes(accumulator)

        # Second pass: re-scan (unchanged data) and re-write against the now-canonical file.
        accumulator2 = sda.ChangeAccumulator()
        result2 = sda.scan(entry)
        sda.write_sidecar(entry, result2, accumulator2)
        self.assertTrue(accumulator2.is_empty(), "second write must be a no-op (byte-identical)")

    def test_total_count_stray_key_is_a_finding(self) -> None:
        entry, existing = self._bench_fixture()
        existing["total_count"] = 1  # stray dead key
        with open(entry.metadata_path, "w", encoding="utf-8") as handle:
            json.dump(existing, handle)
        orig_registry, orig_by_name = sda.REGISTRY, sda.REGISTRY_BY_NAME
        sda.REGISTRY = (entry,)
        sda.REGISTRY_BY_NAME = {entry.name: entry}
        try:
            notices = sda.check_total_count_key_consistency(scripts_dir=self.tmp)
        finally:
            sda.REGISTRY, sda.REGISTRY_BY_NAME = orig_registry, orig_by_name
        self.assertTrue(any("total_count" in n and entry.metadata_path in n for n in notices))

    def test_scripts_dir_quoted_total_count_usage_is_a_finding(self) -> None:
        with open(os.path.join(self.tmp, "consumer.py"), "w", encoding="utf-8") as handle:
            handle.write('x = metadata.get("total_count", 0)\n')
        orig_registry, orig_by_name = sda.REGISTRY, sda.REGISTRY_BY_NAME
        sda.REGISTRY, sda.REGISTRY_BY_NAME = (), {}
        try:
            notices = sda.check_total_count_key_consistency(scripts_dir=self.tmp)
        finally:
            sda.REGISTRY, sda.REGISTRY_BY_NAME = orig_registry, orig_by_name
        self.assertTrue(any("consumer.py" in n for n in notices))

    def test_bare_prose_mention_of_total_count_is_not_a_finding(self) -> None:
        with open(os.path.join(self.tmp, "consumer2.py"), "w", encoding="utf-8") as handle:
            handle.write("# the key is total_records, never total_count\n")
        orig_registry, orig_by_name = sda.REGISTRY, sda.REGISTRY_BY_NAME
        sda.REGISTRY, sda.REGISTRY_BY_NAME = (), {}
        try:
            notices = sda.check_total_count_key_consistency(scripts_dir=self.tmp)
        finally:
            sda.REGISTRY, sda.REGISTRY_BY_NAME = orig_registry, orig_by_name
        self.assertEqual(notices, [])

    def test_typed_fields_list_adds_undocumented_field_without_losing_curation(self) -> None:
        jsonl = os.path.join(self.tmp, "steps.jsonl")
        write_jsonl(jsonl, ['{"theorem_name": "t1", "rule": "axiom", "extra_field": 1}'])
        metadata = os.path.join(self.tmp, "steps_metadata.json")
        existing = {
            "dataset_name": "steps",
            "total_records": 0,
            "theorem_count": 0,
            "rule_distribution": {},
            "step_statistics": {},
            "fields": [{"field": "theorem_name", "type": "string", "description": "curated"}],
        }
        with open(metadata, "w", encoding="utf-8") as handle:
            json.dump(existing, handle)
        entry = make_entry(
            "steps", jsonl, metadata_path=metadata,
            schema_name="proof-steps-9-field", required_fields=frozenset({"theorem_name"}),
        )
        result = sda.scan(entry)
        updated = sda.compute_sidecar_updates(entry, result, existing)
        fields_by_name = {f["field"]: f for f in updated["fields"]}
        self.assertEqual(fields_by_name["theorem_name"]["description"], "curated")
        self.assertIn("extra_field", fields_by_name)
        self.assertIn("rule", fields_by_name)


class SplitsClassifierTest(unittest.TestCase):
    """`classify_split`, ported from data/scripts/generate_splits.py."""

    def test_propositional_only_from_pattern_key(self) -> None:
        self.assertEqual(
            sda.classify_split({"pattern_key": {"modalDepth": 0, "temporalDepth": 0}}),
            "propositional-only",
        )

    def test_modal_only_from_pattern_key(self) -> None:
        self.assertEqual(
            sda.classify_split({"pattern_key": {"modalDepth": 2, "temporalDepth": 0}}),
            "modal-only",
        )

    def test_temporal_only_from_pattern_key(self) -> None:
        self.assertEqual(
            sda.classify_split({"pattern_key": {"modalDepth": 0, "temporalDepth": 1}}),
            "temporal-only",
        )

    def test_bimodal_from_pattern_key(self) -> None:
        self.assertEqual(
            sda.classify_split({"pattern_key": {"modalDepth": 1, "temporalDepth": 1}}),
            "bimodal",
        )

    def test_metrics_fallback_when_pattern_key_absent(self) -> None:
        record = {"metrics": {"modalDepth": 3, "temporalDepth": 0}}
        self.assertEqual(sda.classify_split(record), "modal-only")

    def test_metrics_fallback_defaults_to_propositional_when_both_absent(self) -> None:
        self.assertEqual(sda.classify_split({}), "propositional-only")


class CroissantWriterTest(unittest.TestCase):
    """`compute_croissant_updates`/`write_croissant`: hash-over-resolved-path, unowned-key
    preservation, recordSet field pruning/appending, and byte-identical no-op on a second pass."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-croissant-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)

    def _minimal_croissant(self) -> dict:
        return {
            "@type": "sc:Dataset",
            "name": "Test-Dataset",
            "cr:distribution": [
                {
                    "@type": "cr:FileObject",
                    "@id": "bmlogic-bench-jsonl",
                    "name": "bmlogic-bench.jsonl",
                    "contentUrl": "https://example.invalid/bmlogic-bench.jsonl",
                    "encodingFormat": "application/jsonlines",
                    "contentSize": "1 KB",
                    "sc:sha256": "deadbeef",
                    "description": "stale description",
                },
            ],
            "cr:recordSet": [
                {
                    "@type": "cr:RecordSet",
                    "@id": "benchmark-schema-v1",
                    "name": "Benchmark Record Schema",
                    "description": "unowned, must survive",
                    "cr:field": [
                        {
                            "@type": "cr:Field", "@id": "bench/id", "name": "id",
                            "description": "curated id field", "dataType": "sc:Text",
                            "source": {"fileObject": {"@id": "bmlogic-bench-jsonl"}, "extract": {"jsonPath": "$.id"}},
                        },
                        {
                            "@type": "cr:Field", "@id": "bench/formula_str", "name": "formula_str",
                            "description": "curated formula_str field", "dataType": "sc:Text",
                            "source": {"fileObject": {"@id": "bmlogic-bench-jsonl"}, "extract": {"jsonPath": "$.formula_str"}},
                        },
                    ],
                },
            ],
        }

    def _bench_result(self, jsonl_path: str) -> "sda.ScanResult":
        write_jsonl(jsonl_path, [
            '{"id": 1, "label": "valid", "formula_str": "p"}',
            '{"id": 2, "label": "invalid", "formula_str": "q", "extra_field": true}',
        ])
        entry = make_entry("bmlogic-bench", jsonl_path, required_fields=frozenset({"id"}))
        return sda.scan(entry)

    def test_hash_and_size_taken_over_resolved_zst_when_only_compressed_exists(self) -> None:
        croissant = self._minimal_croissant()
        plain_path = os.path.join(self.tmp, "bmlogic-bench.jsonl")  # never created
        compressed_path = plain_path + ".zst"
        subprocess.run(["zstd", "-q", "-o", compressed_path], input="payload", text=True, check=True)
        result = self._bench_result(os.path.join(self.tmp, "src.jsonl"))
        croissant["cr:distribution"][0]["_resolved_abs_path"] = compressed_path
        updated = sda.compute_croissant_updates(croissant, {"bmlogic-bench-jsonl": result}, {})
        file_object = updated["cr:distribution"][0]
        self.assertEqual(file_object["sc:sha256"], sda._chunked_sha256(compressed_path))
        self.assertEqual(file_object["cr:hashedStoredForm"], "bmlogic-bench.jsonl.zst")
        self.assertEqual(file_object["contentSize"], sda._human_size(os.path.getsize(compressed_path)))

    def test_unowned_fileobject_and_recordset_keys_survive(self) -> None:
        croissant = self._minimal_croissant()
        plain_path = os.path.join(self.tmp, "bmlogic-bench.jsonl")
        result = self._bench_result(plain_path)
        croissant["cr:distribution"][0]["_resolved_abs_path"] = plain_path
        updated = sda.compute_croissant_updates(croissant, {"bmlogic-bench-jsonl": result}, {})
        self.assertEqual(updated["name"], "Test-Dataset")
        self.assertEqual(updated["cr:distribution"][0]["contentUrl"], "https://example.invalid/bmlogic-bench.jsonl")
        self.assertEqual(updated["cr:recordSet"][0]["description"], "unowned, must survive")

    def test_recordset_field_list_prunes_and_appends(self) -> None:
        croissant = self._minimal_croissant()
        # Drop the stale field entirely from the schema this time, and add a new one.
        write_jsonl(os.path.join(self.tmp, "x.jsonl"), [
            '{"brand_new_field": 1, "label": "valid", "formula_str": "p"}',
        ])
        entry = make_entry("bmlogic-bench", os.path.join(self.tmp, "x.jsonl"), required_fields=frozenset())
        result = sda.scan(entry)
        croissant["cr:distribution"][0]["_resolved_abs_path"] = os.path.join(self.tmp, "x.jsonl")
        updated = sda.compute_croissant_updates(croissant, {"bmlogic-bench-jsonl": result}, {})
        field_names = {f["name"] for f in updated["cr:recordSet"][0]["cr:field"]}
        self.assertNotIn("id", field_names)  # pruned: no longer in the corpus
        self.assertIn("brand_new_field", field_names)
        self.assertIn("label", field_names)

    def test_second_write_is_byte_identical(self) -> None:
        plain_path = os.path.join(self.tmp, "bmlogic-bench.jsonl")
        croissant_path = os.path.join(self.tmp, "croissant.json")
        with open(croissant_path, "w", encoding="utf-8") as handle:
            json.dump(self._minimal_croissant(), handle)
        result = self._bench_result(plain_path)
        # `write_croissant` resolves against `entry.jsonl_path` joined to `REPO_ROOT` (patched to
        # `self.tmp` below), so the entry's own path is relative here, matching real usage.
        entry = make_entry("bmlogic-bench", "bmlogic-bench.jsonl", required_fields=frozenset())

        orig_repo_root = sda.REPO_ROOT
        sda.REPO_ROOT = self.tmp
        try:
            acc1 = sda.ChangeAccumulator()
            sda.write_croissant("croissant.json", {"bmlogic-bench-jsonl": (entry, result)}, {}, acc1)
            self.assertFalse(acc1.is_empty())
            sda._apply_changes(acc1)

            acc2 = sda.ChangeAccumulator()
            sda.write_croissant("croissant.json", {"bmlogic-bench-jsonl": (entry, result)}, {}, acc2)
            self.assertTrue(acc2.is_empty(), "second croissant write must be a no-op")
        finally:
            sda.REPO_ROOT = orig_repo_root


class SplitsWriterTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-splits-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)

    def test_all_four_slices_and_metrics_fallback(self) -> None:
        jsonl = os.path.join(self.tmp, "bench.jsonl")
        write_jsonl(jsonl, [
            '{"id": 1, "label": "valid", "pattern_key": {"modalDepth": 0, "temporalDepth": 0}}',
            '{"id": 2, "label": "invalid", "pattern_key": {"modalDepth": 2, "temporalDepth": 0}}',
            '{"id": 3, "label": "valid", "pattern_key": {"modalDepth": 0, "temporalDepth": 1}}',
            '{"id": 4, "label": "invalid", "pattern_key": {"modalDepth": 1, "temporalDepth": 1}}',
            # pattern_key absent -- exercises the metrics fallback (modal-only via metrics).
            '{"id": 5, "label": "valid", "metrics": {"modalDepth": 1, "temporalDepth": 0}}',
        ])
        entry = make_entry("bmlogic-bench", jsonl, required_fields=frozenset({"id"}))
        result = sda.scan(entry, collect_splits=True)
        output = sda.build_splits_output(result, "data/bmlogic-bench.jsonl", "scripts/sync_dataset_artifacts.py")
        self.assertEqual(output["total_records"], 5)
        self.assertEqual(output["split_stats"]["propositional-only"]["record_count"], 1)
        self.assertEqual(output["split_stats"]["modal-only"]["record_count"], 2)  # id 2 and id 5
        self.assertEqual(output["split_stats"]["temporal-only"]["record_count"], 1)
        self.assertEqual(output["split_stats"]["bimodal"]["record_count"], 1)
        self.assertEqual(sum(s["record_count"] for s in output["split_stats"].values()), 5)
        self.assertEqual(output["generated_by"], "scripts/sync_dataset_artifacts.py")

    def test_requires_collect_splits(self) -> None:
        jsonl = os.path.join(self.tmp, "bench.jsonl")
        write_jsonl(jsonl, ['{"id": 1}'])
        entry = make_entry("bmlogic-bench", jsonl, required_fields=frozenset({"id"}))
        result = sda.scan(entry)  # collect_splits defaults to False
        with self.assertRaises(ValueError):
            sda.build_splits_output(result, "data/bmlogic-bench.jsonl", "x")

    def test_date_only_drift_is_not_a_change(self) -> None:
        jsonl = os.path.join(self.tmp, "bench.jsonl")
        write_jsonl(jsonl, ['{"id": 1, "label": "valid", "pattern_key": {"modalDepth": 0, "temporalDepth": 0}}'])
        entry = make_entry("bmlogic-bench", jsonl, required_fields=frozenset({"id"}))
        result = sda.scan(entry, collect_splits=True)
        output = sda.build_splits_output(result, "data/bmlogic-bench.jsonl", "scripts/sync_dataset_artifacts.py")

        splits_path = os.path.join(self.tmp, "splits.json")
        stale = dict(output)
        stale["generation_date"] = "2000-01-01"  # the only thing different from today's output
        with open(splits_path, "w", encoding="utf-8") as handle:
            json.dump(stale, handle)

        orig_repo_root = sda.REPO_ROOT
        sda.REPO_ROOT = self.tmp
        try:
            acc = sda.ChangeAccumulator()
            sda.write_splits("splits.json", result, acc)
            self.assertTrue(acc.is_empty(), "a date-only difference must not be reported as a change")
        finally:
            sda.REPO_ROOT = orig_repo_root


class ExpectedCountsWriterTest(unittest.TestCase):
    def test_only_dict_entries_change_comments_and_c8_arm_untouched(self) -> None:
        old_text = (
            "EXPECTED_COUNTS = {\n"
            '    "bmlogic-bench": 777,\n'
            '    "bmlogic-c5": 2283,\n'
            "    # historical note about c7's prior value, must survive untouched\n"
            '    "bmlogic-c7": 1646512,\n'
            '    "proof-steps": 12077,\n'
            "}\n"
            "\n"
            "if _C8_COMPLETE.exists():\n"
            '    EXPECTED_COUNTS["bmlogic-c8"] = 252900\n'
        )
        scanned = {"bmlogic-bench": 777, "bmlogic-c5": 6028, "bmlogic-c7": 1646512, "proof_steps": 93200}
        new_text = sda.compute_expected_counts_text(old_text, scanned)
        self.assertIn('"bmlogic-c5": 6028,', new_text)
        self.assertIn('"proof-steps": 93200,', new_text)
        self.assertIn('"bmlogic-c7": 1646512,', new_text)
        self.assertIn("# historical note about c7's prior value, must survive untouched", new_text)
        self.assertIn('EXPECTED_COUNTS["bmlogic-c8"] = 252900', new_text)

    def test_no_op_when_nothing_changed(self) -> None:
        old_text = 'EXPECTED_COUNTS = {\n    "bmlogic-bench": 777,\n}\n'
        new_text = sda.compute_expected_counts_text(old_text, {"bmlogic-bench": 777})
        self.assertEqual(old_text, new_text)


class MarkdownRuleEngineTest(unittest.TestCase):
    """The generated-block and anchored-field-rule mechanisms: exactly one match, or exit 2
    (via `MarkdownRuleError`) naming the rule and the file -- never a silent skip."""

    def test_generated_block_replaces_body_exactly_once(self) -> None:
        text = "before\n<!-- BEGIN SYNC: x -->\nold body\n<!-- END SYNC: x -->\nafter\n"
        result = sda.apply_generated_block(text, "x", "new body", "f.md")
        self.assertIn("new body", result)
        self.assertNotIn("old body", result)
        self.assertIn("before", result)
        self.assertIn("after", result)

    def test_generated_block_missing_marker_raises(self) -> None:
        text = "before\n<!-- BEGIN SYNC: x -->\nold body\nafter\n"  # no END marker
        with self.assertRaises(sda.MarkdownRuleError) as ctx:
            sda.apply_generated_block(text, "x", "new body", "f.md")
        self.assertEqual(ctx.exception.rule_name, "x")
        self.assertEqual(ctx.exception.file_path, "f.md")
        self.assertIn("f.md", str(ctx.exception))
        self.assertIn("'x'", str(ctx.exception))

    def test_generated_block_duplicated_marker_raises(self) -> None:
        text = (
            "<!-- BEGIN SYNC: x -->\nbody1\n<!-- END SYNC: x -->\n"
            "<!-- BEGIN SYNC: x -->\nbody2\n<!-- END SYNC: x -->\n"
        )
        with self.assertRaises(sda.MarkdownRuleError) as ctx:
            sda.apply_generated_block(text, "x", "new body", "f.md")
        self.assertEqual(ctx.exception.match_count, 2)

    def test_anchored_rule_replaces_captured_group_exactly_once(self) -> None:
        text = "### Training Record Schema (19 fields)\nmore text"
        pattern = re.compile(r"### Training Record Schema \((\d+) fields\)")
        result = sda.apply_anchored_rule(text, "schema-count", pattern, "27", "f.md")
        self.assertEqual(result, "### Training Record Schema (27 fields)\nmore text")

    def test_anchored_rule_zero_matches_raises(self) -> None:
        text = "no heading here"
        pattern = re.compile(r"### Training Record Schema \((\d+) fields\)")
        with self.assertRaises(sda.MarkdownRuleError) as ctx:
            sda.apply_anchored_rule(text, "schema-count", pattern, "27", "f.md")
        self.assertEqual(ctx.exception.match_count, 0)

    def test_anchored_rule_duplicate_matches_raises(self) -> None:
        text = "### Training Record Schema (19 fields)\n### Training Record Schema (19 fields)\n"
        pattern = re.compile(r"### Training Record Schema \((\d+) fields\)")
        with self.assertRaises(sda.MarkdownRuleError) as ctx:
            sda.apply_anchored_rule(text, "schema-count", pattern, "27", "f.md")
        self.assertEqual(ctx.exception.match_count, 2)


class ReadmeSyncTest(unittest.TestCase, RegistryPatchMixin):
    """`sync_readme` against a small fixture (never the real `data/README.md`)."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-readme-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.orig_repo_root = sda.REPO_ROOT
        sda.REPO_ROOT = self.tmp
        self.addCleanup(lambda: setattr(sda, "REPO_ROOT", self.orig_repo_root))

    def _write_readme(self, body: str) -> None:
        os.makedirs(os.path.join(self.tmp, "data"), exist_ok=True)
        with open(os.path.join(self.tmp, "data", "README.md"), "w", encoding="utf-8") as handle:
            handle.write(body)

    FIXTURE = (
        "### JSONL Datasets\n\n"
        "<!-- BEGIN SYNC: dataset-inventory -->\n"
        "| File | Records | Size |\n"
        "|------|---------|------|\n"
        "| `bench.jsonl` | 2 | ~1 KB |\n"
        "| `untouched.jsonl` | 99 | ~1 MB |\n"
        "<!-- END SYNC: dataset-inventory -->\n\n"
        "**Method assignment**:\n"
        "<!-- BEGIN SYNC: nl-paraphrase-stats -->\n"
        "- `rule_based` (0 records, 0.0%): old text\n"
        "- `rule_based_complex` (0 records, 0.0%): old text\n"
        "<!-- END SYNC: nl-paraphrase-stats -->\n"
    )

    def _bench_result_and_registry(self):
        jsonl = os.path.join(self.tmp, "bench.jsonl")
        write_jsonl(jsonl, [
            '{"id": 1, "label": "valid", "nl_paraphrase_method": "rule_based"}',
            '{"id": 2, "label": "invalid", "nl_paraphrase_method": "rule_based_complex"}',
        ])
        entry = make_entry("bench", "bench.jsonl", required_fields=frozenset({"id"}))
        self.patch_registry((entry,))  # compute_dataset_inventory_body resolves via REGISTRY_BY_NAME
        result = sda.scan(entry, collect_splits=False)
        return entry, result

    def test_dataset_inventory_and_nl_paraphrase_blocks_rewritten_untouched_row_preserved(self) -> None:
        self._write_readme(self.FIXTURE)
        _entry, result = self._bench_result_and_registry()
        acc = sda.ChangeAccumulator()
        sda.sync_readme("data/README.md", {"bench": result}, result, acc)
        self.assertFalse(acc.is_empty())
        new_text = acc.changes[0].new_value
        self.assertIn("| `bench.jsonl` | 2 |", new_text)
        self.assertIn("| `untouched.jsonl` | 99 | ~1 MB |", new_text)
        self.assertIn("rule_based` (1 records, 50.0%)", new_text)
        self.assertIn("rule_based_complex` (1 records, 50.0%)", new_text)

    def test_second_write_is_byte_identical(self) -> None:
        self._write_readme(self.FIXTURE)
        _entry, result = self._bench_result_and_registry()
        acc1 = sda.ChangeAccumulator()
        sda.sync_readme("data/README.md", {"bench": result}, result, acc1)
        sda._apply_changes(acc1)

        acc2 = sda.ChangeAccumulator()
        sda.sync_readme("data/README.md", {"bench": result}, result, acc2)
        self.assertTrue(acc2.is_empty(), "second README sync must be a no-op")

    def test_missing_anchor_raises_and_names_file_and_rule(self) -> None:
        broken = self.FIXTURE.replace("<!-- END SYNC: dataset-inventory -->\n", "")
        self._write_readme(broken)
        _entry, result = self._bench_result_and_registry()
        acc = sda.ChangeAccumulator()
        with self.assertRaises(sda.MarkdownRuleError) as ctx:
            sda.sync_readme("data/README.md", {"bench": result}, result, acc)
        self.assertEqual(ctx.exception.rule_name, "dataset-inventory")
        self.assertIn("data/README.md", ctx.exception.file_path)

    def test_duplicated_anchor_raises(self) -> None:
        duplicated = self.FIXTURE + "\n<!-- BEGIN SYNC: dataset-inventory -->\nx\n<!-- END SYNC: dataset-inventory -->\n"
        self._write_readme(duplicated)
        _entry, result = self._bench_result_and_registry()
        acc = sda.ChangeAccumulator()
        with self.assertRaises(sda.MarkdownRuleError):
            sda.sync_readme("data/README.md", {"bench": result}, result, acc)


class DatasetCardSyncTest(unittest.TestCase, RegistryPatchMixin):
    """`sync_dataset_card` against a small fixture (never the real `data/dataset-card.md`)."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-card-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.orig_repo_root = sda.REPO_ROOT
        sda.REPO_ROOT = self.tmp
        self.addCleanup(lambda: setattr(sda, "REPO_ROOT", self.orig_repo_root))

    def _write_card(self, body: str) -> None:
        os.makedirs(os.path.join(self.tmp, "data"), exist_ok=True)
        with open(os.path.join(self.tmp, "data", "dataset-card.md"), "w", encoding="utf-8") as handle:
            handle.write(body)

    FIXTURE = (
        "## Dataset Overview\n\n"
        "<!-- BEGIN SYNC: card-overview -->\n"
        "| File | Records | Size |\n"
        "|------|---------|------|\n"
        "| `bench.jsonl` | 2 | ~1 KB |\n"
        "<!-- END SYNC: card-overview -->\n\n"
        "### Benchmark Record Schema (999 fields)\n\n"
        "<!-- BEGIN SYNC: card-bench-counts -->\n"
        "- **Records**: 0\n"
        "- **Valid/Invalid**: 0 valid (0%), 0 invalid (0%)\n"
        "- **Tier distribution**: easy 0%, medium 0%, hard 0%, very_hard 0%\n"
        "<!-- END SYNC: card-bench-counts -->\n\n"
        "<!-- BEGIN SYNC: card-primary-gaps -->\n"
        "**Primary gaps relative to competitors**: old stale text.\n"
        "<!-- END SYNC: card-primary-gaps -->\n"
    )

    def _bench_result(self):
        jsonl = os.path.join(self.tmp, "bench.jsonl")
        write_jsonl(jsonl, [
            '{"id": 1, "label": "valid", "difficulty_tier": "easy"}',
            '{"id": 2, "label": "invalid", "difficulty_tier": "hard"}',
        ])
        entry = make_entry("bench", "bench.jsonl", required_fields=frozenset({"id"}))
        self.patch_registry((entry,))  # compute_dataset_inventory_body resolves via REGISTRY_BY_NAME
        return sda.scan(entry)

    def test_blocks_rewritten_and_schema_heading_anchored_rule(self) -> None:
        self._write_card(self.FIXTURE)
        result = self._bench_result()
        acc = sda.ChangeAccumulator()
        sda.sync_dataset_card("data/dataset-card.md", {"bench": result}, result, acc)
        self.assertFalse(acc.is_empty())
        new_text = acc.changes[0].new_value
        self.assertIn("| `bench.jsonl` | 2 |", new_text)
        self.assertIn("- **Records**: 2", new_text)
        self.assertIn("### Benchmark Record Schema (3 fields)", new_text)  # id, label, difficulty_tier
        self.assertNotIn("(999 fields)", new_text)

    def test_second_write_is_byte_identical(self) -> None:
        self._write_card(self.FIXTURE)
        result = self._bench_result()
        acc1 = sda.ChangeAccumulator()
        sda.sync_dataset_card("data/dataset-card.md", {"bench": result}, result, acc1)
        sda._apply_changes(acc1)

        acc2 = sda.ChangeAccumulator()
        sda.sync_dataset_card("data/dataset-card.md", {"bench": result}, result, acc2)
        self.assertTrue(acc2.is_empty(), "second dataset-card sync must be a no-op")

    def test_missing_anchor_raises(self) -> None:
        broken = self.FIXTURE.replace("<!-- END SYNC: card-bench-counts -->\n", "")
        self._write_card(broken)
        result = self._bench_result()
        acc = sda.ChangeAccumulator()
        with self.assertRaises(sda.MarkdownRuleError) as ctx:
            sda.sync_dataset_card("data/dataset-card.md", {"bench": result}, result, acc)
        self.assertEqual(ctx.exception.rule_name, "card-bench-counts")


class ScopeAndOnlyTest(unittest.TestCase, RegistryPatchMixin):
    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-scope-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        a_path = os.path.join(self.tmp, "a.jsonl")
        b_path = os.path.join(self.tmp, "b.jsonl")
        write_jsonl(a_path, ['{"id": 1}'])
        write_jsonl(b_path, ['{"id": 1}'])
        self.patch_registry((
            make_entry("a", a_path, metadata_path="a_metadata.json"),
            make_entry("b", b_path, metadata_path="b_metadata.json"),
        ))
        self.patch_data_dir(self.tmp)

    def test_only_narrows_scope_and_names_excluded(self) -> None:
        in_scope, excluded = sda.select_scope(["a"])
        self.assertEqual([e.name for e in in_scope], ["a"])
        self.assertEqual(excluded, ["b"])
        line = sda.scope_line(in_scope, excluded)
        self.assertEqual(line, "SCOPE: 1 of 2 datasets scanned (excluded by --only: b)")

    def test_no_only_scans_everything(self) -> None:
        in_scope, excluded = sda.select_scope(None)
        self.assertEqual(len(in_scope), 2)
        self.assertEqual(excluded, [])
        line = sda.scope_line(in_scope, excluded)
        self.assertIn("excluded by --only: none", line)

    def test_parse_only_rejects_unknown_name(self) -> None:
        with self.assertRaises(SystemExit):
            sda.parse_only("a,not-a-real-dataset")

    def test_run_prints_scope_line_and_exits_clean(self) -> None:
        rc, out = capture_run(only="a,b")
        self.assertIn("SCOPE: 2 of 2 datasets scanned", out)
        self.assertEqual(rc, 0)

    def test_run_only_excludes_the_other_dataset(self) -> None:
        rc, out = capture_run(only="a")
        self.assertIn("SCOPE: 1 of 2 datasets scanned (excluded by --only: b)", out)
        self.assertEqual(rc, 0)


class ExitCodePrecedenceTest(unittest.TestCase):
    def test_clean(self) -> None:
        self.assertEqual(sda.resolve_exit_code(False, False), 0)

    def test_staleness_only(self) -> None:
        self.assertEqual(sda.resolve_exit_code(False, True), 1)

    def test_validation_error_only(self) -> None:
        self.assertEqual(sda.resolve_exit_code(True, False), 2)

    def test_validation_error_dominates_staleness(self) -> None:
        self.assertEqual(sda.resolve_exit_code(True, True), 2)


class ChangeAccumulatorTest(unittest.TestCase):
    def test_no_op_change_is_not_recorded(self) -> None:
        acc = sda.ChangeAccumulator()
        acc.add("data/x.json", "field", "same", "same")
        self.assertTrue(acc.is_empty())

    def test_real_change_is_recorded(self) -> None:
        acc = sda.ChangeAccumulator()
        acc.add("data/x.json", "total_records", 100, 200)
        self.assertFalse(acc.is_empty())
        self.assertEqual(acc.paths(), ["data/x.json"])

    def test_paths_are_distinct_and_ordered(self) -> None:
        acc = sda.ChangeAccumulator()
        acc.add("data/b.json", "f", 1, 2)
        acc.add("data/a.json", "g", 1, 2)
        acc.add("data/b.json", "h", 1, 2)
        self.assertEqual(acc.paths(), ["data/b.json", "data/a.json"])

    def test_render_diff_names_artifact_and_item(self) -> None:
        acc = sda.ChangeAccumulator()
        acc.add("data/x.json", "total_records", 100, 200)
        rendered = acc.render_diff()
        self.assertIn("data/x.json", rendered)
        self.assertIn("total_records", rendered)
        self.assertIn("100", rendered)
        self.assertIn("200", rendered)


GIT_IDENTITY = ["-c", "user.email=fixture@example.invalid",
                "-c", "user.name=fixture", "-c", "commit.gpgsign=false"]


class CommitModeTest(unittest.TestCase):
    """`--commit` (`_commit_changes`): explicit-file-list staging, never a glob/`-A`/`-am`, and
    the empty-committable-subset notice. Every assertion runs against a DISPOSABLE git
    repository built in a tempdir -- never the real working tree."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-commit-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        subprocess.run(["git", "init", "-q", self.tmp], check=True)
        subprocess.run(["git", "-C", self.tmp, *GIT_IDENTITY, "commit", "-q", "--allow-empty",
                         "-m", "initial"], check=True)
        self.orig_repo_root = sda.REPO_ROOT
        sda.REPO_ROOT = self.tmp
        self.addCleanup(lambda: setattr(sda, "REPO_ROOT", self.orig_repo_root))

    def _git(self, *args: str) -> str:
        result = subprocess.run(["git", "-C", self.tmp, *args], capture_output=True, text=True, check=True)
        return result.stdout

    def test_stages_only_the_non_ignored_committable_paths(self) -> None:
        with open(os.path.join(self.tmp, ".gitignore"), "w", encoding="utf-8") as handle:
            handle.write("data/\n")
        os.makedirs(os.path.join(self.tmp, "data"), exist_ok=True)
        with open(os.path.join(self.tmp, "data", "sidecar.json"), "w", encoding="utf-8") as handle:
            handle.write("{}")
        with open(os.path.join(self.tmp, "tracked.py"), "w", encoding="utf-8") as handle:
            handle.write("# tracked\n")

        acc = sda.ChangeAccumulator()
        acc.add("data/sidecar.json", "x", None, "new")  # gitignored -- must NOT be staged
        acc.add("tracked.py", "x", None, "new")  # not ignored -- must be staged

        sda._commit_changes(acc)

        staged_at_head = self._git("show", "--stat", "HEAD").strip()
        self.assertIn("tracked.py", staged_at_head)
        self.assertNotIn("sidecar.json", staged_at_head)
        # Confirm the ignored path was never staged at all (not even left staged uncommitted).
        status = self._git("status", "--porcelain")
        self.assertNotIn("sidecar.json", status)

    def test_empty_committable_subset_prints_notice_and_commits_nothing(self) -> None:
        with open(os.path.join(self.tmp, ".gitignore"), "w", encoding="utf-8") as handle:
            handle.write("data/\n")
        os.makedirs(os.path.join(self.tmp, "data"), exist_ok=True)
        with open(os.path.join(self.tmp, "data", "sidecar.json"), "w", encoding="utf-8") as handle:
            handle.write("{}")

        acc = sda.ChangeAccumulator()
        acc.add("data/sidecar.json", "x", None, "new")

        before_head = self._git("rev-parse", "HEAD").strip()
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            sda._commit_changes(acc)
        self.assertIn("no committable changes", out.getvalue())
        self.assertIn("gitignored", out.getvalue())
        after_head = self._git("rev-parse", "HEAD").strip()
        self.assertEqual(before_head, after_head, "no commit should have been created")

    def test_no_accumulated_changes_is_a_pure_no_op(self) -> None:
        acc = sda.ChangeAccumulator()
        before_head = self._git("rev-parse", "HEAD").strip()
        sda._commit_changes(acc)
        after_head = self._git("rev-parse", "HEAD").strip()
        self.assertEqual(before_head, after_head)


class UnmanagedSidecarDiscoveryTest(unittest.TestCase, RegistryPatchMixin):
    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-unmanaged-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.patch_registry(())
        self.patch_excluded(frozenset({"data/excluded_metadata.json"}))

    def _touch(self, name: str) -> None:
        with open(os.path.join(self.tmp, name), "w", encoding="utf-8") as handle:
            handle.write("{}")

    def test_orphaned_sidecar_with_no_backing_file(self) -> None:
        self._touch("orphan_metadata.json")
        notices = sda.discover_unmanaged_sidecars(data_dir=self.tmp)
        self.assertEqual(len(notices), 1)
        self.assertIn("ORPHANED SIDECAR:", notices[0])
        self.assertIn("orphan_metadata.json", notices[0])

    def test_unregistered_dataset_with_backing_file(self) -> None:
        self._touch("newtier_metadata.json")
        write_jsonl(os.path.join(self.tmp, "newtier.jsonl"), ['{"id": 1}'])
        notices = sda.discover_unmanaged_sidecars(data_dir=self.tmp)
        self.assertEqual(len(notices), 1)
        self.assertIn("UNREGISTERED DATASET:", notices[0])
        self.assertIn("newtier_metadata.json", notices[0])

    def test_excluded_sidecar_is_silent(self) -> None:
        self._touch("excluded_metadata.json")
        notices = sda.discover_unmanaged_sidecars(data_dir=self.tmp)
        self.assertEqual(notices, [])

    def test_registered_sidecar_basename_is_silent_even_without_backing_file(self) -> None:
        # A basename matching a REGISTRY entry is skipped by this sweep regardless of whether
        # its own backing file exists in THIS directory -- that per-entry check is
        # `classify_entry`'s job, not this registry-completeness sweep's.
        self.patch_registry((make_entry("known", "known.jsonl", metadata_path="data/known_metadata.json"),))
        self._touch("known_metadata.json")
        notices = sda.discover_unmanaged_sidecars(data_dir=self.tmp)
        self.assertEqual(notices, [])

    def test_non_metadata_json_files_are_ignored(self) -> None:
        self._touch("croissant.json")
        self._touch("dataset-card.md")
        notices = sda.discover_unmanaged_sidecars(data_dir=self.tmp)
        self.assertEqual(notices, [])

    def test_missing_data_dir_returns_empty(self) -> None:
        notices = sda.discover_unmanaged_sidecars(data_dir=os.path.join(self.tmp, "does-not-exist"))
        self.assertEqual(notices, [])


class RunIntegrationTest(unittest.TestCase, RegistryPatchMixin):
    """`run()` end to end against a disposable fixture registry and data directory."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-run-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.patch_excluded(frozenset())

    def test_all_present_clean_exit(self) -> None:
        good = os.path.join(self.tmp, "good.jsonl")
        write_jsonl(good, ['{"id": 1}'])
        self.patch_registry((make_entry("good", good, metadata_path="data/good_metadata.json"),))
        self.patch_data_dir(self.tmp)
        rc, out = capture_run()
        self.assertEqual(rc, 0)
        self.assertIn("SCOPE: 1 of 1 datasets scanned", out)

    def test_orphaned_registry_entry_exits_one(self) -> None:
        missing = os.path.join(self.tmp, "missing.jsonl")  # never created
        self.patch_registry((make_entry("missing", missing, metadata_path="data/missing_metadata.json"),))
        self.patch_data_dir(self.tmp)
        rc, out = capture_run()
        self.assertEqual(rc, 1)
        self.assertIn("ORPHANED SIDECAR:", out)

    def test_unreadable_registry_entry_exits_two_even_with_staleness(self) -> None:
        corrupt_logical = os.path.join(self.tmp, "corrupt.jsonl")
        write_truncated_zst(corrupt_logical + ".zst", '{"id": 1}\n{"id": 2}\n{"id": 3}\n')
        missing = os.path.join(self.tmp, "missing.jsonl")
        self.patch_registry((
            make_entry("corrupt", corrupt_logical, metadata_path="data/corrupt_metadata.json"),
            make_entry("missing", missing, metadata_path="data/missing_metadata.json"),
        ))
        self.patch_data_dir(self.tmp)
        rc, out = capture_run()
        # Both an UNREADABLE (exit 2) and a MISSING (exit 1) entry are present; 2 must win.
        self.assertEqual(rc, 2)
        self.assertIn("UNREADABLE DATASET:", out)
        self.assertIn("ORPHANED SIDECAR:", out)

    def test_unmanaged_sidecar_sweep_runs_even_when_only_narrows_registry(self) -> None:
        good = os.path.join(self.tmp, "good.jsonl")
        write_jsonl(good, ['{"id": 1}'])
        with open(os.path.join(self.tmp, "stray_metadata.json"), "w", encoding="utf-8") as handle:
            handle.write("{}")
        self.patch_registry((make_entry("good", good, metadata_path="data/good_metadata.json"),))
        self.patch_data_dir(self.tmp)
        rc, out = capture_run(only="good")
        self.assertEqual(rc, 1)  # the stray orphan, not the (present) "good" entry, is why
        self.assertIn("ORPHANED SIDECAR:", out)
        self.assertIn("stray_metadata.json", out)


class BenchScanFailureIsNotRetriedTest(unittest.TestCase, RegistryPatchMixin):
    """Regression: an UNREADABLE/corrupt benchmark must be attempted exactly once, even though
    `run()`'s benchmark branch and its generic per-entry loop both run over the registry -- a
    failed benchmark scan must not fall through into the generic loop and be scanned (and thus
    `open_dataset`-ed) a second time."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-benchfail-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.patch_excluded(frozenset())

    def test_corrupt_benchmark_reports_the_error_exactly_once(self) -> None:
        path = os.path.join(self.tmp, "bench.jsonl")
        write_jsonl(path, ['{"id": 1}', "not json at all"])
        entry = make_entry(
            sda.CONTAMINATION_BENCH_NAME, path,
            metadata_path="data/bmlogic-bench_metadata.json",
            required_fields=frozenset({"id"}),
        )
        self.patch_registry((entry,))
        self.patch_data_dir(self.tmp)
        rc, out = capture_run()
        self.assertEqual(out.count("VALIDATION ERROR:"), 1)
        self.assertEqual(rc, 2)


class ContaminationCheckTest(unittest.TestCase, RegistryPatchMixin):
    """Item (1)(g): the train/benchmark overlap check is never a silent 0%."""

    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="sda-contam-")
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.patch_excluded(frozenset())

    def _bench_entry(self, path: str) -> "sda.DatasetEntry":
        write_jsonl(path, [
            '{"id": 1, "formula_str": "p"}',
            '{"id": 2, "formula_str": "q"}',
        ])
        return make_entry(
            sda.CONTAMINATION_BENCH_NAME, path,
            metadata_path="data/bmlogic-bench_metadata.json",
            required_fields=frozenset({"id"}),
        )

    def test_missing_training_tier_prints_skip_notice_not_silent_zero(self) -> None:
        bench_path = os.path.join(self.tmp, "bench.jsonl")
        bench_entry = self._bench_entry(bench_path)
        # No bmlogic-c7 entry in the registry at all -- the comparison tier never resolves.
        self.patch_registry((bench_entry,))
        self.patch_data_dir(self.tmp)
        rc, out = capture_run()
        self.assertIn("CONTAMINATION CHECK SKIPPED:", out)
        self.assertEqual(rc, 1)

    def test_training_tier_present_computes_real_overlap(self) -> None:
        bench_path = os.path.join(self.tmp, "bench.jsonl")
        bench_entry = self._bench_entry(bench_path)
        train_path = os.path.join(self.tmp, "train.jsonl")
        write_jsonl(train_path, [
            '{"id": 1, "formula_str": "p"}',
            '{"id": 2, "formula_str": "zzz"}',
        ])
        train_entry = make_entry(
            sda.CONTAMINATION_TRAINING_NAME, train_path,
            metadata_path="data/bmlogic-c7_metadata.json",
            required_fields=frozenset({"id"}),
        )
        self.patch_registry((bench_entry, train_entry))
        self.patch_data_dir(self.tmp)
        rc, out = capture_run(verbose=True)
        self.assertNotIn("CONTAMINATION CHECK SKIPPED:", out)
        self.assertIn("overlap: 1 of 2", out)
        del rc  # exit code assertions are covered elsewhere; this test is about the notice text

    def test_training_tier_excluded_by_only_still_skips_not_silent_zero(self) -> None:
        bench_path = os.path.join(self.tmp, "bench.jsonl")
        bench_entry = self._bench_entry(bench_path)
        train_path = os.path.join(self.tmp, "train.jsonl")
        write_jsonl(train_path, ['{"id": 1, "formula_str": "p"}'])
        train_entry = make_entry(
            sda.CONTAMINATION_TRAINING_NAME, train_path,
            metadata_path="data/bmlogic-c7_metadata.json",
            required_fields=frozenset({"id"}),
        )
        self.patch_registry((bench_entry, train_entry))
        self.patch_data_dir(self.tmp)
        rc, out = capture_run(only=sda.CONTAMINATION_BENCH_NAME)
        self.assertIn("CONTAMINATION CHECK SKIPPED:", out)
        del rc


if __name__ == "__main__":
    unittest.main()
