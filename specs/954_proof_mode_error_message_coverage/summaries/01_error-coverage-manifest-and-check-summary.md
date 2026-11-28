# Implementation Summary: Task #954

- **Task**: 954 - Proof mode: error-message coverage
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T22:10:00Z
- **Completed**: 2026-11-28T07:10:00Z
- **Effort**: ~9 hours
- **Dependencies**: Sequencing only -- `proof_mode_split_shared_test_and_guide_files` (test layout), verified landed at `a69c86ab4`. Hard: none.
- **Artifacts**: plans/01_error-coverage-manifest-and-check.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Every `throwError`/`throwErrorAt` site under `FormalSystem/Automation/ProofMode/` now carries one
reviewed row in a declared per-site manifest, and a lake-free regression check validates that
record bidirectionally on every run. The 144 in-scope sites resolve as **90 COVERED, 53
UNREACHABLE, 1 DYNAMIC, 0 uncovered**, with 63 new message-asserting `#guard_msgs` fixtures
backfilled into `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`, each bound to the exact
site it covers by a machine-readable tag. The check is wired into both the local aggregator and
CI, and was demonstrated to fail in both directions.

The substance of the work was closing the gap the record named: the two numbers it carried (144
sites, 56 assertions) were unrelated to each other, and nothing in the tree said which assertion
covered which site. That relation now exists, is mechanically enforced, and cannot silently rot.

## What Changed

- `scripts/check-proof-mode-error-coverage.sh` — **new** (mode `100755`). Site enumerator,
  test-corpus reader, anchored template matcher, manifest reader, bidirectional assertions, count
  report, import-closure sub-check, and a `--list-sites` mode.
- `scripts/proof-mode-error-coverage-manifest.txt` — **new**. 144 reviewed rows keyed by
  `(file, declaration, ordinal)` with the message template as a validated fourth component; a
  header stating the admission bar and the standing obligation on every later change.
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — **new** (570 lines, mode `100644`).
  64 `-- @site:` tags over 66 `#guard_msgs` blocks, plus two shared private schemas (`oneWay`,
  `gatedScopedMono`) and the `atomWeakening`/`deepSpine`/`deepWeakening`/`contextBoundSchema`
  fixtures that give specific arms a constructible trigger.
- `Tests/BimodalTest/Automation/ProofModeTest.lean` — one import line, alphabetically placed.
- `Tests/BimodalTest/Automation/README.md` — one row in the per-file table.
- `scripts/verify-all.sh` — new check 9 before the lake-dependent block, the lake trio's comment
  headers renumbered 9/10/11 -> 10/11/12, header prose eleven -> twelve, `expected=11` -> `12`.
- `.github/workflows/ci.yml` — new `proof-mode-error-coverage` step with
  `continue-on-error: true`, its `report` line, `expected=11` -> `12`.
- `typst/generated/status.typ` — regenerated: `tests-file-count` 116 -> 117, `tests-line-count`
  33455 -> 34026.

**Final counts, from the check's own report** (the record's DONE WHEN requirement):

| | Sites |
|---|---|
| Total in scope | **144** |
| COVERED | **90** (27 message-injective legacy credit + 63 tagged fixtures) |
| UNREACHABLE | **53** |
| DYNAMIC | **1** |
| **Uncovered** | **0** |

## Decisions

- **The ordinal is scoped to `(file, declaration)`, not to the `(file, declaration, template)`
  bucket.** The planned bucket scoping makes the planned 3-field tag ambiguous: measured,
  `Boolean.lean#applyDerivationProof` holds five distinct-message sites, every one of which would
  be ordinal 1. Declaration scoping is jointly unique over all 144 sites, so the tag resolves
  exactly — and it promotes the message template from an identifying component to a *validated*
  one, so a reworded message now reports its row stale. Strictly stronger than the planned design.
- **A site whose only credit is a non-injective legacy expectation is not counted COVERED.** This
  is Tier-B condition (ii) applied to the tally, not just to admission, and it is the whole of the
  32-vs-27 entry-count difference.
