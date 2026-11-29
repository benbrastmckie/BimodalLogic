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
import os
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
        orig = sda.DATA_DIR
        sda.DATA_DIR = path
        self.addCleanup(lambda: setattr(sda, "DATA_DIR", orig))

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
    zstd's magic bytes is NOT a reliable fixture for this: the installed `zstd` CLI (measured:
    v1.5.7) passes an unrecognized-format payload through unchanged under `-f` (exit 0), which is
    `open_dataset`'s own `-f` flag (required so a symlinked dataset under `hf-dataset/` is still
    readable) -- so a short garbage file is read as PRESENT, not UNREADABLE."""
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
