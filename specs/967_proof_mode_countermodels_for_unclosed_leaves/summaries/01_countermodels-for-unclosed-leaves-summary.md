# Implementation Summary: Task #967

- **Task**: 967 - proof_mode_countermodels_for_unclosed_leaves
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T18:25:00Z
- **Completed**: 2026-11-30T19:10:00Z
- **Effort**: ~45 minutes
- **Dependencies**: Hard — `theorem_library_countermodels`, `proof_mode_transition_systems_tm_specifications`. Sequencing — after `proof_mode_decision_procedure_leaf_closers`. All complete.
- **Artifacts**: plans/01_countermodels-for-unclosed-leaves.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A proof-mode leaf that no closer proves is now answered with a countermodel under a fixed
precedence: the countermodel half of `BimodalLib` by its own lookup, then the in-repository
tableau at a stated grade, then the ModelChecker channel. Two new tactics carry it —
`lcountermodel` (lookup, then tableau) and `lexport` (the wire query) — plus a `lake exe
leaf_export` driver for the inward half, a stored oracle certificate in both serializations, and
the round trip written up on the proof mode's closing page. Every arm is a diagnostic: nothing
assigns a proof term, and `FormalSystem/Automation/ProofMode/Close.lean` is untouched.

## What Changed

- `BimodalLib/Countermodel/Diagnose.lean` — new. `lcountermodel`: an environment walk returning
  each registered row's declaration paired with the `CountermodelEntry` **value**, the leaf lift
  (`leafValue?`), the frame-class lift (`frameClassValue?`), the lookup arm over both languages,
  the tableau arm with the `gatedTableau`/heuristic split and the nine named gate flags, and the
  stability-modal refusal. Registered with `#allow_unused_tactic!`, as `lstate` is.
- `Tests/BimodalLibTest/DiagnoseTest.lean` — new. Eleven pins: a lookup hit at a renamed atom in
  each language, a miss in each, a leaf with a non-empty object context, the gated verdict at
  `Base`, the heuristic verdict at `ZTime` with its flags, a closed tableau, a schematic frame
  class, a schematic leaf, the stability-modal refusal, and two `#guard_msgs(error)` rows (a
  non-derivation goal, and a fixture derivation family over a third object language). A `run_meta`
  probe reads `isAssigned` back directly.
- `BimodalTools/LeafExport.lean` — new. `foldedLeaf`, `leafQuery` (the oracle's positional
  argument, via `encodeFormula`/`printCanonical`), `checkLeafCertificateLine` (the inward half as
  a pure `String → String`), and the `lexport` tactic.
- `BimodalTools/LeafExportMain.lean` — new. The `lake exe leaf_export` root: `main` only.
- `lakefile.toml` — the `leaf_export` `[[lean_exe]]` block.
- `Tests/fixtures/leaf-export-certificate.jsonl` — new. One real oracle certificate for the
  exported leaf `p → □p`, compact on line 1 and default-`json.dumps` on line 2.
- `Tests/BimodalToolsTest/LeafExportTest.lean` — new. The exact query bytes the oracle was sent,
  the two-line fixture's identity as one certificate, the compact line accepted with
  `"acceptance":"entailment"`, the spaced line rejected with `expected a decimal numeral`, the
  tactic over a real goal, and the TM⁺, non-derivation-goal and schematic-leaf paths.
- `docs/user-guide/proof-mode/closing.md` — the round-trip section (precedence, the per-class
  complementarity table, the compaction requirement, the stability-modal refusal, two honest
  limits), and the `Compression.decidableValidZTime` row corrected.