- **`UNREACHABLE` requires a probe result, never a reading.** For a shadowing claim the probe pins
  the *predicted shadowing message*: a green build then proves which site actually fires, which is
  positive evidence rather than the absence of evidence. All shadowing claims were confirmed this
  way, most in the same build as the real fixtures.
- **A fixture's helper schema must have a load-bearing hypothesis.** `resolveRuleParameters#3`
  needs a rewrite rule carrying a real `FrameClass.ZTime ≤ fc` premise, and no such rule with a
  rewritable conclusion exists in `FormalSystem/Theorems/ProofMode/`. `gatedScopedMono` builds one
  by feeding the gate to `nextNecessitation`, which consumes it — so the fixture does not rest on
  an unused hypothesis.
- **No error message was altered, and no site was given a code, to force injectivity.** The
  ordinal plus the tag achieve uniqueness without touching the tactic surface.

## Plan Deviations

- **Phase 1 ordinal task** altered: ordinal rescoped from the `(file, declaration, template)`
  bucket to `(file, declaration)`, forced by the plan's own 3-field tag grammar. See Decisions.
- **Phase 2 row-seeding task** altered: an uncovered row is seeded `COVERED` with its template and
  the `ErrorTest.lean` anchor, which the check rejects until the fixture lands. That is the
  rejecting placeholder the task asked for, reached without a disposition value outside the
  three-value vocabulary.
- **Phase 3 Boolean task** altered: 10 of the 13 sites pinned; 3 moved to `UNREACHABLE` under the
  plan's standing pre-authorization, each by compiled probe.
- **Phases 4-8** each closed `[COMPLETED WITH EXCLUSIONS]` with a `#### Reasoned Exclusions` table
  on the phase. Every phase dispositioned exactly the site count its Scope Hypothesis asserted
  (21, 20, 19, 17, 16); what diverged was the split between fixture and exclusion.

## Verification

- Build: **Success** — full `lake build` through `lake-build-guard.sh`: guard exit 0,
  `Build completed successfully (3027 jobs)`, **0** `error:` lines, no warnings, and every touched
  module's `.olean` newer than its source. Run at the close of every phase that touched Lean
  source, not only at the end.
- Sorry count: **0**
- Vacuous count: **0 attributable**. The repo-wide grep reports 2, both pre-existing and in files
  this task never touched (`FormalSystem/Semantics/PointTransport.lean:215`,
  `FormalSystem/Examples/TemporalStructures.lean:495`); this task's `.lean` diff is exactly two
  files, `ErrorTest.lean` (new) and `ProofModeTest.lean` (+1 import).
- Axiom count: **14, unchanged** from the starting commit's 14; `git diff` adds zero `axiom` lines.
- Tests: **Passed** — `scripts/check-proof-mode-error-coverage.sh` exits **0**;
  `check-module-invariants.sh` reports `ALL CHECKS PASSED`; `check-copyright-headers.sh --strict`
  reports `conforming 1007 / nonconforming 0 / missing 0` (total risen by 1 from 1006);
  `check-header-attribution.sh --strict` reports `unreviewed candidate pairs: 0`;
  `typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`; `shellcheck` clean on both
  scripts; `ci.yml` parses as YAML; the executable-bit scan finds no `100755` `.lean` file.
- Files verified: Yes.

