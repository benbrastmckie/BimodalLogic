# Coverage count report

The figure the task's done-when clause asks to be reported, with the per-module breakdown, the
disposition split, and an explicit confirmation of each done-when clause.

## Final counts

`bash scripts/check-proof-mode-error-coverage.sh`:

```
  total in-scope sites : 170
  COVERED              : 115
  UNREACHABLE          : 54
  DYNAMIC              : 1
  uncovered            : 0

RESULT: PASS (170 site(s): 115 COVERED, 54 UNREACHABLE, 1 DYNAMIC)
```

## What moved, and against which baseline

| | Before the widening | After | Delta |
|---|---|---|---|
| total in-scope sites | 151 | 170 | **+19** |
| COVERED | 97 | 115 | +18 |
| UNREACHABLE | 53 | 54 | +1 |
| DYNAMIC | 1 | 1 | 0 |
| uncovered | 0 | 0 | 0 |

**The baseline is 151, not the plan's 147.** The plan recorded 147 at its named starting commit;
by the time this work ran, a concurrent record had added four COVERED sites under
`FormalSystem/Automation/ProofMode/`. The delta that matters is the one this work is responsible
for, and it is exactly **+19** -- the `FormalSystem/Tactic/` contribution, independently
checkable from `--list-sites` and unaffected by whatever the sibling corpus does. Per-file
Automation counts are unchanged by this work: `Boolean.lean` 14, `Carrying.lean` 5,
`Close.lean` 3, `Meta.lean` 10, `Modal.lean` 27, `Rewriting.lean` 35, `RuleRegistry.lean` 2,
`Simplification.lean` 11, `Temporal.lean` 30, `TemporalBoolean.lean` 9, `TemporalZTime.lean` 5
-- 151 in all.

## The Tactic contribution, per module

`bash scripts/check-proof-mode-error-coverage.sh --list-sites` names both source directories in
its banner and reports:

| Module | Sites | COVERED | UNREACHABLE |
|--------|------:|--------:|------------:|
| `FormalSystem/Tactic/FormulaViews.lean` | 10 | 9 | 1 |
| `FormalSystem/Tactic/FormulaPositions.lean` | 6 | 6 | 0 |
| `FormalSystem/Tactic/FormulaSyntax.lean` | 3 | 3 | 0 |
| **total** | **19** | **18** | **1** |

Ten of the 19 use `throwErrorAt` rather than `throwError`. The matcher already recognised both
forms, so no matcher work was owed; the figure is reported because the task description predicted
a split of 8 and it is in fact 10.

`FormalSystem/Tactic/` holds three further `.lean` files -- `Attr.lean`, `Meta.lean` and
`TemporalFormulaViews.lean` -- all of which carry zero diagnostic sites. They are in scope; they
simply contribute nothing.

## The one non-COVERED row, and its probe-established reason

`FormulaViews.lean#viewOccsIndices#1` -- template `expected an occurrence list` -- is
**UNREACHABLE**.

**Reason, established by compiled probe and not by a reading of the source**: the `viewOccs`
syntax category has exactly one production, so the single `elab_rules` pattern matches anything
that parses as an occurrence clause and the fallback arm is dead. Measured both ways in
`records/tactic-site-dispositions.md`, Probe 2: a well-formed `(occs := 1)` clause produces an
error from `applyView`, downstream of the match, proving the first arm fired; a malformed
`(occs := notANumeral)` fails at PARSE time (`unexpected identifier; expected numeral`) inside
the clause, so the elaborator is never entered.

Every one of the other 18 sites is COVERED: 14 by a tagged Tier-A `#guard_msgs` fixture in
`Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean`, and 4 by untagged Tier-B credit
against an acceptance file that already pinned the message -- each measured injective against the
full 170-site corpus before being claimed.

## What the gate now asserts that it did not before

Every diagnostic message the views tier, the position and polarity planner, and the operator
resolver can show a user is now either pinned by a test that fails on a reworded message, or
recorded as unreachable with a compiled-probe reason -- and a NEW diagnostic site in any of those
three modules now fails the build until it carries both. Before this work the three modules were
excluded by name, so all 19 of those messages were free to drift silently.