- `docs/development/proof-mode-transition-systems.md` — the empty-premises claim corrected
  (the fold is forced by the oracle's input surface, not by the Lean procedure), and the
  tableau's `ZTime` gate failure recorded.
- `BimodalLib.lean`, `BimodalTools.lean`, `Tests/BimodalLibTest.lean`,
  `Tests/BimodalToolsTest.lean` — import lines in sorted position.
- `BimodalLib/README.md`, `BimodalLib/Countermodel/README.md`, `BimodalTools/README.md`,
  `Tests/BimodalLibTest/README.md`, `Tests/BimodalToolsTest/README.md`,
  `Tests/fixtures/README.md` — module/fixture rows and `Last verified` stamps.
- `scripts/c16-roots-baseline.txt` — one row for the new `lean_exe` root.
- `typst/generated/status.typ` — regenerated three times, once per Lean-touching phase.

## Decisions

- **The diagnostic lands in `BimodalLib/Countermodel/`, not `BimodalLib/ProofMode/`**, following
  the plan: that directory is in `scripts/proof-mode-adequacy-sweep.sh`'s `SURFACE` array and its
  content is reproof entry modules.
- **`evalExpr` needs the constant's own type expression.** A hand-built
  `CountermodelEntry Formula` is rejected at sort level, because the two instance arguments are
  part of the type. `ci.type` is what works, and `BimodalLib/Subsumption.lean`'s precedent did not
  reveal the hazard because it only ever evaluates a plain `Formula`.
- **The walk returns `(Name × CountermodelEntry L)` pairs.** A hit must name a row the user can go
  and read, and `CountermodelEntry` does not record its own name. The verdict still comes from
  `lookupCountermodel?`; the name is recovered by re-running the same predicate over the same list
  in the same order, which is the same element because the lookup is `List.find?`.
- **The stability-modal arm of `lcountermodel` logs; `lexport`'s TM⁺ arm throws.** The first still
  has a lookup result to report and must leave the goal open; the second has nothing to export at
  all.
- **The gate flags are a nine-element named list**, not `BranchGates`: that structure is behind the
  forbidden `BimodalLib -> BimodalTools` edge, and `gatesOK` has nine conjuncts where `BranchGates`
  has eight fields (it merges the two root-denial conjuncts). The conjunction itself still comes
  from `gatesOK`.
- **`exportLeaf` reuses `BimodalLib.leafValue?` rather than copying the lift.**
  `BimodalTools -> BimodalLib` is the sanctioned direction of that edge and three `BimodalTools`
  modules already carry it.
- **The driver stamps its output `{"round_trip":"leaf-export",...}`** ahead of the checker's own
  line, leaving every field unchanged and in order. Without the stamp the binary would be a
  byte-identical duplicate of `check_certificate`.
- **The pinned reports print formulas in the field-notation form `BimodalLib/INDEX.md` already
  uses** (`⊭ (Formula.atom a2).imp Formula.bot`). There is no `→` notation for `Formula.imp` in
  the tree; the research report's `⊭ p₀ → ⊥` was prose, not output.
- **Compiled evaluation is admitted in the diagnostic and only there**, stated in the module
  header: a diagnostic that assigns no proof term puts nothing in the trust base.

## Plan Deviations

- **Phase 3, "Add import lines to `BimodalTools.lean` and `Tests/BimodalToolsTest.lean`"**
  altered: only `BimodalTools.LeafExport` was added to `BimodalTools.lean`, not `LeafExportMain`.
  That root's own header records that every `*Main` module is deliberately absent because two
  root-namespace `main` declarations cannot share one environment, so following the line as
  written would have broken the build. The same plan task's instruction to mirror the
  `SentenceExport` / `TranslateSentenceMain` split, which imports one of the pair, supplies the
  correct reading.
- **Phase 3, "Add the matching `[[lean_exe]]` block"** altered: one row was also added to
  `scripts/c16-roots-baseline.txt`, outside the phase's declared file scope. A new `lean_exe` root
  is a new C16 roots-batch key, so the three pre-existing `defsWithUnderscore` findings in
  `BimodalTools/CanonicalWire/Json.lean` surfaced under it with no baseline row and reddened a
  gate the plan expected at baseline. The added row — `3 BimodalTools.LeafExportMain
  BimodalTools.CanonicalWire.Json defsWithUnderscore` — is identical in count, module and linter
  to the existing `CheckCertificateMain` and `TheoremLibraryPipelineMain` rows. It was added by
  hand rather than by `--update`, which rewrites the file wholesale and would have blessed the
  recorded `BimodalLib.Diagnostics.Emit docBlame` finding the plan deliberately leaves red.

No other deviation. Phases 1, 2, 4 and 5 ran exactly as written.

## Verification

- **Build**: Success. `lake build` (default targets) exits 0 over 3041 jobs with zero errors;
  `lake build BimodalLib BimodalLibTest BimodalTools BimodalToolsTest BimodalTest` exits 0 over
  3255 jobs with **zero errors and zero warnings** (under `--wfail` a warning is a failure).
  `.olean` is newer than source for all five modules this task added. The bare form is reported
  separately on purpose: `defaultTargets = ["FormalSystem"]`, so it elaborates no test of this
  work at all.
- **The complementarity, re-measured at HEAD against a freshly built `tableau_bridge`** (the plan's
  own figure was carried from a 2026-10-14 binary). Four `tableau_decide` requests on `p → ⊥`:

  | Frame class | `status` | `region_label_check` | `temporal_witness_check` | `gated` |
  |---|---|---|---|---|
  | `Base` | `invalid` | true | true | **true** |
  | `Dense` | `invalid` | true | true | **true** |
  | `ZTime` | `invalid` | **false** | **false** | **false** |
  | `RTime` | `invalid` | true | true | **true** |

  Identical to the plan's Baselines table. The contingency for `gated: true` at `ZTime` did not
  trigger; the complementarity the step-(3) trigger rests on is intact.
- **The round trip, run end to end at HEAD.** The live oracle was invoked **once**, outside any
  test, to obtain the fixture. `lake exe leaf_export` on line 1 of the fixture returns
  `{"round_trip":"leaf-export","status":"countermodel","time":-2,"acceptance":"entailment","echo":…}`;
  on line 2 it returns
  `{"round_trip":"leaf-export","status":"error","message":"expected a decimal numeral"}`.
- **Sorry count**: 0 (`lean-sorry-census.sh` over all six resolved source roots).
- **Vacuous count introduced by this task**: 0. The repository-wide grep returns 2, both
  byte-identical to the starting commit `19634133d` and both in `FormalSystem/`, which this task
  does not touch: `FormalSystem/Semantics/PointTransport.lean`'s `AnyPoint` (the always-true
  relation, by design) and `FormalSystem/Examples/TemporalStructures.lean`'s
  `int_domain_universal` (whose domain genuinely is `True`-valued). Reported as measured rather
  than as 0.