**Two-direction acceptance test** (the record's DONE WHEN requirement), both demonstrated and
cleanly reverted:

1. *Deliberately added uncovered site.* A throwaway `throwError` in `RuleRegistry.lean` moved the
   denominator to **145** on its own — the check never hard-codes it — and failed with
   `UNREVIEWED DIAGNOSTIC SITE -- RuleRegistry.lean#validateRewriteDeclaration#3`, exit 1. After
   revert: `RESULT: PASS (144 site(s))`, exit 0.
2. *Deliberately stale manifest row.* A row naming a removed declaration failed with
   `STALE ROW -- Modal.lean#thisDeclarationWasRemoved#1 resolves to no enumerated site`, exit 1.
   After revert: exit 0.

**Scoped discharge under `/orchestrate`.** This dispatch ran the narrowing form
`verify-touched.sh --task-dir ... <this task's 8 touched paths>`. None of those paths carries a
suite map row, so it fell back to the `--cost-class free` battery and recorded them as **OWED** in
`records/full-sweep-owed.jsonl` — the dispatch's sanctioned OWED-NOT-PAID path, deferred to the
once-per-batch close, never forgiven. That battery reported **84 passed, 4 failed (all NEW), 10
skipped**; all four failures were attributed and are **not** this task's:

| Failing suite | Attribution |
|---|---|
| `test-lint-postflight-boundary.sh` | Requires `agent-system/extensions/core/**`, which does not exist on this repository's filesystem. |
| `test-task-lookup-lib.sh` | Same missing source store. |
| `test-return-meta-status-vocabulary.sh` | Agent-system status-vocabulary gap (`assembled`, `consulted`); unrelated to this task's files. |
| `test-specs-artifact-corpus.sh` | 12 zero-length files, all `.gitkeep` placeholders under `specs/archive/` plus one stray `state.json`. None under `specs/954_*`; this task's smallest artifact is 273 bytes. |

The complete gate set is **deferred to the orchestration close**, not independently re-run here.
`scripts/verify-all.sh` was run once, as the functional test of its own new wiring rather than as
a gate sweep, and is read per-check against the plan's Measured Baselines table: the new check 9
PASSes, `seen == expected == 12`, and checks 5 (`readme-lint.sh`) and 8
(`check-paper-definitions.sh`) remain at their recorded red baselines, neither naming any file in
this task's scope.

## Impacts

- **The coverage gap cannot reopen.** A change adding a `throwError` site to an in-scope file now
  fails the check until it adds its row and its fixture, so every later proof-mode record covers
  its own new error sites at the time it adds them. No second backfill is ever needed.
- **53 sites are now documented as structurally unreachable**, each with a resolving anchor and a
  probe-established or compile-time reason. That record is reusable: a reader asking "why is this
  arm untested" gets an answer instead of silence.
- **Message drift is now a build failure, not a silent change.** 63 messages that nothing asserted
  are pinned, and a reworded message additionally reports its manifest row stale.
- **No family test file can be silently uncompiled.** The import-closure sub-check asserts every
  `ProofMode/*.lean` is reachable from `ProofModeTest.lean`, closing that gap for all eleven files
  at once, not just the new one.
- Both aggregator counters moved together, so neither file can drift to a count mismatch alone.

## Follow-ups

- **A shared matcher-properties context file for the sibling `FormalSystem/Tactic/` record.** The
  five matcher properties (brace-aware literal scanning, continuation joining, `---` splitting,
  `error:`-kind filtering, `re.fullmatch` of the whole interpolation-wildcarded template) are
  reusable by the 16-site `FormalSystem/Tactic/` record. Its home is the lean extension's source
  store, which is not on this repository's filesystem, so it must be filed as its own task in the
  repository that holds that `source_dir`.
- **Measure reachability during research, not implementation.** The plan budgeted 113 fixtures; the
  real split is 58 fixtures and 55 exclusions. The research stage measured "does some test pin this
  message" but never "is this site reachable from user syntax", and 38% of the surface turned out
  to be defensive invariants, arms consumed by an enclosing rule-skipping `catch`, shadowed
  duplicates of an earlier check, or `run_elab` compile-time assertions with no user syntax at all.
- **`Simplification.lean`'s `visits` budget has no option key.** It is the only `SimpBudget` field
  with no `lSimpOption`, so its 4096 ceiling cannot be lowered to an achievable value and its
  message is unreachable. Giving it a key would make the arm testable; that is a tactic-surface
  change and out of scope here.
- **Four `Rewriting.lean` sites are `run_elab` compile-time assertions.** They are verified by the
  module compiling at all. If a future reader wants them exercised as diagnostics, they would need
  to become runtime checks — again a surface change, deliberately not made.

## References

- `specs/954_proof_mode_error_message_coverage/plans/01_error-coverage-manifest-and-check.md`
- `specs/954_proof_mode_error_message_coverage/reports/01_error-message-coverage-mapping.md`
- `specs/954_proof_mode_error_message_coverage/handoffs/` (one per phase, 1 through 8)
- `scripts/proof-mode-error-coverage-manifest.txt` (the per-site record itself)
- `records/proof-mode.md` (milestone M6a, usability stream)