Two second-order assertions came with it:

- A **non-COVERED** row may now record its site's message template as an optional seventh field,
  validated against the live source exactly as a COVERED row's is. Ordinal drift that re-points
  such a row used to be silent; it is now a `STALE ROW` finding.
- The gate's expectation corpus is decoupled from its tag-reader root, so a message pinned in the
  Syntax-tree acceptance files carries real credit while the tag reader and the import-closure
  check stay anchored to the Automation tree.

## Done-when clauses, confirmed one by one

1. **Every in-scope site is covered by a negative test asserting its message with
   `#guard_msgs`, or listed with a reason.** 18 of 19 are COVERED by a message-asserting
   `#guard_msgs` expectation the gate validates against the site's own template; the 19th carries
   an UNREACHABLE row whose reason is established by Probe 2's transcript. `uncovered: 0`, and
   the gate itself is what checks every one of those claims rather than this record asserting
   them.
2. **The count is reported.** Above: 170 total, 115 COVERED, 54 UNREACHABLE, 1 DYNAMIC,
   0 uncovered, with the Tactic contribution of 19 broken down per module.
3. **The check fails on a deliberately added uncovered site.** Demonstrated twice in
   `records/negative-control.md`: a new site in a declaration with no prior sites yields exit 1
   with one finding naming `FormulaPositions.lean#planPath#1`; a new site at ordinal 1 of a
   declaration with two existing sites yields exit 1 with five findings. Both probes were
   reverted from a scratchpad copy and never committed; the module's sha256 and a clean
   `git status` are recorded.
4. **It extends the same check rather than adding a second one.** One script,
   `scripts/check-proof-mode-error-coverage.sh`, and one manifest. No second checker exists, and
   `FormalSystem/Automation/Tactics/` stays in `EXCLUDED_DIRS` as a separate record's territory.
5. **The check is left green whichever of the two coordinated records lands second.** The
   companion record's 151 Automation rows parse unchanged (the optional seventh field is
   optional), and none of them was edited.

## Verification run for this phase

- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` -- exit 0,
  `Build completed successfully (3029 jobs)`, zero `error:` lines.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- test` -- exit 0, every
  `BimodalTest` module built including `BimodalTest.Automation.ProofMode.ViewsErrorTest`.
- `bash scripts/check-proof-mode-error-coverage.sh` and `--list-sites` -- as quoted above.
- `bash scripts/typst-sync-check.sh --counts-only` -- exit 0, `MISMATCH_COUNT=0`.

### The complete gate set is DEFERRED here, not independently re-run

This dispatch is one `implement` phase inside a multi-task batch invocation, so the complete gate
set runs exactly once for the whole batch at the end of that invocation, and this phase's `full`
tier is discharged against a SCOPED tier instead. What ran in its place:

```
bash .claude/scripts/verify-touched.sh \
  --task-dir /home/benjamin/Projects/BimodalLogic/specs/1002_proof_mode_views_tier_error_coverage \
  Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean \
  Tests/BimodalTest/Automation/ProofModeTest.lean \
  scripts/check-proof-mode-error-coverage.sh \
  scripts/proof-mode-error-coverage-manifest.txt \
  typst/generated/status.typ
```

Two suites resolved through the map (`test-plan-file-scope-harvest.sh`,
`test-validate-artifact.sh`) and both PASSED. Four of the five touched paths resolved to no
suite and were recorded OWED in this task's own
`records/full-sweep-owed.jsonl`, which widened the run to the `--cost-class free` fallback
battery: **84 passed, 4 failed, 10 skipped, 98 total**.

**All four failures are outside this work's edit scope, and the overlap is zero rather than
merely argued.** Every path this task's eight commits touched is listed in this dispatch's
`modified_files`; none is under `.claude/**` or `agent-system/**`, and every one of the four
failing suites has its subject there:

| Failing suite | Subject | Why it is not this task's |
|---|---|---|
| `test-task-lookup-lib.sh` | `agent-system/extensions/core/scripts/lib/task-lookup-lib.sh` | `ERROR: task-lookup-lib.sh not found (mode=source-store)` -- that source store is on another repository's filesystem and this one has no `agent-system/` directory at all |
| `test-return-meta-status-vocabulary.sh` | `.claude/scripts/lib/return-meta-status-vocabulary.sh` | an extension-registry assertion against the deployed tree, which this dispatch's own context flagged STALE for the `core` extension |
| `test-lint-postflight-boundary.sh` | `.claude/scripts/lint/lint-postflight-boundary.sh` | a deployed lint script this task never touched |
| `test-specs-artifact-corpus.sh` | the `specs/**` artifact corpus | `12 of 8426 file(s) ... are zero-length` -- all of them `.gitkeep` placeholders under `specs/archive/**`, none in this task's directory |

The complete gate set is deferred to the orchestration close, never forgiven, and its result is
attributed back to this task by its own `modified_files`.

### `scripts/verify-all.sh`, read per check against the Phase 1 baseline

`scripts/verify-all.sh` is a repository-specific aggregator that neither narrowing form can
express -- it is not part of the `.claude` gate set the batch close runs, so its result is NOT
covered by that deferral. Under the UNMAPPABLE-CRITERION rule it was therefore discharged
DIRECTLY and SCOPED: each of its twelve checks whose own input corpus this task's touched paths
actually reach was run individually, rather than paying for the whole aggregator a second time
(its Phase 1 capture took over half an hour, much of it waiting on the shared Lean build lock
behind a sibling dispatch).

| # | Check | Reached by this task's paths? | Verdict now | Baseline |
|---|-------|---|---|---|
| 1 | `check-evidence-probes.sh` | no -- reads evidence probes, no Lean source of this task's | not re-run | PASS |
| 2 | `check-module-invariants.sh` | **yes** -- a new `.lean` file | **exit 0** | PASS |
| 3 | `check-copyright-headers.sh --strict` | **yes** -- `Tests` is a named root | **exit 0** | PASS |
| 4 | `check-header-attribution.sh --strict` | **yes** -- `Tests` is a named root | **exit 0** | PASS |
| 5 | `readme-lint.sh` | no -- roots are `FormalSystem BimodalTools BimodalLib`, no README touched | not re-run | **FAIL** (12 stale dates) |
| 6 | `check-metalogic-cycles.sh` | no -- `Metalogic/` only | not re-run | PASS |
| 7 | `typst-sync-check.sh` | **yes** -- `status.typ` | **exit 0, `MISMATCH_COUNT=0`** | PASS |
| 8 | `check-paper-definitions.sh` | no -- an external manuscript repository | not re-run | **FAIL** (manuscript drift) |
| 9 | `check-proof-mode-error-coverage.sh` | **yes** -- the gate this task extends | **exit 0, `PASS (170 sites)`** | PASS (151 sites) |
| 10 | `mk_all --lib FormalSystem --check` | marginal -- no `FormalSystem` module added; run anyway | **exit 0** | PASS |
| 11 | `lint-style (+ executable-bit + case-collision)` | **yes** -- a new `.lean` file | **exit 0**, no executable-bit and no case-collision offender | PASS |
| 12 | `library-index.sh --check` | no -- `BimodalLib/INDEX.md`, untouched here | not re-run | **FAIL** (stale index) |

Every check this task's paths reach was PASS at the baseline and is PASS now. The three checks
that carried a pre-existing finding at the baseline are all outside this task's reach, so none of
them is held at a verdict this work could have moved: nothing here writes to `BimodalLib/`, to
any `README.md`, or to `docs/reference/paper-definitions-of-record.md`. The aggregator's single
exit code is not the verdict and was never used as one.

Two corrections to the plan's recorded expectations, both captured in
`records/verify-all-baseline.md` before any edit landed: the module-invariants `C16`
`unusedArguments` finding the plan predicted is GONE (check 2 is PASS, and `C16` reports
`has no un-nolisted finding`), and `readme-lint.sh` plus `library-index.sh --check` fail where the
plan predicted neither.