- **Axiom count**: 16, unchanged from the starting commit.
- **`check-proof-mode-error-coverage.sh`**: 210 sites, 139 COVERED, 70 UNREACHABLE, 1 DYNAMIC,
  0 uncovered — byte-identical to the recorded baseline, as required: this task adds no site
  inside that gate's two `SITE_DIRS`. `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` and
  `FormalSystem/Automation/ProofMode/Close.lean` are untouched by the whole task diff.
- **`typst-sync-check.sh --counts-only`**: `MISMATCH_COUNT=0`. **`library-index.sh --check`**:
  index current (this task registers no entry row, as the Scope Hypothesis predicted).
- **`check-module-invariants.sh`**: exits 1 with exactly the four recorded baseline FAILs and no
  others — C5 at 4 unresolved paths, C20 tier 2 at 9 citations, C20's residual row for
  `docs/development/proof-mode-transition-systems.md` at live 7, and C16's roots batch with the
  single recorded `BimodalLib.Diagnostics.Emit docBlame` entry above baseline. B2, B3, C3, C6,
  C9D, C12, C13, C25 (now 17 `lean_exe` roots), C26 and INV all PASS.
- **`readme-lint.sh FormalSystem BimodalTools BimodalLib`**: 0 broken file references, and 9 new
  stale dates — one **fewer** than the recorded baseline of 10, because this task bumped
  `BimodalLib/README.md`'s stamp.
- **`grep -nE '^import[[:space:]]+BimodalTools' BimodalLib/Countermodel/Diagnose.lean`**: no
  output. The forbidden edge is not taken.
- **Scoped touched-path check**: `verify-touched.sh --task-dir … <21 paths>` exits 1. The failure
  is **not attributable to this task**: it narrowed to 26 suites, ran the free OWED fallback set
  (99 agent-system shell suites), and the four NEW failures —
  `test-lint-postflight-boundary.sh`, `test-return-meta-status-vocabulary.sh`,
  `test-specs-artifact-corpus.sh`, `test-task-lookup-lib.sh` — all fail on absent
  `agent-system/extensions/core/**` source-store paths in a repository that only receives the
  deployed `.claude/**` mirror. The whole task diff touches no `.claude/**` or `agent-system/**`
  path. An owed record was written to `records/full-sweep-owed.jsonl`.
