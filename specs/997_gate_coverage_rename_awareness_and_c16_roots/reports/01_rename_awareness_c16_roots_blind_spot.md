# Research Report: Task #997

**Task**: 997 - Make check-header-attribution.sh rename-aware and resolve C16's roots-batch ceiling, and rule on the --no-build blind spot that hides C14 and C16 from CI
**Started**: 2026-11-26T21:07:45-0800
**Completed**: 2026-11-26T21:07:45-0800
**Effort**: medium (3 independent decisions, each backed by direct measurement)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `scripts/check-header-attribution.sh`, `scripts/check-module-invariants.sh`,
  `scripts/c16-roots-baseline.txt`, `scripts/c16_roots_baseline.py`, `lakefile.toml`,
  `.github/workflows/ci.yml`, `docs/development/CI_CD_PROCESS.md`
- `git log` measurements against the live repository history (described inline below)
- `lake build` / `lake exe runLinter` against the live `.lake` build cache
- `git show 9090a7e2b` (the prior C14 stale-declaration-pin fix this task's third thread cites)
**Artifacts**:
- This report: `specs/997_gate_coverage_rename_awareness_and_c16_roots/reports/01_rename_awareness_c16_roots_blind_spot.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Rename awareness**: a per-file `--follow` loop is not the right fix — it is the one
  mechanism that is actually cost-prohibitive (a full sweep over the four roots did not finish
  in 120s; the sibling script's own header already measured an analogous per-file loop at "over
  two minutes"). The recommended mechanism is a **single-pass upgrade**: switch the existing
  `git log --no-merges --name-only` call to `git log --no-merges -M --name-status`, which runs
  in the same ~0.3s over all four roots and recovers every rename whose old path also sits
  inside the four roots (measured: 447 such `R`-records) — a true zero-marginal-cost fix for
  the overwhelming majority of the stated gap.
- Independently re-swept every current `.lean` file's rename ancestry against that single-pass
  rename map: **zero files** gain a non-excluded author from in-roots rename history. The one
  concretely known gap case (`FormalSystem/Automation/Tactics/Search.lean`, reached only by
  crossing the one-time `Theories/Bimodal` → four-root reorg boundary, which `-M --name-status`
  cannot recover because the old side of that rename pair is outside every pathspec root) was
  independently re-traced and confirmed: it gains exactly one author, `Claude`, already excluded.
  The residual gap is real but currently costs nothing and should be recorded as a third STATED
  LIMIT, not silently fixed by an expensive `--follow` sweep.
- **C16 roots-batch ceiling**: all 6 cited entries were independently re-measured from a clean
  `lake build` + `lake exe runLinter` run and match exactly. Four (`CanonicalWire.Json`
  defsWithUnderscore 3, `ForwardProofGenerator` defsWithUnderscore 1, `JsonParse` docBlame 8,
  `TableauBridge` docBlame 4) are the identical finding already accepted under 2-3 other root
  keys each — they surface only because `lakefile.toml`'s `theorem_library_pipeline` executable
  (root `BimodalTools.TheoremLibraryPipelineMain`) transitively imports all four modules and has
  no baseline row of its own yet. The other two (`BimodalLibTest.DiagnosticsTest` docBlame 1,
  `BimodalTest.Automation.ProofModeTemporalTest` docBlame 1) are genuinely new findings in
  test-only scaffolding declarations. **Decision: add a baseline row for all 6**, never a
  wholesale `--update` — see Decisions below for the per-entry grounds.
- **`--no-build` blind spot**: CI's own documentation of this gap is itself incomplete and in
  one place actively wrong. `docs/development/CI_CD_PROCESS.md`'s "Known Not-in-CI Gaps" list
  names only C2/C6/C24/C36b; `ci.yml`'s inline comment claims C16 "duplicate[s] work the
  lean-action and lean_exe steps already do." Neither is true for C16: no CI step anywhere
  invokes `lake exe runLinter` (the two linter-shaped CI steps are `lake exe lint-style`, a
  different text-based linter, and `lake exe mk_all --check`, the generated-root check) — C16
  (both halves) and C14's `#print axioms` half are not redundant, they are simply never run by
  CI, with no documentation record of that fact.
- This is not hypothetical: commit `9090a7e2b` (merged into this task's own branch history)
  shows C14's axiom-baseline pin silently named a renamed-away declaration
  (`...exists_kappa_collision_cellAt_ne_at_K4_clip` → `..._pre`) for some period, caught only by
  a local full-mode run, exactly the failure mode this thread asks to rule on.
- **Ruling**: drop `--no-build` from CI's "Check module invariants" step. The step already runs
  after `lean-action`'s own `build: true` pass in the same job, so the build itself is already
  warm; `docs/development/CI_CD_PROCESS.md` itself already prices the incremental cost at
  "roughly 2 minutes" against a 300-minute job timeout — negligible against a gap that has
  already, concretely, let a stale declaration pin through unnoticed.

## Context & Scope

Three independent gate-coverage questions, all scoped to `scripts/check-header-attribution.sh`
and `scripts/check-module-invariants.sh`:

1. The attribution gate's single `git log --no-merges --name-only` pass over the four headed
   roots (`FormalSystem Tests BimodalTools BimodalLib`) cannot take `--follow` (git refuses
   `--follow` with more than one pathspec), so a file's commits before a rename report the old
   path and are silently dropped from that file's candidate-author computation. Decide how (or
   whether) to recover this, and record the decision among the script's own STATED LIMIT
   comments.
2. `scripts/check-module-invariants.sh`'s C16 roots-batch (`scripts/c16-roots-baseline.txt`)
   reports 6 (root, module, linter) entries above their pinned ceiling. Decide, per entry,
   whether to fix the underlying declaration (add a docstring / rename) or add a justified
   baseline row.
3. CI invokes `check-module-invariants.sh --no-build`, so C14's `#print axioms` half and both
   C16 halves (plus C1/C2/C6/C24/C25/C36b) never run in CI at all — only in a local full-mode
   invocation. Rule on whether this is still the right posture, given that this exact gap
   already let a stale declaration pin through unnoticed.

This is a research/ruling dispatch: it decides and documents the resolution for each thread so a
later plan/implement phase can execute it; it does not itself edit the scripts, the baseline
files, or the CI workflow.

## Findings

### Codebase Patterns

**Thread 1 — rename awareness.**
- CI and `scripts/verify-all.sh` both invoke the gate as
  `check-header-attribution.sh --strict FormalSystem Tests BimodalTools BimodalLib` (confirmed:
  `scripts/verify-all.sh:97`, `.github/workflows/ci.yml:233`) — four roots, matching the script's
  own header note that its one-root default is not a whole-tree check.
- `git log --no-merges --name-only --follow -- FormalSystem Tests` fails immediately with
  `fatal: --follow requires exactly one pathspec` — confirmed by direct invocation. `--follow`
  is mechanically incompatible with the gate's existing multi-root single-pass design, not just
  expensive; there is no flag-level fix.
- `git log --no-merges --diff-filter=R --name-status -- FormalSystem | grep -c '^R'` → **404**
  rename records under `FormalSystem/` alone (matches the task description's figure exactly).
  Over all four roots, `git log --no-merges -M --name-status -- FormalSystem Tests BimodalTools
  BimodalLib | grep -c '^R'` → **447**.
- Timing: `git log --no-merges --name-only --format=... -- FormalSystem Tests BimodalTools
  BimodalLib` (today's mechanism) takes **0.34s**. `git log --no-merges -M --name-status
  --format=... -- <same four roots>` (the proposed replacement) takes **0.30s** — statistically
  indistinguishable, confirming the upgrade is free. A per-file loop (`for f in <1007 files>; do
  git log --no-merges --follow --format='%aN' -- "$f"; done`) did **not** complete within 120s
  for the full tree and was stopped — independently corroborating the sibling script's own
  documented "over two minutes" measurement for an analogous per-file loop (without even
  `--follow`'s extra rename-detection cost).
- Built a full rename-chain reconstruction from the single `-M --name-status` pass (parsing
  every `R<score>\told\tnew` line into an edge, and the commit header's author into every path
  the commit touches, old or new) and walked it back for all 1007 current headed files. Result:
  **zero** files gain any author — excluded or not — beyond what the current `--name-only`
  mechanism already sees. This means every one of the 447 in-roots rename edges either (a) was
  authored by someone already counted via the file's post-rename commits, or (b) chains back to
  a path whose own commits add nothing new.
- The one case the task description cites — `FormalSystem/Automation/Tactics/Search.lean`
  gaining `Claude` under `--follow` — was independently traced to a **4-hop** rename chain:
  `Bimodal/Automation/Tactics.lean` → `Theories/Bimodal/Automation/Tactics.lean` (R100) →
  `Theories/Bimodal/Automation/Tactics/Helpers.lean` (R066) →
  `FormalSystem/Automation/Tactics/Helpers.lean` (R099, commit `5359fef7`) →
  `FormalSystem/Automation/Tactics/Search.lean` (R055, commit `1ff11961`). Only the last hop is
  inside the four roots on both sides; the `5359fef7` hop's old side
  (`Theories/Bimodal/Automation/Tactics/Helpers.lean`) is outside every pathspec root, so
  git's rename-pair detection does not survive the pathspec restriction for that hop — confirmed
  directly: `git show --name-status 5359fef7 -- FormalSystem` reports
  `FormalSystem/Automation.lean` etc. as plain `A` (add), not `R`, even though the unrestricted
  `git show --name-status 5359fef7` reports the same pair as `R091`. This is a structural
  limitation of pathspec-restricted rename detection, not a bug in the proposed `-M
  --name-status` approach — it is exactly the boundary a single multi-root pass cannot cross,
  and the only way to cross it is to chase the file across the boundary with `--follow`.
- `5359fef7` is a one-time whole-library reorg commit (renames the entire `Theories/Bimodal/*`
  tree onto `FormalSystem/*`, `BimodalTools/*`, etc.) authored solely by Benjamin Brast-McKie.
  The pre-reorg history under `Theories/Bimodal/Automation/Tactics.lean` and its own ancestor add
  exactly one author beyond that: `Claude`, already in `EXCLUDED_IDENTITIES`. Confirmed directly
  via `git log --no-merges --follow --name-status -- FormalSystem/Automation/Tactics/Search.lean`.

**Thread 2 — C16 roots-batch.**
- `lakefile.toml:205-207` declares `[[lean_exe]] name = "theorem_library_pipeline" root =
  "BimodalTools.TheoremLibraryPipelineMain"`. Traced its full import closure by hand
  (`TheoremLibraryPipelineMain` → `TheoremPipeline` → `CertificateImport` →
  `BimodalTools.CanonicalWire.Cert` → `.Fuel` → `.RoundTrip` → `.Parse` → imports
  `BimodalTools.CanonicalWire.Json`; and `TheoremPipeline` → `PipelineDiagnostics` →
  `BimodalTools.TableauBridge` → imports `BimodalTools.JsonParse`; and `TheoremPipeline` →
  `CertificateImport`/`FormulaEnumerator` chain → `DatasetGenerator` → imports
  `BimodalTools.ForwardProofGenerator`), confirming all four modules are genuinely reachable
  from this root, not a measurement artifact.
- Ran `lake build BimodalTools.TheoremLibraryPipelineMain` (clean exit) then `lake exe runLinter
  BimodalTools.TheoremLibraryPipelineMain` directly. Output matches the task description
  exactly: `defsWithUnderscore` on `BimodalTools.CanonicalWire.Json` (3: the compiler-generated
  `instDecidableEqCJsonObj.decEq_3`, `instDecidableEqCJsonList.decEq_3`,
  `instDecidableEqCJson.decEq_3` — all synthetic sub-definitions of a `deriving DecidableEq`)
  and on `BimodalTools.ForwardProofGenerator` (1: `instInhabitedSigmaFormulaDerivationTreeNil_bimodalTools`,
  likewise a synthetic `deriving Inhabited` name); `docBlame` on `BimodalTools.JsonParse` (8:
  `PState.chars`, `PState.pos`, `mkPState`, `pEof`, `pPeek`, `pAdvance`, `pSkipWS`, `pExpect`)
  and on `BimodalTools.TableauBridge` (4: `BridgeRequest.command`, `.formula`, `.frameClass`,
  `replLoop.loop`).
- `grep` against `scripts/c16-roots-baseline.txt` confirms all four (module, linter) pairs
  already carry an identical count under 2-3 *other* root keys each: `BimodalTools.CanonicalWire.Json
  defsWithUnderscore` (3) under `BimodalTools` and `BimodalTools.CheckCertificateMain`;
  `BimodalTools.ForwardProofGenerator defsWithUnderscore` (1) under `BimodalTools` and five
  `*Main` roots; `BimodalTools.JsonParse docBlame` (8) under `BimodalTools`,
  `BimodalTools.TableauBridgeMain`, `BimodalTools.TranslateSentenceMain`;
  `BimodalTools.TableauBridge docBlame` (4) under `BimodalTools`, `BimodalTools.TableauBridgeMain`.
  This confirms the task description's framing: these 4 entries are the *same* already-accepted
  debt, newly visible only because a new root was declared with no matching baseline row yet.
- Ran `lake build BimodalLibTest BimodalTest` then `lake exe runLinter BimodalLibTest` /
  `BimodalTest` directly. Confirmed exactly: `BimodalLibTest.DiagnosticsTest.smokeSchematic`
  (docBlame, 1) and `BimodalTest.Automation.ProofModeTemporalTest.ReviewInstance` (docBlame, 1).
  Neither module has **any** existing baseline row at all — these are genuinely new findings,
  not a cross-root visibility artifact.
- Read both declarations directly. `smokeSchematic` (`Tests/BimodalLibTest/DiagnosticsTest.lean:94`)
  is a `#reprove_record`-annotated proof schematic used purely as test scaffolding.
  `ReviewInstance` (`Tests/BimodalTest/Automation/ProofModeTemporalTest.lean:85`) is a one-field
  marker `class ... : Prop` used solely to force a typeclass-synthesis failure in a negative
  test. Both are internal test-only scaffolding, never part of any public API surface.
- `scripts/c16-roots-baseline.txt`'s own header already carries dozens of accepted `docBlame`
  rows over `BimodalTest.*` test modules with no individual justification comment per row (e.g.
  17 in `ProofSearchBenchmark`, 13 in `DerivationBenchmark`) — the established codebase
  convention is clearly to baseline test-scaffolding `docBlame` findings rather than document
  every test helper.
- `scripts/c16_roots_baseline.py`'s own doc comment states the exit-1 trigger explicitly: "a
  non-zero count absent from the baseline entirely (a root/module newly introducing the defect
  class)" — exactly the mechanism producing all 6 entries here, and the same script's header
  warns that `--update` "rewrites it wholesale from the logs it is handed," which is why the
  task description (and this report) rules out a bare `--update` run in favor of a hand-verified,
  minimal 6-line addition.

**Thread 3 — `--no-build` blind spot.**
- `scripts/check-module-invariants.sh` gates C1, C2, C6 (compile-check half), C14 (`#print
  axioms` half only — its markdown/docstring content-scan half runs under `--no-build` too), C16
  (both halves), C24, C25, and C36b (evaluative half) behind `if [ "$RUN_BUILD" -eq 1 ]`, and
  `[ "${1:-}" = "--no-build" ] && RUN_BUILD=0` (line 210).
- `.github/workflows/ci.yml:186-193` runs this script with `--no-build` explicitly, and its own
  preceding comment (lines 182-185) states: "Structural pass only (--no-build): C1/C16-full/C25
  duplicate work the lean-action and lean_exe steps above already do, and C2/C6/C24 are the
  resulting known gaps."
- Checked every CI step for any invocation of `lake exe runLinter` anywhere in the job:
  `grep -n "runLinter" .github/workflows/ci.yml` returns only a comment inside the "Check module
  invariants" step's own surrounding prose — **no CI step ever runs `lake exe runLinter`**. The
  two linter-shaped steps that do exist are `lake exe lint-style` (a *different* tool — Mathlib's
  text-based style linter: trailing whitespace, line length, etc., not Batteries' env_linter
  suite C16 checks) and `lake exe mk_all --lib FormalSystem --check` (the generated-library-root
  check, C33's redundant real-tool run). Neither exercises `defsWithUnderscore`/`docBlame`/etc.
  **The ci.yml comment's claim that C16 "duplicates work" is therefore false**: C16 is not
  redundant with anything else in CI, it is simply never run there.
- `docs/development/CI_CD_PROCESS.md`'s "Known Not-in-CI Gaps" section (lines ~330-345) lists
  exactly four checks — C2, C6, C24, C36b — as not running in CI, with C1/C16-full/C25 implicitly
  excluded from that list on the (per the finding above, partly inaccurate) "duplicate work"
  rationale. **C14's `#print axioms` half and C16 (both halves) are absent from this canonical
  gap enumeration entirely**, even though they sit inside the exact same `RUN_BUILD` gate as the
  four listed checks and are, per the finding above, not actually covered by anything else.
- The same doc section already states the remedy and its cost: "**Upgrade path**: drop
  `--no-build` from the `Check module invariants` step's command (a one-line edit) once the
  added ~2 minutes is judged worth the coverage" — this 2-minute figure is carried from the doc,
  not independently re-measured end-to-end in this session (the individual pieces — `lake build
  BimodalLibTest BimodalTest`, several `runLinter` calls — were each run and completed in well
  under a minute apiece against an already-warm cache, consistent with the doc's figure but not
  a full-mode timing of the whole script) [CARRIED-UNVERIFIED: docs/development/CI_CD_PROCESS.md "Known Not-in-CI Gaps" section].
- `git show 9090a7e2b` (already committed on this branch, prior to this dispatch) confirms the
  task description's cited incident precisely: C14's axiom baseline and its `#print axioms` line
  both pinned `RaySummary.exists_kappa_collision_cellAt_ne_at_K4_clip`; the live declaration had
  been renamed to `..._pre` (the rename itself propagated correctly through module docstrings,
  a test file, `docs/theorem-index.md`, and `typst/generated/status.typ`, but missed these two
  C14 lines) — "The pinned name resolved to nothing, so the measured set came back one row short
  of the baseline and C14 reported a hard-stop axiom divergence." The commit message states
  directly: "Neither half is reachable from CI, which runs this script with --no-build." This is
  exactly the failure mode the task asks to rule on, already realized once.

## Decisions

1. **Rename awareness (Thread 1)**: do **not** add a per-file `--follow` loop — ruled out on
   cost (did not finish a full sweep in 120s; mechanically the wrong shape for a four-root single
   pass anyway, since `--follow` refuses more than one pathspec). **Upgrade the existing single
   pass** from `git log --no-merges --name-only --format=... -- "${ROOTS[@]}"` to `git log
   --no-merges -M --name-status --format=... -- "${ROOTS[@]}"` (measured cost: statistically
   identical to today, ~0.3s), and extend the parsing to build an old→new rename-chain map from
   the `R<score>` lines in the same pass, unioning each current file's committer set with every
   ancestor path's committer set reachable through that map. This recovers all 447 in-roots
   rename records at zero marginal cost.
2. A fourth, residual STATED LIMIT must be added to `check-header-attribution.sh`'s header
   (alongside the existing trailer-blindness and import-only-pre-filter notes), stating plainly:
   a rename whose old path sits outside all four scanned roots (i.e. predates the one-time
   `Theories/Bimodal` → current four-root layout reorg) is invisible even to the `-M
   --name-status` single-pass recovery, because pathspec-restricted rename detection does not
   survive when the old side of the pair falls outside the pathspec. Measured today this costs
   nothing (the one known instance, `Search.lean`, gains only the already-excluded `Claude`
   identity), but it is a real, named hole rather than a silent one, and should be re-checked
   with the trailer-survey precedent's own spirit (re-run the sweep "when it matters") rather
   than closed with a `--follow` sweep.
3. **C16 roots-batch (Thread 2)**: add a baseline row for **all 6** entries, never a wholesale
   `--update`. Per-entry grounds:
   - `3 BimodalTools.TheoremLibraryPipelineMain BimodalTools.CanonicalWire.Json
     defsWithUnderscore` — add row. Already-accepted identical debt (compiler-synthesized
     `deriving DecidableEq` sub-definition names) under 2 other root keys; fixing it would mean
     restructuring the `deriving` clause across the whole module, out of scope for a
     ceiling-visibility gap caused solely by a new lakefile root declaration.
   - `1 BimodalTools.TheoremLibraryPipelineMain BimodalTools.ForwardProofGenerator
     defsWithUnderscore` — add row. Same grounds (synthesized `deriving Inhabited` name),
     already accepted under 6 other root keys.
   - `8 BimodalTools.TheoremLibraryPipelineMain BimodalTools.JsonParse docBlame` — add row.
     Already accepted identically under 3 other root keys; a real docstring fix for this shared
     parser module is a legitimate but separate, larger effort that should not block this
     purely-visibility-driven ceiling mismatch.
   - `4 BimodalTools.TheoremLibraryPipelineMain BimodalTools.TableauBridge docBlame` — add row.
     Same grounds, already accepted under 2 other root keys.
   - `1 BimodalLibTest BimodalLibTest.DiagnosticsTest docBlame` — add row. Genuinely new, but a
     single-declaration finding on `smokeSchematic`, an internal `#reprove_record` test
     schematic never exposed as API; consistent with the dozens of existing accepted `docBlame`
     rows across `BimodalTest.*` test modules (the established convention here is clearly not to
     require docstrings on test scaffolding).
   - `1 BimodalTest BimodalTest.Automation.ProofModeTemporalTest docBlame` — add row. Same
     grounds: `ReviewInstance` is a one-field `Prop` marker class used only to force a
     typeclass-synthesis failure in a negative test, never public API.
   All six should be added by hand to `scripts/c16-roots-baseline.txt` (preserving every
   existing line byte-for-byte) rather than by running `c16_roots_baseline.py --update` against
   a fresh full sweep, per that script's own warning that `--update` "rewrites it wholesale from
   the logs it is handed" and could silently bless an unrelated regression elsewhere in the same
   write.
4. **`--no-build` blind spot (Thread 3)**: rule to **drop `--no-build`** from the "Check module
   invariants" CI step (`.github/workflows/ci.yml` line ~186-193), making CI run full mode.
   Grounds: the step already runs after `lean-action`'s own `build: true`/`test: true` pass in
   the same job, so the dominant cost (the build itself) is already paid once; the documented
   incremental cost of full mode is "roughly 2 minutes" against a 300-minute job timeout; and
   this exact gap has already, concretely, let a stale axiom-baseline declaration pin survive
   unnoticed (commit `9090a7e2b`) and is currently hiding the same 6-entry C16 ceiling breach
   this report's Thread 2 rules on. This change requires updating, in the same commit: the
   step's `run:` command, its `report` line and `expected` count (per `CI_CD_PROCESS.md`'s own
   "Wiring a New Check Script" convention), the runtime-budget table, and the "Known Not-in-CI
   Gaps" section (removing C16 from the implicit "duplicate work" framing and adding C14's
   `#print axioms` half explicitly if any residual gap remains after the drop).

## Recommendations

1. Implement Decision 1 (switch `--name-only` → `-M --name-status`, add rename-chain parsing) in
   `scripts/check-header-attribution.sh`'s step 2 (the single `git log` pass, currently lines
   ~140-146). The `awk` consumer at that same step must be extended to special-case `R<score>`
   lines (two tab-separated path fields instead of one) and feed a rename-chain structure that
   the per-file committer-set lookup (currently `authors.tsv`/`triples.tsv` keyed by current
   path only) consults transitively.
2. Add the residual STATED LIMIT (Decision 2) as a fourth header bullet, matching the existing
   bullets' style (e.g. the trailer-blindness bullet's "That is a known hole, not an oversight;
   re-run ... when it matters" framing).
3. Hand-add the 6 baseline rows from Decision 3 to `scripts/c16-roots-baseline.txt`, with a
   commit message naming the grounds above (new lakefile root vs. genuinely-new test-scaffolding
   finding) so a future reader does not need to re-derive the distinction.
4. Implement Decision 4: drop `--no-build` from the CI step, and in the same change fix both
   documentation defects this research surfaced independently of the task description's own
   framing — `ci.yml`'s inline "C1/C16-full/C25 duplicate work" comment (false for C16) and
   `CI_CD_PROCESS.md`'s "Known Not-in-CI Gaps" enumeration (silently omits C14's `#print axioms`
   half and both C16 halves today; once `--no-build` is dropped, this section should instead
   record that C2/C6/C24/C36b remain the residual gaps, if any, after the drop — re-derive
   which, if any, are still true gaps once full mode runs, since dropping `--no-build` may close
   some of those four too).
5. Because dropping `--no-build` will cause CI to immediately exercise the un-reconciled C16
   roots-batch ceiling, Decision 3's baseline-row addition and Decision 4's CI change should land
   in the same task/commit sequence (or the baseline fix strictly before the CI change), or a
   newly-full-mode CI run will fail on first contact with the 6 entries this report already
   resolves.

## Risks & Mitigations

- **Risk**: hand-editing `scripts/c16-roots-baseline.txt` risks a transcription slip (wrong
  count, wrong root string) that silently papers over a different regression at the same key.
  **Mitigation**: the implement phase should diff a fresh `c16_roots_baseline.py --log-dir DIR
  --list` sweep against the 6 proposed new lines before committing, confirming no other
  (root, module, linter) key changed.
- **Risk**: dropping `--no-build` in CI could surface *additional* currently-hidden regressions
  beyond the 6 cited here (C2's axiom-baseline drift, C6's compile-check half, C24's transitive
  `Init` import check, C36b's evaluative half) that this research did not sweep. **Mitigation**:
  the implement phase should run the full local full-mode invocation
  (`bash scripts/check-module-invariants.sh`, no `--no-build`) once more, immediately before
  flipping the CI flag, and resolve anything newly surfaced in the same change rather than
  landing a red CI step.
- **Risk**: the proposed `-M --name-status` rename-chain parser is new logic in a gate script;
  a parsing bug could silently under- or over-count authors. **Mitigation**: the independent
  Python re-sweep in this report's Findings (1007 files, 0 gained authors) gives the
  implementation a known-good regression fixture — re-running that same reconstruction after the
  bash rewrite should reproduce "0 non-excluded gains, 0 excluded-only gains" exactly.

## Context Extension Recommendations

- **Topic**: CI gap documentation accuracy for `check-module-invariants.sh`.
- **Gap**: `docs/development/CI_CD_PROCESS.md`'s "Known Not-in-CI Gaps" section and
  `.github/workflows/ci.yml`'s inline "duplicate work" comment are both out of date relative to
  the script's actual `RUN_BUILD`-gated check list — C14's `#print axioms` half and both C16
  halves are omitted/mischaracterized.
- **Recommendation**: when Decision 4 is implemented, rewrite both passages rather than patch
  around them, and consider adding a standing cross-check (even a simple `grep` for every
  `RUN_BUILD`-gated check-id against both documents) so the next check added inside that gate
  cannot silently drift out of the documented gap list the way C14/C16 already have.

## Appendix

### Search Queries / Commands Used

```
git log --no-merges --name-only --follow -- FormalSystem Tests   # confirms --follow rejects >1 pathspec
git log --no-merges --diff-filter=R --name-status -- FormalSystem | grep -c '^R'   # 404
git log --no-merges -M --name-status -- FormalSystem Tests BimodalTools BimodalLib | grep -c '^R'   # 447
time git log --no-merges --name-only --format=... -- <4 roots>     # 0.34s (today)
time git log --no-merges -M --name-status --format=... -- <4 roots> # 0.30s (proposed)
lake build BimodalTools.TheoremLibraryPipelineMain && lake exe runLinter BimodalTools.TheoremLibraryPipelineMain
lake build BimodalLibTest BimodalTest && lake exe runLinter BimodalLibTest && lake exe runLinter BimodalTest
git show --name-status 5359fef7d86a29e238125db94d0bbf3de057bf17 -- FormalSystem   # vs. unrestricted
git show 9090a7e2b2f1d4d26f936934d7c5859e9b0cb547                                  # prior C14 incident
grep -n "runLinter" .github/workflows/ci.yml
```

### References

- `scripts/check-header-attribution.sh` (header comment block, steps 2-3)
- `scripts/check-module-invariants.sh` (C1, C14, C16 sections)
- `scripts/c16-roots-baseline.txt`, `scripts/c16_roots_baseline.py`
- `lakefile.toml:205-207` (`theorem_library_pipeline` / `BimodalTools.TheoremLibraryPipelineMain`)
- `.github/workflows/ci.yml` lines 182-193 ("Check module invariants" step and its comment)
- `docs/development/CI_CD_PROCESS.md` "Known Not-in-CI Gaps" section
- Commit `9090a7e2b2f1d4d26f936934d7c5859e9b0cb547` ("gates: point the C14 axiom pin at the live declaration name")