- **Full gate set deferred, not forgiven.** Under this multi-task `/orchestrate` batch, Phase 5's
  `full` tier was discharged against the scoped `verify-touched.sh` invocation above rather than
  by an independent full battery, per the dispatch's Batch Gate Deferral directive. The complete
  gate set runs once for the whole batch at the orchestration close.
- **Plan compliance spot-check**: `skipped`. The plan declares zero Lean goals
  (`<!-- lean-challenge-statements:none -->`), so there is no named identifier to check; this
  task proves no theorem and discharges no proof obligation.
- **`git diff --stat 19634133d HEAD`** names no path under `FormalSystem/`.
- **Tests**: Passed. Every `#guard` and `#guard_msgs` block in both new test modules elaborates
  without a mismatch, which the zero-warning builds above establish.

## Impacts

- Two tactics are now available above `BimodalLib` and `BimodalTools` respectively, neither
  reachable from a plain `lake build`: `lcountermodel` on any TM or TM⁺ proof-mode leaf, and
  `lexport` on any TM leaf.
- `lake exe leaf_export` is a seventeenth executable target; C25 and C25N both cover it, and the
  C16 roots baseline carries its row.
- `Tests/fixtures/leaf-export-certificate.jsonl` is the first cross-repository artifact in this
  tree whose provenance is a live run of the companion repository rather than a Lean serializer.
  Its `Where … came from` section in `Tests/fixtures/README.md` records what refreshing it needs.
- `BimodalLib/Countermodel/Diagnose.lean`'s and `BimodalTools/LeafExport.lean`'s diagnostics are
  **outside** `scripts/check-proof-mode-error-coverage.sh`'s denominator — its `SITE_DIRS` is
  exactly `FormalSystem/Automation/ProofMode` and `FormalSystem/Tactic`. Their pins are
  hand-maintained in the two new test modules, and a new `throwError` in either module will not
  be caught by that gate.
- The `ZTime` gate flags are now a build-reddening pin rather than a figure in a document: a
  change in the `.ZTime` tableau rules fails `Tests/BimodalLibTest/DiagnoseTest.lean`.

## Follow-ups

- **The `stab` wire tag is a two-sided change and was not attempted.** The gap is exactly one tag
  wide on each side: no `PlusFormula` encoder or decoder here, no `stab` tag in the oracle's
  vocabulary. It needs a coordinated change in both repositories and belongs in its own record.
- **The step-(3) trigger amendment needs ratifying.** `records/proof-mode.md`'s M14b block states
  the narrower "a leaf outside the tableau's language"; the operative reading is "a leaf the
  tableau cannot grade", plus a user-invocable export on any TM leaf. The amendment is recorded
  where the precedence is documented (`docs/user-guide/proof-mode/closing.md`), and the record's
  owner should ratify or reverse it. The narrow reading is unimplementable as stated: the tableau
  accepts all four frame classes, so no out-of-language leaf exists for which a wire tag also
  exists.
- The `buildTableau = none` arm of `tableauVerdict` (fuel exhaustion or an unsaturated branch
  after the post-blocking pass) is handled but unpinned: no small leaf reaches it, and a fixture
  large enough to would be a timing assertion rather than a message assertion.
- `scripts/c20-residual-baseline.txt` carries one prunable row
  (`FormalSystem/Metalogic/Expressiveness/Kamp/KPlusFaithful.lean`, baseline 4 against live 3),
  observed in passing and left alone as outside this task's scope.

## References

- `specs/967_proof_mode_countermodels_for_unclosed_leaves/plans/01_countermodels-for-unclosed-leaves.md`
- `specs/967_proof_mode_countermodels_for_unclosed_leaves/reports/01_countermodels-for-unclosed-leaves.md`
- `specs/967_proof_mode_countermodels_for_unclosed_leaves/handoffs/` — the four phase-end handoffs
- `records/proof-mode.md` — milestone M14b, stream "closure automation / dual verification"
- `docs/user-guide/proof-mode/closing.md` — the round trip, as documented for a user
- `docs/development/proof-mode-transition-systems.md` — the division of labour, as corrected
